import SwiftUI

extension View {
    /// Shows nutrition state messages above this view.
    func statusToast() -> some View { modifier(NutritionStatusToast()) }

}

private struct NutritionStatusToast: ViewModifier {
    @Environment(NoopNutritionAppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) { toastBanner }
            .animation(reduceMotion ? nil : .snappy, value: appState.statusMessage)
            .animation(reduceMotion ? nil : .snappy, value: appState.errorMessage)
    }

    @ViewBuilder
    private var toastBanner: some View {
        if let message = appState.errorMessage {
            toast(text: message, symbol: "exclamationmark.triangle.fill", color: NoopTheme.recoveryRed)
        } else if let message = appState.statusMessage {
            toast(text: message, symbol: "checkmark.circle.fill", color: NoopTheme.recoveryGreen)
        }
    }

    private func toast(text: String, symbol: String, color: Color) -> some View {
        HStack(spacing: NoopTheme.Space.xs) {
            HStack(spacing: NoopTheme.Space.s) {
                Image(systemName: symbol)
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                Text(text)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(NoopTheme.textPrimary)
            .padding(.horizontal, NoopTheme.Space.m)
            .padding(.vertical, NoopTheme.Space.s)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .padding(.top, NoopTheme.Space.s)
        .padding(.horizontal, NoopTheme.Space.screen)
        .accessibilityElement(children: .combine)
    }
}