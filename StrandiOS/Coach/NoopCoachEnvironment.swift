#if os(iOS)
import SwiftUI

private struct NoopNutritionEnvironmentKey: EnvironmentKey {
    static let defaultValue: NoopNutritionAppState? = nil
}

extension EnvironmentValues {
    var noopNutrition: NoopNutritionAppState? {
        get { self[NoopNutritionEnvironmentKey.self] }
        set { self[NoopNutritionEnvironmentKey.self] = newValue }
    }
}
#endif