#if os(iOS)
import NoopCore
import SwiftUI

extension CoachMetric {
    var displayTitle: String {
        switch self {
        case .recovery: VitalsMetric.recovery.title
        case .strain: VitalsMetric.strain.title
        case .sleep: VitalsMetric.sleep.title
        case .hrv: VitalsTile.hrv.title
        case .rhr: VitalsTile.rhr.title
        case .spo2: VitalsTile.spo2.title
        case .respiratory: VitalsTile.respiratory.title
        case .steps: VitalsTile.steps.title
        case .weight: VitalsTile.weight.title
        case .skinTemperature: VitalsTile.skinTemp.title
        case .burned: String(localized: "Calories dépensées")
        case .eaten: String(localized: "Calories notées")
        case .protein: Macro.protein.title
        case .fat: Macro.fat.title
        case .netCarbs: Macro.netCarbs.title
        }
    }

    func displayFormat(_ value: Double) -> String {
        switch self {
        case .recovery: VitalsMetric.recovery.format(value)
        case .strain: VitalsMetric.strain.format(value)
        case .sleep: VitalsMetric.sleep.format(value)
        case .hrv: VitalsTile.hrv.format(value)
        case .rhr: VitalsTile.rhr.format(value)
        case .spo2: VitalsTile.spo2.format(value)
        case .respiratory: VitalsTile.respiratory.format(value)
        case .steps: VitalsTile.steps.format(value)
        case .weight: VitalsTile.weight.format(value)
        case .skinTemperature: VitalsTile.skinTemp.format(value)
        case .burned: value.wholeKcalText
        case .eaten: value.wholeKcalText
        case .protein, .fat, .netCarbs: value.gramsText
        }
    }

    func trendStyle(points: [TrendPoint]) -> TrendSeriesStyle {
        let color: Color = switch self {
        case .recovery: NoopTheme.recoveryGreen
        case .strain: NoopTheme.strainCyan
        case .sleep: NoopTheme.sleepLavender
        default: NoopTheme.textPrimary
        }
        return TrendSeriesStyle(
            title: displayTitle,
            color: color,
            format: displayFormat,
            barText: { $0.appFormatted(decimals: 0) },
            startsAtZero: self == .steps || self == .burned || self == .eaten || macro != nil,
            keepsEmptyDays: true,
            history: { TrendHistory() }
        )
    }

    private var macro: Macro? {
        switch self {
        case .protein: .protein
        case .netCarbs: .netCarbs
        case .fat: .fat
        default: nil
        }
    }
}
#endif