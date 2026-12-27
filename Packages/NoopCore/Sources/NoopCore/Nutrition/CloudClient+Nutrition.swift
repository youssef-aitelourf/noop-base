import Foundation
import NoopCloud

public enum NoopServerError: LocalizedError, Equatable, Sendable {
    case invalidAddress
    case offline
    case unauthorized(String)
    case refused(status: Int, message: String)
    case unexpectedAnswer

    public var errorDescription: String? {
        switch self {
        case .invalidAddress: coreText("Adresse invalide. Exemple : noop.example.com")
        case .offline: coreText("Serveur injoignable. Vérifie ta connexion, puis réessaie.")
        case .unauthorized(let message), .refused(_, let message): ServerMessage.localized(message)
        case .unexpectedAnswer: coreText("Le serveur a répondu quelque chose d'inattendu.")
        }
    }

    public init(_ error: CloudError) {
        switch error {
        case .invalidAddress: self = .invalidAddress
        case .offline: self = .offline
        case .unauthorized(let message): self = .unauthorized(message ?? coreText("Session terminée."))
        case .refused(let status, let message):
            self = .refused(status: status, message: message ?? coreText("Le serveur a refusé la demande (\(status))."))
        case .unexpectedAnswer: self = .unexpectedAnswer
        }
    }
}

extension CloudClient {
    // MARK: - Nutrition & coach API (same token as account sign-in)

    public func profile() async throws -> BodyProfile? {
        do {
            return try await fetch("GET", ["profile"])
        } catch let error as CloudError {
            if case .refused(404, _) = error { return nil }
            throw NoopServerError(error)
        } catch let error as NoopServerError {
            throw error
        } catch {
            throw NoopServerError(.unexpectedAnswer)
        }
    }

    public func save(_ profile: BodyProfile) async throws -> BodyProfile {
        try await nutritionCall { try await fetch("PUT", ["profile"], body: profile) }
    }

    public func goals() async throws -> [NutritionGoal] {
        try await nutritionCall { try await fetch("GET", ["goals"]) }
    }

    public func save(_ targets: MacroTargets, from startDate: String) async throws -> NutritionGoal {
        struct Body: Encodable {
            let protein: Double, netCarbs: Double, fat: Double, startDate: String
        }
        return try await nutritionCall {
            try await fetch("PUT", ["goals"], body: Body(
                protein: targets.protein, netCarbs: targets.netCarbs, fat: targets.fat, startDate: startDate
            ))
        }
    }

    public func searchFoods(_ text: String, limit: Int = 40) async throws -> [Food] {
        try await nutritionCall {
            try await fetch("GET", ["foods", "search"], query: ["q": text, "limit": String(limit)])
        }
    }

    public func food(id: String) async throws -> Food {
        try await nutritionCall { try await fetch("GET", ["foods", id]) }
    }

    public func food(barcode: String) async throws -> Food? {
        do {
            return try await nutritionCall { try await fetch("GET", ["foods", "barcode", barcode]) }
        } catch let error as NoopServerError {
            if case .refused(status: 404, _) = error { return nil }
            throw error
        }
    }

    public func save(_ draft: CustomFoodDraft) async throws -> Food {
        try await nutritionCall { try await fetch("PUT", ["custom-foods"], body: draft) }
    }

    public func deleteCustomFood(id: String) async throws {
        try await nutritionCall { try await submitIgnoringAnswer("DELETE", ["custom-foods", id]) }
    }

    public func recentFoods() async throws -> [RecentFood] {
        try await nutritionCall { try await fetch("GET", ["foods", "recent"]) }
    }

    public func favorites() async throws -> [Food] {
        try await nutritionCall { try await fetch("GET", ["favorites"]) }
    }

    public func setFavorite(_ isFavorite: Bool, foodId: String) async throws {
        try await nutritionCall {
            try await submitIgnoringAnswer(isFavorite ? "PUT" : "DELETE", ["favorites", foodId])
        }
    }

    public func day(_ date: String) async throws -> NutritionDay {
        try await nutritionCall { try await fetch("GET", ["days", date]) }
    }

    public func days(from first: String, to last: String) async throws -> [NutritionDayTotals] {
        try await nutritionCall {
            try await fetch("GET", ["days"], query: ["from": first, "to": last])
        }
    }

    public func add(_ draft: EntryDraft) async throws -> NutritionEntry {
        try await nutritionCall { try await fetch("POST", ["entries"], body: draft) }
    }

    public func update(entry id: UUID, with patch: EntryPatch) async throws -> NutritionEntry {
        try await nutritionCall { try await fetch("PATCH", ["entries", id.uuidString.lowercased()], body: patch) }
    }

    public func delete(entry id: UUID) async throws {
        try await nutritionCall {
            try await submitIgnoringAnswer("DELETE", ["entries", id.uuidString.lowercased()])
        }
    }

    public func parse(
        _ text: String, meal: Meal?, localTime: String, current: [ProposalContext]
    ) async throws -> FoodProposal {
        struct Body: Encodable {
            let text: String, meal: Meal?, localTime: String, current: [ProposalContext]
        }
        return try await nutritionCall {
            try await fetch(
                "POST", ["parse"],
                body: Body(text: text, meal: meal, localTime: localTime, current: current),
                timeout: 60
            )
        }
    }

    public func transcribe(_ wav: Data, purpose: VoicePurpose, language: AppLanguage) async throws -> String {
        struct Body: Encodable {
            let audio: String, format: String, purpose: VoicePurpose, language: String
        }
        struct Answer: Decodable { let text: String }
        let body = Body(audio: wav.base64EncodedString(), format: "wav", purpose: purpose, language: language.rawValue)
        let answer: Answer = try await nutritionCall {
            try await fetch("POST", ["voice"], body: body, timeout: 60)
        }
        return answer.text
    }

    public func coach() async throws -> CoachServerState {
        try await nutritionCall { try await fetch("GET", ["coach"]) }
    }

    public func setCoachModel(_ model: String) async throws -> CoachServerState {
        struct Body: Encodable { let model: String }
        return try await nutritionCall { try await fetch("PUT", ["coach"], body: Body(model: model)) }
    }

    public func coachReply(instructions: String, messages: [CoachTurn]) async throws -> CoachServerReply {
        struct Body: Encodable {
            let instructions: String, messages: [CoachTurn]
        }
        return try await nutritionCall {
            try await fetch("POST", ["coach", "reply"], body: Body(instructions: instructions, messages: messages), timeout: 75)
        }
    }

    public func appendCoachLog(_ events: [CoachLogEvent]) async throws {
        struct Line: Encodable {
            let id: UUID, at: Date, kind: CoachLogEvent.Kind, payload: CoachLogEvent
        }
        let lines = events.map { Line(id: $0.id, at: $0.at, kind: $0.kind, payload: $0) }
        let body = try CloudClient.plainEncoder.encode(["events": lines])
        try await nutritionCall {
            _ = try await data("POST", ["coach", "log"], query: [:], body: body, timeout: 60)
        }
    }

    public func coachLog(before event: CoachLogEvent? = nil, limit: Int = 100) async throws -> (events: [CoachLogEvent], more: Bool) {
        struct Line: Decodable {
            let payload: CoachLogEvent?
            enum CodingKeys: CodingKey { case payload }
            init(from decoder: Decoder) throws {
                payload = try? decoder.container(keyedBy: CodingKeys.self).decode(CoachLogEvent.self, forKey: .payload)
            }
        }
        struct Page: Decodable {
            let events: [Line], more: Bool
        }
        var query = ["limit": String(limit)]
        if let event {
            query["before"] = event.at.formatted(.iso8601)
            query["before_id"] = event.id.uuidString.lowercased()
        }
        let payload = try await nutritionCall {
            try await data("GET", ["coach", "log"], query: query, body: nil, timeout: 60)
        }
        guard let page = try? CloudClient.plainDecoder.decode(Page.self, from: payload) else {
            throw NoopServerError.unexpectedAnswer
        }
        return (page.events.compactMap(\.payload), page.more)
    }

    public func deleteCoachLog() async throws {
        try await nutritionCall {
            _ = try await data("DELETE", ["coach", "log"], query: [:], body: nil, timeout: 60)
        }
    }

    public func backupList() async throws -> [BackupBlockInfo] {
        try await nutritionCall { try await fetch("GET", ["backup"]) }
    }

    public func backup<Content>(_ block: String, as type: Content.Type) async throws -> BackupBlock<Content> {
        let data = try await nutritionCall {
            try await data("GET", ["backup", block], query: [:], body: nil, timeout: 60)
        }
        guard let block = try? CloudClient.plainDecoder.decode(BackupBlock<Content>.self, from: data) else {
            throw NoopServerError.unexpectedAnswer
        }
        return block
    }

    public func saveBackup<Content>(_ block: String, _ backup: BackupBlock<Content>, force: Bool = false) async throws {
        let body = try CloudClient.plainEncoder.encode(backup)
        try await nutritionCall {
            _ = try await data(
                "PUT", ["backup", block], query: force ? ["force": "true"] : [:], body: body, timeout: 60
            )
        }
    }

    private func nutritionCall<Answer>(_ work: () async throws -> Answer) async throws -> Answer {
        do {
            return try await work()
        } catch let error as CloudError {
            throw NoopServerError(error)
        } catch is DecodingError {
            throw NoopServerError.unexpectedAnswer
        } catch let error as NoopServerError {
            throw error
        }
    }
}

/// Legacy name used across nutrition tests and the published app sources.
public typealias NoopServerClient = CloudClient

extension CloudClient {
    public static var decoder: JSONDecoder { apiDecoder }
    public static var encoder: JSONEncoder { apiEncoder }
}