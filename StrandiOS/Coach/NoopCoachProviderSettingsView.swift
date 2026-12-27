#if os(iOS)
import NoopCloud
import NoopCore
import SwiftUI
import StrandDesign

/// Server coach vs personal API key (Keychain). Shown inside Coach settings on iOS.
struct NoopCoachProviderSettingsView: View {
    @EnvironmentObject var coach: AICoachEngine
  let nutrition: NoopNutritionAppState

    @State private var keyDraft = ""
    @State private var serverState: CoachServerState?
    @State private var loadingServer = false

    private var runtime: NoopCoachRuntime? { coach.noopCoachRuntime }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            coachLabel("Source du coach")
                .font(StrandFont.headline)
            if nutrition.nutrition.isConnected, !nutrition.nutrition.needsPassword {
                Toggle(isOn: usesOwnKeyBinding) {
                    coachLabel("Utiliser ma propre clé API")
                }
                    .tint(StrandPalette.accent)
                if runtime?.canUseServerCoach == true {
                    serverCard
                } else {
                    byokCard
                }
            } else {
                coachLabel("Connecte un compte Noop pour le coach du serveur, ou utilise ta propre clé ci-dessous.")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
                byokCard
            }
        }
        .task { await refreshServerState() }
    }

    private var usesOwnKeyBinding: Binding<Bool> {
        Binding(
            get: { runtime?.usesOwnApiKey ?? false },
            set: { runtime?.usesOwnApiKey = $0 }
        )
    }

    @ViewBuilder
    private var serverCard: some View {
        StrandCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    coachLabel("Coach du serveur")
                } icon: {
                    Image(systemName: "cloud")
                }
                .font(StrandFont.subhead.weight(.semibold))
                if loadingServer {
                    ProgressView()
                } else if let serverState, serverState.available {
                    coachFormatted("Modèle : %@", serverState.model)
                        .font(StrandFont.footnote)
                    coachLabel("Une limite quotidienne s'applique par compte. Si tu atteins la limite, le coach l'indiquera clairement.")
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textSecondary)
                } else {
                    coachLabel("Le coach serveur n'est pas disponible sur ce compte.")
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textSecondary)
                }
            }
        }
    }

    @ViewBuilder
    private var byokCard: some View {
        StrandCard(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                coachLabel("Clé personnelle")
                    .font(StrandFont.subhead.weight(.semibold))
                Picker(coachText("Fournisseur"), selection: $coach.provider) {
                    ForEach(AIProvider.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .pickerStyle(.segmented)
                SecureField(coachText("Colle ta clé API"), text: $keyDraft)
                    .textFieldStyle(.roundedBorder)
                Button {
                    coach.setKey(keyDraft)
                    keyDraft = ""
                } label: {
                    HStack(spacing: NoopButtonMetrics.iconSpacing) {
                        Image(systemName: "key.fill")
                            .imageScale(.medium)
                        coachLabel("Enregistrer la clé")
                    }
                }
                .buttonStyle(NoopButtonStyle(.primary))
                .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func refreshServerState() async {
        guard nutrition.nutrition.isConnected, !nutrition.nutrition.needsPassword else { return }
        loadingServer = true
        defer { loadingServer = false }
        do {
            let client = try await AccountStore.shared.perform { $0 }
            serverState = try await client.coach()
        } catch {
            serverState = nil
        }
    }
}
#endif