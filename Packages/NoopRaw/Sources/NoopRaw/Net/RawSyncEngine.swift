import Foundation

/// What happened to one ready file on its way to the server.
public enum RawUploadResult: Equatable, Sendable {
    /// The server answered `204`: `RawJournal.markSent` was applied (deleted for `stream`, kept
    /// two weeks under `sent` for the other lanes).
    case sent
    /// The server answered `401`: the session has ended. The file stays untouched on disk.
    case needsLogin(String)
    /// The server will never accept this file (`413` / `422`, or larger than 5 MiB). Set aside under
    /// `refused`, never deleted.
    case refused(String)
    /// The server does not know the raw routes yet (`404` / `405`). Files stay untouched.
    case serverOutdated(String)
    /// Network error, `5xx` or unexpected answer. The file stays untouched for a later try.
    case retry(String)
    /// The task was cancelled. The file stays untouched.
    case cancelled
}

/// Applies the raw-copy rules to `RawJournal` around a transport closure.
///
/// The only way a file leaves the ready queue is a transport that returns without error — in the
/// app, `RawServerClient.uploadRaw`, which only returns after a `204`. Every error keeps the file
/// where it is, except a permanent refusal (`413`/`422`), which sets it aside without deleting it.
public struct RawSyncEngine: Sendable {
    public let journal: RawJournal

    public init(journal: RawJournal) {
        self.journal = journal
    }

    /// Uploads one ready file through `transport` and updates the journal accordingly.
    public func upload(
        file: RawFile,
        content: Data,
        transport: @Sendable (RawFile, Data) async throws -> Void
    ) async -> RawUploadResult {
        do {
            try await transport(file, content)
            journal.markSent(file)
            return .sent
        } catch is CancellationError {
            return .cancelled
        } catch let error as RawServerError {
            switch error {
            case .unauthorized(let message):
                return .needsLogin(message)
            case .refused(let status, let message) where status == 413 || status == 422:
                journal.markRefused(file)
                return .refused(message)
            case .fileTooLarge:
                journal.markRefused(file)
                return .refused(error.errorDescription ?? "")
            case .refused(let status, let message) where status == 404 || status == 405:
                return .serverOutdated(message)
            default:
                return .retry(error.errorDescription ?? "")
            }
        } catch {
            return .retry(error.localizedDescription)
        }
    }
}
