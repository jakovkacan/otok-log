<p align="center">
  <img src="assets/images/logo_square_transaprent.png" alt="OtokLog logo" width="140">
</p>

<h1 align="center">OtokLog</h1>

Explore the islands of the Croatian coast and keep a log of the ones you have visited. *Otok* is Croatian for "island". Built with Flutter for Android and iOS.

## Features

- **Map:** tap any island for details, then mark it as visited or add it to your wishlist. Visited islands are coloured in.
- **Visit photos:** attach your own photos to an island
- **Explore:** search the full list of islands, or start from the top picks
- **Trips:** plan a trip with dates and a list of islands
- **Passport:** a passport-style profile that collects a stamp for every island you visit

## Screenshots

<!-- Placeholders. Add each file, then replace its path with ![caption](path). -->

| Map | Island details | Passport |
|:---:|:---:|:---:|
| `docs/screenshots/map.png` | `docs/screenshots/island.png` | `docs/screenshots/passport.png` |
| Coast with several islands visited | Sheet with visited and wishlist buttons | Stamps and island counts |

| Explore | Trips | Trip details |
|:---:|:---:|:---:|
| `docs/screenshots/explore.png` | `docs/screenshots/trips.png` | `docs/screenshots/trip-details.png` |
| Top islands and search | List of planned trips | Islands and dates of one trip |

## Status

In development. Known gaps:

- The Friends tab shows sample data.
- Some passport fields (name, nationality, favourite island) are placeholders.
- English is the only language so far.
- There are no automated tests yet.

## Tech stack

Flutter (Dart 3.11+) · BLoC · GetIt · GoRouter · forui · Firebase (Auth, Firestore, Storage) · Mapbox

## Getting started

You need Flutter, a Mapbox public access token, and access to the Firebase project (or your own, set up with `flutterfire configure`).

```bash
flutter pub get
flutter run --dart-define=ACCESS_TOKEN=<your-mapbox-token>
```

| Task | Command |
|---|---|
| Lint | `flutter analyze` |
| Regenerate translations | `flutter gen-l10n` |
| Build for Android | `flutter build appbundle --release --dart-define=ACCESS_TOKEN=<token>` |

## Architecture

Clean Architecture with BLoC. Each feature has `domain`, `data` and `presentation` layers, and dependencies are registered in `lib/injection_container.dart`.

```
lib/
├── core/         routing, theme, localization, map and GeoJSON services
└── features/
    ├── map/      island map, details sheet, visit photos
    ├── explore/  island list and search
    ├── trips/    trip planning
    ├── passport/ stamps and statistics
    ├── friends/
    ├── auth/     sign in, register, finish profile
    └── settings/
```

**How the map loads:** on startup the app compares the island GeoJSON version in Firestore with its local copy and downloads a new file from Firebase Storage only when it has changed. The user's visited islands are merged in on a background isolate. After that, marking an island updates only that island on the map.
