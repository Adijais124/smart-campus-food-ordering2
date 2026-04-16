"""
main.py — FastAPI demand-score microservice for Smart Campus Food.

Endpoints
─────────
POST /predict/demand-score        Single item prediction
POST /predict/demand-score/bulk   Batch prediction (multiple items)
POST /model/retrain               Trigger immediate retraining
GET  /model/info                  Model metadata + readiness
GET  /health                      DB + model health check

The service trains on startup and then retrains every hour via APScheduler.
Spring Boot's PenaltyService calls POST /predict/demand-score when
processing expired orders.

Run:
    uvicorn main:app --host 0.0.0.0 --port 8000 --reload
"""

import logging
import os
from contextlib import asynccontextmanager

from apscheduler.schedulers.background import BackgroundScheduler
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from database import ping
from model import manager as model_manager
from schemas import (
    BulkDemandRequest,
    BulkDemandResponse,
    DemandScoreRequest,
    DemandScoreResponse,
    HealthResponse,
    ModelInfoResponse,
)

# ── Logging ───────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s — %(message)s",
)
logger = logging.getLogger(__name__)

# ── APScheduler — retrain every hour ─────────────────────────────────────────
scheduler = BackgroundScheduler(timezone="Asia/Kolkata")

BASE_PENALTY = 50.0


# ── Lifespan (startup / shutdown) ─────────────────────────────────────────────
@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("=== Smart Campus ML Service starting ===")

    # Initial training
    if ping():
        logger.info("DB reachable — training initial model…")
        try:
            info = model_manager.train()
            logger.info("Startup training done: %s", info)
        except Exception as exc:
            logger.error("Startup training failed: %s", exc)
    else:
        logger.warning("DB not reachable at startup — model in fallback mode.")

    # Schedule hourly retraining
    scheduler.add_job(
        _retrain_job,
        trigger="interval",
        hours=1,
        id="hourly_retrain",
        replace_existing=True,
    )
    scheduler.start()
    logger.info("APScheduler started — retraining every 1 hour.")

    yield  # ← app runs here

    scheduler.shutdown(wait=False)
    logger.info("=== Smart Campus ML Service stopped ===")


def _retrain_job():
    """Background retraining job called by APScheduler."""
    logger.info("[scheduler] Hourly retrain triggered.")
    try:
        model_manager.train()
    except Exception as exc:
        logger.error("[scheduler] Retrain failed: %s", exc)


# ── App ───────────────────────────────────────────────────────────────────────
app = FastAPI(
    title="Smart Campus — Demand Score ML Service",
    description=(
        "Predicts food-item demand scores used by the penalty engine. "
        "Score ∈ [0.1, 0.9]: high score → low penalty (item is popular)."
    ),
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Helpers ───────────────────────────────────────────────────────────────────
def _build_response(req: DemandScoreRequest, result: dict) -> DemandScoreResponse:
    score   = result["score"]
    penalty = round(BASE_PENALTY * (1 - score), 2)
    return DemandScoreResponse(
        menu_item_id = req.menu_item_id,
        expires_at   = req.expires_at,
        demand_score = score,
        penalty      = penalty,
        strategy     = result["strategy"],
        confidence   = result["confidence"],
    )


# ── Routes ────────────────────────────────────────────────────────────────────

@app.post(
    "/predict/demand-score",
    response_model=DemandScoreResponse,
    summary="Predict demand score for a single menu item",
    tags=["Prediction"],
)
def predict_demand_score(req: DemandScoreRequest) -> DemandScoreResponse:
    """
    Called by Spring Boot's `MLClient` for every item in an expired order.

    **Request body:**
    ```json
    { "menu_item_id": 4, "expires_at": "2025-03-15T15:30:00" }
    ```

    **Response:**
    - `demand_score` ∈ [0.1, 0.9]
    - `penalty` = 50 × (1 − demand_score)
    - `strategy`: which model was used
    """
    result = model_manager.predict(req.menu_item_id, req.expires_at)
    return _build_response(req, result)


@app.post(
    "/predict/demand-score/bulk",
    response_model=BulkDemandResponse,
    summary="Batch predict demand scores for multiple items",
    tags=["Prediction"],
)
def predict_bulk(req: BulkDemandRequest) -> BulkDemandResponse:
    """
    Predict demand scores for all items in one request.
    Returns individual results + aggregate averages.
    """
    results = []
    for item_req in req.items:
        result = model_manager.predict(item_req.menu_item_id, item_req.expires_at)
        results.append(_build_response(item_req, result))

    avg_score   = round(sum(r.demand_score for r in results) / len(results), 4)
    avg_penalty = round(BASE_PENALTY * (1 - avg_score), 2)

    return BulkDemandResponse(
        results=results,
        avg_score=avg_score,
        avg_penalty=avg_penalty,
    )


@app.post(
    "/model/retrain",
    response_model=ModelInfoResponse,
    summary="Trigger immediate model retraining",
    tags=["Model"],
)
def retrain() -> ModelInfoResponse:
    """
    Manually kick off a retraining cycle.
    Useful after importing a lot of historical data.
    Returns updated model metadata.
    """
    if not ping():
        raise HTTPException(status_code=503, detail="Database not reachable — cannot retrain.")
    try:
        info = model_manager.train()
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Training failed: {exc}")

    return ModelInfoResponse(
        trained_at    = info.trained_at,
        n_rows        = info.n_rows,
        n_items       = info.n_items,
        model_type    = info.model_type,
        mae           = info.mae,
        feature_names = info.feature_names,
        is_ready      = model_manager.is_ready,
    )


@app.get(
    "/model/info",
    response_model=ModelInfoResponse,
    summary="Current model metadata",
    tags=["Model"],
)
def model_info() -> ModelInfoResponse:
    """Return metadata about the currently loaded model."""
    info = model_manager.info
    return ModelInfoResponse(
        trained_at    = info.trained_at,
        n_rows        = info.n_rows,
        n_items       = info.n_items,
        model_type    = info.model_type,
        mae           = info.mae,
        feature_names = info.feature_names,
        is_ready      = model_manager.is_ready,
    )


@app.get(
    "/health",
    response_model=HealthResponse,
    summary="Health check",
    tags=["Ops"],
)
def health() -> HealthResponse:
    """
    Used by Docker health checks and the Spring Boot `MLClient` startup probe.
    """
    db_ok    = ping()
    model_ok = model_manager.is_ready
    status   = "ok" if db_ok else "degraded"
    return HealthResponse(status=status, db_ok=db_ok, model_ok=model_ok)


@app.get("/", include_in_schema=False)
def root():
    return {
        "service": "Smart Campus Demand Score ML Service",
        "docs":    "/docs",
        "health":  "/health",
    }