import Combine
import Foundation
import UIKit

@MainActor
final class ShareViewModel: ObservableObject {
    enum State: Equatable {
        case loading
        case result(DetectedLink)
        case empty
        case failure(String)
    }

    @Published private(set) var state: State = .loading
    @Published private(set) var openErrorMessage: String?

    func process(extensionContext: NSExtensionContext?) async {
        state = .loading
        openErrorMessage = nil

        do {
            let image = try await ShareImageLoader.loadImage(from: extensionContext)
            let scanResult = try await ImageTextScanner().scan(image)

            if let link = URLExtractor.firstURL(
                ocrText: scanResult.recognizedText,
                qrPayloads: scanResult.qrPayloads
            ) {
                state = .result(link)
            } else {
                state = .empty
            }
        } catch {
            state = .failure(error.localizedDescription)
        }
    }

    func setOpenError(_ message: String?) {
        openErrorMessage = message
    }
}
