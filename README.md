# bingelist

A new Flutter project.

## Watchlist storage

The app initializes Firebase from `lib/firebase_options.dart`. Watchlist items
and favourites are stored under `users/{uid}` and synced in real time for the
signed-in user:

- Watchlist: `users/{uid}/watchlist/{seriesId}`
- Favourites: `users/{uid}/favourites/{seriesId}`

New records include an `addedAt` timestamp for the **Recently Added** sort.
Sorting is performed in memory and does not change item status or reorder
Firestore documents. Older records without a timestamp appear after dated ones.

To enable persistence:

1. Create a Cloud Firestore database in the Firebase console for this project.
2. Deploy the included per-user Firestore rules with
   `firebase deploy --only firestore:rules`.
3. Ensure Email/Password sign-in is enabled in Firebase Authentication.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
