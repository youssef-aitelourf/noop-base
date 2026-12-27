import XCTest
@testable import NoopCore

/// Seven-day nutrition figures must stay byte-identical with the published noop-whoop app logic
/// (`NutritionDay` totals, `eaten(on:)`, and `HomeCardContent` week bars).
@MainActor
final class NutritionSevenDayTotalsTests: XCTestCase {
  private struct FixtureSource: HomeCardSource {
    let today: String
    let byDay: [String: Nutrients]

    func cardFigure(_ card: HomeCard, on date: String) -> Double? {
      switch card {
      case .meals: eaten(on: date)?.kcal
      case .macros: eaten(on: date)?.protein
      default: nil
      }
    }

    func cardDays(_ card: HomeCard, count: Int, ending date: String) -> [TrendPoint] {
      switch card {
      case .meals: TrendSeries.points(ending: date, count: count) { eaten(on: $0)?.kcal }
      case .macros: TrendSeries.points(ending: date, count: count) { eaten(on: $0)?.protein }
      default: []
      }
    }

    func cardGoal(_: HomeCard, on _: String) -> Double? { nil }
    func cardUsual(_: HomeCard, ending _: String) -> ClosedRange<Double>? { nil }
    func cardTarget(_: HomeCard, on _: String) -> ClosedRange<Double>? { nil }
    func cardShare(_: HomeCard, on _: String) -> Double? { nil }
    func cardMeasuredOn(_: HomeCard, on _: String) -> String? { nil }
    func cardParts(_: HomeCard, on _: String) -> [HomeCardContent.Part] { [] }

    private func eaten(on date: String) -> Nutrients? {
      guard let nutrients = byDay[date] else { return nil }
      return nutrients == .zero ? nil : nutrients
    }
  }

  func testNutritionDayTotalsMatchServerFixture() throws {
    let json = """
    {"date":"2026-12-22","entries":[{"id":"6f0f6a0e-2f0b-4f4e-9d1a-0a4f7a3f1c55","date":"2026-12-22",
    "meal":"lunch","eaten_at":"2026-12-22T11:30:00.250000Z","food_id":"off:1","food_name":"Fromage","brand":null,
    "source":"off","quantity":2,"portion_label":"portion","grams":30,
    "nutrients":{"kcal":67.5,"protein":1,"net_carbs":2,"fat":6,"alcohol":0},
    "per_100":{"kcal":225,"protein":3,"net_carbs":6,"fat":20,"alcohol":0}}],
    "totals":{"kcal":67.5,"protein":1,"net_carbs":2,"fat":6,"alcohol":0},
    "goal":{"start_date":"2026-12-20","protein":150,"net_carbs":200,"fat":70,"kcal":2030}}
    """
    let day = try NoopServerClient.decoder.decode(NutritionDay.self, from: Data(json.utf8))
    XCTAssertEqual(day.totals.kcal, 67.5)
    XCTAssertEqual(day.totals.protein, 1)
    XCTAssertEqual(day.entries.count, 1)
    XCTAssertEqual(day.entries.reduce(.zero) { $0 + $1.nutrients }, day.totals)
  }

  func testSevenDayMealTrendMatchesPublishedLogic() {
    let today = "2026-12-26"
    let byDay: [String: Nutrients] = [
      "2026-12-20": Nutrients(kcal: 2100, protein: 120, netCarbs: 180, fat: 70),
      "2026-12-21": Nutrients(kcal: 2200, protein: 130, netCarbs: 190, fat: 75),
      "2026-12-22": .zero,
      "2026-12-23": Nutrients(kcal: 1950, protein: 110, netCarbs: 170, fat: 65),
      "2026-12-24": Nutrients(kcal: 2400, protein: 150, netCarbs: 220, fat: 80),
      "2026-12-25": Nutrients(kcal: 2050, protein: 125, netCarbs: 185, fat: 72),
      "2026-12-26": Nutrients(kcal: 1800, protein: 95, netCarbs: 160, fat: 60),
    ]
    let source = FixtureSource(today: today, byDay: byDay)
    let content = HomeCardContent(.meals, .large, today, source)

    XCTAssertEqual(content.days.map(\.value), [2100, 2200, nil, 1950, 2400, 2050, 1800])
    XCTAssertEqual(content.figure, 1800)
    XCTAssertEqual(content.averagedDays, 5)
    XCTAssertEqual(content.average, 2140)
    XCTAssertTrue(content.averageLeavesOutToday)
  }
}