#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

/// Minimal edit-before-accept for weight, goals, water, caffeine, journal habits.
struct NoopCoachProposalEditorSheet: View {
    let proposal: CoachProposal
    let message: CoachMessage
    let runtime: NoopCoachRuntime

    @Environment(\.dismiss) private var dismiss
    @State private var edited: CoachAction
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
            .navigationTitle("Modifier")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Accepter") { save() }
                        .disabled(isSaving)
                }
            }
        }
    }

    @ViewBuilder
    private var fields: some View {
        switch edited {
        case .weight(let kg, let date):
            TextField("Poids (kg)", value: Binding(
                get: { kg },
                set: { edited = .weight($0, date: date) }
            ), format: .number)
            TextField("Jour (AAAA-MM-JJ)", text: Binding(
                get: { date ?? LocalDay.key(for: message.timestamp) },
                set: { edited = .weight(kg, date: $0) }
            ))
        case .goals(let targets):
            TextField("Protéines", value: goalBinding(targets, \.protein), format: .number)
            TextField("Glucides nets", value: goalBinding(targets, \.netCarbs), format: .number)
            TextField("Lipides", value: goalBinding(targets, \.fat), format: .number)
        case .logWater(let ml, let date):
            TextField("Millilitres", value: Binding(
                get: { Double(ml) },
                set: { edited = .logWater(milliliters: Int($0), date: date) }
            ), format: .number)
        case .logCaffeine(let mg, let date):
            TextField("Milligrammes", value: Binding(
                get: { Double(mg) },
                set: { edited = .logCaffeine(milligrams: Int($0), date: date) }
            ), format: .number)
        default:
            Text(proposal.action.summary)
        }
    }

    private func goalBinding(_ targets: MacroTargets, _ keyPath: WritableKeyPath<MacroTargets, Double>) -> Binding<Double> {
        Binding(
            get: { targets[keyPath: keyPath] },
            set: { new in
                var t = targets
                t[keyPath: keyPath] = new
                edited = .goals(t)
            }
        )
    }

    private func save() {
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