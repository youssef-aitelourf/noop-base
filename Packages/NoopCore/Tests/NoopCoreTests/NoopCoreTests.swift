import Foundation
import XCTest
@testable import NoopCore

final class NoopCoreTests: XCTestCase {

    // MARK: - 1. WHOOP API v2 Official JSON Schema Decoding

    func testWhoopV2JSONDecoding() throws {
        let cycleJSON = """
        {
          "id": 93845,
          "user_id": 10129,
          "created_at": "2026-12-14T22:45:00.000Z",
          "updated_at": "2026-12-15T18:20:00.000Z",
          "start": "2026-12-14T22:45:00.000Z",
          "end": null,
          "timezone_offset": "+01:00",
          "score_state": "SCORED",
          "score": {
            "strain": 15.4,
            "kilojoules": 10450.5,
            "average_heart_rate": 72,
            "max_heart_rate": 184
          }
        }
        """.data(using: .utf8)!

        let recoveryJSON = """
        {
          "cycle_id": 93845,
          "sleep_id": "a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d",
          "user_id": 10129,
          "created_at": "2026-12-15T06:32:00.000Z",
          "updated_at": "2026-12-15T06:32:00.000Z",
          "score_state": "SCORED",
          "score": {
            "user_calibrating": false,
            "recovery_score": 82.0,
            "resting_heart_rate": 49.0,
            "hrv_rmssd_milli": 88.4,
            "spo2_percentage": 97.8,
            "skin_temp_celsius": 33.35
          }
        }
        """.data(using: .utf8)!

        let sleepJSON = """
        {
          "id": "a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d",
          "cycle_id": 93845,
          "user_id": 10129,
          "created_at": "2026-12-15T06:30:00.000Z",
          "updated_at": "2026-12-15T06:30:00.000Z",
          "start": "2026-12-14T22:45:00.000Z",
          "end": "2026-12-15T06:30:00.000Z",
          "timezone_offset": "+01:00",
          "nap": false,
          "score_state": "SCORED",
          "score": {
            "stage_summary": {
              "total_in_bed_time_milli": 27900000,
              "total_awake_time_milli": 2100000,
              "total_no_data_time_milli": 0,
              "total_light_sleep_time_milli": 14200000,
              "total_slow_wave_sleep_time_milli": 5600000,
              "total_rem_sleep_time_milli": 6000000,
              "sleep_cycle_count": 5,
              "disturbance_count": 6
            },
            "sleep_needed": {
              "baseline_milli": 27360000,
              "need_from_sleep_debt_milli": 900000,
              "need_from_recent_strain_milli": 1200000,
              "need_from_recent_nap_milli": -600000
            },
            "respiratory_rate": 14.3,
            "sleep_performance_percentage": 89.0,
            "sleep_consistency_percentage": 86.0,
            "sleep_efficiency_percentage": 92.5
          }
        }
        """.data(using: .utf8)!

        let workoutJSON = """
        {
          "id": "f9e8d7c6-b5a4-4321-9876-543210fedcba",
          "user_id": 10129,
          "created_at": "2026-12-15T18:15:00.000Z",
          "updated_at": "2026-12-15T18:15:00.000Z",
          "start": "2026-12-15T17:15:00.000Z",
          "end": "2026-12-15T18:15:00.000Z",
          "timezone_offset": "+01:00",
          "sport_id": 84,
          "sport_name": "Padel",
          "score_state": "SCORED",
          "score": {
            "strain": 14.6,
            "average_heart_rate": 146,
            "max_heart_rate": 179,
            "kilojoules": 2410.0,
            "percent_recorded": 99.8,
            "distance_meter": null,
            "altitude_gain_meter": null,
            "altitude_change_meter": null,
            "zone_durations": {
              "zone_zero_milli": 180000,
              "zone_one_milli": 600000,
              "zone_two_milli": 1140000,
              "zone_three_milli": 960000,
              "zone_four_milli": 540000,
              "zone_five_milli": 180000
            }
          }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let cycle = try decoder.decode(WhoopCycle.self, from: cycleJSON)
        let recovery = try decoder.decode(WhoopRecovery.self, from: recoveryJSON)
        let sleep = try decoder.decode(WhoopSleep.self, from: sleepJSON)
        let workout = try decoder.decode(WhoopWorkout.self, from: workoutJSON)

        XCTAssertEqual(cycle.id, 93845)
        XCTAssertNil(cycle.end)
        XCTAssertEqual(cycle.score?.strain, 15.4)

        XCTAssertEqual(recovery.cycleId, 93845)
        XCTAssertEqual(recovery.score?.recoveryScore, 82.0)
        XCTAssertEqual(recovery.score?.hrvRmssdMilli, 88.4)
        XCTAssertEqual(recovery.score?.spo2Percentage, 97.8)

        XCTAssertEqual(sleep.id, "a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d")
        XCTAssertEqual(sleep.score?.stageSummary.totalAsleepMilli, 25_800_000)
        XCTAssertEqual(sleep.score?.sleepNeeded.totalNeededMilli, 28_860_000)

        XCTAssertEqual(workout.sportId, 84)
        XCTAssertEqual(workout.sportName, "Padel")
        XCTAssertEqual(workout.score?.zoneDurations.totalMilli, 3_600_000)
    }

    // MARK: - 2. Synthetic Generator Invariants & Scenario Dynamics

    func testSyntheticGeneratorInvariantsAndDeterminism() throws {
        let fixedRef = Date(timeIntervalSince1970: 1_765_800_000) // Fixed reference timestamp

        let runA = SyntheticWhoopGenerator.generate(scenario: .balanced, seed: 42, referenceDate: fixedRef)
        let runB = SyntheticWhoopGenerator.generate(scenario: .balanced, seed: 42, referenceDate: fixedRef)
        let runDifferentSeed = SyntheticWhoopGenerator.generate(scenario: .balanced, seed: 99, referenceDate: fixedRef)

        XCTAssertEqual(runA.dataset, runB.dataset, "Generator must be 100% deterministic for identical seed")
        XCTAssertEqual(runA.journal, runB.journal)
        XCTAssertNotEqual(runA.dataset.recoveries, runDifferentSeed.dataset.recoveries)

        let ds = runA.dataset
        XCTAssertEqual(ds.profile.userId, 404040)
        XCTAssertEqual(ds.profile.email, "youssef@local.dev")
        XCTAssertEqual(ds.profile.firstName, "Youssef")
        XCTAssertEqual(ds.profile.lastName, "Athlete")
        XCTAssertEqual(ds.bodyMeasurement.heightMeter, 1.79)
        XCTAssertEqual(ds.bodyMeasurement.weightKilogram, 75.4)
        XCTAssertEqual(ds.bodyMeasurement.maxHeartRate, 193)

        XCTAssertEqual(ds.cycles.count, 30)
        XCTAssertEqual(ds.recoveries.count, 30)
        XCTAssertEqual(runA.journal.count, 30)
        XCTAssertGreaterThanOrEqual(ds.sleeps.count, 30)
        XCTAssertFalse(ds.workouts.isEmpty)

        for rec in ds.recoveries {
            let s = try XCTUnwrap(rec.score)
            XCTAssertTrue((1.0...99.0).contains(s.recoveryScore))
            XCTAssertTrue((25.0...160.0).contains(s.hrvRmssdMilli ?? 0))
            XCTAssertTrue((40.0...85.0).contains(try XCTUnwrap(s.restingHeartRate)))
            XCTAssertTrue((93.0...100.0).contains(try XCTUnwrap(s.spo2Percentage)))
            XCTAssertTrue((32.0...35.5).contains(try XCTUnwrap(s.skinTempCelsius)))
        }

        for sleep in ds.sleeps {
            let score = try XCTUnwrap(sleep.score)
            let st = score.stageSummary
            let sumInBed = st.totalAwakeTimeMilli
                + st.totalNoDataTimeMilli
                + st.totalLightSleepTimeMilli
                + st.totalSlowWaveSleepTimeMilli
                + st.totalRemSleepTimeMilli
            XCTAssertEqual(sumInBed, st.totalInBedTimeMilli, "Sleep stages must sum exactly to totalInBedTimeMilli")
            XCTAssertTrue((0.0...100.0).contains(try XCTUnwrap(score.sleepPerformancePercentage)))
            XCTAssertTrue((0.0...100.0).contains(try XCTUnwrap(score.sleepEfficiencyPercentage)))
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        for workout in ds.workouts {
            let score = try XCTUnwrap(workout.score)
            XCTAssertTrue((0.0...21.0).contains(score.strain))
            XCTAssertGreaterThan(score.zoneDurations.totalMilli, 0)

            let start = try XCTUnwrap(formatter.date(from: workout.start))
            let end = try XCTUnwrap(formatter.date(from: workout.end))
            let wallMilli = Int((end.timeIntervalSince(start) * 1000.0).rounded())
            XCTAssertEqual(score.zoneDurations.totalMilli, wallMilli, "Workout zone durations must match start..end duration")
        }
    }

    func testDistinctScenarioDynamics() {
        let fixedRef = Date(timeIntervalSince1970: 1_765_800_000)

        let recoveryGen = SyntheticWhoopGenerator.generate(scenario: .recoveryWeek, seed: 42, referenceDate: fixedRef)
        let balancedGen = SyntheticWhoopGenerator.generate(scenario: .balanced, seed: 42, referenceDate: fixedRef)
        let peakGen = SyntheticWhoopGenerator.generate(scenario: .peakTraining, seed: 42, referenceDate: fixedRef)
        let overreachGen = SyntheticWhoopGenerator.generate(scenario: .overreaching, seed: 42, referenceDate: fixedRef)

        let recSnap = NoopAnalyticsEngine.buildSnapshot(dataset: recoveryGen.dataset, journal: recoveryGen.journal, scenario: .recoveryWeek)
        let balSnap = NoopAnalyticsEngine.buildSnapshot(dataset: balancedGen.dataset, journal: balancedGen.journal, scenario: .balanced)
        let peakSnap = NoopAnalyticsEngine.buildSnapshot(dataset: peakGen.dataset, journal: peakGen.journal, scenario: .peakTraining)
        let overSnap = NoopAnalyticsEngine.buildSnapshot(dataset: overreachGen.dataset, journal: overreachGen.journal, scenario: .overreaching)

        XCTAssertGreaterThan(recSnap.baselines.avgRecovery, balSnap.baselines.avgRecovery)
        XCTAssertGreaterThan(balSnap.baselines.avgRecovery, overSnap.baselines.avgRecovery)
        XCTAssertGreaterThan(recSnap.baselines.avgHrv, overSnap.baselines.avgHrv)
        XCTAssertGreaterThan(overSnap.baselines.avgRhr, recSnap.baselines.avgRhr)
        XCTAssertGreaterThan(peakSnap.baselines.avgStrain, recSnap.baselines.avgStrain)
    }

    // MARK: - 3. Analytics Engine: Zones, Strain Targets, Health Monitor & Habit Impacts

    func testRecoveryZonesAndStrainTargets() {
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 85), .green)
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 67), .green)
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 66.9), .yellow)
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 34), .yellow)
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 33.9), .red)
        XCTAssertEqual(NoopAnalyticsEngine.recoveryZone(for: 15), .red)

        let peak = NoopAnalyticsEngine.strainTarget(for: 90)
        XCTAssertEqual(peak, StrainTarget(min: 16.0, max: 19.5, labelFr: "All Out / Pic"))

        let highGreen = NoopAnalyticsEngine.strainTarget(for: 72)
        XCTAssertEqual(highGreen, StrainTarget(min: 13.5, max: 17.0, labelFr: "Optimal élevé"))

        let midYellow = NoopAnalyticsEngine.strainTarget(for: 55)
        XCTAssertEqual(midYellow, StrainTarget(min: 10.0, max: 13.5, labelFr: "Maintien actif"))

        let lowYellow = NoopAnalyticsEngine.strainTarget(for: 40)
        XCTAssertEqual(lowYellow, StrainTarget(min: 7.5, max: 10.5, labelFr: "Modéré"))

        let redTarget = NoopAnalyticsEngine.strainTarget(for: 22)
        XCTAssertEqual(redTarget, StrainTarget(min: 0.0, max: 7.5, labelFr: "Récupération active"))
    }

    func testSnapshotHealthMonitorAndHabitImpacts() throws {
        let fixedRef = Date(timeIntervalSince1970: 1_765_800_000)
        let generated = SyntheticWhoopGenerator.generate(scenario: .balanced, seed: 42, referenceDate: fixedRef)
        let snapshot = NoopAnalyticsEngine.buildSnapshot(
            dataset: generated.dataset,
            journal: generated.journal,
            scenario: .balanced
        )

        XCTAssertEqual(snapshot.days.count, 30)
        XCTAssertEqual(snapshot.latestDay, snapshot.days.last)
        XCTAssertGreaterThan(snapshot.baselines.hrvStdDev, 0.0)
        XCTAssertGreaterThan(snapshot.baselines.rhrStdDev, 0.0)

        // Verify all 5 WHOOP 4.0 Health Monitor metrics
        XCTAssertEqual(snapshot.healthMonitor.count, 5)
        let kinds = Set(snapshot.healthMonitor.map(\.kind))
        XCTAssertEqual(kinds, Set([.rhr, .hrv, .respiratoryRate, .spo2, .skinTemp]))

        // Verify HabitImpact across all 9 NoopHabits definitions
        XCTAssertEqual(snapshot.habitImpacts.count, NoopHabits.definitions.count)
        let alcoholImpact = try XCTUnwrap(snapshot.habitImpacts.first(where: { $0.key == .alcohol }))
        XCTAssertGreaterThanOrEqual(alcoholImpact.occurrences, 2)
        XCTAssertLessThan(try XCTUnwrap(alcoholImpact.deltaRecovery), 0.0, "Alcohol should negatively impact next-day Recovery")

        let magnesiumImpact = try XCTUnwrap(snapshot.habitImpacts.first(where: { $0.key == .magnesium }))
        XCTAssertGreaterThanOrEqual(magnesiumImpact.occurrences, 2)
        XCTAssertGreaterThan(try XCTUnwrap(magnesiumImpact.deltaRecovery), 0.0, "Magnesium should positively impact next-day Recovery")
    }

    func testHabitImpactMinimumOccurrencesThreshold() {
        let profile = WhoopProfile(userId: 1, email: "a@b.c", firstName: "A", lastName: "B")
        let body = WhoopBodyMeasurement(heightMeter: 1.80, weightKilogram: 75.0, maxHeartRate: 190)

        // 4 days: D1..D4 so D1->D2, D2->D3, D3->D4 give 3 next-day transitions
        let dates = ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04"]
        let recScores = [70.0, 90.0, 86.0, 60.0]
        let hrvScores = [70.0, 92.0, 88.0, 62.0]

        var cycles: [WhoopCycle] = []
        var recoveries: [WhoopRecovery] = []
        for i in 0..<4 {
            let cid = i + 1
            cycles.append(
                WhoopCycle(
                    id: cid,
                    userId: 1,
                    createdAt: "\(dates[i])T07:00:00Z",
                    updatedAt: "\(dates[i])T07:00:00Z",
                    start: "\(dates[i])T07:00:00Z",
                    end: "\(dates[i])T22:00:00Z",
                    timezoneOffset: "+00:00",
                    scoreState: .scored,
                    score: nil
                )
            )
            recoveries.append(
                WhoopRecovery(
                    cycleId: cid,
                    sleepId: "s-\(cid)",
                    userId: 1,
                    createdAt: "\(dates[i])T07:00:00Z",
                    updatedAt: "\(dates[i])T07:00:00Z",
                    scoreState: .scored,
                    score: WhoopRecoveryScore(
                        userCalibrating: false,
                        recoveryScore: recScores[i],
                        restingHeartRate: 50,
                        hrvRmssdMilli: hrvScores[i],
                        spo2Percentage: nil,
                        skinTempCelsius: nil
                    )
                )
            )
        }

        // Magnesium true on D1 (next day D2 = 90%) and D2 (next day D3 = 86%), false on D3 (next day D4 = 60%) -> 2 occurrences!
        // Alcohol true ONLY on D3 (1 occurrence < 2) -> deltaRecovery must be nil!
        let journal: [String: JournalEntry] = [
            "2026-12-01": JournalEntry(date: "2026-12-01", habits: [.magnesium: true, .alcohol: false], updatedAt: "2026-12-01T21:00:00Z"),
            "2026-12-02": JournalEntry(date: "2026-12-02", habits: [.magnesium: true, .alcohol: false], updatedAt: "2026-12-02T21:00:00Z"),
            "2026-12-03": JournalEntry(date: "2026-12-03", habits: [.magnesium: false, .alcohol: true], updatedAt: "2026-12-03T21:00:00Z"),
        ]

        let dataset = WhoopDataset(
            source: .live,
            generatedAt: "2026-12-04T12:00:00Z",
            profile: profile,
            bodyMeasurement: body,
            cycles: cycles,
            recoveries: recoveries,
            sleeps: [],
            workouts: []
        )

        let snap = NoopAnalyticsEngine.buildSnapshot(dataset: dataset, journal: journal, scenario: .balanced)
        let mag = snap.habitImpacts.first(where: { $0.key == .magnesium })
        XCTAssertEqual(mag?.occurrences, 2)
        XCTAssertEqual(mag?.avgRecoveryWith, 88.0)
        XCTAssertEqual(mag?.avgRecoveryWithout, 60.0)
        XCTAssertEqual(mag?.deltaRecovery, 28.0)
        XCTAssertEqual(mag?.deltaHrv, 28.0)

        let alc = snap.habitImpacts.first(where: { $0.key == .alcohol })
        XCTAssertEqual(alc?.occurrences, 1)
        XCTAssertNil(alc?.deltaRecovery, "Habits with < 2 occurrences must return nil deltaRecovery")
    }

    // MARK: - 4. AI Coach Provider Detection, Masked Keys & Local French Coach

    func testProviderDetectionAndMaskedPreview() {
        XCTAssertEqual(NoopCoachService.detectProvider(apiKey: "sk-ant-api03-abcdef4f2a", preferred: .auto), .anthropic)
        XCTAssertEqual(NoopCoachService.detectProvider(apiKey: "sk-proj-9876543210abcd", preferred: .auto), .openai)
        XCTAssertEqual(NoopCoachService.detectProvider(apiKey: "AIzaSyD-1234567890xyz", preferred: .auto), .gemini)

        // Respect explicit non-.auto provider when key is non-empty
        XCTAssertEqual(NoopCoachService.detectProvider(apiKey: "custom-proxy-token", preferred: .openai), .openai)
        XCTAssertNil(NoopCoachService.detectProvider(apiKey: "   ", preferred: .anthropic))
        XCTAssertNil(NoopCoachService.detectProvider(apiKey: nil, preferred: .auto))

        XCTAssertEqual(NoopCoachService.maskedKeyPreview("sk-ant-api03-abcdef4f2a"), "sk-ant-••••4f2a")
        XCTAssertEqual(NoopCoachService.maskedKeyPreview("sk-proj-1234569b1c"), "sk-••••9b1c")
        XCTAssertEqual(NoopCoachService.maskedKeyPreview("AIzaSyD123458899"), "AIza••••8899")
        XCTAssertNil(NoopCoachService.maskedKeyPreview(""))
        XCTAssertNil(NoopCoachService.maskedKeyPreview(nil))
    }

    func testDotEnvLoadingAndLocalCoachNumbers() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("noop-env-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Missing .env returns empty dictionary safely
        XCTAssertTrue(NoopCoachService.loadDotEnvIfPresent(at: tempDir).isEmpty)

        let envContent = """
        # Local dev config
        ANTHROPIC_API_KEY="sk-ant-test-1234"
        export WHOOP_CLIENT_ID=client_abc
        """
        try envContent.write(to: tempDir.appendingPathComponent(".env"), atomically: true, encoding: .utf8)
        let parsed = NoopCoachService.loadDotEnvIfPresent(at: tempDir)
        XCTAssertEqual(parsed["ANTHROPIC_API_KEY"], "sk-ant-test-1234")
        XCTAssertEqual(parsed["WHOOP_CLIENT_ID"], "client_abc")

        // Verify local physiological coach references real snapshot numbers
        let fixedRef = Date(timeIntervalSince1970: 1_765_800_000)
        let gen = SyntheticWhoopGenerator.generate(scenario: .peakTraining, seed: 42, referenceDate: fixedRef)
        let snapshot = NoopAnalyticsEngine.buildSnapshot(dataset: gen.dataset, journal: gen.journal, scenario: .peakTraining)
        let latest = snapshot.latestDay
        let expectedRec = Int((try XCTUnwrap(latest.recovery?.score?.recoveryScore)).rounded())
        let expectedTargetMin = String(format: "%.1f", latest.strainTarget.min)

        let coach = NoopCoachService()
        let sysPrompt = coach.buildSystemPrompt(snapshot: snapshot, selectedDate: latest.date)
        XCTAssertTrue(sysPrompt.contains("\(expectedRec)%"))
        XCTAssertTrue(sysPrompt.contains(latest.date))

        let trainingReply = await coach.reply(
            userMessage: "Quelle séance et quel strain viser aujourd'hui ?",
            history: [],
            snapshot: snapshot,
            selectedDate: latest.date,
            apiKey: nil,
            provider: .auto,
            customModel: nil
        )
        XCTAssertEqual(trainingReply.providerUsed, "noop-local")
        XCTAssertEqual(trainingReply.modelUsed, "Moteur physiologique local")
        // Without values to draw, the target is written.
        XCTAssertTrue(trainingReply.content.contains(expectedTargetMin), trainingReply.content)

        let sleepReply = await coach.reply(
            userMessage: "Analyse mon sommeil et mon heure de coucher pour ce soir",
            history: [trainingReply],
            snapshot: snapshot,
            selectedDate: latest.date,
            apiKey: "",
            provider: .auto,
            customModel: nil
        )
        XCTAssertEqual(sleepReply.providerUsed, "noop-local")
        XCTAssertTrue(sleepReply.content.contains("Couche-toi vers"), sleepReply.content)
    }

    // MARK: - 6. Local Persistence Round-Trip

    func testPersistenceRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("noop-persist-\(UUID().uuidString)")
        let stateFile = tempDir.appendingPathComponent("Noop/state.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let persistence = NoopPersistence(fileURL: stateFile)

        // Default state when file does not exist
        let initial = persistence.loadState()
        XCTAssertEqual(initial.mode, .synthetic)
        XCTAssertEqual(initial.scenario, .balanced)
        XCTAssertEqual(initial.aiProvider, .auto)
        XCTAssertEqual(initial.whoopRedirectUri, "noop://callback")

        let fixedRef = Date(timeIntervalSince1970: 1_765_800_000)
        let generated = SyntheticWhoopGenerator.generate(scenario: .recoveryWeek, seed: 77, referenceDate: fixedRef)
        let syncedAt = Date(timeIntervalSince1970: 1_765_800_120)
        let msg = CoachMessage(
            id: "msg-1",
            role: .assistant,
            content: "Bonjour Youssef !",
            timestamp: syncedAt,
            providerUsed: "noop-local",
            modelUsed: "Moteur physiologique local"
        )

        let saved = PersistedNoopState(
            mode: .synthetic,
            scenario: .recoveryWeek,
            aiProvider: .anthropic,
            aiModel: "claude-sonnet-4-20250514",
            whoopRedirectUri: "noop://callback",
            whoopLastSyncedAt: syncedAt,
            syntheticDataset: generated.dataset,
            liveDataset: nil,
            journal: generated.journal,
            coachMessages: [msg]
        )

        try persistence.saveState(saved)
        let reloaded = persistence.loadState()

        XCTAssertEqual(reloaded.mode, .synthetic)
        XCTAssertEqual(reloaded.scenario, .recoveryWeek)
        XCTAssertEqual(reloaded.aiProvider, .anthropic)
        XCTAssertEqual(reloaded.aiModel, "claude-sonnet-4-20250514")
        XCTAssertEqual(reloaded.whoopLastSyncedAt, syncedAt)
        XCTAssertEqual(reloaded.syntheticDataset, generated.dataset)
        XCTAssertEqual(reloaded.journal, generated.journal)
        XCTAssertEqual(reloaded.coachMessages, [msg])
    }
}
