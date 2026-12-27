import NoopCore
import SwiftUI

/// A value split for detail headers: the number, then its unit.
struct Figure {
    let number: String
    var unit: String?

    var text: String { unit.map { "\(number) \($0)" } ?? number }
}

extension VitalsTile {
    func figure(_ value: Double) -> Figure {
        switch self {
        case .calories, .steps: Figure(number: value.appFormatted(decimals: 0))
        case .skinTemp: Figure(number: value.appFormatted(decimals: 1), unit: "°C")
        case .weight: Figure(number: value.appFormatted(decimals: 1), unit: "kg")
        case .hrv: Figure(number: value.appFormatted(decimals: 0), unit: "ms")
        case .rhr: Figure(number: value.appFormatted(decimals: 0), unit: "bpm")
        case .spo2: Figure(number: value.appFormatted(decimals: 0), unit: "%")
        case .respiratory: Figure(number: value.appFormatted(decimals: 1), unit: "/min")
        }
    }
}