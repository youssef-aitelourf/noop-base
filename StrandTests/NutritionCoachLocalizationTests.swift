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
            "coachLabel(", "coachText(", "coachFormatted(", "coachFormatString(", "accountText(",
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
                    if line.contains("Text(p.displayName)") { continue }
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
                problems += Self.englishProblems(catalog: name, frenchKey: key, english: en)
            }
        }
        XCTAssertEqual(problems, [], problems.joined(separator: "\n"))
    }

    private static func placeholders(_ value: String) -> [String] {
        let pattern = #/%[@lld]+%/#
        var result: [String] = []
        var index = value.startIndex
        while index < value.endIndex {
            guard value[index] == "%" else {
                index = value.index(after: index)
                continue
            }
            var end = value.index(after: index)
            if end < value.endIndex, value[end] == "@" {
                end = value.index(after: end)
            } else {
                while end < value.endIndex, value[end].isNumber || value[end].isLetter {
                    end = value.index(after: end)
                }
            }
            result.append(String(value[index ..< end]))
            index = end
        }
        return result
    }

    private static func englishProblems(catalog: String, frenchKey: String, english: String) -> [String] {
        var problems: [String] = []
        if english.contains("\r") || english.contains("\n") {
            problems.append("\(catalog): control character in English for “\(frenchKey)”")
        }
        if placeholders(frenchKey) != placeholders(english) {
            problems.append(
                "\(catalog): placeholder mismatch for “\(frenchKey)” → “\(english)” " +
                "(\(placeholders(frenchKey)) vs \(placeholders(english)))"
            )
        }
        if english == frenchKey, looksFrench(frenchKey) {
            problems.append("\(catalog): English equals French key for “\(frenchKey)”")
        }
        if englishResidualFrench(english) {
            problems.append("\(catalog): English still contains French for “\(frenchKey)” → “\(english)”")
        }
        if looksTruncated(frenchKey: frenchKey, english: english) {
            problems.append("\(catalog): English looks truncated for “\(frenchKey)” → “\(english)”")
        }
        return problems
    }

    private static func englishResidualFrench(_ value: String) -> Bool {
        if value.rangeOfCharacter(from: CharacterSet(charactersIn: "àâäéèêëïîôùûüçœ")) != nil {
            return true
        }
        let lower = value.lowercased()
        let tokens = [
            " de ", " des ", " du ", " la ", " le ", " les ", " un ", " une ", " aux ",
            "lipides", "glucides", "protéines", " jours", "nuits", "moyenne des", "annuler la",
            "aliments", "séance", "réglages", "ajouter ", " mon ", " ta ", " ton ", " tes ", " tu ",
        ]
        return tokens.contains { lower.contains($0) }
    }

    private static func looksTruncated(frenchKey: String, english: String) -> Bool {
        let frPH = placeholders(frenchKey)
        guard !frPH.isEmpty else { return false }
        return frPH.contains { !english.contains($0) }
    }

    private static func looksFrench(_ value: String) -> Bool {
        if value.rangeOfCharacter(from: CharacterSet(charactersIn: "àâäéèêëïîôùûüçœ")) != nil {
            return true
        }
        let hints = [
            "Ajouter", "Connecte", "réglages", "séance", "repas", "jours", "Impossible", "Tu ", " ton ", " ta ", " tes ",
            "dépensées", "au-dessus", "restantes", "aliments", "Pèse", "Enregistré", "Étape", "Moyenne",
        ]
        return hints.contains { value.localizedCaseInsensitiveContains($0) }
    }
}