#if os(iOS)
import SwiftUI

/// Nutrition tab root: theme options, food-add flow, and status toasts for every nutrition screen.
struct NutritionTabShell: View {
    @State private var accessibility = AccessibilityOptions()

    var body: some View {
        NutritionView()
            .environment(accessibility)
            .foodAddFlow()
            .statusToast()
    }
}
#endif