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

What the web service does not include: an embedded Google Maps view, push notifications, online payment, user accounts and sign-in, photos, and any hotel data.

Run locally with Docker:

```
cd web
docker build -t syria-hotels .
docker run -p 8000:8000 -e ADMIN_TOKEN=change-me syria-hotels
```

Set `DATABASE_URL` to use PostgreSQL; without it the service uses a local SQLite file. Tests: `cd web && python -m pytest tests`.

## Android app (`mobile/`)

A Flutter client for the same service, built into an APK by GitHub Actions (`.github/workflows/android.yml`) and published on the Releases page: https://github.com/Anas379110/Syria-Hotel-Booking-App/releases/tag/v1.0.0

What it does: search hotels by city, maximum price, minimum rating and dates, book rooms, look up or cancel a booking by code, open a hotel on the map, Arabic/English with right-to-left layout. It uses the `http` and `url_launcher` packages only.

What it does not include: Riverpod, Google Maps, Firebase or push notifications, sign-in, payments. The listed Technologies above are the original plan; this build uses the service API in `web/`.

Notes: the APK is signed with the Flutter debug key, so Android asks to allow installs from the browser. The hosted service sleeps when idle, so the first search can take up to a minute. It was built and checked in CI (`flutter analyze`, `flutter test`, `flutter build apk`) and the APK was downloaded and inspected; it has not been run on a physical device.
