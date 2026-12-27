import SwiftUI

/// Coach UI strings live in `Coach.xcstrings` (French and English), separate from the main catalog.
func coachText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Coach")
}

func coachLabel(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: "Coach")
}