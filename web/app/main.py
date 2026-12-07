import os
import secrets
from datetime import date
from fastapi import FastAPI, Header, HTTPException, Depends, Query
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field
from sqlalchemy import select, func
from .db import engine, Session, Base
from .models import Hotel, Booking

Base.metadata.create_all(engine)
app = FastAPI(title="Syria Hotel Booking")
STATIC = os.path.join(os.path.dirname(__file__), "static")
ADMIN_TOKEN = os.environ.get("ADMIN_TOKEN", "")


def db():
    s = Session()
    try:
        yield s
    finally:
        s.close()


def need_staff(x_admin_token: str = Header(default="")):
    if not ADMIN_TOKEN or x_admin_token != ADMIN_TOKEN:
        raise HTTPException(401, "staff token required")


class HotelIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    name_ar: str = Field(default="", max_length=120)
    city: str = Field(min_length=1, max_length=60)
    price: float = Field(gt=0)
    rating: float = Field(default=0, ge=0, le=5)
    rooms: int = Field(gt=0, le=1000)
    lat: float | None = Field(default=None, ge=-90, le=90)
    lon: float | None = Field(default=None, ge=-180, le=180)


class BookIn(BaseModel):
    hotel_id: int
    guest: str = Field(min_length=1, max_length=120)
    check_in: date
    check_out: date
    rooms: int = Field(default=1, gt=0, le=20)


def booked(s, hid, a, b):
    """Peak rooms already booked on any night in [a, b)."""
    rows = s.scalars(select(Booking).where(Booking.hotel_id == hid, Booking.status == "confirmed",
                                           Booking.check_in < b, Booking.check_out > a)).all()
    peak, d = 0, a
    while d < b:
        peak = max(peak, sum(r.rooms for r in rows if r.check_in <= d < r.check_out))
        d = date.fromordinal(d.toordinal() + 1)
    return peak


def card(h, free=None):
    o = {"id": h.id, "name": h.name, "name_ar": h.name_ar, "city": h.city, "price": h.price, "rating": h.rating, "rooms": h.rooms,
         "map": f"https://www.openstreetmap.org/?mlat={h.lat}&mlon={h.lon}#map=16/{h.lat}/{h.lon}" if h.lat is not None and h.lon is not None else None}
    if free is not None:
        o["free_rooms"] = free
    return o


@app.get("/health")
def health(s=Depends(db)):
    return {"status": "ok", "hotels": s.scalar(select(func.count(Hotel.id)))}


@app.get("/api/cities")
def cities(s=Depends(db)):
    return sorted(set(s.scalars(select(Hotel.city))))


@app.get("/api/hotels")
def hotels(city: str | None = None, max_price: float | None = Query(default=None, gt=0), min_rating: float = Query(default=0, ge=0, le=5),
           check_in: date | None = None, check_out: date | None = None, sort: str = "price", s=Depends(db)):
    if (check_in is None) != (check_out is None):
        raise HTTPException(422, "give both check_in and check_out")
    if check_in and check_out and check_out <= check_in:
        raise HTTPException(422, "check_out must be after check_in")
    q = select(Hotel).where(Hotel.rating >= min_rating)
    if city:
        q = q.where(func.lower(Hotel.city) == city.lower())
    if max_price:
        q = q.where(Hotel.price <= max_price)
    q = q.order_by(Hotel.rating.desc() if sort == "rating" else Hotel.price, Hotel.id)
    out = []
    for h in s.scalars(q):
        free = h.rooms - booked(s, h.id, check_in, check_out) if check_in else None
        if free is not None and free <= 0:
            continue
        out.append(card(h, free))
    return out


@app.post("/api/bookings")
def book(b: BookIn, s=Depends(db)):
    if b.check_in < date.today():
        raise HTTPException(422, "check_in is in the past")
    if b.check_out <= b.check_in:
        raise HTTPException(422, "check_out must be after check_in")
    h = s.get(Hotel, b.hotel_id)
    if not h:
        raise HTTPException(404, "hotel not found")
    free = h.rooms - booked(s, h.id, b.check_in, b.check_out)
    if b.rooms > free:
        raise HTTPException(409, f"only {max(free, 0)} room(s) free for these dates")
    nights = (b.check_out - b.check_in).days
    bk = Booking(code=secrets.token_hex(4).upper(), hotel_id=h.id, guest=b.guest, check_in=b.check_in, check_out=b.check_out,
                 rooms=b.rooms, total=round(nights * b.rooms * h.price, 2))
    s.add(bk)
    s.commit()
    return {"code": bk.code, "hotel": h.name, "nights": nights, "total": bk.total}


@app.get("/api/bookings/{code}")
def get_booking(code: str, s=Depends(db)):
    bk = s.scalars(select(Booking).where(Booking.code == code.upper())).first()
    if not bk:
        raise HTTPException(404, "booking not found")
    return {"code": bk.code, "hotel": s.get(Hotel, bk.hotel_id).name, "check_in": str(bk.check_in), "check_out": str(bk.check_out),
            "rooms": bk.rooms, "total": bk.total, "status": bk.status}


@app.post("/api/bookings/{code}/cancel")
def cancel(code: str, s=Depends(db)):
    bk = s.scalars(select(Booking).where(Booking.code == code.upper())).first()
    if not bk:
        raise HTTPException(404, "booking not found")
    if bk.status != "confirmed":
        raise HTTPException(409, "booking is already cancelled")
    if bk.check_in <= date.today():
        raise HTTPException(409, "stays that have started cannot be cancelled here")
    bk.status = "cancelled"
    s.commit()
    return {"code": bk.code, "status": bk.status}


@app.post("/api/hotels", dependencies=[Depends(need_staff)])
def add_hotel(b: HotelIn, s=Depends(db)):
    h = Hotel(**b.model_dump())
    s.add(h)
    s.commit()
    return {"id": h.id}


@app.get("/api/admin/bookings", dependencies=[Depends(need_staff)])
def admin_bookings(s=Depends(db)):
    return [{"code": b.code, "hotel_id": b.hotel_id, "guest": b.guest, "check_in": str(b.check_in), "check_out": str(b.check_out),
             "rooms": b.rooms, "total": b.total, "status": b.status} for b in s.scalars(select(Booking).order_by(Booking.id.desc()).limit(100))]


@app.get("/")
def index():
    return FileResponse(os.path.join(STATIC, "index.html"))


app.mount("/static", StaticFiles(directory=STATIC), name="static")
