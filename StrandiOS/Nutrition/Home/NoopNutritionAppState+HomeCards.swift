import Foundation
import NoopCore

/// Home card figures for nutrition only. NOOP recovery/strain cards stay in `StrandDesign`.
extension NoopNutritionAppState: HomeCardSource {
    var today: String { LocalDay.today }

    func cardFigure(_ card: HomeCard, on date: String) -> Double? {
        switch card {
        case .meals: nutrition.eaten(on: date)?.kcal
        case .macros: nutrition.eaten(on: date)?.protein
        case .calories: tileValue(.calories, on: date)
        default: nil
        }
    }

    func cardDays(_ card: HomeCard, count: Int, ending date: String) -> [TrendPoint] {
        switch card {
        case .meals: TrendSeries.points(ending: date, count: count) { self.nutrition.eaten(on: $0)?.kcal }
        case .macros: TrendSeries.points(ending: date, count: count) { self.nutrition.eaten(on: $0)?.protein }
        case .calories: TrendSeries.points(ending: date, count: count) { self.tileValue(.calories, on: $0) }
        default: []
        }
    }

    func cardGoal(_ card: HomeCard, on date: String) -> Double? {
        switch card {
        case .meals: nutrition.shownGoal(on: date)?.kcal
        case .macros: nutrition.shownGoal(on: date)?.protein
        default: nil
        }
    }

    func cardUsual(_ card: HomeCard, ending date: String) -> ClosedRange<Double>? { nil }

    func cardTarget(_ card: HomeCard, on date: String) -> ClosedRange<Double>? { nil }

    func cardShare(_ card: HomeCard, on date: String) -> Double? { nil }

    func cardMeasuredOn(_ card: HomeCard, on date: String) -> String? {
        card == .weight ? weights.last { $0.date <= date }?.date : nil
    }

    func cardParts(_ card: HomeCard, on date: String) -> [HomeCardContent.Part] {
        switch card {
        case .meals, .macros:
            let eaten = nutrition.eaten(on: date)
            let targets = nutrition.shownGoal(on: date)?.targets
            return Macro.allCases.map { macro in
                .init(macro.kind, value: eaten.map { macro.grams(in: $0) }, goal: targets.map { macro.grams(in: $0) })
            }
        default:
            return []
        }
    }
}

extension Macro {
    var kind: HomeCardContent.Part.Kind {
        switch self {
        case .protein: .protein
        case .netCarbs: .netCarbs
        case .fat: .fat
        }
    }
}