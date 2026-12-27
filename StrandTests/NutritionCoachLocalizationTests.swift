import Foundation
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
        let allowedPrefixes = [
            "nutritionLabel(", "nutritionText(", "nutritionFormatted(", "nutritionFormatString(",
            "coachLabel(", "coachText(", "coachFormatted(", "accountText(",
        ]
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

    func testCatalogEnglishDiffersFromFrenchKeys() throws {
        struct Catalog: Decodable {
            struct Strings: Decodable {
                struct Entry: Decodable {
                    struct Localization: Decodable {
                        struct Unit: Decodable { var value: String }
                        var stringUnit: Unit?
                    }
                    var localizations: [String: Localization]?
                }
                let entries: [String: Entry]
                init(from decoder: Decoder) throws {
                    let container = try decoder.singleValueContainer()
                    entries = try container.decode([String: Entry].self)
                }
            }
            var sourceLanguage: String
            var strings: Strings
        }

        let catalogs = [
            ("Nutrition", repoRoot.appending(path: "StrandiOS/Nutrition/Nutrition.xcstrings")),
            ("Coach", repoRoot.appending(path: "StrandiOS/Coach/Coach.xcstrings")),
        ]
        var problems: [String] = []
        for (name, url) in catalogs {
            let data = try Data(contentsOf: url)
            let catalog = try JSONDecoder().decode(Catalog.self, from: data)
            XCTAssertEqual(catalog.sourceLanguage, "fr", "\(name) catalog should use French as source language")
            for (key, entry) in catalog.strings.entries {
                guard let en = entry.localizations?["en"]?.stringUnit?.value else {
                    problems.append("\(name): missing English for “\(key)”")
                    continue
                }
                guard en == key else { continue }
                if Self.looksFrench(key) {
                    problems.append("\(name): English copy equals French key for “\(key)”")
                }
            }
        }
        XCTAssertEqual(problems, [], problems.joined(separator: "\n"))
    }

    private static func looksFrench(_ value: String) -> Bool {
        if value.rangeOfCharacter(from: CharacterSet(charactersIn: "àâäéèêëïîôùûüçœ")) != nil {
            return true
        }
        let hints = [
            "Ajouter", "Connecte", "réglages", "séance", "repas", "jours", "Impossible", "Tu ", "ton ", "ta ",
            "dépensées", "au-dessus", "restantes", "aliments", "Pèse", "Enregistré", "Étape", "Moyenne",
        ]
        return hints.contains { value.localizedCaseInsensitiveContains($0) }
    }
}