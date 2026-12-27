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
        /// Nil when Apple Health reported only unspecified asleep time — the Sleep tab then shows stages as missing.
        public var stagesJSON: String? {
            let stagedMinutes = coreMin + deepMin + remMin + awakeMin
            guard stagedMinutes > 0 else { return nil }
            let light = max(0, coreMin.rounded())
            let payload: [String: Double] = [
                "light": light, "deep": deepMin.rounded(), "rem": remMin.rounded(), "awake": awakeMin.rounded(),
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: payload),
                  let text = String(data: data, encoding: .utf8) else {
                return nil
            }
            return text
        }
    }

    /// Builds one row per night, keyed by local wake day. Multiple sessions on the same wake day add together.
    public static func sleepDaily(
        _ intervals: [SleepStageInterval]
    ) -> [String: (asleep: Double, deep: Double, rem: Double, core: Double, awake: Double, inBed: Double)] {
        var out: [String: (asleep: Double, deep: Double, rem: Double, core: Double, awake: Double, inBed: Double)] = [:]
        for session in sleepSessions(from: intervals) {
            let row = out[session.wakeDay] ?? (0, 0, 0, 0, 0, 0)
            out[session.wakeDay] = (
                asleep: row.asleep + session.asleepMin,
                deep: row.deep + session.deepMin,
                rem: row.rem + session.remMin,
                core: row.core + session.coreMin,
                awake: row.awake + session.awakeMin,
                inBed: row.inBed + session.inBedMin
            )
        }
        for iv in intervals where iv.stage == .unknown {
            let day = AppleHealthAggregator.localDay(iv.end, tzOffsetMin: iv.tzOffsetMin)
            if out[day] == nil { out[day] = (0, 0, 0, 0, 0, 0) }
        }
        return out
    }

    public static func sleepSessions(from intervals: [SleepStageInterval]) -> [Session] {
        let asleepKinds: Set<SleepStage> = [.asleepCore, .asleepDeep, .asleepREM, .asleepUnspecified]
        let sorted = intervals.sorted { $0.start < $1.start }
        var nights: [[SleepStageInterval]] = []
        var currentAsleep: [SleepStageInterval] = []
        var lastAsleepEnd: Date?

        for iv in sorted where asleepKinds.contains(iv.stage) {
            if let last = lastAsleepEnd {
                let gapMin = iv.start.timeIntervalSince(last) / 60
                if gapMin > nightBreakGapMin, !currentAsleep.isEmpty {
                    nights.append(currentAsleep)
                    currentAsleep = []
                }
            }
            currentAsleep.append(iv)
            lastAsleepEnd = iv.end
        }
        if !currentAsleep.isEmpty { nights.append(currentAsleep) }

        return nights.enumerated().compactMap { index, asleepCluster in
            guard let firstAsleep = asleepCluster.first, let lastAsleep = asleepCluster.last else { return nil }
            let spanStart = firstAsleep.start
            var spanEnd = lastAsleep.end
            for iv in sorted where iv.start >= spanStart {
                if asleepKinds.contains(iv.stage) {
                    if iv.start > lastAsleep.end {
                        let gap = iv.start.timeIntervalSince(lastAsleep.end) / 60
                        if gap > nightBreakGapMin { break }
                    }
                    continue
                }
                let gap = iv.start.timeIntervalSince(spanEnd) / 60
                if gap > nightBreakGapMin { break }
                spanEnd = max(spanEnd, iv.end)
            }
            let related = sorted.filter { iv in iv.end > spanStart && iv.start < spanEnd }
            return session(from: related, continuesAfterGap: index > 0)
        }
    }

    private static func session(from intervals: [SleepStageInterval], continuesAfterGap: Bool = false) -> Session? {
        let asleepKinds: Set<SleepStage> = [.asleepCore, .asleepDeep, .asleepREM, .asleepUnspecified]
        let asleep = intervals.filter { asleepKinds.contains($0.stage) }
        guard let firstAsleep = asleep.first, let lastAsleep = asleep.last else { return nil }

        let sessionStart = firstAsleep.start
        let windowStart = continuesAfterGap
            ? firstAsleep.start
            : leadingInBedStart(before: firstAsleep, in: intervals)
        var sessionEnd = lastAsleep.end
        for iv in intervals where iv.stage == .inBed && iv.start <= lastAsleep.start && iv.end > sessionEnd {
            let afterAsleepMin = iv.end.timeIntervalSince(lastAsleep.end) / 60
            if afterAsleepMin > 0 && afterAsleepMin <= nightBreakGapMin { sessionEnd = iv.end }
        }

        var deep = 0.0, rem = 0.0, core = 0.0, unspecified = 0.0, awake = 0.0, inBed = 0.0
        for iv in intervals {
            let clipped = clip(iv, from: windowStart, to: sessionEnd)
            guard clipped > 0 else { continue }
            switch iv.stage {
            case .asleepDeep: deep += clipped
            case .asleepREM: rem += clipped
            case .asleepCore: core += clipped
            case .asleepUnspecified: unspecified += clipped
            case .awake: awake += clipped
            case .inBed: inBed += clipped
            case .unknown: break
            }
        }
        let asleepMin = core + deep + rem + unspecified
        guard asleepMin > 0 else { return nil }
        let wakeDay = AppleHealthAggregator.localDay(lastAsleep.end, tzOffsetMin: lastAsleep.tzOffsetMin)
        return Session(
            start: sessionStart, end: sessionEnd, wakeDay: wakeDay,
            asleepMin: asleepMin, deepMin: deep, remMin: rem, coreMin: core, awakeMin: awake, inBedMin: inBed
        )
    }

    /// In-bed time immediately before the first asleep interval belongs to this session only.
    private static func leadingInBedStart(before firstAsleep: SleepStageInterval, in intervals: [SleepStageInterval]) -> Date {
        var start = firstAsleep.start
        for iv in intervals where iv.stage == .inBed && iv.start < firstAsleep.start {
            if iv.end <= firstAsleep.start {
                let gapMin = firstAsleep.start.timeIntervalSince(iv.end) / 60
                if gapMin <= nightBreakGapMin { start = min(start, iv.start) }
            } else {
                // One long in-bed span that started before this episode's first asleep sample.
                start = min(start, iv.start)
            }
        }
        return start
    }

    private static func clip(_ interval: SleepStageInterval, from start: Date, to end: Date) -> Double {
        let overlapStart = max(interval.start, start)
        let overlapEnd = min(interval.end, end)
        guard overlapEnd > overlapStart else { return 0 }
        return max(0, overlapEnd.timeIntervalSince(overlapStart)) / 60.0
    }
}