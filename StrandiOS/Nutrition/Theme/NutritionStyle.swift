import NoopCore
import SwiftUI

extension Meal {
    var title: String {
        switch self {
        case .breakfast: nutritionText( "Petit-déjeuner")
        case .lunch: nutritionText( "Déjeuner")
        case .dinner: nutritionText( "Dîner")
        case .snack: nutritionText( "Snacks")
        }
    }

    var tint: Tint {
        switch self {
        case .breakfast: NoopTheme.Tints.breakfast
        case .lunch: NoopTheme.Tints.lunch
        case .dinner: NoopTheme.Tints.dinner
        case .snack: NoopTheme.Tints.snack
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.fill"
        case .snack: "carrot.fill"
        }
    }
}

/// The three macros, always in this order and in these colors.
enum Macro: CaseIterable, Identifiable {
    case protein, netCarbs, fat

    var id: Self { self }

    var title: String {
        switch self {
        case .protein: nutritionText( "Protéines")
        case .netCarbs: nutritionText( "Glucides nets")
        case .fat: nutritionText( "Lipides")
        }
    }

    var color: Color {
        switch self {
        case .protein: NoopTheme.protein
        case .netCarbs: NoopTheme.carbs
        case .fat: NoopTheme.fat
        }
    }

    /// For bars, segments and dots.
    var fillColor: Color { color }

    /// One letter, for `MacroBadge`.
    var letter: String {
        switch self {
        case .protein: nutritionText( "P")
        case .netCarbs: nutritionText( "G")
        case .fat: nutritionText( "L")
        }
    }

    var kcalPerGram: Double { self == .fat ? 9 : 4 }

    func grams(in nutrients: Nutrients) -> Double {
        switch self {
        case .protein: nutrients.protein
        case .netCarbs: nutrients.netCarbs
        case .fat: nutrients.fat
        }
    }

    func grams(in targets: MacroTargets) -> Double {
        switch self {
        case .protein: targets.protein
        case .netCarbs: targets.netCarbs
        case .fat: targets.fat
        }
    }

    func share(in shares: MacroShares) -> Int {
        switch self {
        case .protein: shares.protein
        case .netCarbs: shares.netCarbs
        case .fat: shares.fat
        }
    }
}

extension Double {
    /// Eaten calories: "66,2 kcal", "336 kcal".
    var kcalText: String { "\(NutritionFigure.text(self))\u{00A0}kcal" }

    /// Calories burned and goals: "1 240 kcal".
    var wholeKcalText: String { "\(appFormatted(decimals: 0))\u{00A0}kcal" }

    /// "7,5 g", without a useless zero: "30 g".
    var gramsText: String { "\(NutritionFigure.text(self))\u{00A0}g" }
}

extension FoodOrigin {
    var title: String {
        switch self {
        case .ciqual: nutritionText( "Ciqual (Anses)")
        case .off: nutritionText( "Open Food Facts")
        case .custom: nutritionText( "Ajouté par toi")
        }
    }
}
