#if os(iOS)
import SwiftUI

/// Nutrition tab root: theme options, food-add flow, and status toasts for every nutrition screens.
struct NutritionTabShell: View {
    let nutritionState: NoopNutritionAppState
    @State private var accessibility = AccessibilityOptions()

    var body: some View {
        Group {
            NutritionView()
                .foodAddFlow()
                .statusToast()
        }
        .environment(nutritionState)
        .environment(accessibility)
    }
}
#endif