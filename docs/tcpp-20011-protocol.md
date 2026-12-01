# Taito Shinkansen Controller (`TCPP-20011`, `0ae4:0005`) USB Protocol

Verified directly against live `0ae4:0005` hardware (`TAITO_DENSYA_CON_T02`, serial `TCPP20011`), PCSX2 `pcsx2/USB/usb-pad/usb-train.cpp`, and `SLPM-65039`.

## USB Descriptors
- **VID / PID:** `0x0AE4` / `0x0005`
- **Class:** `0xFF` (Vendor Specific), Interface 0 Class `0x03` (HID) with **no HID report descriptor** (`wTotalLength = 25`), so Android/Linux `usbhid` does not bind it as a standard gamepad.
- **Endpoint:** `0x81` Interrupt IN, `wMaxPacketSize = 8`, `bInterval = 20` ms.

## Input Report (6 bytes from EP `0x81`)
| Byte | Field | Notes |
|------|-------|-------|
| 0 | Brake | `0x1C`=NB, `0x38`=B1, `0x54`=B2, `0x70`=B3, `0x8B`=B4, `0xA7`=B5, `0xC3`=B6, `0xDF`=B7, `0xFB`=EB |
| 1 | Power | `0x12`=N, `0x24`=P1, `0x36`=P2, `0x48`=P3, `0x5A`=P4, `0x6C`=P5, `0x7E`=P6, `0x90`=P7, `0xA2`=P8, `0xB4`=P9, `0xC6`=P10, `0xD7`=P11, `0xE9`=P12, `0xFB`=P13 |
| 2 | Horn Pedal | `0xFF`=released, `0x00`=pressed (`< 0x80`). In PCSX2 `usb-train.cpp`, `C` doubles as horn. |
| 3 | D-Pad Hat | `0`=U, `1`=UR, `2`=R, `3`=DR, `4`=D, `5`=DL, `6`=L, `7`=UL, `8`=center |
| 4 | Buttons | Bitmask: `0x01`=D, `0x02`=C, `0x04`=B, `0x08`=A, `0x10`=Select, `0x20`=Start |
| 5 | Padding | `0x00` |

### Critical Transition Filter (`0x00` / `0xFF`)
- `0x00` appears briefly during initial power-on scan.
- `0xFF` is emitted whenever a handle moves **between** two physical detents.
- Always ignore `0x00` and `0xFF` per axis and hold the last valid notch byte; otherwise `0xFF` maps to `P13` / `EB` and causes notch jumping.

## Output Control Transfer (LEDs, Door Lamp, Rumble)
- **Setup packet:** `bmRequestType=0x40`, `bRequest=0x09`, `wValue=0x0301`, `wIndex=0x0000`, `wLength=8`
- **Payload (8 bytes):**
  - Byte 0: Left handle rumble (`0x00` off, `0x01` on)
  - Byte 1: Right handle rumble (`0x00` off, `0x01` on)
  - Byte 2: Door lamp (`0x80` on / `0x00` off) `|` limit approach LEDs (`0x00`..`0x0A`)
  - Byte 3: Speed gauge bars (`0x00`..`0x16`)
  - Bytes 4–5 (LE): Speedometer in BCD 8421 (`120` km/h = `0x0120` → `[0x20, 0x01]`)
  - Bytes 6–7 (LE): ATC limit in BCD 8421 (`285` km/h = `0x0285` → `[0x85, 0x02]`; `0x0FFF` = blank/no ATC)

### `SLPM-65039` Live EE RAM Output Buffer
- `SLPM-65039` builds this exact 8-byte payload in EE RAM at static address **`0x0028F590`**.
