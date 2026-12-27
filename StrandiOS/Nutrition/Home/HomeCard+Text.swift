import NoopCore

extension HomeCard {
    var title: String {
        switch self {
        case .meals: nutritionText("Meals")
        case .macros: nutritionText( "Macros")
        case .calories: nutritionText( "Calories dépensées")
        default: rawValue.capitalized
        }
    }

    var symbol: String {
        switch self {
        case .meals: "fork.knife"
        case .macros: "chart.bar.fill"
        case .calories: "flame.fill"
        default: "circle"
        }
    }

    var tint: Tint {
        switch self {
        case .meals, .macros: NoopTheme.Tints.breakfast
        case .calories: NoopTheme.Tints.activity
        default: NoopTheme.Tints.neutral
        }
    }
}