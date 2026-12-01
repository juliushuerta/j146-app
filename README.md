# J146

A Flutter app for tracking church attendance with QR codes. Data is stored in
Firebase, so admins see everyone's check-ins.

**Members**
- Sign up with name, email, password, date of birth (age is worked out from
  it) and church originated (a dropdown of the 6 churches); then log in.
- **Home**: a single feed page. At the top, a check-in card with a
  "Scan to check in" button. Everything below stays locked until the member
  has checked in to a service today (it locks again the next day). Once
  unlocked: Verse of the Day, upcoming events, announcements and an
  attendance summary. Tap any card to read the full post.
- **Scan**: scan a service's QR code to check in. Once per service.
- **Attendance**: every service they've checked in to (from the summary card).
- Edit profile and sign out from the account icon (top right).

**Admins** (same app, extra screens after login)
- **Services**: create a service (church, name, date and time). Each gets its
  own QR code to show on a screen or print. Open or close check-in, see who
  attended, copy the list as CSV. Filter by church.
- **Posts**: write announcements, events (date, time, location) and verses
  of the day for all churches or one church. Pin, edit, preview, delete.
- **Members**: everyone who signed up, searchable and filterable by church.
  Tap a member to see their details and attendance history.

The 6 churches are in `lib/churches.dart`. Change the names there; leave
the ids (`church-1`, ...) alone.

## 1. Install Flutter on Windows

1. Install **Git for Windows**: https://git-scm.com/download/win
2. Download the Flutter SDK (stable, Windows) from
   https://docs.flutter.dev/get-started/install/windows/mobile and extract it to
   `C:\src\flutter` (avoid `Program Files` or paths with spaces).
3. Add `C:\src\flutter\bin` to your PATH: Start → "Edit environment variables
   for your account" → *Path* → *New*.
4. Install **Android Studio**: https://developer.android.com/studio. On first
   launch, let it install the Android SDK, then in *SDK Manager → SDK Tools*
   tick **Android SDK Command-line Tools**.
5. Open a **new** terminal and run:
   ```
   flutter doctor --android-licenses
   flutter doctor
   ```
   Fix anything marked with ✗ under Flutter and Android toolchain.

## 2. Finish the project

From this folder:

```
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

This generates the `android/` and `ios/` folders, adds the camera permission,
sets the minimum Android version Firebase needs, and downloads packages.

## 3. Firebase configuration

The app connects to a private Firebase project. Its configuration files are not
included in this repository and are kept only by the project owner:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

Without them the app will not build or connect.

## 4. Run it

Connect an Android phone with USB debugging on (or start an emulator from
Android Studio's Device Manager), then:

```
flutter run
```

Run the unit tests with `flutter test`.

## 5. Make yourself an admin

1. Sign up in the app as normal.
2. In the Firebase console open **Firestore Database → Data → users**, open the
   document with your email, and change the `role` field from `member` to
   `admin`.
3. The app switches to the admin screens right away.

Members can't make themselves admin: the security rules block it.

## 6. Push notifications for new posts

When an admin creates an **announcement** or **event** with **Notify members**
on (the default), members get a push notification. A post for one church only
notifies that church; a post for all churches notifies everyone. Edits and
verses never notify, and admins' phones don't receive them.

How it works: each member's phone subscribes to the FCM topics `posts-all`
and `posts-<churchId>` when they log in. The Cloud Function in `functions/`
runs when a post is created and sends to the matching topic.

One-time setup (project owner):

1. Switch the Firebase project to the **Blaze** plan (Cloud Functions need it;
   this usage stays within the free allowance).
2. Install Node.js 22 (https://nodejs.org) and the Firebase CLI:
   `npm install -g firebase-tools`, then `firebase login`.
3. Deploy the function:
   ```
   cd functions
   npm install
   cd ..
   firebase deploy --only functions
   ```
4. **iOS only** (on a Mac): in Xcode open `ios/Runner.xcworkspace`, select
   *Runner → Signing & Capabilities*, add **Push Notifications** and
   **Background Modes → Remote notifications**. Then create an APNs key in the
   Apple Developer portal and upload it in Firebase console → Project settings
   → Cloud Messaging.

Android needs no extra setup. Members are asked for notification permission
the first time they log in.

To test: log in as a member on a phone, put the app in the background, then
create a post as an admin. Logs: `firebase functions:log`.

## How a service works

1. An admin taps **New service**, picks the church, name, date and time, and
   gets a QR code.
2. Members scan it and tap **Check in**. A second scan of the same service says
   they've already checked in.
3. When the service ends, the admin switches off **Open for check-in** so the
   code stops working (for example, if someone photographed it).

## Project layout

```
lib/
  main.dart                    starts Firebase and the app
  churches.dart                the 6 churches (edit names here)
  firebase_options.dart        Firebase config (private, not in the repo)
  data/db.dart                 all Firestore reads and writes
  models/                      user, service, attendance, QR code format
  screens/auth_gate.dart       login → profile → member or admin home
  screens/login_screen.dart    log in, forgot password
  screens/profile_form_screen.dart   sign up, edit profile
  screens/member/              scan, my attendance
  screens/admin/               services, service QR + attendees, members
firestore.rules                who can read and write what
```

Firestore collections:
- `users/{uid}`: name, email, dateOfBirth (`yyyy-MM-dd`), churchId, role
- `services/{id}`: churchId, name, startsAt, active
- `attendance/{serviceId}_{uid}`: one check-in, with member and service details

QR codes contain `{"type":"joules-service","serviceId":"..."}`.
