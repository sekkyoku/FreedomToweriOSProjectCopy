//
//  DailyVoiceFeature.swift
//  MuseumCompanion
//
//  "Voice of the Day" — a Pedro Pan storyteller is featured each calendar day.
//
//  The selection is deterministic given the day and the candidate list, so multiple
//  views asking "who's today?" always agree, and so the choice is stable across
//  app launches on the same day.
//
//  Principles in play:
//
//  • Caching          — once chosen, today's id is held in memory and persisted to
//                       UserDefaults. We never re-pick on the same day.
//  • Idempotency      — calling `todaysStorytellerId(from:)` any number of times
//                       on the same day yields the same id. Only the first call
//                       does any work.
//  • Atomic operation — the persisted record is written as a single key/value pair
//                       containing both the date and the id, encoded together. We
//                       never end up with a state where the date was updated but
//                       the id wasn't, or vice versa.
//  • Rate limiting    — the dataset isn't queried; selection cost is bounded by
//                       a stable hash of the calendar day. Effectively a 1-call-
//                       per-day "rate limit" by construction.
//

import Foundation

@Observable
final class DailyVoiceFeature {

    // MARK: - Persisted record

    private struct Cached: Codable, Equatable {
        let dayKey: String      // "YYYY-MM-DD" in UTC
        let storytellerId: String
    }

    private static let userDefaultsKey = "pedropan.voiceOfTheDay.cached.v1"

    // MARK: - Dependencies (injectable for tests)

    private let defaults: UserDefaults
    private let calendar: Calendar
    private let now: () -> Date

    init(
        defaults: UserDefaults = .standard,
        calendar: Calendar = {
            var c = Calendar(identifier: .gregorian)
            c.timeZone = TimeZone(identifier: "UTC") ?? .current
            return c
        }(),
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.calendar = calendar
        self.now = now
    }

    // MARK: - Public API

    /// Returns the id of today's featured storyteller, or `nil` if `candidates` is empty.
    ///
    /// On the first call of a given calendar day:
    ///   1. Pick deterministically from `candidates` based on a hash of today's date.
    ///   2. Persist `(today, pickedId)` atomically.
    /// On subsequent calls the same day, the cached id is returned without recomputing.
    ///
    /// If the candidate list changes between calls on the same day (e.g., a content
    /// update lands), we keep the previously-chosen id when it's still valid; otherwise
    /// we re-pick — so we never show a "voice of the day" that's no longer in the dataset.
    func todaysStorytellerId(from candidates: [String]) -> String? {
        guard !candidates.isEmpty else { return nil }

        let today = currentDayKey()

        if let cached = loadCached(),
           cached.dayKey == today,
           candidates.contains(cached.storytellerId) {
            // Cache hit — same day and the cached id is still valid. Return immediately.
            return cached.storytellerId
        }

        // Cache miss (different day, no cache, or cached id no longer in dataset).
        // Re-pick deterministically.
        let chosen = Self.pick(from: candidates, dayKey: today)
        persist(Cached(dayKey: today, storytellerId: chosen))
        return chosen
    }

    /// Test/debug seam: clear the cache so the next call re-picks.
    func clearCache() {
        defaults.removeObject(forKey: Self.userDefaultsKey)
    }

    // MARK: - Selection

    /// Deterministic pick. Same `dayKey` + same `candidates` ⇒ same result.
    ///
    /// Uses FNV-1a 64-bit because Swift's built-in `Hashable` is intentionally
    /// salted per process and would give different answers across launches —
    /// the opposite of what we want for a stable "voice of the day".
    private static func pick(from candidates: [String], dayKey: String) -> String {
        precondition(!candidates.isEmpty)
        let h = fnv1a64(dayKey)
        let index = Int(h % UInt64(candidates.count))
        return candidates[index]
    }

    private static func fnv1a64(_ s: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in s.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    // MARK: - Day key

    private func currentDayKey() -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: now())
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    // MARK: - Persistence (atomic)

    private func loadCached() -> Cached? {
        guard let data = defaults.data(forKey: Self.userDefaultsKey) else { return nil }
        return try? JSONDecoder().decode(Cached.self, from: data)
    }

    /// Encode the entire record and write under a single key so observers and disk
    /// can never disagree about which id corresponds to which day.
    private func persist(_ cached: Cached) {
        guard let data = try? JSONEncoder().encode(cached) else { return }
        defaults.set(data, forKey: Self.userDefaultsKey)
    }
}
