import os
from fastapi import FastAPI, HTTPException
from psycopg import connect
from psycopg.rows import dict_row
from pydantic import BaseModel, Field
from typing import List

app = FastAPI(title="SupplySphere Planning & Analytics", version="1.0.0", description="Material planning and operational analytics service")
DB_URL = os.getenv("DATABASE_URL", "postgresql://postgres:your_password@localhost:5432/supplysphere")
def db():
    try: return connect(DB_URL, row_factory=dict_row, connect_timeout=4)
    except Exception as exc: raise HTTPException(503, "Database is unavailable") from exc
@app.get("/health")
def health():
    with db() as conn: conn.execute("SELECT 1")
    return {"status":"ok", "service":"planning-analytics"}
class Component(BaseModel):
    sku: str = Field(min_length=1, max_length=60)
    on_hand: float = Field(ge=0)
    reserved: float = Field(ge=0)
    reorder_level: float = Field(ge=0)
    per_unit: float = Field(gt=0)
class PlanRequest(BaseModel):
    product_sku: str
    demand: float = Field(gt=0)
    components: List[Component]
@app.post("/planning/mrp")
def mrp(payload: PlanRequest):
    rows=[]
    for c in payload.components:
        required=payload.demand*c.per_unit
        available=max(0,c.on_hand-c.reserved)
        shortage=max(0,required-available)
        rows.append({"sku":c.sku,"gross_requirement":round(required,3),"available":round(available,3),"shortage":round(shortage,3),"reorder_recommended":shortage>0 or available<=c.reorder_level})
    return {"product_sku":payload.product_sku,"demand":payload.demand,"components":rows,"total_shortage_lines":sum(x["shortage"]>0 for x in rows),"assumptions":["No scheduled receipts are included.","BOM usage is treated as linear; scrap and yield loss are excluded."]}
@app.get("/analytics/supplier-performance")
def supplier_performance():
    with db() as c:
        rows=c.execute("SELECT s.id,s.code,s.name,s.rating,s.lead_time_days,COUNT(DISTINCT po.id)::int purchase_orders,COALESCE(SUM(po.total_amount),0)::float spend FROM suppliers s LEFT JOIN purchase_orders po ON po.supplier_id=s.id GROUP BY s.id ORDER BY s.name").fetchall()
    return {"title":"Supplier performance","description":"Supplier rating, lead time and purchasing volume.","data":rows}
@app.get("/analytics/inventory-aging")
def inventory_aging():
    with db() as c:
        rows=c.execute("SELECT i.sku,i.name,w.name warehouse,s.quantity,s.reserved,s.quantity-s.reserved available,COALESCE(EXTRACT(day FROM NOW()-MAX(l.created_at)),0)::int days_since_movement FROM stock s JOIN items i ON i.id=s.item_id JOIN warehouses w ON w.id=s.warehouse_id LEFT JOIN inventory_ledger l ON l.item_id=i.id AND l.warehouse_id=w.id GROUP BY i.id,w.id,s.id ORDER BY days_since_movement DESC").fetchall()
    return {"title":"Inventory aging","description":"Days since last recorded stock movement; not a lot-level expiry report.","data":rows}
@app.get("/analytics/production-yield")
def production_yield():
    with db() as c:
        rows=c.execute("SELECT status,COUNT(*)::int batches,COALESCE(SUM(quantity),0)::float quantity FROM production_batches GROUP BY status ORDER BY status").fetchall()
    return {"title":"Production yield","description":"Batch quantity grouped by current quality and production state.","data":rows}
@app.get("/analytics/order-fulfillment")
def order_fulfillment():
    with db() as c:
        rows=c.execute("SELECT status,COUNT(*)::int orders,COALESCE(SUM(total_amount),0)::float value FROM purchase_orders GROUP BY status ORDER BY status").fetchall()
    return {"title":"Order fulfillment","description":"Purchase order count and value by current state.","data":rows}
@app.get("/analytics/downtime")
def downtime():
    with db() as c:
        rows=c.execute("SELECT machine_code,COUNT(*) FILTER(WHERE event_type='downtime_start')::int downtime_events,COALESCE(SUM(EXTRACT(EPOCH FROM (COALESCE(ended_at,NOW())-started_at))/3600) FILTER(WHERE event_type='downtime_start'),0)::float downtime_hours FROM machine_events WHERE started_at>NOW()-INTERVAL '30 days' GROUP BY machine_code ORDER BY machine_code").fetchall()
    return {"title":"Machine downtime","description":"Recorded downtime event hours for the last 30 days. Open downtime events are measured through the current time.","data":rows}


class ForecastRequest(BaseModel):
    product_sku: str = Field(min_length=1, max_length=60)
    weekly_demand: List[float] = Field(min_length=3, max_length=52)
    horizon_weeks: int = Field(default=4, ge=1, le=26)

@app.post("/planning/forecast")
def forecast(payload: ForecastRequest):
    """Explainable moving-average baseline; no ML claim or external data dependency."""
    if any(x < 0 for x in payload.weekly_demand):
        raise HTTPException(422, "Weekly demand cannot be negative")
    baseline = sum(payload.weekly_demand[-4:]) / min(4, len(payload.weekly_demand))
    return {"product_sku": payload.product_sku, "method": "4-week moving average",
            "weekly_baseline": round(baseline, 3),
            "forecast": [{"week": i + 1, "quantity": round(baseline, 3)} for i in range(payload.horizon_weeks)],
            "assumptions": ["Recent four weeks are representative.", "Seasonality, promotions and capacity constraints are excluded."]}

class CapacityRequest(BaseModel):
    machine_code: str = Field(min_length=1, max_length=60)
    available_hours: float = Field(gt=0)
    planned_hours: float = Field(ge=0)

@app.post("/planning/capacity")
def capacity(payload: CapacityRequest):
    utilization = payload.planned_hours / payload.available_hours * 100
    return {"machine_code": payload.machine_code, "available_hours": payload.available_hours,
            "planned_hours": payload.planned_hours, "remaining_hours": round(max(0, payload.available_hours-payload.planned_hours), 3),
            "utilization_percent": round(utilization, 2), "over_capacity": utilization > 100}

@app.get("/planning/reorder-points")
def reorder_points():
    with db() as c:
        rows = c.execute("SELECT i.sku,i.name,i.reorder_level,COALESCE(SUM(s.quantity-s.reserved),0)::float available FROM items i LEFT JOIN stock s ON s.item_id=i.id GROUP BY i.id ORDER BY i.sku").fetchall()
    return {"data": [{**r, "reorder": r["available"] <= float(r["reorder_level"])} for r in rows]}
