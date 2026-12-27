#if os(iOS)
import NoopRaw
import SwiftUI
import StrandDesign
import UIKit

/// "Copie sur mon serveur": the Noop account used for the raw copy, what the server has received,
/// and the full-signal switch. Strings live in `RawCopy.xcstrings` (French and English).
struct ServerCopySettingsView: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var raw = RawDataSync.shared

    @State private var address = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isSigningIn = false
    @State private var loginError: String?
    @State private var confirmsLogout = false
    @State private var fullSignal = true
    @FocusState private var focus: Field?

    private enum Field {
        case address, email, password
    }

    var body: some View {
        ScreenScaffold(title: nil, onRefresh: { await raw.sendNow() }) {
            VStack(alignment: .leading, spacing: NoopMetrics.sectionSpacing) {
                header
                accountCard
                if raw.isConnected {
                    statusCard
                    serverCard
                }
                fullSignalCard
            }
        }
        .onAppear { loadFields() }
        .task { await raw.refreshSummary() }
        .confirmationDialog(rawCopy("Disconnect?"), isPresented: $confirmsLogout, titleVisibility: .visible) {
            Button(role: .destructive) {
                raw.logout()
                password = ""
                email = ""
                loginError = nil
                loadFields()
            } label: {
                Text("Disconnect", tableName: "RawCopy")
            }
            Button(role: .cancel) {} label: {
                Text("Cancel", tableName: "RawCopy")
            }
        } message: {
            Text(
                "Raw files already on your server stay there. Files still on this iPhone are kept.",
                tableName: "RawCopy"
            )
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Copy to my server", tableName: "RawCopy")
                .font(StrandFont.rounded(28))
                .foregroundStyle(StrandPalette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Raw strap data and a daily app backup, sent to your own server.", tableName: "RawCopy")
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Account

    private var accountCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                cardTitle("person.crop.circle.fill", "Account")
                if let session = raw.session {
                    signedIn(session)
                } else {
                    signedOutForm
                }
                if let error = loginError {
                    note(error, warning: true)
                }
            }
        }
    }

    @ViewBuilder
    private func signedIn(_ session: RawServerAccount) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            row("Server", value: session.serverURL.host() ?? session.serverURL.absoluteString)
            row("E-mail", value: session.email)
        }
        if session.expired {
            note("Your session has ended. Enter your password to resume: nothing is erased.", warning: true)
            field("Password", prompt: rawCopy("Password"), text: $password, field: .password)
            button("Reconnect", busy: isSigningIn, enabled: canSignIn, action: signIn)
        } else {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(StrandPalette.accent)
                    .accessibilityHidden(true)
                Text("Connected", tableName: "RawCopy")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
            }
        }
        Button(role: .destructive) {
            confirmsLogout = true
        } label: {
            Text("Disconnect", tableName: "RawCopy")
        }
        .buttonStyle(NoopButtonStyle(.secondary, fullWidth: true))
    }

    private var signedOutForm: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
            note("Your account lives on the server, not here.")
            field("Server address", prompt: rawCopy("noop.example.com"), text: $address, field: .address)
            field("E-mail", prompt: rawCopy("E-mail"), text: $email, field: .email)
            field("Password", prompt: rawCopy("Password"), text: $password, field: .password)
            button("Connect", busy: isSigningIn, enabled: canSignIn, action: signIn)
        }
    }

    private var canSignIn: Bool {
        guard !isSigningIn, !password.isEmpty else { return false }
        if let session = raw.session { return session.expired }
        return !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func signIn() {
        guard canSignIn else { return }
        let targetAddress = raw.session?.serverURL.absoluteString ?? address
        let targetEmail = raw.session?.email ?? email
        isSigningIn = true
        loginError = nil
        focus = nil
        Task { @MainActor in
            defer { isSigningIn = false }
            do {
                try await raw.login(address: targetAddress, email: targetEmail, password: password)
                password = ""
                fullSignal = model.ble.recordsFullSignal
            } catch is CancellationError {
            } catch {
                loginError = rawErrorMessage(error.localizedDescription)
            }
        }
    }

    private func loadFields() {
        if let session = raw.session {
            address = session.serverURL.absoluteString
            email = session.email
        } else if address.isEmpty {
            address = UserDefaults.standard.string(forKey: RawDataSync.serverAddressKey)
                ?? RawDataSync.defaultServerAddress
        }
        fullSignal = model.ble.recordsFullSignal
    }

    // MARK: Status

    private var statusCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                cardTitle("arrow.triangle.2.circlepath", "Copy")
                row("Status", value: stateText)
                row("Received from strap", value: date(raw.lastReceivedAt))
                row("Last sent", value: date(raw.lastSentAt))
                row("Waiting measurements", value: size(raw.waitingLight))
                row("Large files waiting", value: size(raw.waitingHeavy))
                if raw.refusedFiles > 0 {
                    row("Refused files, kept here", value: "\(raw.refusedFiles)")
                }
                if let error = raw.lastError {
                    note(error, warning: true)
                }
                button(
                    "Send now",
                    busy: raw.isSending,
                    enabled: !raw.isSending && raw.isConnected && !raw.sessionExpired
                ) {
                    Task { @MainActor in await raw.sendNow() }
                }
            }
        }
    }

    private var stateText: String {
        if !raw.isConnected { return rawCopy("Account to connect") }
        if raw.sessionExpired { return rawCopy("Session expired") }
        if raw.isSending, raw.waitingLight.files + raw.waitingHeavy.files > 0 { return rawCopy("Sending…") }
        if raw.waitingLight.files > 0 { return rawCopy("Waiting") }
        if raw.waitingHeavy.files > 0 {
            return raw.isOnCheapNetwork || raw.sendsHeavyOnMobile
                ? rawCopy("Waiting") : rawCopy("Waiting for Wi-Fi")
        }
        return raw.lastSentAt == nil ? rawCopy("Nothing to send") : rawCopy("Up to date")
    }

    // MARK: Server summary

    private var serverCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                cardTitle("server.rack", "On the server")
                if raw.serverSummary == nil && raw.isRefreshingSummary {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Loading…", tableName: "RawCopy")
                            .font(StrandFont.footnote)
                            .foregroundStyle(StrandPalette.textSecondary)
                    }
                } else if let summary = raw.serverSummary {
                    if summary.isEmpty {
                        note("Nothing received yet.")
                    } else {
                        VStack(alignment: .leading, spacing: NoopMetrics.space4) {
                            ForEach(Array(summary.enumerated()), id: \.offset) { _, item in
                                laneRow(item)
                            }
                        }
                    }
                }
                if let error = raw.summaryError {
                    note(error, warning: true)
                }
                Button {
                    Task { @MainActor in await raw.refreshSummary() }
                } label: {
                    HStack(spacing: 8) {
                        if raw.isRefreshingSummary {
                            ProgressView().controlSize(.small)
                        }
                        Text("Refresh", tableName: "RawCopy")
                    }
                }
                .buttonStyle(NoopButtonStyle(.secondary, fullWidth: true))
                .disabled(raw.isRefreshingSummary || raw.sessionExpired || !raw.isConnected)
            }
        }
    }

    private func laneRow(_ item: RawServerSummary) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: laneName(item.lane))
                .font(StrandFont.headline)
                .foregroundStyle(StrandPalette.textPrimary)
            row("Files", value: "\(item.files)")
            row("Size", value: bytes(item.bytes))
            row("Records", value: "\(item.records)")
            row("Last received", value: date(item.receivedAt))
        }
        .padding(NoopMetrics.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StrandPalette.surfaceInset, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func laneName(_ lane: String) -> String {
        switch RawLane(rawValue: lane) {
        case .strap: rawCopy("Strap measurements")
        case .stream: rawCopy("Full signal")
        case .app: rawCopy("App copy")
        case nil: lane
        }
    }

    // MARK: Full signal

    private var fullSignalCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                cardTitle("waveform.path.ecg", "Full signal")
                if !raw.isConnected {
                    note("Connect your account so the data can leave this iPhone.", warning: true)
                }
                Toggle(isOn: Binding(
                    get: { fullSignal },
                    set: { newValue in
                        fullSignal = newValue
                        model.ble.setRecordsFullSignal(newValue)
                    }
                )) {
                    Text("Record the full signal", tableName: "RawCopy")
                        .font(StrandFont.subhead)
                        .foregroundStyle(StrandPalette.textPrimary)
                }
                .toggleStyle(.switch)
                .tint(StrandPalette.accent)
                Toggle(isOn: $raw.sendsHeavyOnMobile) {
                    Text("Send large files on mobile data too", tableName: "RawCopy")
                        .font(StrandFont.subhead)
                        .foregroundStyle(StrandPalette.textPrimary)
                }
                .toggleStyle(.switch)
                .tint(StrandPalette.accent)
                note("The optical signal and movement, about 100 times a second. It only exists live: keep the iPhone near you and do not close NOOP. It uses more strap battery and takes about 330 MB a day.")
                if !raw.hasRoom {
                    note("This iPhone has less than 3 GB free: the full signal is paused. The other measurements continue.", warning: true)
                }
            }
        }
    }

    // MARK: Pieces

    private func cardTitle(_ icon: String, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(StrandPalette.accent)
                .accessibilityHidden(true)
            Text(title, tableName: "RawCopy")
                .font(StrandFont.headline)
                .foregroundStyle(StrandPalette.textPrimary)
        }
    }

    private func row(_ title: LocalizedStringKey, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title, tableName: "RawCopy")
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(StrandFont.subhead)
                .monospacedDigit()
                .foregroundStyle(StrandPalette.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }

    private func note(_ key: LocalizedStringKey, warning: Bool = false) -> some View {
        Text(key, tableName: "RawCopy")
            .font(StrandFont.footnote)
            .foregroundStyle(warning ? StrandPalette.statusWarning : StrandPalette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: String, warning: Bool = false) -> some View {
        Text(verbatim: text)
            .font(StrandFont.footnote)
            .foregroundStyle(warning ? StrandPalette.statusWarning : StrandPalette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func button(
        _ title: LocalizedStringKey, busy: Bool, enabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView().controlSize(.small)
                }
                Text(title, tableName: "RawCopy")
            }
        }
        .buttonStyle(NoopButtonStyle(.primary, fullWidth: true))
        .disabled(!enabled)
    }

    @ViewBuilder
    private func field(
        _ title: LocalizedStringKey, prompt: String, text: Binding<String>, field: Field
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title, tableName: "RawCopy")
                .font(StrandFont.caption)
                .foregroundStyle(StrandPalette.textSecondary)
            Group {
                if field == .password {
                    SecureField(prompt, text: text)
                } else {
                    TextField(prompt, text: text)
                }
            }
            .font(StrandFont.body)
            .foregroundStyle(StrandPalette.textPrimary)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(field == .address ? .URL : (field == .email ? .emailAddress : .default))
            .textContentType(field == .password ? .password : (field == .email ? .username : .URL))
            .focused($focus, equals: field)
            .submitLabel(field == .password ? .go : .next)
            .onSubmit {
                if field == .address {
                    focus = .email
                } else if field == .email {
                    focus = .password
                } else {
                    signIn()
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(StrandPalette.surfaceInset, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(StrandPalette.hairline, lineWidth: 1)
            )
        }
    }

    // MARK: Formatting

    private func date(_ date: Date?) -> String {
        guard let date else { return rawCopy("Never") }
        return date.formatted(
            Date.FormatStyle(date: Calendar.current.isDateInToday(date) ? .omitted : .abbreviated, time: .shortened)
                .locale(AppLanguage.activeLocale)
        )
    }

    private func size(_ waiting: RawDataSync.Waiting) -> String {
        guard waiting.files > 0 else { return rawCopy("Nothing") }
        return "\(waiting.files) · \(bytes(waiting.bytes))"
    }

    private func bytes(_ count: Int) -> String {
        count.formatted(.byteCount(style: .file).locale(AppLanguage.activeLocale))
    }
}
#endif
