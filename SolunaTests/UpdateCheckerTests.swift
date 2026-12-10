import XCTest
@testable import Soluna

final class AppVersionTests: XCTestCase {
    func testComparesNumberByNumber() {
        XCTAssertLessThan(AppVersion("1.0.4")!, AppVersion("1.0.10")!)
        XCTAssertLessThan(AppVersion("1.9")!, AppVersion("1.10")!)
        XCTAssertEqual(AppVersion("1.0"), AppVersion("1.0.0"))
        XCTAssertEqual(AppVersion("v1.0.4"), AppVersion("1.0.4"))
    }

    func testRejectsTextWithoutNumbers() {
        XCTAssertNil(AppVersion("latest"))
        XCTAssertNil(AppVersion(""))
        XCTAssertNil(AppVersion("1.x"))
    }
}

final class UpdateCheckerTests: XCTestCase {
    private func checker(current: String, tag: String) -> UpdateChecker {
        UpdateChecker(currentVersion: current) {
            let json = """
            {"tag_name": "\(tag)", "html_url": "https://github.com/croissantsam/Soluna/releases/tag/\(tag)"}
            """
            return Data(json.utf8)
        }
    }

    func testNewerReleaseIsOffered() async {
        let result = await checker(current: "1.0.4", tag: "v1.0.5").check()
        guard case .available(let latest, let url) = result else {
            return XCTFail("Expected an available update, got \(result)")
        }
        XCTAssertEqual(latest, "1.0.5")
        XCTAssertEqual(url.absoluteString, "https://github.com/croissantsam/Soluna/releases/tag/v1.0.5")
    }

    func testSameReleaseIsUpToDate() async {
        let result = await checker(current: "1.0.4", tag: "v1.0.4").check()
        XCTAssertEqual(result, .upToDate(latest: "1.0.4"))
    }

    func testOlderReleaseIsNotOffered() async {
        let result = await checker(current: "1.0.5", tag: "v1.0.4").check()
        XCTAssertEqual(result, .upToDate(latest: "1.0.4"))
    }

    func testUnreadableAnswerFails() async {
        let checker = UpdateChecker(currentVersion: "1.0.4") { Data("not json".utf8) }
        let result = await checker.check()
        XCTAssertEqual(result, .failed)
    }

    func testNetworkErrorFails() async {
        let checker = UpdateChecker(currentVersion: "1.0.4") { throw URLError(.notConnectedToInternet) }
        let result = await checker.check()
        XCTAssertEqual(result, .failed)
    }
}
