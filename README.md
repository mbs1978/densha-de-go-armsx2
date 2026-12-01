# Densha de Go! Shinkansen Controller (`0ae4:0005`) on ARMSX2

Direct Android `UsbManager` support (no root required) for the **Taito Densha de Go! Shinkansen Controller (`TCPP-20011`, USB ID `0ae4:0005`, `TAITO_DENSYA_CON_T02`)** in [ARMSX2](https://github.com/ARMSX2/ARMSX2), verified on a **Retroid Pocket 4 Pro** running **Densha de Go! Shinkansen: San'yō Shinkansen-hen (`SLPM-65039`)**.

## Why a Direct USB Binder Is Needed
`0ae4:0005` exposes a Vendor-Specific device class (`0xFF`) with a HID interface (`0x03`) that has **no HID report descriptor** (`wTotalLength = 25`), so Linux/Android `usbhid` never registers it as a standard gamepad. In addition, ARMSX2's generic pad-to-USB bridge (`RebuildUsbGenericBinds`) skips full `Axis` bindings such as `TrainController`'s `Power` and `Brake`.

This patch uses Android's `UsbManager` directly to:
1. Claim the controller over USB-C OTG and read 6-byte interrupt IN reports from endpoint `0x81`.
2. Filter transient `0x00` (power-on scan) and `0xFF` (between-detent) values per axis so notches (`N`–`P13`, `NB`–`EB`) never jump.
3. Map the horn pedal (`byte[2] < 0x80`) onto button `C` (`0x02`) and forward filtered axes, hat D-pad, and buttons directly to `TrainController` (`subtype = 1`, Shinkansen) via JNI (`NativeApp.usbTrainSetInput`).
4. Intercept the game's 8-byte vendor control OUT transfer (`bmRequestType=0x40`, `bRequest=0x09`, `wValue=0x0301`, `wLength=8`) inside `pcsx2/USB/usb-pad/usb-train.cpp` and forward it asynchronously to the physical controller to drive the 7-segment speedometer, ATC display, door lamp, and handle rumble.

## Repository Contents
- `patches/taito-shinkansen-usb.patch` — Clean `git format-patch` against upstream `ARMSX2/ARMSX2` (`c727c2d`)
- `scripts/apply-and-build.sh` — Clones `ARMSX2`, applies the patch, syncs `shaderc` third-party dependencies, and builds the Android APK
- `docs/tcpp-20011-protocol.md` — Verified `0ae4:0005` USB input/output protocol and `SLPM-65039` notes
- `GEMINI.md` — Project architecture notes and verified ARMSX2 source anchors

## Build From Source
Requirements:
- JDK 21 (or JDK 17)
- Android SDK (`platforms;android-37.0`, `build-tools;36.0.0` / `37.0.0`, `ndk;29.0.14206865`, `cmake;3.31.6`, `platform-tools`)
- Python 3 + `git`

```bash
export JAVA_HOME=/path/to/jdk-21
export ANDROID_HOME=/path/to/Android/Sdk
./scripts/apply-and-build.sh
```

Build a debug APK instead by setting `VARIANT=GithubDebug`:
```bash
VARIANT=GithubDebug ./scripts/apply-and-build.sh
```

Install via ADB:
```bash
adb install -r ARMSX2/platforms/android/app/build/outputs/apk/github/release/app-github-release.apk
```

## Usage on Android
1. Connect the Taito Shinkansen Controller (`0ae4:0005`) via USB-C OTG.
2. Launch ARMSX2 and accept the Android USB permission prompt for `TAITO_DENSYA_CON_T02`.
3. USB Port 1 is automatically configured to `TrainController` (`Shinkansen`) when unassigned; boot `SLPM-65039` and drive.
