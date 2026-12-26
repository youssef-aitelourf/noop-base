import NoopCloud
import StrandDesign
import SwiftUI

/// Who may use the server. Only for the person who runs it.
struct InvitationsView: View {
    private struct GivenCode: Identifiable {
        let id: String
        let email: String
    }

    @State private var store = AccountStore.shared
    @State private var invitations: [CloudInvitation]?
    @State private var people: [CloudPerson] = []
    @State private var errorText: String?
    @State private var isBusy = false
    @State private var managed: CloudPerson?
    @State private var givenCode: GivenCode?

    var body: some View {
        AccountPage(title: accountText("Invitations")) {
            AccountErrorNote(text: errorText)
            if let newest = invitations?.first {
                AccountCodeCard(code: newest.code, caption: accountText("For one person, valid for 7 days"))
                ShareLink(item: accountText("Your Noop invitation code: \(newest.code)")) {
                    Text(accountText("Share the code"))
                }
                .buttonStyle(NoopButtonStyle(.primary, fullWidth: true))
            } else if invitations != nil {
                AccountNote(text: accountText("No invitation in progress. A code opens one account."))
            } else if errorText == nil {
                ProgressView().frame(maxWidth: .infinity)
            }
            if let invitations, !invitations.isEmpty {
                AccountSection(title: accountText("In progress")) {
                    ForEach(Array(invitations.enumerated()), id: \.element.id) { index, invitation in
                        if index > 0 { AccountDivider() }
                        row(
                            title: invitation.code,
                            detail: accountText("Expires on \(day(invitation.expiresAt))"),
                            action: accountText("Cancel"), color: StrandPalette.statusCritical
                        ) { act { try await $0.cancelInvitation(invitation.code) } }
                    }
                }
            }
            if !people.isEmpty {
                AccountSection(title: accountText("People")) {
                    ForEach(Array(people.enumerated()), id: \.element.id) { index, person in
                        if index > 0 { AccountDivider() }
                        row(
                            title: person.email,
                            detail: person.disabled
                                ? accountText("Access cut") : accountText("Since \(day(person.createdAt))"),
                            action: accountText("Manage"), color: StrandPalette.accent
                        ) { managed = person }
                        .confirmationDialog(
                            person.email,
                            isPresented: Binding(get: { managed?.id == person.id }, set: { if !$0 { managed = nil } }),
                            titleVisibility: .visible
                        ) {
                            if person.disabled {
                                Button(accountText("Give access back")) {
                                    act { try await $0.setAccess(personID: person.id, allowed: true) }
                                }
                            } else {
                                Button(accountText("New recovery code")) { giveCode(to: person) }
                                Button(accountText("Cut access"), role: .destructive) {
                                    act { try await $0.setAccess(personID: person.id, allowed: false) }
                                }
                            }
                        } message: {
                            Text(person.disabled
                                ? accountText("Their data has been kept.")
                                : accountText("Cutting access signs the person out everywhere. Their data is kept."))
                        }
                    }
                }
                AccountNote(text: accountText("“Manage” cuts access or gives a new recovery code. You do not see the person's data in the app."))
            }
        } footer: {
            AccountButton(title: accountText("Create a code"), kind: .secondary, isBusy: isBusy) {
                isBusy = true
                act { _ = try await $0.invite() }
            }
        }
        .task { await refresh() }
        .sheet(item: $givenCode) { given in
            NavigationStack { GivenCodePage(code: given.id, email: given.email) }
        }
    }

    private func row(
        title: String, detail: String, action: String, color: Color, perform: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            AccountRow(title: title, detail: detail, showsChevron: false)
            Button(action, action: perform)
                .font(StrandFont.subhead.weight(.semibold))
                .foregroundStyle(color)
                .frame(minHeight: 44)
                .padding(.trailing, 16)
        }
    }

    private func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.wide))
    }

    private func refresh() async {
        do {
            let (codes, others) = try await store.perform { client in
                (try await client.invitations(), try await client.people())
            }
            invitations = codes
            people = others
            errorText = nil
        } catch is CancellationError {
        } catch {
            errorText = accountErrorText(error, during: .other)
        }
    }

    private func act(_ call: @escaping (CloudClient) async throws -> Void) {
        Task {
            defer { isBusy = false }
            do {
                try await store.perform(call)
                await refresh()
            } catch {
                errorText = accountErrorText(error, during: .other)
            }
        }
    }

    private func giveCode(to person: CloudPerson) {
        Task {
            do {
                let code = try await store.perform { try await $0.newRecoveryCode(personID: person.id) }
                givenCode = GivenCode(id: code, email: person.email)
            } catch {
                errorText = accountErrorText(error, during: .other)
            }
        }
    }
}

private struct GivenCodePage: View {
    let code: String
    let email: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        AccountPage(
            title: accountText("Code to pass on"),
            subtitle: accountText("With it, \(email) can choose a new password. It will not be shown again.")
        ) {
            AccountCodeCard(code: code)
            ShareLink(item: code) { Text(accountText("Share the code")) }
                .buttonStyle(NoopButtonStyle(.secondary, fullWidth: true))
        } footer: {
            AccountButton(title: accountText("Done")) { dismiss() }
        }
    }
}
