import Foundation

enum DetectedLinkSource: Equatable {
    case ocr
    case qrCode
}

struct DetectedLink: Equatable {
    let url: URL
    let source: DetectedLinkSource
}
