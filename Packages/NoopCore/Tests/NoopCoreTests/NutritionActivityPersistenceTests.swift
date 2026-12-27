import XCTest
@testable import NoopCore

/// Mirrors iOS `NutritionActivityPersistence` load rules without importing the app target.
final class NutritionActivityPersistenceTests: XCTestCase {
    private struct Saved: Codable {
        var sessions: [ManualSession]?
        var weights: [WeightEntry]?
    }

    func testCorruptActivityFileIsNotTreatedAsEmpty() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("activity.json")
        try Data("{not-json".utf8).write(to: url)

        let read = StoredFile.read(at: url) { try JSONDecoder().decode(Saved.self, from: $0) }
        XCTAssertTrue(read.isCorrupt)
        XCTAssertNil(read.value)
    }

    func testOptionalFieldsDecodePartialSnapshot() throws {
        let json = """
        {"weights":[{"date":"2026-01-01","kilograms":75}]}
        """
        let saved = try JSONDecoder().decode(Saved.self, from: Data(json.utf8))
        XCTAssertEqual(saved.weights?.count, 1)
        XCTAssertNil(saved.sessions)
    }
}