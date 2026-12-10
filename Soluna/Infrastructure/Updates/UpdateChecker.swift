import Foundation

/// The outcome of one update check.
enum UpdateCheckResult: Equatable {
    /// The running app is the newest release.
    case upToDate(latest: String)
    /// A newer release exists. `releaseURL` is its page on GitHub.
    case available(latest: String, releaseURL: URL)
    /// No answer, for example without a network connection.
    case failed
}

/// Asks GitHub for the newest release and compares it with the running app.
///
/// The app works without a network connection, so a check runs only when the
/// user asks for one. There is no background update and no third-party update
/// framework: the app has one release feed, and Homebrew or the download page
/// does the install.
struct UpdateChecker {
    static let latestReleaseURL = URL(
        string: "https://api.github.com/repos/croissantsam/Soluna/releases/latest"
    )!
    /// Folders where Homebrew keeps this cask. With the app in Applications and
    /// one of these present, Homebrew installed it.
    static let caskroomPaths = ["/opt/homebrew/Caskroom/solunotch", "/usr/local/Caskroom/solunotch"]

    typealias Fetch = @Sendable () async throws -> Data

    private let currentVersion: String
    private let fetch: Fetch

    init(
        currentVersion: String = AppVersion.current,
        fetch: @escaping Fetch = UpdateChecker.downloadLatestRelease
    ) {
        self.currentVersion = currentVersion
        self.fetch = fetch
    }

    /// True when Homebrew installed the app, so Terminal upgrades it.
    static var isHomebrewInstall: Bool {
        guard Bundle.main.bundleURL.path.hasPrefix("/Applications/") else { return false }
        return caskroomPaths.contains { FileManager.default.fileExists(atPath: $0) }
    }

    /// Never throws: a check has three answers, and a failure is one of them.
    func check() async -> UpdateCheckResult {
        do {
            let release = try Release(data: try await fetch())
            guard let latest = AppVersion(release.tagName),
                  let current = AppVersion(currentVersion)
            else { return .failed }
            guard latest > current else {
                return .upToDate(latest: latest.description)
            }
            return .available(latest: latest.description, releaseURL: release.htmlURL)
        } catch {
            return .failed
        }
    }

    /// The real network call. A short timeout keeps the button responsive.
    static func downloadLatestRelease() async throws -> Data {
        var request = URLRequest(url: latestReleaseURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("SoluNotch \(AppVersion.current)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    /// The parts of a GitHub release this app reads.
    private struct Release: Decodable {
        let tagName: String
        let htmlURL: URL

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlURL = "html_url"
        }

        init(data: Data) throws {
            self = try JSONDecoder().decode(Release.self, from: data)
        }
    }
}
