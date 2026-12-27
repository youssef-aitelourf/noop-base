import NoopCore
import SwiftUI

/// The words the views put on the content of a card.
extension HomeCardContent {
    /// "Moyenne des 7 jours : 64 %". It says which days it is made of.
    func averageText(_ format: (Double) -> String) -> String? {
        guard let average else { return nil }
        let value = format(average)
        switch card {
        case .sleep, .night: return nutritionText( "Moyenne sur \(averagedDays) nuits : \(value)")
        case .meals, .macros: return nutritionText( "Moyenne sur \(averagedDays) jours notés : \(value)")
        default:
            if averageLeavesOutToday { return nutritionText( "Moyenne des jours terminés : \(value)") }
            return averagedDays == size.days
                ? nutritionText( "Moyenne des \(averagedDays) jours : \(value)")
                : nutritionText( "Moyenne des \(averagedDays) jours mesurés : \(value)")
        }
    }

    /// The chart, for VoiceOver: the known days and their values.
    func spokenDays(_ format: (Double) -> String) -> String? {
        let known = days.compactMap { day in
            day.value.map { "\(DayKey.format(day.date, .dateTime.weekday(.wide))) \(format($0))" }
        }
        guard !known.isEmpty else { return nil }
        let list = known.joined(separator: ", ")
        return card == .sleep || card == .night
            ? nutritionText( "\(days.count) dernières nuits : \(list)")
            : nutritionText( "\(days.count) derniers jours : \(list)")
    }

    var hasDays: Bool { days.contains { $0.value != nil } }
}

/// The line under a figure or a chart.
struct CardNote: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(verbatim: text)
            .font(.footnote)
            .monospacedDigit()
            .foregroundStyle(NoopTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// The chart of a small card: alone on its row, the card is stretched but its few days stay together.
    func smallChart(_ size: HomeCardSize) -> some View {
        frame(maxWidth: size == .small ? 180 : .infinity, alignment: .leading)
    }
}
