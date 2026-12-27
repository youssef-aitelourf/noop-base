#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachProposalEditorSheet: View {
    let proposal: CoachProposal
    let message: CoachMessage
    let runtime: NoopCoachRuntime
    let nutrition: NoopNutritionAppState

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            switch proposal.action {
            case .addSession(let session, _):
                SessionEditorView(date: session.date, session: session) { edited in
                    try await runtime.accept(proposal, in: message, replacing: .addSession(edited, isEstimated: false))
                }
            case .editSession(let before, let after):
                SessionEditorView(date: after.date, session: after) { edited in
                    try await runtime.accept(
                        proposal, in: message, replacing: .editSession(before: before, after: edited)
                    )
                }
            default:
                NoopCoachValuesEditor(proposal: proposal, message: message, runtime: runtime)
            }
        }
        .environment(nutrition)
    }
}

private struct NoopCoachValuesEditor: View {
    let proposal: CoachProposal
    let message: CoachMessage
    let runtime: NoopCoachRuntime

    @Environment(\.dismiss) private var dismiss
    @State private var edited: CoachAction?
    @State private var isSaving = false
    @State private var error: String?

    init(proposal: CoachProposal, message: CoachMessage, runtime: NoopCoachRuntime) {
        self.proposal = proposal
        self.message = message
        self.runtime = runtime
        _edited = State(initialValue: proposal.action)
    }

    var body: some View {
        NavigationStack {
            Form {
                fields
                if let error {
                    Text(error).foregroundStyle(StrandPalette.statusWarning)
                }
            }
            .navigationTitle(coachText("Modifier"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { coachLabel("Annuler") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { coachLabel("Accepter") }
                        .disabled(edited == nil || isSaving)
                }
            }
        }
    }

    @ViewBuilder
    private var fields: some View {
        switch proposal.action {
        case .goals(let targets):
            NoopCoachGoalFields(initial: targets, edited: $edited)
        case .weight(let kilograms, let date):
            NoopCoachWeightFields(
                kilograms: kilograms, date: date ?? LocalDay.key(for: message.timestamp), edited: $edited
            )
        case .logWater(let milliliters, let date):
            NoopCoachHydrationFields(milliliters: milliliters, date: date, edited: $edited)
        case .logCaffeine(let milligrams, let date):
            NoopCoachCaffeineFields(milligrams: milligrams, date: date, edited: $edited)
        case .editFoods(let entries, let change):
            NoopCoachFoodFields(entries: entries, change: change, edited: $edited)
        case .journal(let date, let habits, let notes):
            NoopCoachJournalFields(date: date, habits: habits, notes: notes, edited: $edited)
        case .remember(let category, let content):
            NoopCoachMemoryFields(category: category, content: content, edited: $edited)
        default:
            Text(proposal.action.summary)
        }
    }

    private func save() {
        guard let edited else { return }
        isSaving = true
        error = nil
        Task {
            do {
                try await runtime.accept(proposal, in: message, replacing: edited)
                dismiss()
            } catch {
                self.error = error.localizedDescription
            }
            isSaving = false
        }
    }
}
#endif