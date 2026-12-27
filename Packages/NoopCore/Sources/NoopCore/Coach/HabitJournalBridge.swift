import Foundation

/// Maps coach `HabitKey` values to NOOP journal question strings (canonical, never localized).
public enum HabitJournalBridge {
    /// Starter questions from `JournalCatalogStore.starterQuestions` that correspond to coach habits.
    private static let journalByHabit: [HabitKey: String] = [
        .magnesium: "Did you take magnesium?",
        .sauna: "Did you use a sauna?",
        .lateCaffeine: "Did you have caffeine late in the day?",
        .alcohol: "Did you drink any alcohol?",
        .lateMeal: "Did you eat close to bedtime?",
        .lateScreens: "Did you view a screen in bed?",
        .highStress: "Did you feel stressed?",
    ]

    private static let habitByJournal: [String: HabitKey] = {
        var map: [String: HabitKey] = [:]
        for (key, question) in journalByHabit {
            map[norm(question)] = key
        }
        return map
    }()

    public static func journalQuestion(for habit: HabitKey) -> String? {
        journalByHabit[habit]
    }

    public static func habit(forJournalQuestion question: String) -> HabitKey? {
        habitByJournal[norm(question)]
    }

    /// Normalizes for lookup; mirrors journal catalog normalization (case and punctuation insensitive).
    public static func norm(_ question: String) -> String {
        question.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .replacingOccurrences(of: "?", with: "")
            .replacingOccurrences(of: "  ", with: " ")
    }
}