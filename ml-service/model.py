"""
model.py — Demand-score ML model for Smart Campus Food penalty engine.

Architecture
────────────
1. PRIMARY  – GradientBoostingRegressor trained on `order_items` history.
              Features: [menu_item_id_enc, hour_sin, hour_cos, dow_sin, dow_cos,
                         minute_of_day_norm, log1p_base_demand]
              Target  : normalised demand score (0–1 before clamping)

2. FALLBACK – Rule-based window query (mirrors Java PenaltyService) used when:
              • Not enough data to train (<MIN_ROWS rows)
              • Model has not been trained yet on startup
              • Unseen menu_item_id (cold-start)

3. DEFAULT  – 0.5 when absolutely no information is available.

Thread safety
─────────────
`ModelManager` is a singleton protected by a threading.Lock so the
APScheduler retraining job and concurrent HTTP requests don't race.
"""

import logging
import math
import threading
import time
from dataclasses import dataclass, field
from datetime import datetime
from typing import Optional

import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingRegressor
from sklearn.preprocessing import LabelEncoder

from database import fetch_training_data, fetch_window_demand

logger = logging.getLogger(__name__)

# ── Hyper-parameters ──────────────────────────────────────────────────────────
MIN_ROWS        = 20          # minimum training rows before we trust the model
LOOKBACK_DAYS   = 30          # how far back to pull training data
WINDOW_MINUTES  = 45          # ±window for rule-based fallback
FALLBACK_DAYS   = 10          # look-back days for rule-based fallback
SCORE_MIN       = 0.1
SCORE_MAX       = 0.9
DEFAULT_SCORE   = 0.5


@dataclass
class ModelInfo:
    trained_at:    Optional[datetime] = None
    n_rows:        int = 0
    n_items:       int = 0
    model_type:    str = "none"
    mae:           float = 0.0
    feature_names: list  = field(default_factory=list)


class ModelManager:
    """
    Thread-safe singleton that holds the trained model and metadata.
    """
    _lock = threading.Lock()
    _instance: Optional["ModelManager"] = None

    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
            cls._instance._init()
        return cls._instance

    def _init(self):
        self._model: Optional[GradientBoostingRegressor] = None
        self._encoder: Optional[LabelEncoder] = None
        self._known_items: set = set()
        self._info = ModelInfo()
        self._ready = False

    # ── Training ──────────────────────────────────────────────────────────────
    def train(self) -> ModelInfo:
        """
        Fetch fresh data from PostgreSQL and retrain the model.
        Runs inside the lock so concurrent requests see a consistent state.
        """
        logger.info("[model] Starting training (lookback=%d days)…", LOOKBACK_DAYS)
        t0 = time.perf_counter()

        rows = fetch_training_data(lookback_days=LOOKBACK_DAYS)
        if len(rows) < MIN_ROWS:
            logger.warning(
                "[model] Only %d rows — skipping ML training, will use rule-based fallback.",
                len(rows)
            )
            with self._lock:
                self._ready = False
                self._info = ModelInfo(
                    trained_at=datetime.now(),
                    n_rows=len(rows),
                    model_type="fallback_only",
                )
            return self._info

        df = pd.DataFrame(rows)

        # ── Encode menu_item_id ───────────────────────────────────────────────
        enc = LabelEncoder()
        df["item_enc"] = enc.fit_transform(df["menu_item_id"].astype(str))

        # ── Normalise demand within each item so target ∈ [0,1] ──────────────
        max_per_item = df.groupby("menu_item_id")["order_count"].transform("max")
        df["demand_score"] = (df["order_count"] / max_per_item).clip(0.0, 1.0)

        # ── Cyclic time encodings (capture periodicity) ───────────────────────
        df["hour_sin"]    = np.sin(2 * math.pi * df["hour_of_day"]   / 24)
        df["hour_cos"]    = np.cos(2 * math.pi * df["hour_of_day"]   / 24)
        df["dow_sin"]     = np.sin(2 * math.pi * df["day_of_week"]   / 7)
        df["dow_cos"]     = np.cos(2 * math.pi * df["day_of_week"]   / 7)
        df["minute_norm"] = df["minute_of_day"] / 1439.0
        df["log_demand"]  = np.log1p(df["order_count"])

        feature_cols = [
            "item_enc", "hour_sin", "hour_cos",
            "dow_sin",  "dow_cos",  "minute_norm", "log_demand",
        ]
        X = df[feature_cols].values
        y = df["demand_score"].values

        # ── Train GradientBoostingRegressor ───────────────────────────────────
        model = GradientBoostingRegressor(
            n_estimators=200,
            max_depth=4,
            learning_rate=0.05,
            subsample=0.8,
            random_state=42,
        )
        model.fit(X, y)

        # Simple in-sample MAE for logging
        mae = float(np.mean(np.abs(model.predict(X) - y)))

        elapsed = time.perf_counter() - t0
        logger.info(
            "[model] Trained in %.2fs | rows=%d items=%d MAE=%.4f",
            elapsed, len(df), df["menu_item_id"].nunique(), mae
        )

        with self._lock:
            self._model      = model
            self._encoder    = enc
            self._known_items = set(df["menu_item_id"].unique())
            self._ready      = True
            self._info       = ModelInfo(
                trained_at    = datetime.now(),
                n_rows        = len(df),
                n_items       = int(df["menu_item_id"].nunique()),
                model_type    = "gradient_boosting",
                mae           = round(mae, 4),
                feature_names = feature_cols,
            )
        return self._info

    # ── Prediction ────────────────────────────────────────────────────────────
    def predict(self, menu_item_id: int, expires_at: datetime) -> dict:
        """
        Return a demand score ∈ [0.1, 0.9] and metadata about which
        strategy was used.
        """
        hour        = expires_at.hour
        dow         = expires_at.weekday()  # 0=Mon … 6=Sun
        minute_day  = hour * 60 + expires_at.minute

        with self._lock:
            ready  = self._ready
            model  = self._model
            enc    = self._encoder
            known  = self._known_items

        # ── Strategy 1: ML model ──────────────────────────────────────────────
        if ready and model is not None and menu_item_id in known:
            try:
                item_enc = enc.transform([str(menu_item_id)])[0]
                features = np.array([[
                    item_enc,
                    math.sin(2 * math.pi * hour    / 24),
                    math.cos(2 * math.pi * hour    / 24),
                    math.sin(2 * math.pi * dow     / 7),
                    math.cos(2 * math.pi * dow     / 7),
                    minute_day / 1439.0,
                    # log_demand: we don't know future demand, use mean of known
                    math.log1p(1),   # conservative baseline
                ]])
                raw_score = float(model.predict(features)[0])
                score = _clamp(raw_score)
                return {"score": score, "strategy": "gradient_boosting", "confidence": "high"}
            except Exception as exc:
                logger.warning("[model] ML predict failed (%s) — falling back.", exc)

        # ── Strategy 2: Rule-based window (mirrors Java PenaltyService) ───────
        win_start = max(0,    minute_day - WINDOW_MINUTES)
        win_end   = min(1439, minute_day + WINDOW_MINUTES)

        try:
            rows = fetch_window_demand(win_start, win_end, FALLBACK_DAYS)
            if rows:
                demands = {r["menu_item_id"]: r["demand"] for r in rows}
                max_d   = max(demands.values())
                item_d  = demands.get(menu_item_id, 0)
                if max_d > 0:
                    score = _clamp(item_d / max_d)
                    strategy = "rule_based_window"
                    confidence = "medium" if item_d > 0 else "low"
                    return {"score": score, "strategy": strategy, "confidence": confidence}
        except Exception as exc:
            logger.warning("[model] Rule-based fallback failed (%s) — using default.", exc)

        # ── Strategy 3: Cold-start default ────────────────────────────────────
        return {"score": DEFAULT_SCORE, "strategy": "cold_start_default", "confidence": "none"}

    @property
    def info(self) -> ModelInfo:
        with self._lock:
            return self._info

    @property
    def is_ready(self) -> bool:
        with self._lock:
            return self._ready


def _clamp(score: float) -> float:
    return round(max(SCORE_MIN, min(SCORE_MAX, score)), 4)


# Singleton instance
manager = ModelManager()