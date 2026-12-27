#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachProposalCard: View {
    let proposal: CoachProposal
    let message: CoachMessage
    let runtime: NoopCoachRuntime
    let nutrition: NoopNutritionAppState
    var onFoodVerify: (SentenceProposalModel) -> Void

    @State private var showEditor = false
  private var day: String { LocalDay.key(for: message.timestamp) }

    private var isSaving: Bool { runtime.applyingProposals.contains(proposal.id) }

    var body: some View {
        StrandCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(StrandFont.headline)
                    .foregroundStyle(StrandPalette.textPrimary)
                Text(proposal.action.summary)
                    .font(StrandFont.subhead)
                    .foregroundStyle(StrandPalette.textSecondary)
                decision
                if proposal.status == .pending, let failure = runtime.proposalFailures[proposal.id] {
                    Text(failure)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.statusWarning)
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            NoopCoachProposalEditorSheet(
                proposal: proposal, message: message, runtime: runtime, nutrition: nutrition
            )
        }
    }

    private var title: LocalizedStringKey {
        switch proposal.action {
        case .goals: "Nouvel objectif"
        case .weight: "Nouveau poids"
        case .food: "Aliments à noter"
        case .editFoods: "Modifier les aliments"
        case .deleteFoods: "Supprimer des aliments"
        case .deleteWeight: "Supprimer une pesée"
        case .addSession, .editSession: "Séance"
        case .deleteSession: "Supprimer la séance"
        case .journal: "Journal"
        case .logWater: "Eau"
        case .logCaffeine: "Caféine"
        case .remember: "À retenir"
        case .forget: "Oublier"
        }
    }

    @ViewBuilder
    private var decision: some View {
        switch proposal.status {
        case .pending:
            if needsReconnect {
                coachLabel("Reconnecte-toi pour accepter.")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
                refuseOnly
            } else {
                Button(action: accept) {
                    Text(acceptTitle)
                }
                .buttonStyle(NoopButtonStyle(proposal.action.isDeletion ? .destructive : .primary))
                .disabled(isSaving)
                if proposal.action.isEditable {
                    HStack {
                        Button("Modifier") { showEditor = true }
                            .buttonStyle(NoopButtonStyle(.secondary))
                        refuseOnly
                    }
                } else {
                    refuseOnly
                }
            }
            if proposal.status == .pending {
                coachLabel("Rien ne change tant que tu n'as pas accepté.")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
            }
        case .accepted:
            Label("Accepté", systemImage: "checkmark.circle.fill")
                .foregroundStyle(StrandPalette.statusPositive)
        case .refused:
            Label("Refusé", systemImage: "xmark.circle")
                .foregroundStyle(StrandPalette.textSecondary)
        }
    }

    private var refuseOnly: some View {
        Button("Refuser") { runtime.refuse(proposal, in: message) }
            .buttonStyle(NoopButtonStyle(.secondary))
    }

    private var acceptTitle: String {
        if proposal.action.isFoodToNote { return String(localized: "Vérifier") }
        return proposal.action.isDeletion
            ? String(localized: "Supprimer")
            : String(localized: "Accepter")
    }

    private var needsReconnect: Bool {
        proposal.action.needsAccount && (!nutrition.nutrition.isConnected || nutrition.nutrition.needsPassword)
    }

    private func accept() {
        if case .food(let text, let date, let meal) = proposal.action {
            let model = SentenceProposalModel(sentence: text, date: date ?? day, meal: meal)
            model.onFailure = { runtime.coachFoodsFailed(proposal, in: message, detail: $0) }
            onFoodVerify(model)
            return
        }
        Task {
            try? await runtime.accept(proposal, in: message)
        }
    }
}
#endif