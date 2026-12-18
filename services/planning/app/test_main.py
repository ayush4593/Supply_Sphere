from fastapi.testclient import TestClient
from app.main import app
client=TestClient(app)
def test_mrp_shortage_math():
    r=client.post('/planning/mrp',json={'product_sku':'FG-1','demand':10,'components':[{'sku':'RM-1','on_hand':20,'reserved':5,'reorder_level':5,'per_unit':2}]})
    assert r.status_code==200
    row=r.json()['components'][0]
    assert row['gross_requirement']==20
    assert row['available']==15
    assert row['shortage']==5
def test_mrp_rejects_negative_demand():
    r=client.post('/planning/mrp',json={'product_sku':'FG-1','demand':-1,'components':[]})
    assert r.status_code==422
def test_health_route_exists():
    assert client.get('/openapi.json').status_code==200


def test_forecast_moving_average():
    r = client.post('/planning/forecast', json={'product_sku':'FG-1','weekly_demand':[10,20,30,40,50], 'horizon_weeks':2})
    assert r.status_code == 200
    assert r.json()['weekly_baseline'] == 35
    assert len(r.json()['forecast']) == 2

def test_forecast_rejects_negative_demand():
    r = client.post('/planning/forecast', json={'product_sku':'FG-1','weekly_demand':[10,-2,30]})
    assert r.status_code == 422

def test_capacity_flags_overload():
    r = client.post('/planning/capacity', json={'machine_code':'M-01','available_hours':8,'planned_hours':10})
    assert r.status_code == 200
    assert r.json()['over_capacity'] is True
