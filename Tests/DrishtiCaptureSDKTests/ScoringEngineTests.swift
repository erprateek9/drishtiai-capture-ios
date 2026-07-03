import XCTest
@testable import DrishtiCaptureSDK

final class ScoringEngineTests: XCTestCase {
    func testDefaultConfigThresholdsAreLenientOrdering() {
        let config = QualityConfig.default
        XCTAssertLessThan(config.minQualityScoreManualAllow, config.minQualityScoreAutoCapture)
    }

    func testCompareVersions() {
        XCTAssertEqual(compareVersions("1.2.0", "1.10.0"), -1)
        XCTAssertEqual(compareVersions("1.0.0", "1.0.0"), 0)
        XCTAssertEqual(compareVersions("2.0.0", "1.9.9"), 1)
    }
}
