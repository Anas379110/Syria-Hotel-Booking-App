import os, sys
from datetime import date, timedelta
os.environ["DATABASE_URL"] = "sqlite:///./test_hotels.db"
os.environ["ADMIN_TOKEN"] = "t"
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from fastapi.testclient import TestClient
from app.main import app

c = TestClient(app)
H = {"X-Admin-Token": "t"}
D = date.today() + timedelta(days=10)


def test_staff_only_and_empty_start():
    assert c.get("/health").json()["status"] == "ok"
    assert c.post("/api/hotels", json={"name": "x", "city": "c", "price": 1, "rooms": 1}).status_code == 401


def test_search_booking_flow():
    hid = c.post("/api/hotels", headers=H, json={"name": "H1", "name_ar": "ف1", "city": "Aleppo", "price": 50, "rating": 4.2, "rooms": 2, "lat": 36.2, "lon": 37.1}).json()["id"]
    c.post("/api/hotels", headers=H, json={"name": "H2", "city": "Damascus", "price": 120, "rating": 3.0, "rooms": 5})
    assert [h["name"] for h in c.get("/api/hotels?city=aleppo").json()] == ["H1"]
    assert [h["name"] for h in c.get("/api/hotels?max_price=60").json()] == ["H1"]
    assert [h["name"] for h in c.get("/api/hotels?min_rating=4").json()] == ["H1"]
    assert c.get("/api/hotels?check_in=2030-01-02&check_out=2030-01-01").status_code == 422
    r = c.post("/api/bookings", json={"hotel_id": hid, "guest": "A", "check_in": str(D), "check_out": str(D + timedelta(days=3)), "rooms": 2})
    assert r.status_code == 200 and r.json()["total"] == 300
    code = r.json()["code"]
    full = c.post("/api/bookings", json={"hotel_id": hid, "guest": "B", "check_in": str(D + timedelta(days=1)), "check_out": str(D + timedelta(days=2)), "rooms": 1})
    assert full.status_code == 409
    q = f"/api/hotels?city=Aleppo&check_in={D}&check_out={D + timedelta(days=3)}"
    assert c.get(q).json() == []
    after = c.post("/api/bookings", json={"hotel_id": hid, "guest": "B", "check_in": str(D + timedelta(days=3)), "check_out": str(D + timedelta(days=4)), "rooms": 1})
    assert after.status_code == 200
    assert c.post(f"/api/bookings/{code}/cancel").json()["status"] == "cancelled"
    assert c.post(f"/api/bookings/{code}/cancel").status_code == 409
    assert len(c.get(q).json()) == 1
    assert c.post("/api/bookings", json={"hotel_id": hid, "guest": "A", "check_in": "2020-01-01", "check_out": "2020-01-02"}).status_code == 422
    assert len(c.get("/api/admin/bookings", headers=H).json()) == 2
