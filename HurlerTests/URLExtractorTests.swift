import XCTest

final class URLExtractorTests: XCTestCase {
    func testTextWithOneURLReturnsURL() {
        let result = URLExtractor.firstURL(
            ocrText: ["Read more at https://example.com/article"],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/article")
        XCTAssertEqual(result?.source, .ocr)
    }

    func testTextWithMultipleURLsReturnsFirstURL() {
        let result = URLExtractor.firstURL(
            ocrText: ["First https://first.example then https://second.example"],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.host, "first.example")
    }

    func testTextWithNoURLReturnsNil() {
        let result = URLExtractor.firstURL(
            ocrText: ["There is no link in this text"],
            qrPayloads: []
        )

        XCTAssertNil(result)
    }

    func testQRPayloadURLIsAccepted() {
        let result = URLExtractor.firstURL(
            ocrText: [],
            qrPayloads: ["https://qr.example/path"]
        )

        XCTAssertEqual(result?.url.host, "qr.example")
        XCTAssertEqual(result?.source, .qrCode)
    }

    func testNonURLQRPayloadIsIgnored() {
        let result = URLExtractor.firstURL(
            ocrText: [],
            qrPayloads: ["WIFI:T:WPA;S:Example;P:password;;"]
        )

        XCTAssertNil(result)
    }

    func testOCRURLWinsOverQRURL() {
        let result = URLExtractor.firstURL(
            ocrText: ["https://ocr.example"],
            qrPayloads: ["https://qr.example"]
        )

        XCTAssertEqual(result?.url.host, "ocr.example")
        XCTAssertEqual(result?.source, .ocr)
    }

    func testQRURLIsUsedWhenOCRHasNoURL() {
        let result = URLExtractor.firstURL(
            ocrText: ["No URL here"],
            qrPayloads: ["https://qr.example"]
        )

        XCTAssertEqual(result?.url.host, "qr.example")
        XCTAssertEqual(result?.source, .qrCode)
    }
}
