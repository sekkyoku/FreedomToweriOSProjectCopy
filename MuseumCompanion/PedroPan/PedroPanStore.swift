//
//  PedroPanStore.swift
//  MuseumCompanion
//
//  Central, observable store for the Pedro Pan voices feature.
//
//  Responsibilities:
//
//  • Owns the canonical, deduplicated list of storytellers.
//  • Provides O(1) lookup by id (cached index).
//  • Coordinates favorites (`StoryFavorites`) and the daily voice rotation
//    (`DailyVoiceFeature`) so views never have to combine these themselves.
//  • Throttles photo prefetch so a fast scroll through 50 storytellers can't
//    fan out into 300 simultaneous image decodes (rate limiting).
//
//  Thread model: this is a `@MainActor`-friendly @Observable class. All mutating
//  methods can be called from the main thread. The underlying loader and
//  favorites stores have their own internal synchronization for the work they do.
//

import Foundation
import SwiftUI

@Observable
@MainActor
final class PedroPanStore {

    // MARK: - Singleton

    /// Shared instance. The Pedro Pan dataset is small (~50 entries) and read-only
    /// at runtime, so a single shared store is the right shape and avoids each
    /// view paying decode cost.
    static let shared = PedroPanStore()

    // MARK: - State (read-only to the outside)

    private(set) var collection: PedroPanCollection?
    private(set) var loadError: String?
    private(set) var isLoaded: Bool = false

    /// Index from id -> storyteller. Built once during load; subsequent lookups
    /// are O(1). Kept private because the array view is the public contract.
    private var indexById: [String: PedroPanStoryteller] = [:]

    // MARK: - Sub-systems

    let favorites: StoryFavorites
    let dailyVoice: DailyVoiceFeature

    /// Token-bucket rate limiter for photo prefetch (see `prefetchPortraits`).
    /// Capped at 6 prefetch operations per second — enough to feel snappy on a
    /// scroll, low enough not to thrash UIKit's image cache on older devices.
    private let prefetchLimiter = TokenBucketRateLimiter(capacity: 6, refillPerSecond: 6)

    // MARK: - Init

    private init(
        favorites: StoryFavorites = StoryFavorites(),
        dailyVoice: DailyVoiceFeature = DailyVoiceFeature()
    ) {
        self.favorites = favorites
        self.dailyVoice = dailyVoice
        load()
    }

    // MARK: - Loading

    /// Idempotent load. Calling this multiple times is safe — `PedroPanLoader` caches
    /// the parsed collection internally, and we early-return if our local index is
    /// already populated.
    func load() {
        guard !isLoaded else { return }

        do {
            let collection = try PedroPanLoader.loadCollection()
            self.collection = collection
            self.indexById = Dictionary(
                uniqueKeysWithValues: collection.storytellers.map { ($0.id, $0) }
            )
            self.isLoaded = true
            self.loadError = nil
        } catch {
            // Non-fatal — leave the store empty so the UI can show an empty state.
            self.loadError = error.localizedDescription
            self.isLoaded = false
        }
    }

    /// Force a reload from disk. Useful in development when swapping JSON files.
    func reload() {
        PedroPanLoader.clearCache()
        isLoaded = false
        collection = nil
        indexById.removeAll(keepingCapacity: true)
        load()
    }

    // MARK: - Read API

    var storytellers: [PedroPanStoryteller] {
        collection?.storytellers ?? []
    }

    /// O(1) lookup.
    func storyteller(id: String) -> PedroPanStoryteller? {
        indexById[id]
    }

    /// Storytellers grouped by arrival year for a "timeline" UI.
    /// Years are sorted ascending; storytellers within a year are stable.
    func groupedByYear() -> [(year: Int, storytellers: [PedroPanStoryteller])] {
        var groups: [Int: [PedroPanStoryteller]] = [:]
        for s in storytellers {
            guard let y = s.arrivalYear else { continue }
            groups[y, default: []].append(s)
        }
        return groups
            .map { (year: $0.key, storytellers: $0.value) }
            .sorted { $0.year < $1.year }
    }

    /// Favorites resolved to full storyteller records, in the user's selection order.
    /// Stale ids (favorites pointing to a storyteller no longer in the dataset, e.g.
    /// after a content update) are silently skipped.
    func favoriteStorytellers() -> [PedroPanStoryteller] {
        favorites.orderedIds.compactMap { indexById[$0] }
    }

    /// Today's featured voice. Picked deterministically per calendar day; cached
    /// inside `DailyVoiceFeature` so multiple views asking for it on the same day
    /// all get the same answer with one selection cost.
    func voiceOfTheDay() -> PedroPanStoryteller? {
        guard !storytellers.isEmpty else { return nil }
        let id = dailyVoice.todaysStorytellerId(from: storytellers.map(\.id))
        return id.flatMap { indexById[$0] }
    }

    /// Search by name (case- and diacritic-insensitive). Returns at most `limit`
    /// matches. Trivial for 50 entries — kept linear deliberately for clarity.
    func search(_ raw: String, limit: Int = 25) -> [PedroPanStoryteller] {
        let needle = Self.foldedSearch(raw)
        guard !needle.isEmpty else { return Array(storytellers.prefix(limit)) }
        return storytellers
            .filter { Self.foldedSearch($0.fullName).contains(needle) }
            .prefix(limit)
            .map { $0 }
    }

    private static func foldedSearch(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Photo prefetch (rate limited)

    /// Best-effort prefetch of portrait images for visible-or-soon-visible storytellers.
    ///
    /// Image decoding goes through `UIImage(named:)` — itself cached by UIKit — but
    /// invoking it 50× in one runloop tick on an older iPad shows up as a stutter.
    /// The rate limiter spaces requests so the work is steady and the perception is
    /// smooth scrolling.
    ///
    /// Idempotent: prefetching the same id twice is harmless and cheap (UIKit
    /// returns the same cached image), but the limiter still spreads the calls.
    func prefetchPortraits(for ids: [String]) {
        for id in ids {
            guard prefetchLimiter.tryAcquire() else {
                // Bucket empty — let the OS handle the lazy load on demand instead
                // of blocking. This is the desired behavior, not a failure.
                continue
            }
            guard let assetName = indexById[id]?.portraitAssetName else { continue }
            // Touch the image to warm UIKit's cache.
            #if canImport(UIKit)
            _ = UIImage(named: assetName)
            #endif
        }
    }
}

// MARK: - Token-bucket rate limiter

/// Simple, allocation-free token bucket. Suitable for in-process throttling
/// of small operations like image prefetch.
///
/// Thread-safe via an internal lock. Used here as a "soft" governor: callers
/// gracefully skip work when `tryAcquire` returns false rather than queueing.
final class TokenBucketRateLimiter {

    private let lock = NSLock()
    private let capacity: Double
    private let refillPerSecond: Double
    private var tokens: Double
    private var lastRefill: TimeInterval

    init(capacity: Int, refillPerSecond: Double) {
        precondition(capacity > 0, "capacity must be positive")
        precondition(refillPerSecond > 0, "refillPerSecond must be positive")
        self.capacity = Double(capacity)
        self.refillPerSecond = refillPerSecond
        self.tokens = Double(capacity)
        self.lastRefill = Self.now()
    }

    /// Atomically refills the bucket based on elapsed time, then attempts to
    /// take one token. Returns true if a token was taken.
    @discardableResult
    func tryAcquire(_ count: Int = 1) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        refillLocked()
        let cost = Double(count)
        if tokens >= cost {
            tokens -= cost
            return true
        }
        return false
    }

    /// Resets the bucket to full. Idempotent.
    func reset() {
        lock.lock()
        defer { lock.unlock() }
        tokens = capacity
        lastRefill = Self.now()
    }

    private func refillLocked() {
        let now = Self.now()
        let elapsed = max(0, now - lastRefill)
        let added = elapsed * refillPerSecond
        if added > 0 {
            tokens = min(capacity, tokens + added)
            lastRefill = now
        }
    }

    private static func now() -> TimeInterval {
        // Monotonic clock — unaffected by wall-clock changes.
        ProcessInfo.processInfo.systemUptime
    }
}
