import SwiftUI

/// Nutrition UI strings live in `Nutrition.xcstrings` (French and English), separate from the main catalog.
func nutritionText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Nutrition")
}

func nutritionLabel(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: "Nutrition")
}