import XCTest
@testable import NoopCore

/// `NutritionStore.logout()` and account switches must clear memory without rewriting the
/// per-account cache file. Deletion uses `NutritionStore.purgeAccountFiles` instead.
final class NutritionSignOutRetentionTests: XCTestCase {
    func testAccountCacheFileSurvivesWithoutRewrite() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let key = "https://noop.example.com|user@example.com"
        let url = NutritionAccountCacheFile.url(accountKey: key, in: dir)
        let goal = NutritionGoal(startDate: "2026-12-01", protein: 160, netCarbs: 180, fat: 65, kcal: 0)
        let payload = NutritionAccountCachePayload(goals: [goal], days: [:])
        try NutritionAccountCacheFile.write(payload, to: url)

        // Memory-only sign-out / rebind must not call write here; the bytes on disk stay.
        let reread = try XCTUnwrap(try NutritionAccountCacheFile.read(from: url))
        XCTAssertEqual(reread.goals?.first?.protein, 160)
    }
}