import XCTest
@testable import NoopCore

/// Milestone 1 gates: account keys, proposal-only actions, dual-route selection.
final class CoachMilestone1Tests: XCTestCase {
    func testAccountKeyNilWhenSignedOutOrSessionEnded() {
        XCTAssertEqual(
            NoopNutritionAppStateAccountKey.key(server: "https://noop.example.com", email: "a@b.c", sessionEnded: false),
            "https://noop.example.com|a@b.c"
        )
        XCTAssertNil(NoopNutritionAppStateAccountKey.key(server: "https://noop.example.com", email: "a@b.c", sessionEnded: true))
        XCTAssertNil(NoopNutritionAppStateAccountKey.key(server: nil, email: nil, sessionEnded: false))
    }

    func testCoachReplyNeverAppliesActionsOnlyProposals() async {
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(
            NoopCoachBridgeInput(rows: [NoopCoachDailyRow(day: "2026-12-27", recovery: 70, effort: 40)])
        )
        var context = CoachActionContext(hasAccount: true, foods: [], sessions: [], weights: [])
        let beforeFoods = context.foods.count
        let message = await NoopCoachService().reply(
            userMessage: "Ajoute",
            history: [],
            snapshot: snapshot,
            selectedDate: "2026-12-27",
            apiKey: nil,
            server: { _, _ in
                CoachServerReply(
                    text: #"Ok.<action>{"type":"weight","kilograms":74.8}</action>"#,
                    model: "test"
                )
            },
            actions: context
        )
        XCTAssertEqual(context.foods.count, beforeFoods)
        XCTAssertFalse(message.content.contains("<action>"))
        XCTAssertEqual(message.proposals?.map(\.action), [.weight(74.8)])
    }

    func testByokPathUsesCloudProviderNotServerId() async {
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(
            NoopCoachBridgeInput(rows: [NoopCoachDailyRow(day: "2026-12-27")])
        )
        // Stub HTTP would fail; local path should short-circuit without server when key missing.
        let message = await NoopCoachService().reply(
            userMessage: "Hi",
            history: [],
            snapshot: snapshot,
            selectedDate: "2026-12-27",
            apiKey: nil,
            provider: .openai,
            actions: CoachActionContext()
        )
        XCTAssertNotEqual(message.providerUsed, NoopCoachService.serverProviderId)
        XCTAssertNil(message.proposals)
    }
}

/// Mirrors `NoopNutritionAppState.accountKey` without importing the app target.
enum NoopNutritionAppStateAccountKey {
  /// Same contract as `NoopNutritionAppState.accountKey` in the iOS app.
    static func key(server: String?, email: String?, sessionEnded: Bool) -> String? {
        guard let server, let email, !sessionEnded else { return nil }
        return "\(server)|\(email)"
    }

    /// Same stable key `AccountStore.purgeKey(for:)` posts on account deletion.
    static func purgeKey(server: String, email: String) -> String { "\(server)|\(email)" }
}

final class AccountPurgeKeyTests: XCTestCase {
    func testPurgeKeyMatchesAccountConversationKey() {
        let server = "https://noop.example.com"
        let email = "a@example.com"
        XCTAssertEqual(
            NoopNutritionAppStateAccountKey.purgeKey(server: server, email: email),
            NoopNutritionAppStateAccountKey.key(server: server, email: email, sessionEnded: false)
        )
    }
}