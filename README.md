# smart_farm

Smart Farm is a Flutter app for farm management, weather checks, and crop disease screening.

## Crop Disease Detection

The disease detection feature now performs real on-device TensorFlow Lite inference.

- Pick a leaf image from camera or gallery.
- The app runs a PlantVillage-based model (`39` classes) on-device.
- It predicts disease/healthy classes (crop + condition) with confidence.
- It enriches output with cause/cure information from the included metadata file.
- If model inference fails, it falls back to heuristic image analysis.

Model source: `Ashish094562/plant-model-float32-tflite` (MIT license, hosted on Hugging Face).

This should be used as a first screening tool, not as a final agronomic diagnosis.

## Run the app

1. Install Flutter SDK.
2. Run `flutter pub get`.
3. Run `flutter run`.

## Firebase + ESP32 Live Sensor Setup

This app now reads live sensor values from Firebase Realtime Database at:

`/sensor_data`

Expected payload shape:

```json
{
	"soilMoisture": 45.6,
	"temperature": 29.4,
	"humidity": 68.2,
	"soilPh": 6.43,
	"lightLux": 1180,
	"rainDetected": false,
	"timestamp": 1711267800
}
```

### 1) Firebase project setup

1. Create a Firebase project in Firebase Console.
2. Add an Android app with package name: `com.example.smart_farm` (or update your app id first).
3. Download `google-services.json` and place it in `android/app/`.
4. (Optional iOS) Add iOS app, download `GoogleService-Info.plist`, place in `ios/Runner/`.
5. Enable **Realtime Database** and create a database.

Use temporary development rules first:

```json
{
	"rules": {
		"sensor_data": {
			".read": true,
			".write": true
		}
	}
}
```

After testing, lock this down with auth or per-device secret rules.

### 2) Flutter Firebase configuration

Run:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This generates `lib/firebase_options.dart` and updates platform config.

Then update initialization in `lib/main.dart` to use:

```dart
await Firebase.initializeApp(
	options: DefaultFirebaseOptions.currentPlatform,
);
```

### 3) ESP32 -> Firebase write flow

Install these Arduino libraries:

- `WiFi` (built in)
- `ArduinoJson`
- `Firebase-ESP-Client` (or `FirebaseClient`)

Use this minimal pattern:

```cpp
#include <WiFi.h>
#include <Firebase_ESP_Client.h>

const char* WIFI_SSID = "YOUR_WIFI";
const char* WIFI_PASS = "YOUR_PASS";
const char* API_KEY = "YOUR_FIREBASE_WEB_API_KEY";
const char* DB_URL = "https://YOUR_PROJECT_ID-default-rtdb.firebaseio.com/";

FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;

void setup() {
	Serial.begin(115200);
	WiFi.begin(WIFI_SSID, WIFI_PASS);
	while (WiFi.status() != WL_CONNECTED) delay(500);

	config.api_key = API_KEY;
	config.database_url = DB_URL;

	auth.user.email = "device@smartfarm.local";
	auth.user.password = "DEVICE_PASSWORD";

	Firebase.begin(&config, &auth);
	Firebase.reconnectWiFi(true);
}

void loop() {
	FirebaseJson json;
	json.set("soilMoisture", 45.6);
	json.set("temperature", 29.4);
	json.set("humidity", 68.2);
	json.set("soilPh", 6.43);
	json.set("lightLux", 1180);
	json.set("rainDetected", false);
	json.set("timestamp", (int)time(nullptr));

	Firebase.RTDB.setJSON(&fbdo, "/sensor_data", &json);
	delay(5000);
}
```

### 4) Verify end-to-end

1. Open Firebase Realtime Database console and confirm values appear under `/sensor_data`.
2. Launch app (`flutter run`) and open Dashboard.
3. Sensor cards should update automatically as ESP32 writes new values.
