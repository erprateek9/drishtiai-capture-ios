import AVFoundation
import CoreVideo

/// AVFoundation integration placeholder. Wraps an AVCaptureVideoDataOutput
/// delegate that scores every frame via ScoringEngine, so a host app only
/// needs to set up its own AVCaptureSession/preview layer and hand this
/// class the delegate role.
///
/// Usage (in the host app):
///
///   let manager = AVCaptureManager(configProvider: { sdk.getConfig() }) { result in
///       DispatchQueue.main.async { updateGuidanceOverlay(result) }
///   }
///   videoDataOutput.setSampleBufferDelegate(manager, queue: manager.processingQueue)
public final class AVCaptureManager: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    public let processingQueue = DispatchQueue(label: "com.drishtiai.capture.frame-processing")

    private let configProvider: () -> QualityConfig
    private let onResult: (QualityResult) -> Void

    public init(configProvider: @escaping () -> QualityConfig, onResult: @escaping (QualityResult) -> Void) {
        self.configProvider = configProvider
        self.onResult = onResult
    }

    public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let result = ScoringEngine.score(pixelBuffer: pixelBuffer, config: configProvider())
        onResult(result)
    }
}
