#if os(iOS)
import NoopCore

extension CoachAction {
    var isDeletion: Bool {
        switch self {
        case .deleteFoods, .deleteWeight, .deleteSession, .forget: true
        default: false
        }
    }

    var isEditable: Bool {
        if case .food = self { return false }
        return !isDeletion
    }

    var isFoodToNote: Bool {
        if case .food = self { true } else { false }
    }
}
#endif