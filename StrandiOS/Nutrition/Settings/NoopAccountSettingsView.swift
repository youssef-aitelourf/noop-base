import NoopCore
import SwiftUI

struct NoopAccountSettingsView: View {
    @Environment(NoopNutritionAppState.self) private var appState

    var body: some View {
        SettingsPage("Compte Noop") {
            if appState.backup.needsChoice {
                BackupChoiceCard(confirms: true)
            }
            if appState.nutrition.isUnreadable || appState.activityIsUnreadable {
                SettingsNote("Déverrouille ton iPhone pour lire tes données.")
            }
            AccountView()
        }
    }

    private func connected() {
        appState.backup.scheduleSync(after: .zero)
    }
}
