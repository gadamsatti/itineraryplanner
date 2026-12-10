# Itinerary Planner

A Flutter app for planning trips and itineraries (Android, iOS, web).
It works fully offline: every trip is stored on the device.

## Features

- **Trips**: create, edit, duplicate, delete (with undo). The home screen
  groups trips into happening now, upcoming and completed, with travel stats.
- **Itinerary**: every day as a timeline, with bookings merged in. It shows
  free-time gaps and overlap warnings between plans, and a "Now" marker during
  the trip. One-tap ideas (Breakfast, Sightseeing, Sunset…) pre-fill plans.
  Swipe right to mark done, swipe left to delete, and long-press to duplicate,
  move to another day or add photos. Days can be copied or cleared.
- **Per-person costs**: plan costs per person or for the whole group (a trip
  default, changeable per plan). Per-person costs grow as people are added.
- **Bookings**: hotels (check-in/out, confirmation, phone) and tickets
  (flight, train, bus, ferry, cab, events) with PNR and seat. Tap to copy codes.
- **Bills, photos and videos** on every plan, booking and expense, kept on the
  device in full quality.
- **Memories**: a gallery of every photo and video from the trip, with a
  highlights slideshow. You can also add photos straight from the gallery.
- **Money**: budget per category (planned vs actual), expenses with who paid
  and an equal or exact split, per-person balances, and the fewest payments
  to settle up. Share a summary with the group.
- **Overview**: trip readiness before you go, progress during, a recap after.
- **People** and a **packing & to-do checklist** for each trip.
- **Save / replace**: export a trip as text (backup or share), import it
  as a new trip, or replace an existing trip with it. (Photos, videos and bills
  stay on the device and are not part of the export.)
- A sample trip to explore, dark mode, animations and haptics.

## Development

Needs Flutter 3.47 or newer (Dart 3.14), because the app uses `material_ui`.

```sh
flutter pub get
flutter run
flutter test
```

In VS Code, open the Run and Debug panel and pick one of the configurations
in `.vscode/launch.json` (debug, profile, release, Chrome, or all tests).

Code layout:

- `lib/data/`: models, on-device storage (`shared_preferences`), media files
  (`media.dart`), sample trip
- `lib/logic/money.dart`: balances, settle-up and budget maths
- `lib/ui/screens/`: home, trip tabs (itinerary, overview, bookings, money,
  memories), people, checklist
- `lib/ui/editors.dart`: the bottom-sheet forms

## Releases

Releases are built by GitHub Actions (`.github/workflows/release.yml`).
Push a tag that starts with `v` and a GitHub Release is created with:

- `itinerary_planner-<tag>.apk` (Android, installable directly)
- `itinerary_planner-<tag>.aab` (Android App Bundle for Google Play)
- `itinerary_planner-<tag>-web.zip` (static web build)

```sh
git tag v1.0.0
git push origin v1.0.0
```

Tags with a suffix such as `v1.1.0-beta.1` are marked as pre-releases. The
version name comes from the tag and the build number from the workflow run.

### Android signing secrets

Without these, release builds are signed with the debug key (fine for testing,
not accepted by Google Play). Add them under
**Settings → Secrets and variables → Actions**:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | key alias (e.g. `upload`) |
| `ANDROID_KEY_PASSWORD` | key password |

Create a keystore once with:

```sh
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA \
  -keysize 2048 -validity 10000 -alias upload
```

Keep the keystore file and passwords safe; never commit them.
