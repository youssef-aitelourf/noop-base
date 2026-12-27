#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachMessageView: View {
    let message: CoachMessage
    let runtime: NoopCoachRuntime
    let nutrition: NoopNutritionAppState

    private struct FoodVerifyContext: Identifiable {
        let id = UUID()
        let model: SentenceProposalModel
        let proposal: CoachProposal
        let message: CoachMessage
    }

    @State private var foodVerify: FoodVerifyContext?

    var body: some View {
        switch message.role {
        case .user:
            HStack {
                Spacer(minLength: 48)
                Text(message.content)
                    .font(StrandFont.body)
                    .foregroundStyle(StrandPalette.surfaceBase)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(StrandPalette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        case .assistant:
            VStack(alignment: .leading, spacing: 10) {
                Label {
                    coachLabel("Coach IA")
                } icon: {
                    Image(systemName: "sparkles")
                        .foregroundStyle(StrandPalette.accent)
                }
                .font(StrandFont.footnote.weight(.semibold))
                .foregroundStyle(StrandPalette.textSecondary)

                coachAnswer

                ForEach(message.proposals ?? []) { proposal in
                    NoopCoachProposalCard(
                        proposal: proposal, message: message, runtime: runtime, nutrition: nutrition
                    ) { model in
                        foodVerify = FoodVerifyContext(model: model, proposal: proposal, message: message)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sheet(item: $foodVerify) { context in
                SentenceProposalView(model: context.model) {
                    Task {
                        try? await runtime.accept(context.proposal, in: context.message)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var coachAnswer: some View {
        let visuals = message.visuals ?? []
        let content = message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = content.split(separator: "\n", maxSplits: 1).map(String.init)
        let first = lines.first ?? ""
        let rest = lines.count > 1 ? lines[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        let hasHeadline = !visuals.isEmpty || (!rest.isEmpty && Self.readable(first).characters.count <= 90)

        if hasHeadline, !first.isEmpty {
            markdown(first).font(StrandFont.headline)
        }
        ForEach(Array(visuals.enumerated()), id: \.offset) { _, visual in
            NoopCoachVisualView(visual: visual, date: message.timestamp)
        }
        if !hasHeadline {
            markdown(content)
        } else if !rest.isEmpty {
            markdown(rest)
        }
    }

    private func markdown(_ text: String) -> Text {
        Text(Self.readable(text)).foregroundStyle(StrandPalette.textPrimary)
    }

    static func readable(_ content: String) -> AttributedString {
        let source = content
            .replacing(/(?m)^#{1,6}\s+(.+)$/) { "**\($0.output.1)**" }
            .replacing(/(?m)^(\s*)[-*]\s+/) { "\($0.output.1)• " }
            .replacingOccurrences(of: "|", with: " | ")
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        guard var attributed = try? AttributedString(markdown: source, options: options) else {
            return AttributedString(content)
        }
        attributed.link = nil
        return attributed
    }
}
#endif