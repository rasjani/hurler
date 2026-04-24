import ImageIO
import UIKit
import Vision

struct ImageScanResult: Equatable {
    let recognizedText: [String]
    let qrPayloads: [String]
}

enum ImageTextScannerError: Error {
    case missingCGImage
}

struct ImageTextScanner {
    func scan(_ image: UIImage) async throws -> ImageScanResult {
        guard let cgImage = image.cgImage else {
            throw ImageTextScannerError.missingCGImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let textRequest = VNRecognizeTextRequest()
                textRequest.recognitionLevel = .accurate
                textRequest.usesLanguageCorrection = true

                let qrRequest = VNDetectBarcodesRequest()
                qrRequest.symbologies = [.qr]

                let handler = VNImageRequestHandler(
                    cgImage: cgImage,
                    orientation: CGImagePropertyOrientation(image.imageOrientation),
                    options: [:]
                )

                do {
                    try handler.perform([textRequest, qrRequest])

                    let recognizedText = (textRequest.results ?? [])
                        .compactMap { $0.topCandidates(1).first?.string }
                        .filter { !$0.isEmpty }

                    let qrPayloads = (qrRequest.results ?? [])
                        .compactMap(\.payloadStringValue)
                        .filter { !$0.isEmpty }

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
