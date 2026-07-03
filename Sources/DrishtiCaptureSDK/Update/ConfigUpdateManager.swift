import Foundation

private let configStorageKey = "drishtiai.quality_config"

/// Mirrors sdk-core's VersionManifest / storage/version.json.
public struct VersionManifest: Codable {
    let latestConfigVersion: String
    let latestModelVersion: String?
    let configUrl: String
    let modelUrl: String?
    let checksum: String
    let rolloutPercent: Int
    let forceUpdate: Bool
    let publishedAt: String

    enum CodingKeys: String, CodingKey {
        case latestConfigVersion = "latest_config_version"
        case latestModelVersion = "latest_model_version"
        case configUrl = "config_url"
        case modelUrl = "model_url"
        case checksum
        case rolloutPercent = "rollout_percent"
        case forceUpdate = "force_update"
        case publishedAt = "published_at"
    }
}

/// Deterministic 0-99 bucket for gradual rollout_percent, same hash as sdk-core's rolloutBucket().
func rolloutBucket(deviceId: String) -> Int {
    var hash: Int32 = 0
    for char in deviceId.unicodeScalars {
        hash = hash &* 31 &+ Int32(char.value)
    }
    return abs(Int(hash)) % 100
}

func compareVersions(_ a: String, _ b: String) -> Int {
    let pa = a.split(separator: ".").map { Int($0) ?? 0 }
    let pb = b.split(separator: ".").map { Int($0) ?? 0 }
    let len = max(pa.count, pb.count)
    for i in 0..<len {
        let diff = (i < pa.count ? pa[i] : 0) - (i < pb.count ? pb[i] : 0)
        if diff != 0 { return diff > 0 ? 1 : -1 }
    }
    return 0
}

/// Fetches version.json + quality_config.json from the backend and applies
/// newer configs on-device. Mirrors sdk-core/src/update/updateManager.ts
/// and sdk-android's ConfigUpdateManager.kt so rollout/force-update/version
/// comparison behaviour is identical across platforms. Uses plain
/// URLSession + Codable - no networking dependency beyond Foundation.
public final class ConfigUpdateManager {
    private let baseUrl: String
    private let deviceId: String
    private let session: URLSession
    private var currentConfig: QualityConfig
    private let onConfigUpdated: ((QualityConfig) -> Void)?
    private let onModelAvailable: ((String, String) -> Void)?

    public init(
        baseUrl: String,
        deviceId: String,
        session: URLSession = .shared,
        onConfigUpdated: ((QualityConfig) -> Void)? = nil,
        onModelAvailable: ((String, String) -> Void)? = nil
    ) {
        self.baseUrl = baseUrl
        self.deviceId = deviceId
        self.session = session
        self.onConfigUpdated = onConfigUpdated
        self.onModelAvailable = onModelAvailable
        self.currentConfig = Self.loadPersisted() ?? .default
    }

    public func getConfig() -> QualityConfig { currentConfig }

    public func checkNow(completion: ((Bool) -> Void)? = nil) {
        fetchJson(VersionManifest.self, url: "\(baseUrl)/version") { [weak self] manifest in
            guard let self, let manifest else {
                completion?(false)
                return
            }

            let inRollout = rolloutBucket(deviceId: self.deviceId) < manifest.rolloutPercent
            let shouldUpdateConfig = manifest.forceUpdate ||
                (inRollout && compareVersions(manifest.latestConfigVersion, self.currentConfig.configVersion) > 0)

            let group = DispatchGroup()

            if shouldUpdateConfig {
                group.enter()
                self.fetchJson(QualityConfig.self, url: self.resolveUrl(manifest.configUrl)) { config in
                    if let config {
                        self.currentConfig = config
                        Self.persist(config)
                        self.onConfigUpdated?(config)
                    }
                    group.leave()
                }
            }

            if inRollout, let modelUrl = manifest.modelUrl, let modelVersion = manifest.latestModelVersion {
                self.onModelAvailable?(self.resolveUrl(modelUrl), modelVersion)
            }

            group.notify(queue: .main) { completion?(true) }
        }
    }

    private func resolveUrl(_ url: String) -> String {
        url.hasPrefix("http") ? url : "\(baseUrl)\(url)"
    }

    private func fetchJson<T: Decodable>(_ type: T.Type, url: String, completion: @escaping (T?) -> Void) {
        guard let requestUrl = URL(string: url) else {
            completion(nil)
            return
        }
        session.dataTask(with: requestUrl) { data, _, _ in
            guard let data, let decoded = try? JSONDecoder().decode(T.self, from: data) else {
                completion(nil)
                return
            }
            completion(decoded)
        }.resume()
    }

    private static func loadPersisted() -> QualityConfig? {
        guard let data = UserDefaults.standard.data(forKey: configStorageKey) else { return nil }
        return try? JSONDecoder().decode(QualityConfig.self, from: data)
    }

    private static func persist(_ config: QualityConfig) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: configStorageKey)
    }
}
