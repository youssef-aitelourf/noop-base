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
        guard let day = feed.olderDays.first(where: { $0.date == date }) else { return }
        transcript = day.messages + transcript
        archived.removeAll { msg in day.messages.contains { $0.id == msg.id } }
        expandedOlderDays.insert(date)
        persistTranscript()
        bumpUI()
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
        let nutritionContext: CoachNutritionContext?
        let phone: CoachPhoneData
        let actions: CoachActionContext
        if shareHealth {
            let stressLine = await engine.stressIndexLine()
            stress = stressLine.flatMap { line -> Double? in
                let digits = line.filter { $0.isNumber || $0 == "." }
                return Double(digits)
            }
            let bridge = await NoopCoachHost.bridgeInput(
                repo: repo, nutrition: nutrition, selectedDay: selectedDay, stressIndex: stress
            )
            snapshot = NoopRepositoryCoachBridge.buildSnapshot(bridge)
            nutritionContext = await NoopCoachHost.nutritionContext(from: nutrition, day: selectedDay)
            phone = NoopCoachHost.phoneData(from: nutrition)
            actions = await actionContext(nutrition: nutrition)
        } else {
            stress = nil
            let bare = NoopCoachBridgeInput(rows: [NoopCoachDailyRow(day: selectedDay)])
            snapshot = NoopRepositoryCoachBridge.buildSnapshot(bare)
            nutritionContext = nil
            phone = CoachPhoneData()
            actions = CoachActionContext()
        }
        let history: [CoachMessage] = shareHealth ? transcript : []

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
                nutrition: nutritionContext,
                server: route,
                phone: phone,
                actions: actions,
                page: .home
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
                nutrition: nutritionContext,
                phone: phone,
                actions: actions,
                page: .home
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
        let client = try await AccountStore.shared.perform { $0 }
        do {
            return try await client.coachReply(instructions: instructions, messages: turns)
        } catch let error as NoopServerError {
            throw error
        } catch let error as CloudError {
            throw NoopServerError(error)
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
            memory: [],
            recentDecisions: []
        )
    }
}
#endif