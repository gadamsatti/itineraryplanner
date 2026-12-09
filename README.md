# Itinerary Planner

A Flutter app for planning trips and itineraries (Android, iOS, web).

## Development

```sh
flutter pub get
flutter run
flutter test
```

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
