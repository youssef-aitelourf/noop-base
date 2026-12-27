import SwiftUI

/// Coach UI strings live in `Coach.xcstrings` (French and English), separate from the main catalog.
func coachText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Coach")
}

func coachLabel(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: "Coach")
}

func coachFormatted(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> Text {
    let pattern = coachText(key)
    return Text(String(format: pattern, locale: AppLocale.current, arguments: arguments))
}

func coachFormatString(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> String {
    String(format: coachText(key), locale: AppLocale.current, arguments: arguments)
}