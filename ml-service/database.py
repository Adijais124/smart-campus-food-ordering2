"""
database.py — PostgreSQL access for the ML demand-score service.

Reads the same `campus_food_dev` database that Spring Boot uses.
All credentials come from environment variables (see .env.example).
"""

import os
import logging
from contextlib import contextmanager
from typing import Optional

import psycopg2
import psycopg2.extras
from dotenv import load_dotenv

load_dotenv()

logger = logging.getLogger(__name__)

# ── Connection parameters ──────────────────────────────────────────────────────
DB_CONFIG = {
    "host":     os.getenv("DB_HOST",     "localhost"),
    "port":     int(os.getenv("DB_PORT", "5432")),
    "dbname":   os.getenv("DB_NAME",     "campus_food_dev"),
    "user":     os.getenv("DB_USER",     "postgres"),
    "password": os.getenv("DB_PASSWORD", "Project@291231"),
}


@contextmanager
def get_conn():
    """Context-managed connection — always closed on exit."""
    conn = psycopg2.connect(**DB_CONFIG)
    try:
        yield conn
    finally:
        conn.close()


# ── Training data query ────────────────────────────────────────────────────────
TRAINING_QUERY = """
    SELECT
        oi.menu_item_id,
        EXTRACT(HOUR   FROM o.created_at)::int                                 AS hour_of_day,
        EXTRACT(DOW    FROM o.created_at)::int                                  AS day_of_week,
        (EXTRACT(HOUR  FROM o.created_at) * 60
         + EXTRACT(MINUTE FROM o.created_at))::int                             AS minute_of_day,
        COUNT(oi.id)                                                            AS order_count
    FROM order_items oi
    JOIN orders      o ON oi.order_id = o.id
    WHERE o.status   != 'CANCELLED'
      AND o.created_at >= NOW() - INTERVAL '%(lookback_days)s days'
    GROUP BY oi.menu_item_id, hour_of_day, day_of_week, minute_of_day
    ORDER BY oi.menu_item_id, hour_of_day
"""


def fetch_training_data(lookback_days: int = 30) -> list[dict]:
    """
    Return all historical order-item demand rows for model training.
    Each row: menu_item_id, hour_of_day, day_of_week, minute_of_day, order_count
    """
    with get_conn() as conn:
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(TRAINING_QUERY, {"lookback_days": lookback_days})
            rows = cur.fetchall()
    return [dict(r) for r in rows]


# ── Window demand query (mirrors PenaltyService.countDemandInWindow) ───────────
WINDOW_DEMAND_QUERY = """
    SELECT
        oi.menu_item_id,
        COUNT(oi.id) AS demand
    FROM order_items oi
    JOIN orders      o ON oi.order_id = o.id
    WHERE o.status != 'CANCELLED'
      AND o.created_at >= %(since)s
      AND (EXTRACT(HOUR FROM o.created_at) * 60
           + EXTRACT(MINUTE FROM o.created_at))
          BETWEEN %(win_start)s AND %(win_end)s
    GROUP BY oi.menu_item_id
    ORDER BY demand DESC
"""


def fetch_window_demand(
    window_start: int,
    window_end: int,
    since_days: int = 10
) -> list[dict]:
    """
    Return per-item demand counts within a ±45-min time window over the
    last `since_days` days.  Used for the rule-based fallback.
    """
    from datetime import datetime, timedelta
    since_dt = datetime.now() - timedelta(days=since_days)

    with get_conn() as conn:
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(WINDOW_DEMAND_QUERY, {
                "win_start": window_start,
                "win_end":   window_end,
                "since":     since_dt,
            })
            rows = cur.fetchall()
    return [dict(r) for r in rows]


def ping() -> bool:
    """Return True if the database is reachable."""
    try:
        with get_conn() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return True
    except Exception as exc:
        logger.warning("DB ping failed: %s", exc)
        return False