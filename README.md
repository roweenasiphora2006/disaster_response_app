# Goalpara Response Demo

Two Flutter roles share one simulated Goalpara response mission. The victim sends an SOS, the rescuer follows a route to the victim, and then takes a route to Old Civil Hospital. The first-aid chat uses built-in responses. The demo requires no API keys, database, AI model, or other project checkout.

## Setup

Install Python 3, Flutter with Dart **3.13.7 or newer in the Dart 3.x series**, and Chrome or Edge. This project was developed with Flutter 3.50.1 and Dart 3.14.0. For native Android, also install Android Studio and its SDK tools. [Flutter web setup](https://docs.flutter.dev/platform-integration/web/setup) · [Android setup](https://docs.flutter.dev/platform-integration/android/setup)

```powershell
git clone https://github.com/hudafatimah04/desaster_demo.git
cd desaster_demo
flutter doctor
flutter pub get
```

Open all terminals in the cloned repository folder.

## Laptop with two tabs

1. In terminal 1, start the Python server and leave it running.

   ```powershell
   python backend/demo_server.py
   ```

   [http://127.0.0.1:8000/demo/state](http://127.0.0.1:8000/demo/state) should show `{"mission": null}` when the server starts.

2. In terminal 2, start Flutter Web and leave it running.

   ```powershell
   flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8091 --dart-define=API_BASE_URL=http://127.0.0.1:8000
   ```

3. Open [http://127.0.0.1:8091](http://127.0.0.1:8091) in two tabs. Select **Victim** in one and **Rescuer** in the other.

## Two phones using the laptop server

1. Connect the laptop and both phones to the **same trusted Wi-Fi or hotspot**. On Windows, run `ipconfig` and find the IPv4 address of the laptop's active Wi-Fi adapter. Replace `192.168.1.42` in the examples below with that address.
2. Start the shared server in terminal 1 and keep it running.

   ```powershell
   python backend/demo_server.py --host 0.0.0.0 --port 8000
   ```

3. On **both phones**, open `http://192.168.1.42:8000/demo/state` and check that you see JSON. If it fails, check the IP and Wi-Fi, and allow Python on private networks in Windows Firewall if prompted. Guest networks can block communication between connected devices. Try a trusted hotspot in that case.

### Option A: Run in phone browsers

In terminal 2 run:

```powershell
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8091 --dart-define=API_BASE_URL=http://192.168.1.42:8000
```

Open `http://192.168.1.42:8091` on both phones. Allow the web server on the private network if Windows asks. Select a different role on each phone.

### Option B: Install the app on two Android phones

Enable **USB debugging** on both phones, connect them using USB data cables, unlock them and accept the debugging prompt. Run `flutter doctor --android-licenses` if needed, then `flutter devices` to get both device IDs. Run these commands in two separate laptop terminals, replacing the device IDs and IP:

```powershell
flutter run -d VICTIM_DEVICE_ID --dart-define=API_BASE_URL=http://192.168.1.42:8000
```

```powershell
flutter run -d RESCUER_DEVICE_ID --dart-define=API_BASE_URL=http://192.168.1.42:8000
```

Choose **Victim** on the first phone and **Rescuer** on the second. Both apps should use the same laptop IP. On a phone, `localhost` refers to the phone itself. If the laptop's IP changes, relaunch Flutter using the new address.

## Demo steps

1. On **Victim**, tap **Send SOS**. Both screens should show the same SOS ID.
2. On **Rescuer**, tap **Accept SOS**. The rescuer moves toward the victim on both maps. The trip takes about 12 seconds.
3. After arrival, tap **Route to nearest hospital**. The second trip takes about 12 seconds. Old Civil Hospital is the hospital destination in the exercise graph.
4. Try **First aid & disaster help** on the victim screen for fixed guidance on topics like bleeding, choking, smoke, flooding, and burns.
5. Send another SOS after the mission finishes to repeat the demo. Restart the Python server and reopen the role screens to reset a mission partway through.

The server shares one exercise mission in memory. Run it on a trusted local network. Internet is needed for street and satellite map tiles. The exercise does not dispatch real SOS requests or show live road conditions.

## Files and data sources

| Included | Source and purpose |
| --- | --- |
| Flutter, Android, web, and widget test files | `disaster_response_app-main`. Role screens, maps, SOS controls, and local first-aid chat. |
| `backend/demo_server.py` | `Disaster-Response-System-Backend-main/backend/`. Python standard-library API for shared SOS state and routing. |
| `backend/data/goalpara_demo.json` | `Disaster-Response-System-Backend-main/backend/data/`. Frozen Goalpara GIS exercise data derived from the existing damage raster, Overture building footprints and cached OpenStreetMap roads. Includes simulated debris and the hospital destination, so no GIS preprocessing is required at startup. |

Roads intersecting modeled debris are excluded from the simulated route. The hospital leg ends at the nearest connected road node, about 32 m from the hospital pin. Road data © OpenStreetMap contributors. [OpenStreetMap attribution](https://www.openstreetmap.org/copyright).
