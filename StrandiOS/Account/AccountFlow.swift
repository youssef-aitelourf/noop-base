import NoopCloud
import StrandDesign
import SwiftUI

/// Signing in, opening an account from an invitation, and coming back with a recovery code.
struct AccountFlow: View {
    enum Page: Hashable {
        case login, register, recover, recoveryCode(String)
    }

    /// Shown at the first launch only, where the app can also be used without an account.
    var isFirstLaunch = false
    let onFinished: () -> Void

    @State private var path: [Page] = []
    @State private var form = AccountForm()

    var body: some View {
        NavigationStack(path: $path) {
            intro
                .navigationDestination(for: Page.self) { page in
                    switch page {
                    case .login: LoginPage(form: $form, path: $path, onFinished: onFinished)
                    case .register: RegisterPage(form: $form, path: $path)
                    case .recover: RecoverPage(form: $form, path: $path)
                    case .recoveryCode(let code):
                        RecoveryCodePage(code: code, onKept: onFinished).navigationBarBackButtonHidden()
                    }
                }
                .toolbar {
                    if !isFirstLaunch {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(accountText("Close"), action: onFinished)
                        }
                    }
                }
        }
        .tint(StrandPalette.accent)
        .onAppear {
            if let email = AccountStore.shared.email { form.email = email }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text(accountText("Your data, on your phone and on your server"))
                .font(StrandFont.rounded(30))
                .foregroundStyle(StrandPalette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(accountText("An account adds nutrition, the coach and a copy of your data. Without one, the strap, sleep and scores still work."))
                .font(StrandFont.body)
                .foregroundStyle(StrandPalette.textSecondary)
            Spacer()
            Spacer()
            VStack(spacing: 12) {
                AccountButton(title: accountText("Sign in")) { path = [.login] }
                AccountButton(title: accountText("I have an invitation code"), kind: .secondary) { path = [.register] }
                if isFirstLaunch {
                    AccountButton(title: accountText("Continue without an account"), kind: .tertiary, action: onFinished)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StrandPalette.surfaceBase.ignoresSafeArea())
    }
}

/// What has been typed, kept from one page to the next.
struct AccountForm: Equatable {
    var server = ""
    var invitation = ""
    var email = ""
    var password = ""
    var recoveryCode = ""

    var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasEmail: Bool { cleanEmail.contains("@") }
    var hasNewPassword: Bool { password.count >= CloudPassword.minimumLength }
    @MainActor var hasServer: Bool { AccountStore.defaultServer != nil || !server.isEmpty }

    @MainActor func serverURL() throws -> URL {
        if let credentials = AccountStore.shared.credentials { return credentials.server }
        guard let url = AccountStore.defaultServer ?? CloudClient.baseURL(from: server) else {
            throw CloudError.invalidAddress
        }
        return url
    }
}

/// Only in a build that does not know its server.
private struct ServerField: View {
    @Binding var form: AccountForm

    var body: some View {
        if AccountStore.defaultServer == nil, AccountStore.shared.credentials == nil {
            AccountField(title: accountText("Server address"), text: $form.server, content: .URL, keyboard: .URL)
            AccountDivider()
        }
    }
}

private struct LoginPage: View {
    @Binding var form: AccountForm
    @Binding var path: [AccountFlow.Page]
    let onFinished: () -> Void
    @State private var isBusy = false
    @State private var errorText: String?

    var body: some View {
        AccountPage(title: accountText("Sign in")) {
            AccountCard {
                ServerField(form: $form)
                AccountField(title: accountText("Email"), text: $form.email, content: .username, keyboard: .emailAddress)
                AccountDivider()
                AccountField(title: accountText("Password"), text: $form.password, isSecret: true, content: .password)
            }
            .onChange(of: form) { errorText = nil }
            AccountErrorNote(text: errorText)
        } footer: {
            AccountButton(title: accountText("Forgot your password?"), kind: .tertiary) {
                form.password = ""
                path.append(.recover)
            }
            AccountButton(title: accountText("Sign in"), isBusy: isBusy, action: send)
                .disabled(!form.hasServer || !form.hasEmail || form.password.isEmpty)
        }
    }

    private func send() {
        isBusy = true
        errorText = nil
        Task {
            defer { isBusy = false }
            do {
                try await AccountStore.shared.login(
                    server: form.serverURL(), email: form.cleanEmail, password: form.password
                )
                form.password = ""
                onFinished()
            } catch {
                errorText = accountErrorText(error, during: .login)
            }
        }
    }
}

private struct RegisterPage: View {
    @Binding var form: AccountForm
    @Binding var path: [AccountFlow.Page]
    @State private var isBusy = false
    @State private var errorText: String?

    var body: some View {
        AccountPage(
            title: accountText("Create an account"),
            notice: accountText("Your meals, nights and scores will be copied to the server. The person who runs it could read them.")
        ) {
            AccountCard {
                ServerField(form: $form)
                AccountField(
                    title: accountText("Invitation code"), text: $form.invitation, content: .oneTimeCode,
                    codeGroups: CloudCode.invitationGroups
                )
                AccountDivider()
                AccountField(title: accountText("Email"), text: $form.email, content: .username, keyboard: .emailAddress)
                AccountDivider()
                AccountField(
                    title: accountText("Password"), hint: accountText("12 characters at least"),
                    text: $form.password, isSecret: true, content: .password
                )
            }
            .onChange(of: form) { errorText = nil }
            AccountErrorNote(text: errorText)
            AccountNote(text: accountText("Your iPhone's Passwords app can create one and keep it."))
        } footer: {
            AccountButton(title: accountText("Create my account"), isBusy: isBusy, action: send)
                .disabled(
                    !form.hasServer || !form.hasEmail || !form.hasNewPassword
                        || !CloudCode.isComplete(form.invitation, groups: CloudCode.invitationGroups)
                )
        }
    }

    private func send() {
        isBusy = true
        errorText = nil
        Task {
            defer { isBusy = false }
            do {
                let code = try await AccountStore.shared.register(
                    server: form.serverURL(), invitation: form.invitation, email: form.cleanEmail, password: form.password
                )
                form = AccountForm()
                path = [.recoveryCode(code)]
            } catch {
                errorText = accountErrorText(error, during: .register)
            }
        }
    }
}

private struct RecoverPage: View {
    @Binding var form: AccountForm
    @Binding var path: [AccountFlow.Page]
    @State private var isBusy = false
    @State private var errorText: String?

    var body: some View {
        AccountPage(
            title: accountText("New password"),
            subtitle: accountText("Enter the recovery code you received when the account was created."),
            notice: accountText("Lost the code? The person who invited you can give you a new one.")
        ) {
            AccountCard {
                ServerField(form: $form)
                AccountField(title: accountText("Email"), text: $form.email, content: .username, keyboard: .emailAddress)
                AccountDivider()
                AccountField(
                    title: accountText("Recovery code"), text: $form.recoveryCode, codeGroups: CloudCode.recoveryGroups
                )
                AccountDivider()
                AccountField(
                    title: accountText("New password"), hint: accountText("12 characters at least"),
                    text: $form.password, isSecret: true, content: .password
                )
            }
            .onChange(of: form) { errorText = nil }
            AccountErrorNote(text: errorText)
            AccountNote(text: accountText("Your other devices will be signed out, and you will get a new recovery code."))
        } footer: {
            AccountButton(title: accountText("Change the password"), isBusy: isBusy, action: send)
                .disabled(
                    !form.hasServer || !form.hasEmail || !form.hasNewPassword
                        || !CloudCode.isComplete(form.recoveryCode, groups: CloudCode.recoveryGroups)
                )
        }
    }

    private func send() {
        isBusy = true
        errorText = nil
        Task {
            defer { isBusy = false }
            do {
                let code = try await AccountStore.shared.recover(
                    server: form.serverURL(), email: form.cleanEmail, recoveryCode: form.recoveryCode,
                    password: form.password
                )
                form = AccountForm()
                path = [.recoveryCode(code)]
            } catch {
                errorText = accountErrorText(error, during: .recover)
            }
        }
    }
}

/// The only time the code is shown.
struct RecoveryCodePage: View {
    let code: String
    let onKept: () -> Void
    @State private var isCopied = false

    var body: some View {
        AccountPage(
            title: accountText("Keep this code"),
            subtitle: accountText("It lets you back in if you forget your password. It will not be shown again.")
        ) {
            AccountCodeCard(code: code)
            HStack(spacing: 10) {
                AccountButton(title: accountText(isCopied ? "Copied" : "Copy"), kind: .secondary) {
                    // Off the other devices' clipboards, and gone after ten minutes.
                    UIPasteboard.general.setItems(
                        [["public.utf8-plain-text": code]],
                        options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)]
                    )
                    isCopied = true
                }
                ShareLink(item: code) { Text(accountText("Share")) }
                    .buttonStyle(NoopButtonStyle(.secondary, fullWidth: true))
            }
            Text(accountText("Keep it outside this app, for example with your passwords or on paper."))
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textPrimary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    StrandPalette.statusWarning.opacity(0.18),
                    in: RoundedRectangle(cornerRadius: NoopMetrics.cardRadius, style: .continuous)
                )
        } footer: {
            AccountButton(title: accountText("I have kept it"), action: onKept)
        }
        .interactiveDismissDisabled()
    }
}
