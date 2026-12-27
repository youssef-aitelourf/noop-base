#if os(iOS)
import Foundation
import NoopCore

extension NoopCoachRuntime {
    func accept(_ proposal: CoachProposal, in message: CoachMessage) async throws {
        try await accept(proposal, in: message, replacing: proposal.action)
    }

    func accept(_ proposal: CoachProposal, in message: CoachMessage, replacing action: CoachAction) async throws {
        guard let nutrition else { return }
        guard !applyingProposals.contains(proposal.id), isPending(proposal, in: message) else { return }
        applyingProposals.insert(proposal.id)
        defer { applyingProposals.remove(proposal.id) }
        proposalFailures[proposal.id] = nil
        do {
            var attempted = attemptedDeletions
            try await NoopCoachApply.apply(
                action, of: proposal, message: message, nutrition: nutrition, repo: repo, runtime: self,
                attemptedDeletions: &attempted
            )
            attemptedDeletions = attempted
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            proposalFailures[proposal.id] = error.localizedDescription
            throw error
        }
        setStatus(.accepted, of: proposal, in: message, action: action)
        persistTranscript()
        bumpUI()
    }

    func refuse(_ proposal: CoachProposal, in message: CoachMessage) {
        guard !applyingProposals.contains(proposal.id), isPending(proposal, in: message) else { return }
        proposalFailures[proposal.id] = nil
        setStatus(.refused, of: proposal, in: message)
        persistTranscript()
        bumpUI()
    }

    func coachFoodsFailed(_ proposal: CoachProposal, in message: CoachMessage, detail: String) {
        proposalFailures[proposal.id] = detail
        bumpUI()
    }

    func isPending(_ proposal: CoachProposal, in message: CoachMessage) -> Bool {
        messageById(message.id)?.proposals?.first { $0.id == proposal.id }?.status == .pending
    }

    private func setStatus(
        _ status: CoachProposal.Status, of proposal: CoachProposal, in message: CoachMessage, action: CoachAction? = nil
    ) {
        guard let index = transcript.firstIndex(where: { $0.id == message.id }),
              let proposalIndex = transcript[index].proposals?.firstIndex(where: { $0.id == proposal.id })
        else { return }
        transcript[index].proposals?[proposalIndex].status = status
        if let action { transcript[index].proposals?[proposalIndex].action = action }
    }

    func messageById(_ id: String) -> CoachMessage? {
        transcript.first { $0.id == id }
    }
}
#endif