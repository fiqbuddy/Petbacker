# PetBacker Flutter Technical Assessment – Task 1
## GPS Tracker & Map Screenshot

---

## 📁 Project Structure

```
lib/
├── main.dart                          # App entry point + Provider wiring
├── models/
│   ├── gps_point.dart                 # Single GPS coordinate with quality metadata
│   ├── track_marker.dart              # User-placed waypoint model
│   └── recording_session.dart         # Full session: path + markers + screenshot path
├── services/
│   ├── gps_filter_service.dart        # ⭐ Outlier/noise filtering (3-gate algorithm)
│   ├── screenshot_service.dart        # Widget-to-PNG + gallery save
│   └── session_storage_service.dart   # SharedPreferences JSON persistence
├── providers/
│   └── tracker_provider.dart          # ChangeNotifier: owns all recording state
├── screens/
│   └── tracker_screen.dart            # Full-screen map + Screenshot wrapper
└── widgets/
    ├── tracker_controls.dart          # Start / (+)Marker / Stop FABs
    ├── stats_overlay.dart             # Live duration / distance / accuracy HUD
    └── session_summary_sheet.dart     # Post-session bottom sheet with screenshot
test/
└── gps_filter_service_test.dart       # Unit tests for filter logic
```

---

## ⚙️ Setup

### 1. Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/).
2. Enable **Maps SDK for Android** and **Maps SDK for iOS**.
3. Create an API key.

**Android** – `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_KEY_HERE"/>
```

**iOS** – `ios/Runner/AppDelegate.swift`:
```swift
import GoogleMaps
GMSServices.provideAPIKey("YOUR_KEY_HERE")
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Run

```bash
flutter run
```

---

## 🏗️ Architecture Decisions

### State Management: `provider` (ChangeNotifier)

Chosen for:
- **Simplicity** – single source of truth in `TrackerProvider`
- **Testability** – provider can be constructed with fake dependencies
- **Appropriate scope** – not over-engineered (no Riverpod/Bloc needed for this feature size)

`TrackerProvider` owns:
- Active `RecordingSession` (path, markers, status)
- GPS `StreamSubscription`
- `ScreenshotController` reference
- All async side-effects (filter, persist, screenshot)

Widgets call provider methods (`startRecording()`, `dropMarker()`, `stopRecording()`) and rebuild automatically via `context.watch<TrackerProvider>()`.

### Data Integrity: 3-Gate GPS Filter (`GpsFilterService`)

Raw GPS streams contain noise. The filter applies three cheap, ordered gates:

| Gate | Condition | Rejects |
|------|-----------|---------|
| **Accuracy** | `accuracy > 30 m` | Poor satellite fix (indoors, startup) |
| **Speed** | implied speed `> 250 km/h` | GPS coordinate jumps / teleports |
| **Min-distance** | displacement `< 3 m` | Jitter while stationary |

All thresholds are constructor parameters – easy to tune per use-case (pet walk vs cycling).

The Haversine formula is used for distance, avoiding the flat-earth approximation error at scale.

### Screenshot Strategy

The entire `GoogleMap` widget is wrapped in a `Screenshot` widget from the `screenshot` package. When `stopRecording()` is called:

1. `ScreenshotController.capture(pixelRatio: 2.0)` renders the current widget tree (including polyline + markers) to `Uint8List` PNG bytes.
2. A 300 ms delay lets map tiles fully render before capture.
3. `ImageGallerySaver.saveImage()` writes to the system gallery.
4. A local copy is saved to app documents for the in-app thumbnail.

### Persistence

Sessions are stored in `SharedPreferences` as JSON strings:
- Key: `session_<uuid>`
- Index key: `session_index` (ordered list of IDs, newest-first)

This avoids a SQLite dependency for this scope, while keeping data structured and individually addressable.

---

## 🎛️ Key Features

| Feature | Implementation |
|---------|---------------|
| Live map + polyline | `GoogleMap` + `Polyline` widget, camera follows user |
| Real-time GPS stream | `Geolocator.getPositionStream()` with `bestForNavigation` accuracy |
| GPS noise filtering | 3-gate `GpsFilterService` (accuracy + speed + distance) |
| Custom markers | Azure `BitmapDescriptor` pins with info windows |
| Map screenshot | `Screenshot` widget → PNG → system gallery + local copy |
| Live HUD | Distance, duration, point count, accuracy ring |
| Session persistence | `SharedPreferences` JSON, survives app restart |
| Post-session summary | Draggable bottom sheet with screenshot thumbnail + stats |
| Unit tests | `GpsFilterService` covered with 6 test cases |

---

## 🧪 Running Tests

```bash
flutter test test/gps_filter_service_test.dart
```

---

## 📱 Permissions Required

### Android
- `ACCESS_FINE_LOCATION` – GPS
- `ACCESS_BACKGROUND_LOCATION` – background tracking
- `WRITE_EXTERNAL_STORAGE` (API < 29) – gallery save
- `READ_MEDIA_IMAGES` (API 33+) – gallery save

### iOS
- `NSLocationWhenInUseUsageDescription`
- `NSLocationAlwaysAndWhenInUseUsageDescription`
- `NSPhotoLibraryAddUsageDescription`
- `UIBackgroundModes: location`

---

## 🔧 Configuration Knobs

### `GpsFilterService` (in `TrackerProvider`)

```dart
GpsFilterService(
  maxAccuracyMetres: 30,  // stricter = fewer but cleaner points
  maxSpeedKmh: 250,       // lower for pet walks (~15), higher for cars
  minDistanceMetres: 3,   // higher = sparser polyline, lower = more detail
)
```

### `Geolocator` stream

```dart
LocationSettings(
  accuracy: LocationAccuracy.bestForNavigation,
  distanceFilter: 2, // OS-level pre-filter (saves battery)
)
```
