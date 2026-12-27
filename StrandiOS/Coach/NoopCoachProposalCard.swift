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
                titleText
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

    @ViewBuilder
    private var titleText: some View {
        switch proposal.action {
        case .goals: coachLabel("Nouvel objectif")
        case .weight: coachLabel("Nouveau poids")
        case .food: coachLabel("Aliments à noter")
        case .editFoods: coachLabel("Modifier les aliments")
        case .deleteFoods: coachLabel("Supprimer des aliments")
        case .deleteWeight: coachLabel("Supprimer une pesée")
        case .addSession, .editSession: coachLabel("Séance")
        case .deleteSession: coachLabel("Supprimer la séance")
        case .journal: coachLabel("Journal")
        case .logWater: coachLabel("Eau")
        case .logCaffeine: coachLabel("Caféine")
        case .remember: coachLabel("À retenir")
        case .forget: coachLabel("Oublier")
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
                    Text(verbatim: acceptTitle)
                }
                .buttonStyle(NoopButtonStyle(proposal.action.isDeletion ? .destructive : .primary))
                .disabled(isSaving)
                if proposal.action.isEditable {
                    HStack {
                        Button { showEditor = true } label: { coachLabel("Modifier") }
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
            Label {
                coachLabel("Accepté")
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .foregroundStyle(StrandPalette.statusPositive)
        case .refused:
            Label {
                coachLabel("Refusé")
            } icon: {
                Image(systemName: "xmark.circle")
            }
            .foregroundStyle(StrandPalette.textSecondary)
        }
    }

    private var refuseOnly: some View {
        Button { runtime.refuse(proposal, in: message) } label: { coachLabel("Refuser") }
            .buttonStyle(NoopButtonStyle(.secondary))
    }

    private var acceptTitle: String {
        if proposal.action.isFoodToNote { return coachText("Vérifier") }
        return proposal.action.isDeletion
            ? coachText("Supprimer")
            : coachText("Accepter")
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