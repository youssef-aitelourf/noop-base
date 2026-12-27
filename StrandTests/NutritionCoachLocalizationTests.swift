import XCTest

/// Nutrition and coach screens must resolve copy from their own catalogs, not hardcoded `Text("…")`.
final class NutritionCoachLocalizationTests: XCTestCase {
    private let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()

    private func swiftSources(under relative: String) -> [URL] {
        let base = repoRoot.appending(path: relative)
        guard let enumerator = FileManager.default.enumerator(
            at: base, includingPropertiesForKeys: nil
        ) else { return [] }
        return (enumerator.compactMap { $0 as? URL }).filter { $0.pathExtension == "swift" }
    }

    func testNutritionAndCoachAvoidBareTextLiterals() throws {
        let allowedPrefixes = ["nutritionLabel(", "nutritionText(", "coachLabel(", "coachText(", "accountText("]
        var violations: [String] = []
        for folder in ["StrandiOS/Nutrition", "StrandiOS/Coach"] {
            for url in swiftSources(under: folder) {
                let text = try String(contentsOf: url, encoding: .utf8)
                for raw in text.split(separator: "\n", omittingEmptySubsequences: false) {
                    let line = String(raw)
                    guard line.contains("Text("), !line.contains("tableName:") else { continue }
                    if allowedPrefixes.contains(where: { line.contains($0) }) { continue }
                    if line.contains("Text(verbatim:") { continue }
                    if line.contains("Text(\"http") { continue }
                    if let range = line.range(of: #"Text\(\s*""#, options: .regularExpression) {
                        let rel = url.path.replacingOccurrences(of: repoRoot.path + "/", with: "")
                        violations.append("\(rel): \(line[range.lowerBound...].prefix(60))")
                    }
                }
            }
        }
        XCTAssertEqual(violations, [], violations.joined(separator: "\n"))
    }
}