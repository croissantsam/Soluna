import XCTest
@testable import Soluna

final class NotchGeometryTests: XCTestCase {
    func testPanelIsCentredBelowTheMenuBar() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 958) // 24 pt menu bar
        let size = CGSize(width: 244, height: 38)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertEqual(frame.midX, screen.midX, accuracy: 0.5)
        XCTAssertEqual(frame.size, size)
        XCTAssertLessThanOrEqual(frame.maxY, visible.maxY)
        XCTAssertEqual(frame.maxY, visible.maxY - NotchGeometry.gap, accuracy: 0.5)
        XCTAssertGreaterThan(frame.minY, 0)
    }

    func testPanelIsDockedToTheNotchAndFollowsItsCentre() {
        let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
        let visible = CGRect(x: 0, y: 0, width: 1710, height: 1073.5) // 33.5 pt notch band
        let notch = CGRect(x: 762.5, y: 1073.5, width: 185, height: 33.5)
        let size = CGSize(width: 400, height: 33.5 + 588)

        let frame = NotchGeometry.anchorFrame(
            for: size,
            screenFrame: screen,
            visibleFrame: visible,
            notch: notch
        )

        XCTAssertEqual(frame.maxY, screen.maxY, accuracy: 0.5) // starts at the screen top
        XCTAssertEqual(frame.midX, notch.midX, accuracy: 0.5)
        XCTAssertEqual(frame.size, size)
    }

    func testCollapsedWindowCoversTheNotchAndTheSymbol() {
        let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
        let notch = CGRect(x: 762.5, y: 1073.5, width: 185, height: 33.5)
        let size = CGSize(width: 185 + 6 + 30, height: 33.5)

        let frame = NotchGeometry.collapsedFrame(for: size, notch: notch, screenFrame: screen)

        XCTAssertEqual(frame.minX, notch.minX, accuracy: 0.5) // starts at the notch
        XCTAssertEqual(frame.maxX, notch.maxX + 36, accuracy: 0.5) // ends past the symbol
        XCTAssertEqual(frame.maxY, notch.maxY, accuracy: 0.5) // same band as the notch
        XCTAssertEqual(frame.height, notch.height, accuracy: 0.5)
    }

    func testCollapsedWindowStaysOnScreenWhenTheNotchIsNearTheEdge() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 700)
        let notch = CGRect(x: 900, y: 666.5, width: 90, height: 33.5)
        let size = CGSize(width: 90 + 6 + 30, height: 33.5)

        let frame = NotchGeometry.collapsedFrame(for: size, notch: notch, screenFrame: screen)

        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
        XCTAssertEqual(frame.width, size.width, accuracy: 0.5)
    }

    func testPanelStaysInsideASmallScreen() {
        let screen = CGRect(x: 0, y: 0, width: 1024, height: 640)
        let visible = CGRect(x: 0, y: 0, width: 1024, height: 610)
        let size = CGSize(width: 400, height: 588)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX)
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
        XCTAssertGreaterThanOrEqual(frame.minY, screen.minY)
        XCTAssertLessThanOrEqual(frame.maxY, visible.maxY)
    }

    func testPanelFollowsAnOffsetExternalDisplay() {
        let screen = CGRect(x: 1512, y: 200, width: 1920, height: 1080)
        let visible = CGRect(x: 1512, y: 200, width: 1920, height: 1055)
        let size = CGSize(width: 244, height: 38)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertEqual(frame.midX, screen.midX, accuracy: 0.5)
        XCTAssertEqual(frame.maxY, visible.maxY - NotchGeometry.gap, accuracy: 0.5)
    }
}
