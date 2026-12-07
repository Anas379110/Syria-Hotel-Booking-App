from datetime import date
from sqlalchemy import String, Integer, Date, Float, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column
from .db import Base


class Hotel(Base):
    __tablename__ = "hotels"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(120))
    name_ar: Mapped[str] = mapped_column(String(120), default="")
    city: Mapped[str] = mapped_column(String(60), index=True)
    price: Mapped[float] = mapped_column(Float)  # per room per night, USD
    rating: Mapped[float] = mapped_column(Float, default=0)
    rooms: Mapped[int] = mapped_column(Integer)
    lat: Mapped[float | None] = mapped_column(Float, nullable=True)
    lon: Mapped[float | None] = mapped_column(Float, nullable=True)


class Booking(Base):
    __tablename__ = "bookings"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(12), unique=True)
    hotel_id: Mapped[int] = mapped_column(ForeignKey("hotels.id"))
    guest: Mapped[str] = mapped_column(String(120))
    check_in: Mapped[date] = mapped_column(Date)
    check_out: Mapped[date] = mapped_column(Date)
    rooms: Mapped[int] = mapped_column(Integer)
    total: Mapped[float] = mapped_column(Float)
    status: Mapped[str] = mapped_column(String(10), default="confirmed")
