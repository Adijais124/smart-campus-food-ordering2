# Smart Campus — Demand Score ML Microservice

A FastAPI service that predicts **food-item demand scores** consumed by the
Spring Boot penalty engine when a student no-shows an order.

## How it works

```
Score ∈ [0.1, 0.9]
Penalty = ₹50 × (1 − score)

High demand  → high score  → LOW penalty  (outlet resells it easily)
Low demand   → low score   → HIGH penalty (outlet bears the loss)
```

### Prediction strategies (in priority order)

| Strategy | Used when | Confidence |
|---|---|---|
| `gradient_boosting` | ≥20 training rows & known item | high |
| `rule_based_window` | Insufficient training data | medium / low |
| `cold_start_default` | No data at all | none (returns 0.5) |

---

## Setup

```bash
# 1. Create virtualenv
python -m venv .venv
source .venv/bin/activate      # Windows: .venv\Scripts\activate

# 2. Install dependencies
pip install -r requirements.txt

# 3. Configure database
cp .env.example .env
# Edit .env with your PostgreSQL credentials (same as application.yml)

# 4. Run
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

### API docs
Open http://localhost:8000/docs for the interactive Swagger UI.

---

## Key endpoints

### `POST /predict/demand-score`
Called by Spring Boot's `MLClient` for each expired order item.

```json
// Request
{ "menu_item_id": 4, "expires_at": "2025-03-15T15:30:00" }

// Response
{
  "menu_item_id": 4,
  "expires_at":   "2025-03-15T15:30:00",
  "demand_score": 0.73,
  "penalty":      13.5,
  "strategy":     "gradient_boosting",
  "confidence":   "high"
}
```

### `POST /predict/demand-score/bulk`
Batch predictions for all items in an order at once.

### `POST /model/retrain`
Trigger immediate retraining (also runs automatically every hour).

### `GET /health`
Health check used by Docker and Spring Boot startup probes.

---

## Spring Boot integration

The service is already wired into Spring Boot via `MLClient.java` and
`PenaltyService.java`. Add this to `application.yml`:

```yaml
ml:
  service:
    url: http://localhost:8000
    enabled: true         # set false to use rule-based fallback only
    timeout-ms: 3000
```

`MLClient` automatically falls back to the rule-based Java implementation
if the ML service is unreachable, so the penalty engine never fails.

---

## Model features

| Feature | Description |
|---|---|
| `item_enc` | Label-encoded menu_item_id |
| `hour_sin/cos` | Cyclic hour-of-day encoding |
| `dow_sin/cos` | Cyclic day-of-week encoding |
| `minute_norm` | Minute-of-day normalised to [0,1] |
| `log_demand` | log1p of historical order count |

Target: normalised demand score per item per time-bucket.