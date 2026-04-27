import Foundation

enum URLExtractor {
    static func firstURL(ocrText: [String], qrPayloads: [String]) -> DetectedLink? {
        if let link = firstURL(in: ocrCandidates(from: ocrText), source: .ocr) {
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

    private static func ocrCandidates(from lines: [String]) -> [String] {
        let cleanedLines = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return wrappedURLCandidates(from: cleanedLines) + cleanedLines
    }

    private static func wrappedURLCandidates(from lines: [String]) -> [String] {
        var candidates: [String] = []

        for startIndex in lines.indices {
            var candidate = lines[startIndex]
            var wrappedCandidates: [String] = []
            var nextIndex = lines.index(after: startIndex)

            while nextIndex < lines.endIndex,
                  wrappedCandidates.count < maximumWrappedLineCount,
                  shouldJoinWrappedURL(candidate, with: lines[nextIndex]) {
                candidate += lines[nextIndex]
                wrappedCandidates.append(candidate)
                nextIndex = lines.index(after: nextIndex)
            }

            candidates.append(contentsOf: wrappedCandidates.reversed())
        }

        return candidates
    }

    private static func shouldJoinWrappedURL(_ currentLine: String, with nextLine: String) -> Bool {
        guard let fragment = trailingURLFragment(in: currentLine),
              let nextToken = firstToken(in: nextLine),
              startsLikeURLContinuation(nextToken) else {
            return false
        }

        if firstURL(in: fragment) == nil {
            return true
        }

        if let host = firstURL(in: fragment)?.host(), !host.contains(".") {
            return true
        }

        if let lastCharacter = fragment.last, urlTerminalJoinCharacters.contains(lastCharacter) {
            return true
        }

        if fragment.hasSuffix("="), !fragment.hasSuffix("==") {
            return true
        }

        return nextToken.contains(".")
            || nextToken.contains("/")
            || nextToken.contains("?")
            || nextToken.contains("&")
            || nextToken.contains("=")
    }

    private static func trailingURLFragment(in line: String) -> String? {
        let lowercasedLine = line.lowercased()
        let markers = ["https://", "http://", "www."]
        let markerRanges = markers.compactMap { lowercasedLine.range(of: $0, options: .backwards) }

        guard let startIndex = markerRanges.map(\.lowerBound).max() else {
            return nil
        }

        let fragment = String(line[startIndex...])
        guard !fragment.contains(where: { $0.isWhitespace }) else {
            return nil
        }

        return fragment
    }

    private static func firstToken(in line: String) -> String? {
        line
            .split(whereSeparator: \.isWhitespace)
            .first
            .map(String.init)
    }

    private static func startsLikeURLContinuation(_ token: String) -> Bool {
        guard let firstCharacter = token.first else {
            return false
        }

        return firstCharacter.isLetter
            || firstCharacter.isNumber
            || urlJoinCharacters.contains(firstCharacter)
    }

    private static let urlJoinCharacters = Set(".-/?:#[]@!$&'()*+,;=%_~")
    private static let urlTerminalJoinCharacters = Set(".-/?:#[]@!$&'()*+,;%_~")
    private static let maximumWrappedLineCount = 8
}
