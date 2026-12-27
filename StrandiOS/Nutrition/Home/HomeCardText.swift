import NoopCore
import SwiftUI

/// The words the views put on the content of a card.
extension HomeCardContent {
    /// "Moyenne des 7 jours : 64 %". It says which days it is made of.
    func averageText(_ format: (Double) -> String) -> String? {
        guard let average else { return nil }
        let value = format(average)
        switch card {
        case .sleep, .night: return nutritionFormatString("Moyenne sur %lld nuits : %@", averagedDays, value)
        case .meals, .macros: return nutritionFormatString("Moyenne sur %lld jours notés : %@", averagedDays, value)
        default:
            if averageLeavesOutToday { return nutritionFormatString("Moyenne des jours terminés : %@", value) }
            return averagedDays == size.days
                ? nutritionFormatString("Moyenne des %lld jours : %@", averagedDays, value)
                : nutritionFormatString("Moyenne des %lld jours mesurés : %@", averagedDays, value)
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
            ? nutritionFormatString("%lld dernières nuits : %@", days.count, list)
            : nutritionFormatString("%lld derniers jours : %@", days.count, list)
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
