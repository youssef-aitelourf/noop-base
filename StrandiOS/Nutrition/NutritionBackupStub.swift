import Foundation
import Observation

/// Backup to the nutrition server is step 4. Until then, setup screens keep compiling without syncing.
@Observable
@MainActor
final class NutritionBackupStub {
    private(set) var needsChoice = false
    private(set) var accountHasCopy = false
    private(set) var lastSyncedAt: Date?
    private(set) var isSyncing = false

    func sync() async {}
    func scheduleSync(after delay: Duration) { _ = delay }
    func export() async throws {}
    func keepThisIPhone() async throws {}
    func useAccountCopy() async throws {}
}