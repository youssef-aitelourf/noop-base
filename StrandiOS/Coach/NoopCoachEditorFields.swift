#if os(iOS)
import NoopCore
import SwiftUI

struct NoopCoachGoalFields: View {
    @Binding var edited: CoachAction?
    @State private var targets: MacroTargets

    init(initial: MacroTargets, edited: Binding<CoachAction?>) {
        _targets = State(initialValue: initial)
        _edited = edited
    }

    var body: some View {
        MacroGoalEditor(targets: $targets)
            .onChange(of: targets) {
                edited = targets.kcal > 0 && targets.protein > 0 && targets.netCarbs > 0 && targets.fat > 0
                    ? .goals(targets) : nil
            }
    }
}

struct NoopCoachWeightFields: View {
    @Binding var edited: CoachAction?
    @State private var text: String
    @State private var day: Date

    init(kilograms: Double, date: String, edited: Binding<CoachAction?>) {
        _text = State(initialValue: NumericInput.format(kilograms, maxDecimals: 1, locale: .current))
        _day = State(initialValue: (try? Date(date, strategy: .iso8601.year().month().day())) ?? Date())
        _edited = edited
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopTheme.Space.m) {
            TextField(coachText("Poids (kg)"), text: $text)
                .keyboardType(.decimalPad)
                .noopField()
            DatePicker(coachText("Jour"), selection: $day, displayedComponents: .date)
        }
        .onChange(of: text) { update() }
        .onChange(of: day) { update() }
    }

    private func update() {
        edited = WeightLog.parse(text).map { .weight($0, date: LocalDay.key(for: day)) }
    }
}

struct NoopCoachHydrationFields: View {
    @Binding var edited: CoachAction?
    @State private var text: String
    let initialDate: String?

    init(milliliters: Int, date: String?, edited: Binding<CoachAction?>) {
        _text = State(initialValue: String(milliliters))
        initialDate = date
        _edited = edited
    }

    var body: some View {
        TextField(coachText("Millilitres"), text: $text)
            .keyboardType(.numberPad)
            .noopField()
            .onChange(of: text) { update() }
    }

    private func update() {
        guard let value = Int(text), value > 0, value <= 10_000 else {
            edited = nil
            return
        }
        edited = .logWater(milliliters: value, date: initialDate)
    }
}

struct NoopCoachCaffeineFields: View {
    @Binding var edited: CoachAction?
    @State private var text: String
    let initialDate: String?

    init(milligrams: Int, date: String?, edited: Binding<CoachAction?>) {
        _text = State(initialValue: String(milligrams))
        initialDate = date
        _edited = edited
    }

    var body: some View {
        TextField(coachText("Milligrammes"), text: $text)
            .keyboardType(.numberPad)
            .noopField()
            .onChange(of: text) { update() }
    }

    private func update() {
        guard let value = Int(text), value > 0, value <= 2_000 else {
            edited = nil
            return
        }
        edited = .logCaffeine(milligrams: value, date: initialDate)
    }
}

struct NoopCoachJournalFields: View {
    let date: String
    @Binding var edited: CoachAction?
    @State private var habits: [HabitKey: Bool]
    @State private var notes: String
    private let keepsNotes: Bool

    init(date: String, habits: [HabitKey: Bool], notes: String?, edited: Binding<CoachAction?>) {
        self.date = date
        _habits = State(initialValue: habits)
        _notes = State(initialValue: notes ?? "")
        keepsNotes = notes == nil
        _edited = edited
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopTheme.Space.s) {
            ForEach(HabitKey.allCases.filter { habits[$0] != nil }) { key in
                Toggle(isOn: Binding(get: { habits[key] ?? false }, set: { habits[key] = $0 })) {
                    Text(verbatim: key.label)
                }
            }
            TextField(coachText("Notes"), text: $notes, axis: .vertical)
                .lineLimit(2 ... 5)
                .noopField()
        }
        .onChange(of: habits) { update() }
        .onChange(of: notes) { update() }
    }

    private func update() {
        edited = .journal(
            date: date, habits: habits, notes: keepsNotes && notes.isEmpty ? nil : notes
        )
    }
}

struct NoopCoachFoodFields: View {
    let entries: [NutritionEntry]
    let original: CoachFoodChange
    @Binding var edited: CoachAction?
    @State private var meal: Meal?
    @State private var gramsText: String

    init(entries: [NutritionEntry], change: CoachFoodChange, edited: Binding<CoachAction?>) {
        self.entries = entries
        original = change
        _meal = State(initialValue: change.meal)
        let grams = entries.count == 1
            ? NumericInput.format(CoachFoodEdit(entries[0], change).grams, maxDecimals: 1, locale: .current)
            : ""
        _gramsText = State(initialValue: grams)
        _edited = edited
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopTheme.Space.s) {
            Text(verbatim: entries.map(\.foodName).joined(separator: ", "))
                .font(.subheadline)
            if entries.count == 1 {
                TextField(coachText("Quantité (g)"), text: $gramsText)
                    .keyboardType(.decimalPad)
                    .noopField()
            }
            Picker(coachText("Repas"), selection: $meal) {
                coachLabel("Inchangé").tag(Meal?.none)
                ForEach(Meal.allCases) { Text(verbatim: $0.title).tag(Meal?.some($0)) }
            }
        }
        .onChange(of: meal) { sync() }
        .onChange(of: gramsText) { sync() }
        .onAppear { sync() }
    }

    private func sync() {
        var change = original
        change.meal = meal
        if entries.count == 1, let grams = NumericInput.parse(gramsText), grams > 0, grams <= 5000 {
            change.grams = grams
        } else if entries.count == 1, !gramsText.isEmpty {
            edited = nil
            return
        }
        edited = .editFoods(entries, change: change)
    }
}

struct NoopCoachMemoryFields: View {
    @Binding var edited: CoachAction?
    @State private var category: CoachMemoryCategory
    @State private var content: String

    init(category: CoachMemoryCategory, content: String, edited: Binding<CoachAction?>) {
        _category = State(initialValue: category)
        _content = State(initialValue: content)
        _edited = edited
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopTheme.Space.s) {
            Picker(coachText("Catégorie"), selection: $category) {
                ForEach(CoachMemoryCategory.allCases) { Text(verbatim: $0.label).tag($0) }
            }
            TextField(coachText("Fait durable…"), text: $content, axis: .vertical)
                .lineLimit(2 ... 5)
                .noopField()
        }
        .onChange(of: category) { update() }
        .onChange(of: content) { update() }
    }

    private func update() {
        let text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        edited = text.isEmpty ? nil : .remember(category, text)
    }
}
#endif