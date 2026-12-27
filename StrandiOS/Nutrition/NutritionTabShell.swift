#if os(iOS)
import SwiftUI

/// Nutrition tab root: theme options, food-add flow, and status toasts for every nutrition screens.
struct NutritionTabShell: View {
    let nutritionState: NoopNutritionAppState
    @Environment(AccessibilityOptions.self) private var accessibility

    var body: some View {
        Group {
            NutritionView()
                .foodAddFlow()
                .statusToast()
        }
        .environment(nutritionState)
    }
}
#endif