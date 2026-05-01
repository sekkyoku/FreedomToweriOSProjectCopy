//
//  StoryFavorites.swift
//  MuseumCompanion
//
//  Persists the user's favorite Pedro Pan storytellers.
//
//  Principles in play:
//
//  • Idempotency      — `add` and `remove` are safe to call repeatedly; the second
//                       call has no observable effect. Toggling and then toggling
//                       again returns to the original state.
//  • Deduplication    — backed by an ordered Set semantics; the same id can never
//                       appear twice in `orderedIds`.
//  • Atomic operation — every mutation goes through `mutate(_:)`, which builds the
//                       new state in full, writes it to UserDefaults *once*, and
//                       only then publishes it. There is no window in which observers
//                       can see partial state.
//

import Foundation

@Observable
final class StoryFavorites {

    // MARK: - Storage key

    private static let userDefaultsKey = "pedropan.favorites.orderedIds.v1"

    // MARK: - Public state

    /// Favorited storyteller ids in the user's chosen order (most recently added last).
    /// Read-only to the outside; mutations go through `add` / `remove` / `toggle` / `reorder`.
    private(set) var orderedIds: [String] = []

    /// O(1) membership for SwiftUI bindings — the array is small but views call
    /// `isFavorite` repeatedly during reload, and a Set lookup is much friendlier
    /// to the diffing engine than a linear scan.
    private var membership: Set<String> = []

    private let defaults: UserDefaults

    // MARK: - Init

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadFromDisk()
    }

    // MARK: - Read API

    func isFavorite(_ id: String) -> Bool { membership.contains(id) }

    var count: Int { orderedIds.count }

    // MARK: - Mutating API

    /// Add `id` to favorites. No-op if already present (idempotent).
    /// Returns `true` if the set changed.
    @discardableResult
    func add(_ id: String) -> Bool {
        guard !membership.contains(id) else { return false }
        mutate { ids, members in
            ids.append(id)
            members.insert(id)
        }
        return true
    }

    /// Remove `id` from favorites. No-op if absent (idempotent).
    /// Returns `true` if the set changed.
    @discardableResult
    func remove(_ id: String) -> Bool {
        guard membership.contains(id) else { return false }
        mutate { ids, members in
            ids.removeAll { $0 == id }
            members.remove(id)
        }
        return true
    }

    /// Convenience for tap handlers. Returns the new state (`true` = now favorited).
    @discardableResult
    func toggle(_ id: String) -> Bool {
        if membership.contains(id) {
            remove(id)
            return false
        } else {
            add(id)
            return true
        }
    }

    /// Replace the order of favorites with `newOrder`. Any ids in `newOrder` not
    /// currently in favorites are ignored; any current favorites missing from
    /// `newOrder` are appended at the end (so reordering can never silently lose
    /// data, even if the caller passes a stale list).
    func reorder(_ newOrder: [String]) {
        mutate { ids, members in
            var seen = Set<String>()
            var rebuilt: [String] = []
            for id in newOrder where members.contains(id) && seen.insert(id).inserted {
                rebuilt.append(id)
            }
            // Preserve any favorites the caller's list didn't mention.
            for id in ids where !seen.contains(id) {
                rebuilt.append(id)
            }
            ids = rebuilt
        }
    }

    /// Clears all favorites. Idempotent — calling on an empty set is a no-op.
    func clearAll() {
        guard !orderedIds.isEmpty else { return }
        mutate { ids, members in
            ids.removeAll()
            members.removeAll()
        }
    }

    // MARK: - Atomic mutation core

    /// All mutations funnel through here so persistence is always consistent.
    ///
    /// We build the new state in temporary variables, write it to disk, *then*
    /// publish to the observable properties. A crash mid-mutation leaves the
    /// previous state intact on disk; a successful write means observers and
    /// disk agree. No partial-state window.
    private func mutate(_ change: (inout [String], inout Set<String>) -> Void) {
        var nextIds = orderedIds
        var nextMembers = membership
        change(&nextIds, &nextMembers)

        // Defense in depth: enforce the invariant `Set(nextIds) == nextMembers`
        // even if a future change-block forgets to update both. The ids array is
        // the source of truth for order; the set is rebuilt from it.
        nextMembers = Set(nextIds)

        // Persist first — if encoding fails we don't want to publish partial state.
        // For [String] this realistically can't fail, but the pattern is the
        // important thing.
        defaults.set(nextIds, forKey: Self.userDefaultsKey)

        // Publish atomically.
        self.orderedIds = nextIds
        self.membership = nextMembers
    }

    private func loadFromDisk() {
        let stored = defaults.stringArray(forKey: Self.userDefaultsKey) ?? []

        // Dedupe on load — guards against a corrupted defaults blob from an older
        // build that didn't enforce uniqueness. Idempotent: loading twice from
        // the same disk state produces the same in-memory state.
        var seen = Set<String>()
        var deduped: [String] = []
        deduped.reserveCapacity(stored.count)
        for id in stored where seen.insert(id).inserted {
            deduped.append(id)
        }

        self.orderedIds = deduped
        self.membership = seen

        // If we cleaned anything up, write the deduped form back so the next
        // launch is faster and the on-disk state matches memory.
        if deduped.count != stored.count {
            defaults.set(deduped, forKey: Self.userDefaultsKey)
        }
    }
}
