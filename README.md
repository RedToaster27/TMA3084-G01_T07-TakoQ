# TakoQ

**Project:** TakoQ  
**Group:** G01_T07  
**Course:** TMA3084 Software Engineering Lab

## Project Description

TakoQ is a digital queue system for a takoyaki stall. Staff create orders, mark them ready, and search for orders by customer name. Customers check their queue number on a public display. Gemini estimates the waiting time, and the app shows a standard estimate when Gemini is unavailable.

## Features

- **New Order:** Create an order and get the next queue number.
- **Kitchen orders:** View preparing orders and mark them ready.
- **Search:** Find orders by customer name and filter by status.
- **TV display:** Show queue numbers under PREPARING and READY FOR PICKUP without customer names.
- **AI Smart Queue Estimate:** Show the estimated wait time and the number of preparing orders.

## Team Members and TSPi Roles

| Member | TSPi Role |
|---|---|
| Aina | Team Leader |
| Arlyssa | Quality/Process Manager |
| Elisa | Development Manager |
| Erica | Planning Manager |
| Ryea | Support Manager |

## Project Management

- **Trello Board:** https://trello.com/invite/b/6accdb319309a6924ef4938e/ATTIc359ca26358e23fc78a2c77193c1280d5A1B8A98/tma3084-g01t07-rztako

## Technology Stack

- Flutter and Dart
- Firebase Cloud Firestore, Authentication, and App Check
- Gemini through Firebase AI Logic
- GitHub Actions

## Repository Structure

- `src/` - Application source code and tests
- `docs/` - Project documentation
- `process_forms/` - Software engineering process forms
- `.github/workflows/` - Continuous integration workflow

## Firebase Setup

Firebase keys are not stored in this repository. Before running the app:

1. Copy `src/lib/firebase_options.example.dart` to `src/lib/firebase_options.dart`.
2. Copy `src/android/app/google-services.example.json` to `src/android/app/google-services.json`.
3. Replace each `YOUR_API_KEY` with your own Firebase API key.

## Run the App

```bash
cd src
flutter pub get
flutter run
```

## Build the Release APK

```bash
cd src
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

## Run the Tests

```bash
cd src
flutter analyze --no-fatal-infos
flutter test --coverage
```

## Project Status

M4 implementation is on `main`. Orders move from PREPARING to READY. GitHub Actions runs `flutter analyze`, `flutter test`, and test coverage.