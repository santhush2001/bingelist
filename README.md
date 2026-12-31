# BingeList

A Flutter app for discovering TV series, tracking watchlists, saving favourites,
writing reviews, and keeping personal viewing progress synchronized with Firebase.

> **Status:** In active development
>
> **Platforms:** Android, iOS, Web, Windows, macOS, and Linux

## Features

- Discover trending and popular TV series
- Search for series and view season details
- Create an account and sign in securely
- Add and remove titles from a personal watchlist
- Save favourites for quick access
- Write and manage series reviews
- Sort watchlist entries by recently added or other available criteria
- Store personal data under the signed-in user's Firebase account

## Technology

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- The Movie Database (TMDB) API
- Provider for state management

## Project Structure

```text
lib/
├── app/                    # App-level setup and routing
├── core/                   # Services, repositories, theme, widgets, and utilities
├── features/               # Authentication, discovery, watchlist, profile, and reviews
├── shared/                 # Reusable widgets
└── main.dart               # Application entry point
```

## Prerequisites

- Flutter SDK
- Dart SDK
- Firebase CLI
- A Firebase project
- A TMDB API key
- Android Studio or another supported Flutter device setup

## Getting Started

### 1. Install dependencies

```powershell
flutter pub get
```

### 2. Configure Firebase

Create or select a Firebase project, then enable:

- Email/Password authentication
- Cloud Firestore

The app is initialized through `lib/firebase_options.dart` and platform-specific
Firebase configuration files. If you are configuring the app for a new Firebase
project, run:

```powershell
flutterfire configure
```

Deploy the included Firestore rules:

```powershell
firebase deploy --only firestore:rules
```

Personal data is stored under the authenticated user:

```text
users/{uid}/watchlist/{seriesId}
users/{uid}/favourites/{seriesId}
```

New watchlist records include an `addedAt` timestamp. Sorting is performed in
memory and does not change or reorder Firestore documents.

### 3. Configure TMDB

Set your TMDB API key in `lib/core/services/tmdb_service.dart`:

```dart
static const String _apiKey = 'your-tmdb-api-key';
```

### 4. Run the app

```powershell
flutter run
```

To run on a specific device:

```powershell
flutter devices
flutter run -d <device-id>
```

## Building

### Android APK

```powershell
flutter build apk --release
```

### Web

```powershell
flutter build web --release
```

### Windows

```powershell
flutter build windows --release
```

## Testing

Run all tests:

```powershell
flutter test
```

Run static analysis:

```powershell
flutter analyze
```

## Security

- TMDB API keys used directly by a mobile app can be extracted from the built application.
- A private GitHub repository limits casual source access, but it is not a secure key vault.
- Revoke and replace any API key that was exposed in Git history.
- Firebase API keys in `lib/firebase_options.dart` and
  `android/app/google-services.json` identify Firebase apps, but they are not
  substitutes for authorization.
- Restrict Firebase and Google Cloud API usage and rely on Firestore rules to
  protect user data.
- For a public or production release, proxy TMDB requests through a backend
  instead of embedding a long-lived API credential in the client application.

## Useful Commands

```powershell
flutter clean
flutter pub get
flutter pub upgrade
flutter test
flutter analyze
flutter build apk --release
```

## Resources

- [Flutter documentation](https://docs.flutter.dev/)
- [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)
- [Cloud Firestore documentation](https://firebase.google.com/docs/firestore)
- [TMDB API documentation](https://developer.themoviedb.org/docs)
