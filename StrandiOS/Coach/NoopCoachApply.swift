#if os(iOS)
import Foundation
import NoopCore

enum CoachApplyError: LocalizedError {
    case foodGone(String)
    case foodsGone
    case foodTooLarge(String)
    case sessionGone
    case weightGone
    case weightOutOfRange
    case memoryGone

    var errorDescription: String? {
        switch self {
        case .foodGone(let name): String(localized: "« \(name) » n'existe plus. Il a peut-être été supprimé.")
        case .foodsGone: String(localized: "Ces aliments ont déjà été supprimés ou déplacés.")
        case .foodTooLarge(let name): String(localized: "La quantité de « \(name) » est trop grande.")
        case .sessionGone: String(localized: "Cette séance n'existe plus.")
        case .weightGone: String(localized: "Cette pesée n'existe plus.")
        case .weightOutOfRange: String(localized: "Entre un poids entre 30 et 300 kg.")
        case .memoryGone: String(localized: "Cette note n'existe plus dans la mémoire.")
        }
    }
}

@MainActor
enum NoopCoachApply {
    static func apply(
        _ action: CoachAction,
        of proposal: CoachProposal,
        message: CoachMessage,
        nutrition: NoopNutritionAppState,
        repo: Repository,
        runtime: NoopCoachRuntime,
        attemptedDeletions: inout Set<String>
    ) async throws {
        switch action {
        case .goals(let targets):
            try await nutrition.nutrition.saveGoal(targets)
            nutrition.showStatus(String(localized: "Objectif changé"))
        case .weight(let kilograms, let date):
            guard WeightLog.validRange.contains(kilograms) else { throw CoachApplyError.weightOutOfRange }
            nutrition.saveWeight(kilograms, on: date ?? LocalDay.key(for: message.timestamp))
        case .deleteWeight(let entry):
            guard nutrition.weights.contains(where: { $0.date == entry.date }) else { throw CoachApplyError.weightGone }
            nutrition.deleteWeight(on: entry.date)
            nutrition.showStatus(String(localized: "Pesée supprimée"))
        case .food:
            break
        case .editFoods(let entries, let change):
            try await editFoods(entries, change, nutrition: nutrition)
        case .deleteFoods(let entries):
            try await deleteFoods(entries, proposalId: proposal.id, nutrition: nutrition, attempted: &attemptedDeletions)
        case .addSession(var session, _):
            if session.steps == 0 {
                session = session.counting(await StepCounter.steps(from: session.start, to: session.end))
            }
            nutrition.saveSession(session)
        case .editSession(let before, var after):
            guard let current = nutrition.sessions.first(where: { $0.id == before.id }) else {
                throw CoachApplyError.sessionGone
            }
            if current.start == after.start, current.minutes == after.minutes {
                after = after.counting(current.steps)
            } else {
                after = after.counting(await StepCounter.steps(from: after.start, to: after.end))
            }
            nutrition.saveSession(after.keepingAppleHealth(of: current))
        case .deleteSession(let session):
            guard nutrition.sessions.contains(where: { $0.id == session.id }) else { throw CoachApplyError.sessionGone }
            nutrition.deleteSession(id: session.id)
            nutrition.showStatus(String(localized: "Séance supprimée"))
        case .journal(let date, let habits, let notes):
            for (key, value) in habits {
                let question = HabitJournalBridge.journalQuestion(for: key) ?? key.rawValue
                await repo.saveJournalAnswer(day: date, question: question, answeredYes: value, notes: nil)
            }
            if let notes, !notes.isEmpty {
                await repo.saveJournalAnswer(day: date, question: "notes", answeredYes: true, notes: notes)
            }
            nutrition.showStatus(String(localized: "Journal mis à jour"))
        case .logWater(let milliliters, let date):
            let day = date ?? LocalDay.key(for: message.timestamp)
            _ = await repo.logHydration(amountMl: milliliters, day: day)
            nutrition.showStatus(String(localized: "Eau notée"))
        case .logCaffeine(let milligrams, let date):
            let day = date ?? LocalDay.key(for: message.timestamp)
            let at = CoachMessageTiming.caffeineLogTime(day: day, messageTime: message.timestamp)
            CaffeineLogStore.shared.log(at: at, mg: Double(milligrams))
            nutrition.showStatus(String(localized: "Caféine notée"))
        case .remember(let category, let content):
            try runtime.saveMemory(category: category, content: content)
            nutrition.showStatus(String(localized: "Mémorisé"))
        case .forget(let item):
            try runtime.removeMemory(id: item.id)
            nutrition.showStatus(String(localized: "Oublié"))
        }
    }

    private static func editFoods(
        _ entries: [NutritionEntry], _ change: CoachFoodChange, nutrition: NoopNutritionAppState
    ) async throws {
        let edits = entries.map { CoachFoodEdit($0, change) }
        if let large = edits.first(where: { $0.changesGrams && ($0.grams > 5000 || $0.quantity > 10_000) }) {
            throw CoachApplyError.foodTooLarge(large.entry.foodName)
        }
        for edit in edits {
            guard let patch = edit.patch else { continue }
            do {
                try await nutrition.nutrition.update(edit.entry, with: patch)
            } catch NoopServerError.refused(status: 404, _) {
                throw CoachApplyError.foodGone(edit.entry.foodName)
            }
        }
        nutrition.showStatus(String(localized: "Aliments modifiés"))
    }

    private static func deleteFoods(
        _ entries: [NutritionEntry],
        proposalId: String,
        nutrition: NoopNutritionAppState,
        attempted: inout Set<String>
    ) async throws {
        if !attempted.contains(proposalId) {
            for date in Set(entries.map(\.date)) { try? await nutrition.nutrition.loadDay(date) }
            let allGone = entries.allSatisfy { entry in
                nutrition.nutrition.days[entry.date].map { day in !day.entries.contains { $0.id == entry.id } } ?? false
            }
            if allGone { throw CoachApplyError.foodsGone }
            attempted.insert(proposalId)
        }
        for entry in entries { try await nutrition.nutrition.delete(entry) }
        nutrition.showStatus(String(localized: "Aliments supprimés"))
    }
}

extension ManualSession {
    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }

    func counting(_ steps: Int) -> ManualSession {
        var session = self
        session.steps = steps
        return session
    }
}
#endif