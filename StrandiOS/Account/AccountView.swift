import NoopCloud
import StrandDesign
import SwiftUI

/// "My account", in the menu.
struct AccountView: View {
    private enum PasswordQuestion {
        case recoveryCode, deletion
    }

    private struct ShownCode: Identifiable {
        let id: String
    }

    @State private var store = AccountStore.shared
    @State private var errorText: String?
    @State private var isSigningIn = false
    @State private var isChangingPassword = false
    @State private var isExporting = false
    @State private var isConfirmingLogout = false
    @State private var question: PasswordQuestion?
    @State private var password = ""
    @State private var shownCode: ShownCode?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(accountText("My account"))
                    .font(StrandFont.rounded(28))
                    .foregroundStyle(StrandPalette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let email = store.email {
                    connected(email)
                } else {
                    signedOut
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .tint(StrandPalette.accent)
        .refreshable { await refresh() }
        .task(id: store.credentials) { await refresh() }
        .fullScreenCover(isPresented: $isSigningIn) {
            AccountFlow { isSigningIn = false }
        }
        .sheet(isPresented: $isChangingPassword) { ChangePasswordSheet() }
        .sheet(item: $shownCode) { code in
            NavigationStack { RecoveryCodePage(code: code.id) { shownCode = nil } }
        }
        .alert(
            question == .deletion ? accountText("Delete my account?") : accountText("New recovery code"),
            isPresented: Binding(get: { question != nil }, set: { if !$0 { question = nil } }),
            presenting: question
        ) { asked in
            SecureField(accountText("Password"), text: $password)
            Button(accountText("Cancel"), role: .cancel) { password = "" }
            Button(
                asked == .deletion ? accountText("Delete") : accountText("Create"),
                role: asked == .deletion ? .destructive : nil
            ) { answer(asked) }
        } message: { asked in
            Text(asked == .deletion
                ? accountText("Everything kept on the server for this account is erased at once. Encrypted backups hold it for 14 more days. What is on this phone stays on it.")
                : accountText("The previous code will stop working. Enter your password."))
        }
    }

    // MARK: Signed out

    @ViewBuilder private var signedOut: some View {
        Text(accountText("An account adds nutrition, the coach and a copy of your data. Without one, the strap, sleep and scores still work."))
            .font(StrandFont.body)
            .foregroundStyle(StrandPalette.textSecondary)
        AccountButton(title: accountText("Sign in or use a code")) { isSigningIn = true }
    }

    // MARK: Signed in

    @ViewBuilder private func connected(_ email: String) -> some View {
        NoopCard {
            HStack(spacing: 12) {
                Text(verbatim: email)
                    .font(StrandFont.headline)
                    .foregroundStyle(StrandPalette.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                Text(store.sessionEnded ? accountText("Signed out") : accountText("Connected"))
                    .font(StrandFont.footnote.weight(.semibold))
                    .foregroundStyle(store.sessionEnded ? StrandPalette.statusCritical : StrandPalette.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        (store.sessionEnded ? StrandPalette.statusCritical : StrandPalette.accent).opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
            }
        }
        if store.sessionEnded {
            AccountNote(text: accountText("Your session has ended. Sign in again: nothing is lost."))
            AccountButton(title: accountText("Sign in")) { isSigningIn = true }
        } else {
            AccountErrorNote(text: errorText)
            if let account = store.account { details(account) } else if errorText == nil {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        AccountCard {
            Button { isConfirmingLogout = true } label: {
                AccountRow(title: accountText("Sign out"), color: StrandPalette.accent, showsChevron: false)
            }
            .confirmationDialog(
                accountText("Sign out?"), isPresented: $isConfirmingLogout, titleVisibility: .visible
            ) {
                Button(accountText("Sign out"), role: .destructive) { Task { await store.logout() } }
            } message: {
                Text(accountText("What is on this phone stays on it."))
            }
            if store.account != nil, !store.sessionEnded {
                AccountDivider()
                Button { question = .deletion } label: {
                    AccountRow(
                        title: accountText("Delete my account"), color: StrandPalette.statusCritical, showsChevron: false
                    )
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func details(_ account: CloudAccount) -> some View {
        AccountSection(title: accountText("Devices")) {
            ForEach(Array(account.devices.enumerated()), id: \.element.id) { index, device in
                if index > 0 { AccountDivider() }
                deviceRow(device)
            }
        }
        AccountSection(title: accountText("Security")) {
            Button { isChangingPassword = true } label: { AccountRow(title: accountText("Change the password")) }
            AccountDivider()
            Button { question = .recoveryCode } label: {
                AccountRow(
                    title: accountText("New recovery code"),
                    detail: account.hasRecoveryCode ? nil : accountText("You do not have one yet")
                )
            }
        }
        .buttonStyle(.plain)
        AccountSection(title: accountText("My data")) {
            Button(action: export) {
                AccountRow(title: accountText("Export everything"), showsChevron: !isExporting)
                    .overlay(alignment: .trailing) { if isExporting { ProgressView().padding(.trailing, 16) } }
            }
            .disabled(isExporting)
            if account.owner {
                AccountDivider()
                NavigationLink { InvitationsView() } label: {
                    AccountRow(title: accountText("Invite someone"), detail: accountText("Only you can see this"))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func deviceRow(_ device: CloudDevice) -> some View {
        HStack(spacing: 12) {
            AccountRow(
                title: device.name ?? accountText("Unnamed device"), detail: seen(device), showsChevron: false
            )
            if !device.current {
                Button(accountText("Sign out this device")) {
                    act { try await $0.signOut(deviceID: device.id) }
                }
                .font(StrandFont.subhead.weight(.semibold))
                .foregroundStyle(StrandPalette.accent)
                .frame(minHeight: 44)
                .padding(.trailing, 16)
            }
        }
    }

    private func seen(_ device: CloudDevice) -> String? {
        if device.current { return accountText("This device") }
        guard let date = device.lastSeenAt else { return nil }
        // The server notes the last use once an hour at most.
        if Date().timeIntervalSince(date) < 3600 { return accountText("Seen less than an hour ago") }
        return accountText("Seen \(date.formatted(.relative(presentation: .numeric)))")
    }

    // MARK: Actions

    private func refresh() async {
        guard store.credentials != nil, !store.sessionEnded else { return }
        do {
            try await store.refresh()
            errorText = nil
        } catch is CancellationError {
        } catch {
            errorText = accountErrorText(error, during: .other)
        }
    }

    private func act(_ call: @escaping (CloudClient) async throws -> Void) {
        Task {
            do {
                try await store.perform(call)
                await refresh()
            } catch {
                errorText = accountErrorText(error, during: .other)
            }
        }
    }

    private func answer(_ asked: PasswordQuestion) {
        let typed = password
        password = ""
        Task {
            do {
                switch asked {
                case .deletion:
                    try await store.delete(password: typed)
                case .recoveryCode:
                    shownCode = ShownCode(id: try await store.perform { try await $0.newRecoveryCode(password: typed) })
                    await refresh()
                }
            } catch {
                errorText = accountErrorText(error, during: .password)
            }
        }
    }

    private func export() {
        isExporting = true
        Task {
            defer { isExporting = false }
            do {
                let data = try await store.perform { try await $0.export() }
                FileExport.exportText(
                    String(decoding: data, as: UTF8.self),
                    suggestedName: FileExport.timestampedName("noop-export", ext: "json")
                )
            } catch {
                errorText = accountErrorText(error, during: .other)
            }
        }
    }
}

private struct ChangePasswordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var password = ""
    @State private var isBusy = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            AccountPage(title: accountText("Change the password")) {
                AccountCard {
                    AccountField(title: accountText("Current password"), text: $current, isSecret: true, content: .password)
                    AccountDivider()
                    AccountField(
                        title: accountText("New password"), hint: accountText("12 characters at least"),
                        text: $password, isSecret: true, content: .password
                    )
                }
                .onChange(of: current + password) { errorText = nil }
                AccountErrorNote(text: errorText)
                AccountNote(text: accountText("Your other devices will be signed out."))
            } footer: {
                AccountButton(title: accountText("Change the password"), isBusy: isBusy, action: send)
                    .disabled(current.isEmpty || password.count < CloudPassword.minimumLength)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(accountText("Cancel")) { dismiss() } }
            }
        }
        .tint(StrandPalette.accent)
    }

    private func send() {
        isBusy = true
        errorText = nil
        Task {
            defer { isBusy = false }
            do {
                try await AccountStore.shared.perform { try await $0.changePassword(from: current, to: password) }
                try? await AccountStore.shared.refresh()
                dismiss()
            } catch {
                errorText = accountErrorText(error, during: .password)
            }
        }
    }
}
