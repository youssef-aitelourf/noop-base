#if os(iOS)
import Foundation
import NoopCore
import NoopCloud
import Observation
import SwiftUI

/// Bridges NOOP's Coach UI to the NoopCore coach engine (server coach + BYOK).
@Observable
@MainActor
final class NoopCoachRuntime {
    static let usesOwnKeyDefaultsKey = "noop.coachUsesOwnKey"

    private let service = NoopCoachService()
    private weak var engine: AICoachEngine?
    let repo: Repository
    weak var nutrition: NoopNutritionAppState?

    private(set) var accountConversationKey: String?
    private(set) var coachMemory: [CoachMemoryItem] = []
    var transcript: [CoachMessage] = []
    var archived: [CoachMessage] = []
    var expandedOlderDays: Set<String> = []

    var applyingProposals: Set<String> = []
    var proposalFailures: [String: String] = [:]
    var attemptedDeletions: Set<String> = []
    var uiRevision = 0

    var usesOwnApiKey: Bool {
        get { UserDefaults.standard.bool(forKey: Self.usesOwnKeyDefaultsKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.usesOwnKeyDefaultsKey)
            bumpUI()
        }
    }

    var canUseServerCoach: Bool {
        guard let nutrition, nutrition.nutrition.isConnected, !nutrition.nutrition.needsPassword else { return false }
        return !usesOwnApiKey
    }

    var isActive: Bool { nutrition != nil }

    var feed: CoachFeed {
        CoachFeed(transcript, history: archived, now: Date(), timeZone: .current)
    }

    init(repo: Repository, engine: AICoachEngine) {
        self.repo = repo
        self.engine = engine
        observeAccountChanges()
    }

    func attach(nutrition: NoopNutritionAppState) {
        self.nutrition = nutrition
        reloadForAccount()
    }

    func reloadForAccount() {
        let key = currentAccountKey()
        accountConversationKey = key
        let file = CoachTranscriptPersistence.load(accountKey: key)
        transcript = file.messages
        archived = file.archived
        coachMemory = CoachMemoryPersistence.load(accountKey: key)
        expandedOlderDays = []
        applyingProposals = []
        proposalFailures = [:]
        attemptedDeletions = []
        bumpUI()
    }

    private func currentAccountKey() -> String? {
        NoopNutritionAppState.accountKey(
            credentials: AccountStore.shared.credentials,
            sessionEnded: AccountStore.shared.sessionEnded
        )
    }

    private func observeAccountChanges() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            var last = accountConversationKey
            for await _ in NotificationCenter.default.notifications(named: .noopAccountSessionChanged) {
                let key = currentAccountKey()
                if key != last {
                    persistTranscript(accountKey: last)
                    last = key
                    engine?.clearConversation()
                    reloadForAccount()
                }
            }
        }
    }

    func clearLiveConversation() {
        guard !transcript.isEmpty else { return }
        archived.append(contentsOf: transcript)
        transcript = []
        persistTranscript()
        engine?.clearNoopCoachDisplay()
        bumpUI()
    }

    func loadOlderDay(_ date: String) {
        guard feed.olderDays.contains(where: { $0.date == date }) else { return }
        expandedOlderDays.insert(date)
        bumpUI()
    }

    func messagesForDisplay(feed: CoachFeed) -> [CoachMessage] {
        let expanded = feed.olderDays
            .filter { expandedOlderDays.contains($0.date) }
            .flatMap(\.messages)
        return expanded + feed.recent
    }

    func send(_ userText: String) async {
        guard let engine, let nutrition else { return }
        let trimmed = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            engine.errorText = AICoachError.emptyQuestion.errorDescription
            return
        }
        guard CoachBriefScheduler.coachMasterEnabled else { return }

        let usesServer = canUseServerCoach
        let cloud = engine.noopCoachCloudCredentials()
        let apiKey = usesServer ? nil : cloud.apiKey
        if !usesServer {
            if engine.provider == .custom {
                if !engine.customConnected {
                    engine.errorText = AICoachError.noKey.errorDescription
                    return
                }
            } else if (apiKey ?? "").isEmpty {
                engine.errorText = AICoachError.noKey.errorDescription
                return
            }
        }

        engine.retireStaleConversationIfNeeded()
        engine.errorText = nil
        engine.sending = true
        defer { engine.sending = false }

        let owner = accountConversationKey
        let selectedDay = repo.today?.day ?? Repository.localDayKey(Date())
        let shareHealth = engine.dataConsent
        let stress: Double?
        let snapshot: DashboardSnapshot
        let bridgeInput: NoopCoachBridgeInput
        let nutritionContext: CoachNutritionContext?
        let phone: CoachPhoneData
        let visualData: CoachVisualData
        let actions: CoachActionContext
        if shareHealth {
            let stressLine = await engine.stressIndexLine()
            stress = stressLine.flatMap { line -> Double? in
                let digits = line.filter { $0.isNumber || $0 == "." }
                return Double(digits)
            }
            bridgeInput = await NoopCoachHost.bridgeInput(
                repo: repo, nutrition: nutrition, selectedDay: selectedDay, stressIndex: stress
            )
            snapshot = NoopRepositoryCoachBridge.buildSnapshot(bridgeInput)
            nutritionContext = await NoopCoachHost.nutritionContext(from: nutrition, day: selectedDay)
            phone = NoopCoachHost.phoneData(from: nutrition)
            visualData = NoopCoachHost.coachVisualData(
                bridge: bridgeInput, phone: phone, selectedDay: selectedDay, nutrition: nutritionContext
            )
            actions = await actionContext(nutrition: nutrition)
        } else {
            stress = nil
            bridgeInput = NoopCoachBridgeInput(rows: [NoopCoachDailyRow(day: selectedDay)])
            snapshot = NoopRepositoryCoachBridge.buildSnapshot(bridgeInput)
            nutritionContext = nil
            phone = CoachPhoneData()
            visualData = CoachVisualData()
            actions = CoachActionContext()
        }
        let history: [CoachMessage] = shareHealth ? liveHistoryForModel() : []

        let provider = cloud.provider
        let customEndpoint = cloud.customEndpoint
        let customAuthUsesXAPIKey = cloud.customAuthUsesXAPIKey
        let reply: CoachMessage
        if usesServer {
            let route: CoachServerRoute = { instructions, turns in
                try await self.serverCoachRoute(instructions: instructions, turns: turns)
            }
            reply = await service.reply(
                userMessage: trimmed,
                history: history,
                snapshot: snapshot,
                selectedDate: selectedDay,
                apiKey: apiKey,
                provider: provider,
                customModel: engine.model,
                customChatEndpoint: customEndpoint,
                customAuthUsesXAPIKey: customAuthUsesXAPIKey,
                athleteMemory: coachMemory,
                nutrition: nutritionContext,
                server: route,
                phone: phone,
                visualData: visualData,
                actions: actions,
                page: .home,
                bridgeInput: shareHealth ? bridgeInput : nil
            )
        } else {
            reply = await service.reply(
                userMessage: trimmed,
                history: history,
                snapshot: snapshot,
                selectedDate: selectedDay,
                apiKey: apiKey,
                provider: provider,
                customModel: engine.model,
                customChatEndpoint: customEndpoint,
                customAuthUsesXAPIKey: customAuthUsesXAPIKey,
                athleteMemory: coachMemory,
                nutrition: nutritionContext,
                phone: phone,
                visualData: visualData,
                actions: actions,
                page: .home,
                bridgeInput: shareHealth ? bridgeInput : nil
            )
        }

        guard owner == accountConversationKey else { return }

        transcript.append(CoachMessage(role: .user, content: trimmed))
        transcript.append(reply)

        if reply.providerUsed == NoopCoachService.localProviderId,
           reply.content.contains("_Note :"),
           let serverMessage = serverFailureNote(from: reply.content) {
            engine.errorText = localizedServerMessage(serverMessage)
        } else {
            engine.errorText = nil
            engine.keyRejected = false
        }

        persistTranscript()
        engine.syncNoopCoachDisplay(user: trimmed, assistantText: reply.content)
        bumpUI()
    }

    func persistTranscript(accountKey: String? = nil) {
        let key = accountKey ?? accountConversationKey
        CoachTranscriptPersistence.save(
            CoachTranscriptPersistence.File(messages: transcript, archived: archived),
            accountKey: key
        )
    }

    func bumpUI() {
        uiRevision &+= 1
        engine?.noopCoachRevision = uiRevision
    }

    private func serverCoachRoute(instructions: String, turns: [CoachTurn]) async throws -> CoachServerReply {
        try await AccountStore.shared.perform { client in
            do {
                return try await client.coachReply(instructions: instructions, messages: turns)
            } catch let error as NoopServerError {
                throw error
            } catch let error as CloudError {
                throw NoopServerError(error)
            }
        }
    }

    private func localizedServerMessage(_ message: String) -> String {
        (try? NoopServerError.refused(status: 429, message: message).errorDescription) ?? message
    }

    private func serverFailureNote(from content: String) -> String? {
        guard let range = content.range(of: "_Note : ") ?? content.range(of: "_Note: ") else { return nil }
        let tail = content[range.upperBound...]
        guard let end = tail.range(of: " Réponse générée") ?? tail.range(of: " Generated") else {
            return String(tail).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return String(tail[..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func actionContext(nutrition: NoopNutritionAppState) async -> CoachActionContext {
        let hasAccount = nutrition.nutrition.isConnected && !nutrition.nutrition.needsPassword
        let today = LocalDay.today
        let dates = (0 ..< 7).compactMap { NutritionStore.date(today, movedBy: -$0) }
        if hasAccount {
            await withTaskGroup(of: Void.self) { group in
                for date in dates {
                    group.addTask { _ = try? await nutrition.nutrition.loadDay(date) }
                }
            }
        }
        let foods = hasAccount ? dates.flatMap { nutrition.nutrition.days[$0]?.entries ?? [] } : []
        let phone = CoachPhoneData(weights: nutrition.weights, sessions: nutrition.sessions).recent(today: today)
        return CoachActionContext(
            hasAccount: hasAccount,
            isJournalEnabled: true,
            foods: foods,
            sessions: Array(phone.sessions.sorted { $0.start > $1.start }.prefix(30)),
            weights: Array(phone.weights.sorted { $0.date > $1.date }.prefix(30)),
            memory: coachMemory,
            recentDecisions: []
        )
    }

    /// Today's live thread only — expanded older-day messages are shown in the UI but not sent as history.
    private func liveHistoryForModel() -> [CoachMessage] {
        feed.recent
    }

    func persistMemory() {
        CoachMemoryPersistence.save(coachMemory, accountKey: accountConversationKey)
    }

    func saveMemory(category: CoachMemoryCategory, content: String) throws {
        let text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        coachMemory.append(CoachMemoryItem(category: category, content: text))
        persistMemory()
    }

    func removeMemory(id: String) throws {
        guard let index = coachMemory.firstIndex(where: { $0.id == id }) else {
            throw CoachApplyError.memoryGone
        }
        coachMemory.remove(at: index)
        persistMemory()
    }

    func appendBrief(_ text: String) {
        let content = "Today's brief\n\n" + text
        transcript.append(CoachMessage(role: .assistant, content: content, timestamp: Date()))
        persistTranscript()
        bumpUI()
    }

    func generateBrief(using engine: AICoachEngine) async -> String? {
        guard let nutrition, CoachBriefScheduler.coachMasterEnabled, engine.dataConsent else { return nil }
        let selectedDay = repo.today?.day ?? Repository.localDayKey(Date())
        let usesServer = canUseServerCoach
        let cloud = engine.noopCoachCloudCredentials()
        let apiKey = usesServer ? nil : cloud.apiKey
        if !usesServer {
            if engine.provider == .custom {
                if !engine.customConnected { return nil }
            } else if (apiKey ?? "").isEmpty {
                return nil
            }
        }

        let stressLine = await engine.stressIndexLine()
        let stress = stressLine.flatMap { line -> Double? in
            let digits = line.filter { $0.isNumber || $0 == "." }
            return Double(digits)
        }
        let bridgeInput = await NoopCoachHost.bridgeInput(
            repo: repo, nutrition: nutrition, selectedDay: selectedDay, stressIndex: stress
        )
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(bridgeInput)
        let nutritionContext = await NoopCoachHost.nutritionContext(from: nutrition, day: selectedDay)
        let phone = NoopCoachHost.phoneData(from: nutrition)
        let visualData = NoopCoachHost.coachVisualData(
            bridge: bridgeInput, phone: phone, selectedDay: selectedDay, nutrition: nutritionContext
        )
        let actions = await actionContext(nutrition: nutrition)
        let briefQuestion = "Based on the data above, give me TODAY'S coaching brief in three short parts."

        let reply: CoachMessage
        if usesServer {
            reply = await service.reply(
                userMessage: briefQuestion,
                history: liveHistoryForModel(),
                snapshot: snapshot,
                selectedDate: selectedDay,
                apiKey: apiKey,
                provider: cloud.provider,
                customModel: engine.model,
                customChatEndpoint: cloud.customEndpoint,
                customAuthUsesXAPIKey: cloud.customAuthUsesXAPIKey,
                athleteMemory: coachMemory,
                nutrition: nutritionContext,
                server: { instructions, turns in
                    try await self.serverCoachRoute(instructions: instructions, turns: turns)
                },
                phone: phone,
                visualData: visualData,
                actions: actions,
                page: .home,
                bridgeInput: bridgeInput
            )
        } else {
            reply = await service.reply(
                userMessage: briefQuestion,
                history: liveHistoryForModel(),
                snapshot: snapshot,
                selectedDate: selectedDay,
                apiKey: apiKey,
                provider: cloud.provider,
                customModel: engine.model,
                customChatEndpoint: cloud.customEndpoint,
                customAuthUsesXAPIKey: cloud.customAuthUsesXAPIKey,
                athleteMemory: coachMemory,
                nutrition: nutritionContext,
                phone: phone,
                visualData: visualData,
                actions: actions,
                page: .home,
                bridgeInput: bridgeInput
            )
        }
        let clean = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        return clean
    }
}
#endif