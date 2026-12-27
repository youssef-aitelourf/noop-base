import Foundation
import NoopCloud
import NoopCore

/// Minimal read surface nutrition screens need, backed by on-device NOOP data and the signed-in server.
/// Milestone 2 ports UI from the published app onto this protocol instead of `NoopNutritionAppState`.
@MainActor
protocol NoopNutritionHost: AnyObject {
  var statusMessage: String? { get }
  var selectedDay: String { get }
  func setSelectedDay(_ day: String)
  func weightEntries() async -> [WeightEntry]
  func steps(on day: String) async -> Int?
  func meters(on day: String) async -> Double?
  func workouts(on day: String) async -> [ManualSession]
  func energyCorrection() async -> EnergyCorrection?
  func estimatedEnergy(on day: String) async -> EnergyBurned?
  func signedInServerClient() async throws -> CloudClient
}

/// Bridges the existing `Repository` and `AccountStore` until dedicated nutrition stores land in Milestone 2.
@MainActor
final class RepositoryNutritionHost: NoopNutritionHost {
  private let repo: Repository
  private let accounts: AccountStore

  init(repo: Repository, accounts: AccountStore = .shared) {
    self.repo = repo
    self.accounts = accounts
  }

  var statusMessage: String? { accounts.sessionEnded ? nil : accounts.email }
  var selectedDay: String { Repository.localDayKey(Date()) }

  func setSelectedDay(_ day: String) {
    // Day-scoped nutrition UI will set this in Milestone 2.
    _ = day
  }

  func weightEntries() async -> [WeightEntry] { [] }

  func steps(on day: String) async -> Int? {
    await repo.days.first { $0.day == day }?.steps
  }

  func meters(on day: String) async -> Double? { nil }

  func workouts(on day: String) async -> [ManualSession] { [] }

  func energyCorrection() async -> EnergyCorrection? { nil }

  func estimatedEnergy(on day: String) async -> EnergyBurned? { nil }

  func signedInServerClient() async throws -> CloudClient {
    try await accounts.perform { client in client }
  }
}