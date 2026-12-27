import NoopCore
import SwiftUI

/// Weight log for energy screens; opens setup only when the account profile is still missing.
struct WeightView: View {
    var date: String = LocalDay.today

    @Environment(NoopNutritionAppState.self) private var appState
    @State private var showEntry = false
    @State private var weightText = ""

    @ViewBuilder
    var body: some View {
        if appState.nutrition.profile == nil {
            SetupView()
        } else {
            weightLog
        }
    }

    private var sortedWeights: [WeightEntry] {
        appState.weights.sorted { $0.date < $1.date }
    }

    private var weightLog: some View {
        List {
            if sortedWeights.isEmpty {
                Text(nutritionText("No weigh-in yet for this account."))
                    .foregroundStyle(NoopTheme.textSecondary)
            } else {
                ForEach(sortedWeights, id: \.date) { entry in
                    HStack {
                        Text(verbatim: entry.date)
                        Spacer()
                        Text(verbatim: "\(NutritionFigure.text(entry.kilograms)) kg")
                            .monospacedDigit()
                    }
                }
            }
        }
        .navigationTitle(nutritionText("Weight"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                if let kg = appState.weights.first(where: { $0.date == date })?.kilograms
                    ?? appState.weights.last?.kilograms {
                    weightText = NutritionFigure.text(kg)
                } else {
                    weightText = ""
                }
                showEntry = true
            } label: {
                Label(nutritionText("Log my weight"), systemImage: "plus")
            }
            .buttonStyle(.noopPrimary)
            .noopActionBar()
        }
        .sheet(isPresented: $showEntry) {
            NavigationStack {
                Form {
                    Section {
                        TextField(
                            nutritionText("Weight (kg)"),
                            text: $weightText
                        )
                        .keyboardType(.decimalPad)
                    }
                }
                .navigationTitle(nutritionText("Log my weight"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(nutritionText("Cancel")) { showEntry = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(nutritionText("Save")) { saveWeight() }
                            .disabled(WeightLog.parse(weightText) == nil)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func saveWeight() {
        guard let kilograms = WeightLog.parse(weightText) else { return }
        appState.saveWeight(kilograms, on: date)
        showEntry = false
    }
}