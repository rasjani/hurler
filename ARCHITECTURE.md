# Hurler Architecture

Hurler is a small iOS application with a share extension. The host app exists mainly to explain how to use the product. The share extension performs the actual work: it receives an image from the iOS share sheet, extracts text and QR payloads on-device, resolves the first usable URL, and presents that URL to the user.

## Goals

- Keep all primary processing on-device.
- Accept screenshots and photos shared from other apps.
- Prefer URLs found in OCR text over URLs found in QR payloads.
- Keep the host app minimal and move operational logic into the share extension.

## High-Level Structure

The project is split into three runtime areas and one test target:

- `Hurler`: the host app with a simple instructional screen.
- `HurlerShareExtension`: the share extension UI and orchestration layer.
- `Shared`: shared scanning and URL extraction logic used by the extension.
- `HurlerTests`: unit tests focused on URL extraction behavior.

```mermaid
flowchart LR
    A[Hurler App] --> B[Instruction Screen]
    C[iOS Share Sheet] --> D[Hurler Share Extension]
    D --> E[Shared/ImageTextScanner]
    D --> F[Shared/URLExtractor]
    F --> G[DetectedLink]
    H[HurlerTests] --> F
```

## Target Boundaries

### Host App

The host app is intentionally minimal:

- [HurlerApp/HurlerApp.swift](/Users/rasjani/src/omat/hurler/HurlerApp/HurlerApp.swift)
- [HurlerApp/ContentView.swift](/Users/rasjani/src/omat/hurler/HurlerApp/ContentView.swift)

Responsibilities:

- Launch a single SwiftUI screen.
- Explain that users should share an image into Hurler.
- Provide no scanning logic itself.

This keeps the operational path inside the extension, where the real user action happens.

### Share Extension

The share extension owns the end-to-end processing flow:

- [HurlerShareExtension/ShareViewController.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareViewController.swift)
- [HurlerShareExtension/ShareExtensionView.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareExtensionView.swift)
- [HurlerShareExtension/ShareViewModel.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareViewModel.swift)
- [HurlerShareExtension/ShareImageLoader.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareImageLoader.swift)

Responsibilities:

- Bridge from `UIViewController` extension entrypoint into SwiftUI.
- Load the shared image from `NSExtensionContext`.
- Run the scanning pipeline asynchronously.
- Render one of four states: loading, result, empty, failure.
- Open the found URL in `SFSafariViewController`.
- Copy the found URL into the pasteboard.

### Shared Domain and Scanning Layer

The shared module contains logic that is independent from the UI:

- [Shared/DetectedLink.swift](/Users/rasjani/src/omat/hurler/Shared/DetectedLink.swift)
- [Shared/ImageTextScanner.swift](/Users/rasjani/src/omat/hurler/Shared/ImageTextScanner.swift)
- [Shared/URLExtractor.swift](/Users/rasjani/src/omat/hurler/Shared/URLExtractor.swift)

Responsibilities:

- Normalize scan output into a small domain model.
- Run Vision OCR and QR detection.
- Apply URL extraction heuristics to OCR lines and QR payloads.
- Handle wrapped URLs that span multiple OCR lines.

## Runtime Flow

The main user flow is:

```mermaid
sequenceDiagram
    participant U as User
    participant S as Share Sheet
    participant VC as ShareViewController
    participant VM as ShareViewModel
    participant L as ShareImageLoader
    participant SC as ImageTextScanner
    participant EX as URLExtractor

    U->>S: Share screenshot/photo
    S->>VC: Launch Hurler extension
    VC->>VM: process(extensionContext)
    VM->>L: loadImage(from:)
    L-->>VM: UIImage
    VM->>SC: scan(image)
    SC-->>VM: recognizedText + qrPayloads
    VM->>EX: firstURL(ocrText, qrPayloads)
    EX-->>VM: DetectedLink or nil
    VM-->>VC: publish state
    VC-->>U: Show result / empty / failure
```

## UI Architecture

### View Controller Bridge

[HurlerShareExtension/ShareViewController.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareViewController.swift) is the UIKit entrypoint required by the extension system. It creates a `UIHostingController` with the SwiftUI root view and wires user actions:

- `onOpen` presents `SFSafariViewController`
- `onCopy` writes `url.absoluteString` to `UIPasteboard.general`
- `onDone` completes the extension request

This file is intentionally thin. It acts as an adapter between extension lifecycle APIs and the SwiftUI/view-model layer.

### View Model

[HurlerShareExtension/ShareViewModel.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareViewModel.swift) is the orchestration layer.

Its state machine is:

- `loading`
- `result(DetectedLink)`
- `empty`
- `failure(String)`

The `process(extensionContext:)` method is the single entrypoint for the scan pipeline. That keeps the view free from loading, image parsing, and scan orchestration logic.

### SwiftUI View

[HurlerShareExtension/ShareExtensionView.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareExtensionView.swift) renders from `ShareViewModel.State`.

The result screen supports:

- Tapping the URL to open it in an in-extension Safari view.
- Copying the URL with a dedicated `Copy URL` button.
- Temporary local feedback by changing the copy button label to `Copied`.

## Image Loading

[HurlerShareExtension/ShareImageLoader.swift](/Users/rasjani/src/omat/hurler/HurlerShareExtension/ShareImageLoader.swift) converts an `NSExtensionContext` into a `UIImage`.

It:

- Walks `inputItems` and attachment providers.
- Selects the first attachment conforming to `UTType.image`.
- Accepts multiple payload forms:
  - `UIImage`
  - `Data`
  - file `URL`
  - file `NSURL`

This is important because different source apps provide shared images in different forms.

## Scanning Pipeline

[Shared/ImageTextScanner.swift](/Users/rasjani/src/omat/hurler/Shared/ImageTextScanner.swift) performs the on-device analysis.

### OCR Path

OCR uses `VNRecognizeTextRequest` from Vision:

- The incoming image is first downscaled to a maximum dimension of 2200 px.
- OCR tries `.accurate` recognition first.
- If that fails, it falls back to `.fast`.
- Language correction is disabled to reduce unwanted OCR rewriting of URL-like content.

### QR Path

QR detection uses `VNDetectBarcodesRequest` with `.qr` symbology.

The implementation has two stages:

1. Full-image QR detection.
2. If full-image detection returns nothing, QR-specific fallback on overlapping square crops.

The crop fallback exists because screenshots often contain a small QR code inside a much larger UI. Full-frame detection can miss those cases even when the QR is visually clear.

```mermaid
flowchart TD
    A[Shared UIImage] --> B[preparedForVision max 2200]
    B --> C[Full-image QR detection]
    C -->|Found payloads| D[Return QR payloads]
    C -->|No payloads| E[Generate overlapping square tiles]
    E --> F[Crop tile]
    F --> G[Upscale tile for QR detection]
    G --> H[Tile QR detection]
    H -->|Found payloads| D
    H -->|None| I[Next tile]
    I --> H
```

## URL Resolution

[Shared/URLExtractor.swift](/Users/rasjani/src/omat/hurler/Shared/URLExtractor.swift) determines the first usable URL.

### Precedence

Resolution order is:

1. OCR-derived URL candidates
2. QR payload URLs

That behavior is intentional. If a screenshot visibly contains a URL in text, the OCR result wins over an unrelated QR code in the same image.

### OCR Heuristics

OCR returns text line fragments, not a semantic URL structure. The extractor therefore builds candidate strings before passing them through `NSDataDetector`.

It currently supports:

- Single-line URLs
- Wrapped hostnames such as `https://foo.` + `bar.fi`
- Wrapped paths
- Wrapped query strings
- Multi-line URLs where the longest stitched candidate should win first
- Boundary protection for cases like Instagram query padding, where `==` should not cause the next UI label such as `Reply` to be appended

The extractor’s core strategy is:

```mermaid
flowchart TD
    A[OCR text lines] --> B[Trim and drop empty lines]
    B --> C[Build wrapped URL candidates]
    C --> D[Longest stitched candidates first]
    D --> E[NSDataDetector link detection]
    E -->|Found| F[DetectedLink source=ocr]
    E -->|Not found| G[Try QR payload strings]
    G -->|Found| H[DetectedLink source=qrCode]
    G -->|Not found| I[No URL]
```

## Data Model

[Shared/DetectedLink.swift](/Users/rasjani/src/omat/hurler/Shared/DetectedLink.swift) defines a minimal domain object:

- `DetectedLinkSource`
  - `ocr`
  - `qrCode`
- `DetectedLink`
  - `url`
  - `source`

That model is intentionally small and is sufficient for the current UI, tests, and precedence rules.

## Testing Strategy

[HurlerTests/URLExtractorTests.swift](/Users/rasjani/src/omat/hurler/HurlerTests/URLExtractorTests.swift) focuses on the highest-risk pure logic: URL extraction.

Current coverage includes:

- Basic OCR URL extraction
- OCR priority over QR
- Wrapped URLs split over multiple lines
- Query-string continuation
- Three-line Instagram-style URLs
- Boundary handling that avoids appending trailing UI text such as `Reply`

The current gap is QR image fixture testing. The repository has sample screenshot images, but there is not yet an automated test harness around `ImageTextScanner`.

## Architectural Tradeoffs

### Strengths

- Simple boundary between UI orchestration and shared scan logic
- Mostly on-device processing
- Low dependency surface
- URL extraction logic is unit tested independently from iOS UI

### Known Limitations

- `ImageTextScanner` is heuristic-heavy and not yet covered by fixture-based tests
- The share extension currently returns the first usable URL, not all URLs
- The app has no persistent storage or history model
- The host app is informational only and does not display prior extension results

## Future Evolution

Likely next architectural steps if the product grows:

- Move scan configuration and heuristics into dedicated policy types instead of keeping them all in `URLExtractor` and `ImageTextScanner`
- Add fixture-based tests for QR screenshots and OCR edge cases
- Introduce a richer result model if multiple URLs or ranking are needed
- Add app group storage if the host app should display extension results later
