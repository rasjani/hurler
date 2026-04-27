import Foundation
import UIKit
import UniformTypeIdentifiers

enum ShareImageLoaderError: LocalizedError {
    case missingContext
    case noImageProvider
    case unsupportedImagePayload

    var errorDescription: String? {
        switch self {
        case .missingContext:
            return "The share request could not be read."
        case .noImageProvider:
            return "No shared image was found."
        case .unsupportedImagePayload:
            return "The shared image format could not be loaded."
        }
    }
}

enum ShareImageLoader {
    static func loadImage(from context: NSExtensionContext?) async throws -> UIImage {
        guard let context else {
            throw ShareImageLoaderError.missingContext
        }

        let providers = context.inputItems
            .compactMap { $0 as? NSExtensionItem }
            .flatMap { $0.attachments ?? [] }

        guard let provider = providers.first(
            where: { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }
        ) else {
            throw ShareImageLoaderError.noImageProvider
        }

        return try await loadImage(from: provider)
    }

    private static func loadImage(from provider: NSItemProvider) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { item, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                if let image = item as? UIImage {
                    continuation.resume(returning: image)
                    return
                }

                if let data = item as? Data, let image = UIImage(data: data) {
                    continuation.resume(returning: image)
                    return
                }

                if let url = item as? URL, let image = image(from: url) {
                    continuation.resume(returning: image)
                    return
                }

                if let url = item as? NSURL, let image = image(from: url as URL) {
                    continuation.resume(returning: image)
                    return
                }

                continuation.resume(throwing: ShareImageLoaderError.unsupportedImagePayload)
            }
        }
    }

    private static func image(from url: URL) -> UIImage? {
        guard url.isFileURL, let data = try? Data(contentsOf: url) else {
            return nil
        }

        return UIImage(data: data)
    }
}
