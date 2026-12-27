import Foundation

/// Apple Health sleep: group stage intervals into whole nights and attribute each night to its wake day.
public enum AppleHealthSleep {
    /// Gaps longer than this (minutes) between asleep intervals start a new night.
    public static let nightBreakGapMin: Double = 90

    public struct Session: Equatable, Sendable {
        public let start: Date
        public let end: Date
        public let wakeDay: String
        public let asleepMin: Double
        public let deepMin: Double
        public let remMin: Double
        public let coreMin: Double
        public let awakeMin: Double
        public let inBedMin: Double

        /// Imported sleep format the Sleep tab decodes: `{"light","deep","rem","awake"}` minutes.
        public var stagesJSON: String {
            let light = max(0, coreMin.rounded())
            let payload: [String: Double] = [
                "light": light, "deep": deepMin.rounded(), "rem": remMin.rounded(), "awake": awakeMin.rounded(),
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: payload),
                  let text = String(data: data, encoding: .utf8) else {
                return "{\"light\":0,\"deep\":0,\"rem\":0,\"awake\":0}"
            }
            return text
        }
    }

    /// Builds one row per night, keyed by local wake day. All asleep minutes in a night land on that day,
    /// including the portion before local midnight (fixes pre-midnight sleep counted on the previous day).
    public static func sleepDaily(
        _ intervals: [SleepStageInterval]
    ) -> [String: (asleep: Double, deep: Double, rem: Double, core: Double, awake: Double, inBed: Double)] {
        var out: [String: (asleep: Double, deep: Double, rem: Double, core: Double, awake: Double, inBed: Double)] = [:]
        for session in sleepSessions(from: intervals) {
            let asleep = session.coreMin + session.deepMin + session.remMin
            out[session.wakeDay] = (
                asleep: asleep, deep: session.deepMin, rem: session.remMin, core: session.coreMin,
                awake: session.awakeMin, inBed: session.inBedMin
            )
        }
        return out
    }

    public static func sleepSessions(from intervals: [SleepStageInterval]) -> [Session] {
        let asleepKinds: Set<SleepStage> = [.asleepCore, .asleepDeep, .asleepREM, .asleepUnspecified]
        let sorted = intervals.sorted { $0.start < $1.start }
        var nights: [[SleepStageInterval]] = []
        var current: [SleepStageInterval] = []
        var lastAsleepEnd: Date?

        for iv in sorted {
            let isAsleep = asleepKinds.contains(iv.stage)
            if isAsleep, let last = lastAsleepEnd {
                let gapMin = iv.start.timeIntervalSince(last) / 60
                if gapMin > nightBreakGapMin, !current.isEmpty {
                    nights.append(current)
                    current = []
                }
            }
            if isAsleep || !current.isEmpty {
                current.append(iv)
                if isAsleep { lastAsleepEnd = iv.end }
            }
        }
        if !current.isEmpty { nights.append(current) }

        return nights.compactMap { session(from: $0) }
    }

    private static func session(from intervals: [SleepStageInterval]) -> Session? {
        guard let first = intervals.first, let last = intervals.last else { return nil }
        var deep = 0.0, rem = 0.0, core = 0.0, unspecified = 0.0, awake = 0.0, inBed = 0.0
        for iv in intervals {
            let minutes = max(0, iv.end.timeIntervalSince(iv.start)) / 60.0
            switch iv.stage {
            case .asleepDeep: deep += minutes
            case .asleepREM: rem += minutes
            case .asleepCore: core += minutes
            case .asleepUnspecified: unspecified += minutes
            case .awake: awake += minutes
            case .inBed: inBed += minutes
            case .unknown: break
            }
        }
        let asleep = core + deep + rem + unspecified
        guard asleep > 0 else { return nil }
        core += unspecified
        let wakeDay = AppleHealthAggregator.localDay(last.end, tzOffsetMin: last.tzOffsetMin)
        return Session(
            start: first.start, end: last.end, wakeDay: wakeDay,
            asleepMin: asleep, deepMin: deep, remMin: rem, coreMin: core, awakeMin: awake, inBedMin: inBed
        )
    }
}