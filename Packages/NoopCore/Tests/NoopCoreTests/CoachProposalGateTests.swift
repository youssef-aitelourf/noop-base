import XCTest
@testable import NoopCore

final class CoachProposalGateTests: XCTestCase {
    func testRefuseMarksProposalWithoutMutatingAction() {
        var message = CoachMessage(
            role: .assistant,
            content: "Voilà.",
            proposals: [CoachProposal(action: .weight(72.5))]
        )
        XCTAssertEqual(message.proposals?.first?.status, .pending)
        message.proposals?[0].status = .refused
        XCTAssertEqual(message.proposals?.first?.action, .weight(72.5))
        XCTAssertEqual(message.proposals?.first?.status, .refused)
    }

    func testAcceptReplacesEditableAction() {
        var proposal = CoachProposal(action: .logWater(milliliters: 250))
        let edited: CoachAction = .logWater(milliliters: 300)
        proposal.action = edited
        proposal.status = .accepted
        XCTAssertEqual(proposal.action, .logWater(milliliters: 300))
        XCTAssertEqual(proposal.status, .accepted)
    }

    func testAccountKeysDifferPerEmail() {
        let a = NoopNutritionAppStateAccountKey.key(server: "https://noop.example.com", email: "a@b.c", sessionEnded: false)
        let b = NoopNutritionAppStateAccountKey.key(server: "https://noop.example.com", email: "d@e.f", sessionEnded: false)
        XCTAssertNotEqual(a, b)
    }
}