import Foundation

enum URLExtractor {
    static func firstURL(ocrText: [String], qrPayloads: [String]) -> DetectedLink? {
        if let link = firstURL(in: ocrText, source: .ocr) {
            return link
        }

        return firstURL(in: qrPayloads, source: .qrCode)
    }

    private static func firstURL(in values: [String], source: DetectedLinkSource) -> DetectedLink? {
        for value in values {
            if let url = firstURL(in: value) {
                return DetectedLink(url: url, source: source)
            }
        }

        return nil
    }

    private static func firstURL(in text: String) -> URL? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return detector
            .matches(in: text, options: [], range: range)
            .first?
            .url
    }
}
