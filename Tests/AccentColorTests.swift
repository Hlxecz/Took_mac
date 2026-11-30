import XCTest
@testable import TookCore

final class AccentColorTests: XCTestCase {
    func testCustomRGBAndInvalidInput() {
        let color = AccentColor(hex: "23aBcD")!
        XCTAssertEqual(color.hex, "#23ABCD")
        XCTAssertEqual(color.red, 35.0 / 255)
        XCTAssertEqual(color.green, 171.0 / 255)
        XCTAssertEqual(color.blue, 205.0 / 255)
        for value in ["", "#FFF", "#12345678", "#GGGGGG", "-12345", "１２３４５６"] { XCTAssertNil(AccentColor(hex: value)) }
    }

    func testColorPersistsSeparatelyFromPlansAndInvalidFileFallsBack() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = TaskRepository(fileURL: folder.appendingPathComponent("tasks.json"))
        _ = try repository.transaction { try $0.add(title: "남겨 둘 계획") }
        let previous = try Data(contentsOf: repository.fileURL)
        let url = folder.appendingPathComponent("accent.json")
        XCTAssertEqual(AccentColor.load(from: url), .coral)
        let custom = AccentColor(hex: "#2357CF")!
        try custom.save(to: url)
        XCTAssertEqual(AccentColor.load(from: url), custom)
        XCTAssertEqual(try Data(contentsOf: repository.fileURL), previous)
        try Data("\"#INVALID\"".utf8).write(to: url)
        XCTAssertEqual(AccentColor.load(from: url), .coral)
        try AccentColor.coral.save(to: url)
        XCTAssertEqual(AccentColor.load(from: url), .coral)
    }
}
