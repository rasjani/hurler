# Hurler

Hurler is an iOS Share Extension app that extracts the first URL from a shared screenshot or photo.

The extension scans images on-device with Apple's Vision framework:

- OCR text recognition for visible URLs.
- QR code detection for QR payload URLs.
- OCR URLs take precedence over QR URLs.

## Requirements

- Xcode 15 or newer with iOS 17 SDK.
- XcodeGen.

Install XcodeGen if needed:

```sh
brew install xcodegen
```

If `xcodebuild` points at Command Line Tools instead of full Xcode, switch it:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## Generate and Run

```sh
xcodegen generate
open Hurler.xcodeproj
```

In Xcode, set a signing team for the `Hurler` and `HurlerShareExtension` targets before installing on a device.

## Manual Test Flow

1. Install Hurler on a simulator or device.
2. Open Photos or Files and share an image containing a visible URL or QR code URL.
3. Choose Hurler from the share sheet.
4. Confirm the extension shows the first detected URL as a tappable link.

## Invoke Tasks

Install the Python task tooling with `uv`:

```sh
uv sync --dev
```

Available tasks:

```sh
uv run inv compile
uv run inv start-simulator
uv run inv install
uv run inv run-tests
uv run inv swiftlint
```
