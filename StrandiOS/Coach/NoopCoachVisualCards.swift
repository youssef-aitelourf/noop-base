#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachTrendCard: View {
    let series: [CoachVisual.Series]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(series.enumerated()), id: \.offset) { index, item in
                if index > 0 { Divider() }
                let style = item.metric.trendStyle(points: item.points)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.metric.displayTitle)
                        .font(StrandFont.subhead.weight(.semibold))
                    NutritionTrendChart(points: item.points, series: style, isCompact: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NoopCoachFiguresCard: View {
    let readings: [CoachVisual.Reading]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(readings.enumerated()), id: \.offset) { _, reading in
                HStack {
                    Text(reading.metric.displayTitle)
                        .foregroundStyle(StrandPalette.textPrimary)
                    Spacer()
                    Text(reading.metric.displayFormat(reading.value))
                        .monospacedDigit()
                        .foregroundStyle(StrandPalette.textSecondary)
                }
                .font(StrandFont.subhead)
            }
        }
    }
}

struct NoopCoachMacrosCard: View {
    let eaten: Nutrients
    let targets: MacroTargets?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            coachLabel("Macros")
                .font(StrandFont.subhead.weight(.semibold))
            coachFormatted("kcal %@", NutritionFigure.text(eaten.kcal, grouping: false))
                .font(StrandFont.subhead)
            if let targets {
                coachFormatted(
                    "Objectif P/C/L : %lld/%lld/%lld g",
                    Int(targets.protein), Int(targets.netCarbs), Int(targets.fat)
                )
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
            }
        }
    }
}

struct NoopCoachPlanCard: View {
    let title: String
    let steps: [CoachPlanStep]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(StrandFont.headline)
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                coachFormatted("%lld. %@ — %@", index + 1, step.label, step.detail)
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
            }
        }
    }
}
#endif