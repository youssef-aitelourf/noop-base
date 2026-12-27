#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachVisualView: View {
    let visual: CoachVisual
    let date: Date

    var body: some View {
        StrandCard(padding: 12) {
            switch visual {
            case .trend(let series):
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(series.enumerated()), id: \.offset) { _, item in
                        Text(item.metric.rawValue.capitalized)
                            .font(StrandFont.subhead.weight(.semibold))
                        Text(item.points.map { point in
                            let value = point.value.map { NutritionFigure.text($0, grouping: false) } ?? "—"
                            return "\(point.date): \(value)"
                        }.joined(separator: " · "))
                            .font(StrandFont.footnote.monospacedDigit())
                            .foregroundStyle(StrandPalette.textSecondary)
                    }
                }
            case .figures(let readings):
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(readings.enumerated()), id: \.offset) { _, r in
                        HStack {
                            Text(r.metric.rawValue.capitalized)
                            Spacer()
                            Text(NutritionFigure.text(r.value, grouping: false))
                                .monospacedDigit()
                        }
                        .font(StrandFont.subhead)
                    }
                }
            case let .macros(eaten, targets):
                VStack(alignment: .leading, spacing: 4) {
                    Text("Macros")
                        .font(StrandFont.subhead.weight(.semibold))
                    Text("kcal \(NutritionFigure.text(eaten.kcal, grouping: false))")
                    if let targets {
                        Text("Objectif P/C/L : \(Int(targets.protein))/\(Int(targets.netCarbs))/\(Int(targets.fat)) g")
                            .font(StrandFont.footnote)
                    }
                }
            case let .plan(title, steps):
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(StrandFont.headline)
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step.label) — \(step.detail)")
                            .font(StrandFont.footnote)
                    }
                }
            }
        }
    }
}
#endif