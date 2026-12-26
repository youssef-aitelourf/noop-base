import NoopCloud
import StrandDesign
import SwiftUI

@MainActor private func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

/// One screen of the sign-in flow: a title, the content, and the main action within reach of the thumb.
struct AccountPage<Content: View, Footer: View>: View {
    let title: String
    var subtitle: String?
    /// Above the main action. Leaves its place to the form while the keyboard is up.
    var notice: String?
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer
    @State private var isTyping = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(StrandFont.rounded(28))
                        .foregroundStyle(StrandPalette.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle).font(StrandFont.body).foregroundStyle(StrandPalette.textSecondary)
                    }
                }
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .onTapGesture(perform: dismissKeyboard)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if let notice, !isTyping {
                    Text(notice)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                footer()
            }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(StrandPalette.surfaceBase)
        }
        .background(StrandPalette.surfaceBase.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isTyping = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isTyping = false
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

/// Rows in one card, with a line between them.
struct AccountCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        NoopCard(padding: 0) {
            VStack(spacing: 0) { content() }
                .clipShape(RoundedRectangle(cornerRadius: NoopMetrics.cardRadius, style: .continuous))
        }
    }
}

struct AccountDivider: View {
    var body: some View {
        Rectangle().fill(StrandPalette.hairline).frame(height: 1).padding(.leading, 16)
    }
}

struct AccountSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(StrandFont.footnote.weight(.semibold))
                .foregroundStyle(StrandPalette.textSecondary)
                .padding(.leading, 6)
                .accessibilityAddTraits(.isHeader)
            AccountCard(content: content)
        }
    }
}

struct AccountField: View {
    let title: String
    /// Next to the title, so that it stays readable above the keyboard.
    var hint: String? = nil
    @Binding var text: String
    var isSecret = false
    var content: UITextContentType?
    var keyboard = UIKeyboardType.default
    /// Laid out in this many groups of four, once complete: a change while typing would lose characters.
    var codeGroups: Int?
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(title).fontWeight(.semibold)
                if let hint { Text(hint) }
            }
            .font(StrandFont.footnote)
            .foregroundStyle(StrandPalette.textSecondary)
            .accessibilityHidden(true)
            Group {
                if isSecret {
                    SecureField(text: $text) { Text(verbatim: "") }
                } else {
                    TextField(text: $text) { Text(verbatim: "") }
                }
            }
            .font(codeGroups == nil ? StrandFont.body : .system(.body, design: .monospaced))
            .foregroundStyle(StrandPalette.textPrimary)
            .textContentType(content)
            .keyboardType(keyboard)
            .textInputAutocapitalization(codeGroups == nil ? .never : .characters)
            .autocorrectionDisabled()
            .focused($isFocused)
            .accessibilityLabel([title, hint].compactMap { $0 }.joined(separator: ", "))
            .accessibilityIdentifier(title)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onChange(of: text) { _, _ in
            guard let codeGroups, CloudCode.isComplete(text, groups: codeGroups) else { return }
            layOut()
        }
        .onChange(of: isFocused) { _, focused in
            if !focused { layOut() }
        }
    }

    private func layOut() {
        guard let codeGroups else { return }
        let laidOut = CloudCode.format(text, groups: codeGroups)
        if laidOut != text { text = laidOut }
    }
}

struct AccountNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(StrandFont.footnote)
            .foregroundStyle(StrandPalette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 6)
    }
}

struct AccountErrorNote: View {
    let text: String?

    var body: some View {
        if let text { label(text) }
    }

    private func label(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.circle.fill")
            .font(StrandFont.subhead)
            .foregroundStyle(StrandPalette.statusCritical)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 6)
            .onAppear { AccessibilityNotification.Announcement(text).post() }
    }
}

struct AccountButton: View {
    let title: String
    var kind = NoopButtonKind.primary
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button {
            dismissKeyboard()
            action()
        } label: {
            if isBusy { ProgressView().tint(StrandPalette.goldDeepText) } else { Text(title) }
        }
        .buttonStyle(NoopButtonStyle(kind, fullWidth: true))
        .disabled(isBusy)
        .accessibilityLabel(title)
    }
}

/// A row that opens something.
struct AccountRow: View {
    let title: String
    var detail: String?
    var color = StrandPalette.textPrimary
    var showsChevron = true

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(StrandFont.body).foregroundStyle(color)
                if let detail {
                    Text(detail).font(StrandFont.footnote).foregroundStyle(StrandPalette.textSecondary)
                }
            }
            Spacer(minLength: 8)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(StrandPalette.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// A code in large letters, two groups a line.
struct AccountCodeCard: View {
    let code: String
    var caption: String?

    var body: some View {
        let groups = code.split(separator: "-").map(String.init)
        NoopCard {
            VStack(spacing: 6) {
                if let caption {
                    Text(caption).font(StrandFont.footnote).foregroundStyle(StrandPalette.textSecondary)
                }
                ForEach(Array(stride(from: 0, to: groups.count, by: 2)), id: \.self) { start in
                    Text(verbatim: groups[start..<min(start + 2, groups.count)].joined(separator: "-"))
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .foregroundStyle(StrandPalette.textPrimary)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([caption, code].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("account.code")
    }
}
