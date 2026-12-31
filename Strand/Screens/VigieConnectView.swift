import SwiftUI
import StrandDesign

/// Full-window Socle sign-in when Vigie has no stored session. No sidebar, no onboarding.
struct VigieConnectView: View {
    @ObservedObject private var pull = VigieServerPull.shared

    @State private var address = UserDefaults.standard.string(forKey: "vigie.serverAddress") ?? ""
    @State private var email = ""
    @State private var password = ""
    @State private var loginError: String?
    @State private var signingIn = false

    var body: some View {
        ZStack {
            StrandPalette.surfaceBase.ignoresSafeArea()
            VStack(alignment: .leading, spacing: NoopMetrics.sectionSpacing) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        BrandMark(size: 28)
                        Text("Vigie")
                            .font(StrandFont.rounded(32, weight: .bold))
                            .foregroundStyle(StrandPalette.textPrimary)
                    }
                    Text("Sign in to your server to load your latest backup. No Bluetooth.")
                        .font(StrandFont.subhead)
                        .foregroundStyle(StrandPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                StrandCard(padding: NoopMetrics.cardPadding) {
                    VStack(alignment: .leading, spacing: NoopMetrics.cardInnerSpacing) {
                        field(String(localized: "Server address"), text: $address)
                        field(String(localized: "Email"), text: $email)
                        SecureField(String(localized: "Password"), text: $password)
                            .textFieldStyle(.roundedBorder)
                        if let loginError {
                            Text(loginError)
                                .font(StrandFont.footnote)
                                .foregroundStyle(StrandPalette.statusCritical)
                        }
                        Button(signingIn ? String(localized: "Signing in…") : String(localized: "Sign in")) {
                            Task { await signInAndPull() }
                        }
                        .disabled(signingIn || pull.busy || address.isEmpty || email.isEmpty || password.isEmpty)
                        .buttonStyle(.borderedProminent)
                    }
                }
                .frame(maxWidth: 420)
                if !pull.status.isEmpty {
                    Text(pull.status)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .alert(String(localized: "Restart needed"), isPresented: $pull.needsRelaunch) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text("Your data has been restored. Quit and reopen Vigie for it to take effect.")
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(StrandFont.caption).foregroundStyle(StrandPalette.textSecondary)
            TextField(title, text: text)
                .textFieldStyle(.roundedBorder)
        }
    }

    private func signInAndPull() async {
        signingIn = true
        loginError = nil
        defer { signingIn = false }
        do {
            try await pull.login(address: address, email: email, password: password)
            UserDefaults.standard.set(address, forKey: "vigie.serverAddress")
            password = ""
            await pull.pull()
        } catch {
            loginError = error.localizedDescription
        }
    }
}