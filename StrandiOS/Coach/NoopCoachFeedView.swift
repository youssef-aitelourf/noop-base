#if os(iOS)
import NoopCore
import SwiftUI
import StrandDesign

struct NoopCoachFeedView: View {
    @EnvironmentObject var coach: AICoachEngine
    let runtime: NoopCoachRuntime
    let nutrition: NoopNutritionAppState

    var body: some View {
        let feed = runtime.feed
        let _ = coach.noopCoachRevision
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if !feed.olderDays.isEmpty {
                        ForEach(feed.olderDays) { day in
                            if runtime.expandedOlderDays.contains(day.date) {
                                coachFormatted("Messages du %@", day.date)
                                    .font(StrandFont.footnote.weight(.semibold))
                                    .foregroundStyle(StrandPalette.textSecondary)
                            } else {
                                Button {
                                    runtime.loadOlderDay(day.date)
                                } label: {
                                    Label {
                                        coachFormatted("Messages du %@", day.date)
                                    } icon: {
                                        Image(systemName: "clock.arrow.circlepath")
                                    }
                                        .font(StrandFont.subhead)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(StrandPalette.accent)
                            }
                        }
                    }
                    ForEach(runtime.messagesForDisplay(feed: feed)) { message in
                        NoopCoachMessageView(message: message, runtime: runtime, nutrition: nutrition)
                            .id(message.id)
                    }
                    if coach.sending {
                        typingIndicator.id("typing")
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(minHeight: 220, maxHeight: 460)
            .onChangeCompat(of: coach.noopCoachRevision) { _ in scrollToEnd(proxy) }
            .onChangeCompat(of: coach.sending) { _ in scrollToEnd(proxy) }
        }
    }

    private var typingIndicator: some View {
        HStack(spacing: 6) {
            ProgressView()
            coachLabel("Coach réfléchit…")
                .font(StrandFont.footnote)
                .foregroundStyle(StrandPalette.textSecondary)
        }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if coach.sending {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = runtime.messagesForDisplay(feed: runtime.feed).last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}
#endif