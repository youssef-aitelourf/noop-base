import SwiftUI

/// Nutrition UI strings live in `Nutrition.xcstrings` (French and English), separate from the main catalog.
func nutritionText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Nutrition")
}

func nutritionLabel(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: "Nutrition")
}

func nutritionFormatted(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> Text {
    let pattern = nutritionText(key)
    return Text(String(format: pattern, locale: AppLocale.current, arguments: arguments))
}

func nutritionFormatted(_ key: String.LocalizationValue, argument: String) -> Text {
    nutritionFormatted(key, argument as CVarArg)
}

func nutritionFormatString(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> String {
    String(format: nutritionText(key), locale: AppLocale.current, arguments: arguments)
}