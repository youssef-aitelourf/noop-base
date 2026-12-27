import NoopCore
import SwiftUI

/// Every value of a series, however far back the chart goes. Built once per body: it holds the lookups.
struct TrendHistory {
    /// The oldest day with a value: the chart does not go back beyond its period.
    var first: String?
    var value: (String) -> Double? = { _ in nil }
}

/// The period on screen, with its bars computed once for the chart, the caption, the table and the voice.
struct TrendWindow {
    let grouping: TrendPeriod.Grouping
    let bars: [TrendBar]
    let points: [TrendPoint]
    /// The series as this period draws it.
    let series: TrendSeriesStyle

    init(_ browse: TrendBrowse, series: TrendSeriesStyle, history: TrendHistory) {
        grouping = browse.period.grouping
        bars = TrendBar.bars(
            browse.period, ending: browse.end, summed: series.summed, leavingOut: series.unfinishedDay,
            value: history.value
        )
        points = bars.map(\.point)
        var series = series
        if grouping != .day {
            // A state is that of one day, and the unfinished one is already out of its bar.
            series.state = { _ in nil }
            series.unfinishedDay = nil
        }
        self.series = series
    }

    /// Per day with a value, over the whole period.
    var average: Double? {
        let days = bars.reduce(0) { $0 + $1.measuredDays }
        return days > 0 ? bars.reduce(0) { $0 + $1.total } / Double(days) : nil
    }

    func bar(_ key: String) -> TrendBar? {
        bars.first { $0.span.end == key }
    }

    /// The selection of the chart: the point of the bar that holds the selected day.
    static func selection(_ browse: Binding<TrendBrowse>) -> Binding<String> {
        Binding(get: { browse.wrappedValue.barKey }, set: { browse.wrappedValue.selected = $0 })
    }
}

extension TrendPeriod {
    var shortName: String {
        switch self {
        case .week: nutritionFormatString("%lld j", 7)
        case .fortnight: nutritionFormatString("%lld j", 14)
        case .month: nutritionFormatString("%lld j", 30)
        case .quarter: nutritionFormatString("%lld m", 3)
        case .halfYear: nutritionFormatString("%lld m", 6)
        case .year: nutritionText( "1 an")
        }
    }

    var spokenName: String {
        switch self {
        case .week: nutritionFormatString("%lld jours", 7)
        case .fortnight: nutritionFormatString("%lld jours", 14)
        case .month: nutritionFormatString("%lld jours", 30)
        case .quarter: nutritionFormatString("%lld mois", 3)
        case .halfYear: nutritionFormatString("%lld mois", 6)
        case .year: nutritionFormatString("%lld an", 1)
        }
    }
}

extension TrendPeriod.Grouping {
    /// What the point ending on `end` stands for: its day, its week or its month.
    func name(_ end: String) -> String {
        switch self {
        case .day: DayKey.long(end)
        case .week: DayKey.range(span(ending: end))
        case .month: DayKey.format(end, .dateTime.month(.wide).year())
        }
    }

    var axisTitle: String {
        switch self {
        case .day: nutritionText( "Jour")
        case .week: nutritionText( "Semaine")
        case .month: nutritionText( "Mois")
        }
    }
}
