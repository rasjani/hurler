import ImageIO
import UIKit
import Vision

struct ImageScanResult: Equatable {
    let recognizedText: [String]
    let qrPayloads: [String]
}

enum ImageTextScannerError: Error {
    case missingCGImage
    case textRecognitionFailed(String)
}

extension ImageTextScannerError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .missingCGImage:
            return "The shared image could not be prepared for scanning."
        case .textRecognitionFailed(let message):
            return "Text recognition failed: \(message)"
        }
    }
}

struct ImageTextScanner {
    func scan(_ image: UIImage) async throws -> ImageScanResult {
        let preparedImage = image.preparedForVision(maxDimension: 2_200)

        guard let cgImage = preparedImage.cgImage else {
            throw ImageTextScannerError.missingCGImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let orientation = CGImagePropertyOrientation(preparedImage.imageOrientation)
                    let qrPayloads = Self.detectQRCodes(in: cgImage, orientation: orientation)
                    let recognizedText = try Self.recognizeTextWithFallback(in: cgImage, orientation: orientation)

                    continuation.resume(returning: ImageScanResult(
                        recognizedText: recognizedText,
                        qrPayloads: qrPayloads
                    ))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func recognizeTextWithFallback(
        in cgImage: CGImage,
        orientation: CGImagePropertyOrientation
    ) throws -> [String] {
        do {
            return try recognizeText(in: cgImage, orientation: orientation, recognitionLevel: .accurate)
        } catch {
            do {
                return try recognizeText(in: cgImage, orientation: orientation, recognitionLevel: .fast)
            } catch {
                throw ImageTextScannerError.textRecognitionFailed(error.localizedDescription)
            }
        }
    }

    private static func recognizeText(
        in cgImage: CGImage,
        orientation: CGImagePropertyOrientation,
        recognitionLevel: VNRequestTextRecognitionLevel
    ) throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = recognitionLevel
        request.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: orientation,
            options: [:]
        )
        try handler.perform([request])

        return (request.results ?? [])
            .compactMap { $0.topCandidates(1).first?.string }
            .filter { !$0.isEmpty }
    }

    private static func detectQRCodes(
        in cgImage: CGImage,
        orientation: CGImagePropertyOrientation
    ) -> [String] {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: orientation,
            options: [:]
        )

        do {
            try handler.perform([request])
            return (request.results ?? [])
                .compactMap(\.payloadStringValue)
                .filter { !$0.isEmpty }
        } catch {
            return []
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up:
            self = .up
        case .upMirrored:
            self = .upMirrored
        case .down:
            self = .down
        case .downMirrored:
            self = .downMirrored
        case .left:
            self = .left
        case .leftMirrored:
            self = .leftMirrored
        case .right:
            self = .right
        case .rightMirrored:
            self = .rightMirrored
        @unknown default:
            self = .up
        }
    }
}

private extension UIImage {
    func preparedForVision(maxDimension: CGFloat) -> UIImage {
        let largestDimension = max(size.width, size.height)
        guard largestDimension > maxDimension else {
            return self
        }

        let scaleFactor = maxDimension / largestDimension
        let targetSize = CGSize(
            width: size.width * scaleFactor,
            height: size.height * scaleFactor
        )

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)

        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
