import NoopCore
import SwiftUI

/// Where a score stands, always said with a shape and a word, never a color alone.
struct VitalsState {
    enum Level {
        case high, middle, low

        var symbol: String {
            switch self {
            case .high: "arrowtriangle.up.fill"
            case .middle: "diamond.fill"
            case .low: "arrowtriangle.down.fill"
            }
        }
    }

    let level: Level
    let word: String
    let color: Color

    static func recovery(_ zone: RecoveryZone) -> VitalsState {
        let color = NoopTheme.recoveryColor(for: zone)
        return switch zone {
        case .green: VitalsState(level: .high, word: nutritionText( "Haute"), color: color)
        case .yellow: VitalsState(level: .middle, word: nutritionText( "Moyenne"), color: color)
        case .red: VitalsState(level: .low, word: nutritionText( "Basse"), color: color)
        }
    }

    /// Ink: under or over a target is neither good nor bad.
    static func strain(_ value: Double, target: StrainTarget) -> VitalsState {
        strain(value, target: target.min ... target.max)
    }

    static func strain(_ value: Double, target: ClosedRange<Double>) -> VitalsState {
        let color = NoopTheme.textPrimary
        return if value < target.lowerBound {
            VitalsState(level: .low, word: nutritionText( "Sous la cible"), color: color)
        } else if value > target.upperBound {
            VitalsState(level: .high, word: nutritionText( "Au-dessus"), color: color)
        } else {
            VitalsState(level: .middle, word: nutritionText( "Dans la cible"), color: color)
        }
    }

    /// `percent` of the sleep need.
    static func sleep(percent: Double) -> VitalsState {
        if percent >= 85 {
            VitalsState(level: .high, word: nutritionText( "Suffisant"), color: NoopTheme.recoveryGreen)
        } else if percent >= 70 {
            VitalsState(level: .middle, word: nutritionText( "Court"), color: NoopTheme.recoveryYellow)
        } else {
            VitalsState(level: .low, word: nutritionText( "Très court"), color: NoopTheme.recoveryRed)
        }
    }
}

/// The shape of a state and its word, in the font of the surroundings.
struct StateMark: View {
    let state: VitalsState
    var showsWord = true

    init(_ state: VitalsState, showsWord: Bool = true) {
        self.state = state
        self.showsWord = showsWord
    }

    var body: some View {
        HStack(spacing: NoopTheme.Space.xs) {
            Image(systemName: state.level.symbol)
                .imageScale(.small)
                .foregroundStyle(state.color)
                .accessibilityHidden(true)
            if showsWord {
                Text(verbatim: state.word)
                    .foregroundStyle(NoopTheme.textPrimary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.word)
    }
}
