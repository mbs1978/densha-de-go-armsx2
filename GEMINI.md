# Project: Taito Densha de Go! Shinkansen Controller on ARMSX2 (Retroid Pocket 4 Pro)

## Hardware & Software Stack
- **Device:** Retroid Pocket 4 Pro (Android, ARM64, USB-C OTG)
- **Controller:** Taito Densha de Go! Shinkansen Controller (`TCPP-20011`, USB ID `0ae4:0005`, `TAITO_DENSYA_CON_T02`)
- **Emulator:** ARMSX2 (`https://github.com/ARMSX2/ARMSX2`) — Android/ARM64 PCSX2 port
- **Target Game:** Densha de Go! Shinkansen: San'yō Shinkansen-hen (`SLPM-65039`)
- **Development Host:** 2014 MacBook Air (Omarchy Linux)

## Technical Goal
Support the Taito Shinkansen Controller (`0ae4:0005`) natively inside ARMSX2 via Android `UsbManager` over USB-C OTG (no root), including clean notch handling and optionally driving the controller's 7-segment speedometer, ATC display, door lamp, and handle rumble.

## Verified ARMSX2 Architecture Anchors
- `platforms/android/app/src/main/java/com/armsx2/input/UsbDevices.kt` — Enumerates native USB devices (`TrainController` / `Shinkansen` from `pcsx2/USB/usb-pad/usb-train.cpp`) and maps generic bindings via `RebuildUsbGenericBinds`.
- `platforms/android/app/src/main/java/com/armsx2/input/UsbPadInput.kt` — Delivers USB controller reports into `MainActivityRuntime` (`KeyEvent` + `MotionEvent`).
- `platforms/android/app/src/main/java/com/armsx2/input/DualShock3UsbInput.kt` & `UsbPadTakeover.kt` — Reference implementation using Android `UsbManager` (`UsbDeviceConnection`, `claimInterface`, interrupt/bulk reads, USB takeover).
- `platforms/android/app/src/main/java/com/armsx2/input/UsbRumble.kt` — Outbound USB control/output pattern on Android.
- `platforms/android/app/src/main/cpp/native-lib.cpp` — JNI bridge (`RebuildUsbGenericBinds`, `usbSetDeviceType`, `usbSetDeviceSubtype`).
- `pcsx2/USB/usb-pad/usb-train.cpp` — Core `TrainDevice` (`TRAIN_SHINKANSEN`, `dct02_power`, `dct02_brake`, `dct02_buttons`).

## Step-by-Step Execution Plan
1. **Verify Toolchain & Device Connection:** Install `android-tools` (`adb`) on Omarchy, enable USB debugging on the Retroid Pocket 4 Pro, and verify `adb devices` + `lsusb`/Android `UsbManager` visibility for `0ae4:0005` over OTG.
2. **Clone & Inspect ARMSX2 USB Layer:** Clone `ARMSX2/ARMSX2`, inspect `DualShock3UsbInput.kt`, `UsbPadTakeover.kt`, `UsbRumble.kt`, `AndroidManifest.xml` (USB device filter XML), and `native-lib.cpp` (`RebuildUsbGenericBinds`) to confirm how `TrainController` axes (`Power`, `Brake`) and buttons map from Android input/JNI.
3. **Implement Direct `UsbManager` Reader:** Add a `TaitoTrainUsbInput` handler in `com.armsx2.input` for `0ae4:0005` reading 6-byte reports from EP `0x81`, filtering `0x00`/`0xff` between-detent transitions per axis, mapping the horn pedal (`byte[2] < 0x80`) onto `C`, and forwarding axes/buttons cleanly to `TrainController (Shinkansen)`.
4. **Implement LED/Door/Rumble Output:** Forward the 8-byte `0x40 / 0x09 / 0x0301` control transfer to `0ae4:0005` (either from `usb-train.cpp` vendor control callback or reading `SLPM-65039`'s `0x0028F590` output buffer).
5. **Build & Test on Retroid Pocket 4 Pro:** Build the Android APK, install via `adb install`, test all notches (`N`–`P13`, `NB`–`EB`), D-pad, `A`/`B`/`C`/`D`/`Select`/`Start`, pedal, and LED panel in `SLPM-65039`.
