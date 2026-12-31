import SwiftUI
import StrandDesign
import NoopRaw

/// The only new Mac screen: sign in to Socle and pull what the iPhone already sent.
struct VigieServerView: View {
    @ObservedObject private var pull = VigieServerPull.shared

    @State private var address = UserDefaults.standard.string(forKey: "vigie.serverAddress") ?? ""
    @State private var email = ""
    @State private var password = ""
    @State private var loginError: String?
    @State private var signingIn = false

    var body: some View {
        ScreenScaffold(title: nil) {
            VStack(alignment: .leading, spacing: NoopMetrics.sectionSpacing) {
                header
                if pull.isConnected {
                    connectedCard
                    actions
                } else {
                    loginCard
                }
                if !pull.status.isEmpty {
                    Text(pull.status)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .task {
            if pull.isConnected {
                try? await pull.refreshSummary()
            }
        }
        .alert(String(localized: "Restart needed"), isPresented: $pull.needsRelaunch) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text("Your data has been restored. Quit and reopen Vigie for it to take effect.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("My server")
                .font(StrandFont.rounded(28))
                .foregroundStyle(StrandPalette.textPrimary)
            Text("Strap data already copied to your server. No Bluetooth.")
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var loginCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                field("Server address", text: $address)
                field("Email", text: $email)
                SecureField("Password", text: $password)
                    .textFieldStyle(.roundedBorder)
                if let loginError {
                    Text(loginError)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.statusCritical)
                }
                Button(signingIn ? String(localized: "Signing in…") : String(localized: "Sign in")) {
                    Task { await signIn() }
                }
                .disabled(signingIn || address.isEmpty || email.isEmpty || password.isEmpty)
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var connectedCard: some View {
        StrandCard(padding: NoopMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Connected")
                    .font(StrandFont.headline)
                    .foregroundStyle(StrandPalette.statusPositive)
                row("Account", pull.account?.email ?? "—")
                row(String(localized: "Latest strap data"), pull.displayedLastBackupDate.map {
                    $0.formatted(date: .abbreviated, time: .shortened)
                } ?? String(localized: "absent"))
                row(String(localized: "Strap files"), "\(pull.syncedStrapFiles) / \(pull.strapFiles)")
                row(String(localized: "Imported samples"), pull.importedSamples > 0 ? "\(pull.importedSamples)" : String(localized: "absent"))
                row(String(localized: "Last pull"), pull.lastPullAt.map { $0.formatted(date: .abbreviated, time: .shortened) }
                    ?? String(localized: "absent"))
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button(pull.busy ? String(localized: "Working…") : String(localized: "Refresh")) {
                Task { await pull.pull() }
            }
            .disabled(pull.busy)
            .buttonStyle(.borderedProminent)
            Button(String(localized: "Re-import all")) {
                Task { await pull.pull(forceFull: true) }
            }
            .disabled(pull.busy)
            Button(String(localized: "Sign out")) {
                pull.logout()
                password = ""
            }
            .disabled(pull.busy)
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(StrandFont.caption).foregroundStyle(StrandPalette.textSecondary)
            TextField(title, text: text)
                .textFieldStyle(.roundedBorder)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(StrandPalette.textSecondary)
            Spacer()
            Text(value).foregroundStyle(StrandPalette.textPrimary)
        }
        .font(StrandFont.subhead)
    }

    private func signIn() async {
        signingIn = true
        loginError = nil
        defer { signingIn = false }
        do {
            try await pull.login(address: address, email: email, password: password)
            UserDefaults.standard.set(address, forKey: "vigie.serverAddress")
            password = ""
        } catch {
            loginError = error.localizedDescription
        }
    }
}
