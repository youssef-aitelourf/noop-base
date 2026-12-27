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
                NoopCoachTrendCard(series: series)
            case .figures(let readings):
                NoopCoachFiguresCard(readings: readings)
            case let .macros(eaten, targets):
                NoopCoachMacrosCard(eaten: eaten, targets: targets)
            case let .plan(title, steps):
                NoopCoachPlanCard(title: title, steps: steps)
            }
        }
    }
}
#endif