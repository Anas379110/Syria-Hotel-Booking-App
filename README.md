# Syria Hotel Booking App
**Syria Hotel Booking App** · Classification: Mobile (Flutter)

> Project overview document (specifications and technologies) — source code is not included.

## Project overview
A single app that consolidates accommodation and booking options in Syria in an easier and faster way for a more comfortable travel experience.

## Highlights
- Search and filter hotels by city, price, and rating
- Interactive map and booking flow
- Bilingual interface: Arabic/English

## Role
Mobile App Developer (Flutter): build the application, state management, backend integration, and deployment to app stores.

## Technologies used
Flutter, Dart, Riverpod, Google Maps API, Firebase, FCM, ASP.NET Core

Details in [TECHSTACK.md](./TECHSTACK.md).

## Running web service (`web/`)

The original repository is an overview document with no source code. The `web/` folder adds a working web service for the same booking workflow. It is a separate implementation (Python, FastAPI, SQLAlchemy, plain HTML) and is not the Flutter / Dart / Riverpod / Firebase app described above.

What it does:
- Search hotels by city, maximum price and minimum rating, sorted by price or rating.
- Optional check-in and check-out dates: only hotels with free rooms for every night are listed.
- Booking with a room-availability check, total price, and a booking code. Look up or cancel by code (a stay that has started cannot be cancelled).
- Staff add hotels with a staff token (`ADMIN_TOKEN`). The catalog starts empty: no hotel data is bundled.
- Arabic and English interface with right-to-left layout.
- Each hotel with coordinates links to its OpenStreetMap location.

What it does not include: a mobile app, an embedded Google Maps view, push notifications, online payment, user accounts and sign-in, photos, and any hotel data.

Run locally with Docker:

```
cd web
docker build -t syria-hotels .
docker run -p 8000:8000 -e ADMIN_TOKEN=change-me syria-hotels
```

Set `DATABASE_URL` to use PostgreSQL; without it the service uses a local SQLite file. Tests: `cd web && python -m pytest tests`.
