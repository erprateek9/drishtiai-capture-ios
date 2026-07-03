import Foundation

/// Swift mirror of sdk-core's QualityConfig / storage/quality_config.json.
/// `Codable` maps directly onto the JSON published by the backend, so no
/// SDK code changes are ever needed to pick up new threshold values.
public struct QualityConfig: Codable, Equatable {
    public let configVersion: String
    public let minQualityScoreAutoCapture: Int
    public let minQualityScoreManualAllow: Int
    public let blurThreshold: Double
    public let minBrightness: Double
    public let maxBrightness: Double
    public let minContrast: Double
    public let blackFrameBrightnessThreshold: Double
    public let overexposedPixelRatioThreshold: Double
    public let requiredStableFrames: Int
    public let autoCaptureDelayMs: Int
    public let leniencyMode: String

    enum CodingKeys: String, CodingKey {
        case configVersion = "config_version"
        case minQualityScoreAutoCapture = "min_quality_score_auto_capture"
        case minQualityScoreManualAllow = "min_quality_score_manual_allow"
        case blurThreshold = "blur_threshold"
        case minBrightness = "min_brightness"
        case maxBrightness = "max_brightness"
        case minContrast = "min_contrast"
        case blackFrameBrightnessThreshold = "black_frame_brightness_threshold"
        case overexposedPixelRatioThreshold = "overexposed_pixel_ratio_threshold"
        case requiredStableFrames = "required_stable_frames"
        case autoCaptureDelayMs = "auto_capture_delay_ms"
        case leniencyMode = "leniency_mode"
    }

    public init(
        configVersion: String,
        minQualityScoreAutoCapture: Int,
        minQualityScoreManualAllow: Int,
        blurThreshold: Double,
        minBrightness: Double,
        maxBrightness: Double,
        minContrast: Double,
        blackFrameBrightnessThreshold: Double,
        overexposedPixelRatioThreshold: Double,
        requiredStableFrames: Int,
        autoCaptureDelayMs: Int,
        leniencyMode: String
    ) {
        self.configVersion = configVersion
        self.minQualityScoreAutoCapture = minQualityScoreAutoCapture
        self.minQualityScoreManualAllow = minQualityScoreManualAllow
        self.blurThreshold = blurThreshold
        self.minBrightness = minBrightness
        self.maxBrightness = maxBrightness
        self.minContrast = minContrast
        self.blackFrameBrightnessThreshold = blackFrameBrightnessThreshold
        self.overexposedPixelRatioThreshold = overexposedPixelRatioThreshold
        self.requiredStableFrames = requiredStableFrames
        self.autoCaptureDelayMs = autoCaptureDelayMs
        self.leniencyMode = leniencyMode
    }

    /// Bundled fallback so the SDK works before the first successful remote fetch.
    public static let `default` = QualityConfig(
        configVersion: "1.0.0",
        minQualityScoreAutoCapture: 75,
        minQualityScoreManualAllow: 60,
        blurThreshold: 110,
        minBrightness: 40,
        maxBrightness: 230,
        minContrast: 25,
        blackFrameBrightnessThreshold: 20,
        overexposedPixelRatioThreshold: 0.35,
        requiredStableFrames: 8,
        autoCaptureDelayMs: 700,
        leniencyMode: "balanced"
    )
}
