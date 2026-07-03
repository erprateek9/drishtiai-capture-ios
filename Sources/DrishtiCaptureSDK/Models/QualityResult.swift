import Foundation

public enum Decision: String {
    case autoCapture = "AUTO_CAPTURE"
    case manualAllow = "MANUAL_ALLOW"
    case block = "BLOCK"
}

public struct CheckResult {
    public let name: String
    public let score: Int
    public let passed: Bool
    public let value: Double?
    public let message: String?

    public init(name: String, score: Int, passed: Bool, value: Double? = nil, message: String? = nil) {
        self.name = name
        self.score = score
        self.passed = passed
        self.value = value
        self.message = message
    }
}

public struct QualityResult {
    public let score: Int
    public let decision: Decision
    public let checks: [CheckResult]
    public let guidance: [String]
    public let configVersion: String
    public let timestamp: Date
}
