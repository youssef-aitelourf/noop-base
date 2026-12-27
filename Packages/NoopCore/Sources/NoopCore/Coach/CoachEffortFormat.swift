import Foundation

/// NOOP stores cardiovascular load on a 0–100 effort scale. Coach copy and visuals use that scale everywhere.
public enum CoachEffortFormat {
    public static let scaleMax = 100.0

    public static func format(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    public static func withScale(_ value: Double) -> String {
        "\(format(value)) / \(Int(scaleMax))"
    }

    /// Converts a legacy 0–21 WHOOP-style target band to 0–100 for prompts and telemetry.
    public static func fromWhoopScale(_ value: Double) -> Double {
        (value * scaleMax / 21.0 * 10).rounded() / 10
    }

    /// Scan coach-facing text for forbidden 0–21 strain copy.
    public static func containsLegacyStrainScale(_ text: String) -> Bool {
        text.contains("/ 21") || text.localizedCaseInsensitiveContains("strain :") && text.contains("/ 21")
    }
}