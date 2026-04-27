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

    func testTextURLWithQueryArgumentsReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: ["Open https://example.com/search?q=foo&lang=fi"],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/search?q=foo&lang=fi")
    }

    func testWrappedURLSplitAfterDotReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "Mutta linkkaa https://foo.",
                "bar.fi"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://foo.bar.fi")
        XCTAssertEqual(result?.source, .ocr)
    }

    func testWrappedURLSplitAfterSlashReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "Read https://example.com/",
                "long/path"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/long/path")
    }

    func testWrappedURLSplitInsidePathReturnsWholeURLWhenNextLineLooksLikePath() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "Read https://example.com/very",
                "long/path"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/verylong/path")
    }

    func testWrappedURLSplitBeforeQueryArgumentReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "Open https://example.com/search?",
                "q=foo&lang=fi"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/search?q=foo&lang=fi")
    }

    func testWrappedURLSplitBetweenQueryArgumentsReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "Open https://example.com/search?q=foo",
                "&lang=fi"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(result?.url.absoluteString, "https://example.com/search?q=foo&lang=fi")
    }

    func testWrappedInstagramURLAcrossThreeLinesReturnsWholeURL() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "https://www.instagram.com/reel/",
                "DKxKMZdyuxg/?",
                "igsh=MTExNzYzdTk2ZzQzcQ=="
            ],
            qrPayloads: []
        )

        XCTAssertEqual(
            result?.url.absoluteString,
            "https://www.instagram.com/reel/DKxKMZdyuxg/?igsh=MTExNzYzdTk2ZzQzcQ=="
        )
    }

    func testWrappedInstagramURLDoesNotIncludeFollowingReplyLine() {
        let result = URLExtractor.firstURL(
            ocrText: [
                "https://www.instagram.com/reel/",
                "DKxKMZdyuxg/?",
                "igsh=MTExNzYzdTk2ZzQzcQ==",
                "Reply"
            ],
            qrPayloads: []
        )

        XCTAssertEqual(
            result?.url.absoluteString,
            "https://www.instagram.com/reel/DKxKMZdyuxg/?igsh=MTExNzYzdTk2ZzQzcQ=="
        )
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
