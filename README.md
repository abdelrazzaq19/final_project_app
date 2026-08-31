# Flutter Chat

A Flutter chat and calling app built on Firebase (auth, profiles, call history)
and Zego (real-time messaging, voice and video calls).

## Features

- Email/password sign up, sign in and password reset
- One-to-one messaging with text, images, files and voice notes
- Voice and video calls with incoming-call invitations
- Call history with redial, per-entry and bulk delete
- Contact directory with live search, online/favourites filters and quick actions
- Editable profile: display name, bio and avatar (camera, gallery or generated)
- Automatic online/offline presence tied to the app lifecycle
- Light, dark and system themes, remembered between launches

## Setup

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Firebase

The project already contains `lib/firebase_options.dart` and
`android/app/google-services.json`. To point it at your own Firebase project,
re-run:

```bash
flutterfire configure
```

In the Firebase console, enable:

- **Authentication** with the Email/Password provider
- **Cloud Firestore**
- **Cloud Storage** (used for profile photos)

### 3. Zego credentials

Chat and calling need an App ID and App Sign from
[the Zego console](https://console.zegocloud.com/). Pass them at build time:

```bash
flutter run --dart-define=ZEGO_APP_ID=123456789 --dart-define=ZEGO_APP_SIGN=your_app_sign
```

Or paste them into `_localAppID` / `_localAppSign` in
[`lib/utils/constants.dart`](lib/utils/constants.dart).

Without credentials the app still builds and runs — sign in, contacts, profile
and settings all work, and the chat and call surfaces show an explanatory
message instead of failing.

### 4. Firestore security rules

The app reads the whole `users` collection to build the contact directory and
reads only its own `calls` documents:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    match /calls/{callId} {
      allow read, delete: if request.auth != null
        && request.auth.uid == resource.data.ownerId;
      allow create: if request.auth != null
        && request.auth.uid == request.resource.data.ownerId;
    }
  }
}
```

Storage rules for avatars:

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /avatars/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null
        && request.auth.uid == userId.split('[.]')[0];
    }
  }
}
```

## Project layout

```
lib/
  main.dart                 App bootstrap, providers and theme
  models/                   UserModel, CallLog
  screens/
    splash_screen.dart      Startup and session restore
    auth/                   Login and sign up
    home/                   Bottom-navigation shell and its four tabs
    chat/                   One-to-one conversation
    profile/                Own profile editing and other users' profiles
    settings/               Appearance, privacy, account deletion
  services/                 Auth, presence, call history, storage, settings
  utils/                    Theme tokens and shared constants
  widgets/                  Reusable UI building blocks
```

## Tests

```bash
flutter test
```

Covers the validators, timestamp/duration formatting, model serialisation and
two widget behaviours (avatar initials fallback, password visibility toggle).
