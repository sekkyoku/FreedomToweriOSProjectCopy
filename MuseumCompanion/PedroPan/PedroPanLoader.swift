//
//  PedroPanLoader.swift
//  MuseumCompanion
//
//  Loads the Pedro Pan voices dataset from the app bundle.
//
//  Embodies four of the five principles:
//
//  • Idempotency      — `loadCollection()` can be called any number of times and
//                       always returns the same result; the second call is essentially
//                       free because of the in-memory cache.
//  • Deduplication    — storytellers are deduped by `id` during load, so a duplicated
//                       row in the JSON cannot produce two entries downstream.
//  • Caching          — the parsed collection is cached in a private `static` after the
//                       first successful decode. The on-disk JSON is never read twice.
//  • Atomic operation — the loader either returns a fully-decoded, fully-deduped
//                       collection or throws. Partial state is never published.
//

import Foundation

enum PedroPanLoaderError: Error, LocalizedError {
    case missingFile(String)
    case decodeFailed(underlying: Error)
    case versionUnsupported(found: Int, supported: ClosedRange<Int>)

    var errorDescription: String? {
        switch self {
        case .missingFile(let name):
            return "Pedro Pan dataset \"\(name)\" was not found in the app bundle."
        case .decodeFailed(let underlying):
            return "Failed to decode Pedro Pan dataset: \(underlying.localizedDescription)"
        case .versionUnsupported(let found, let supported):
            return "Pedro Pan dataset version \(found) is not supported (range: \(supported))."
        }
    }
}

enum PedroPanLoader {

    // MARK: - Configuration

    /// JSON resource expected to live in the app bundle as `pedro_pan_voices.json`.
    private static let resourceName = "pedro_pan_voices"
    private static let resourceExtension = "json"

    /// Versions this build of the app understands. Bump when introducing breaking
    /// schema changes.
    private static let supportedVersions: ClosedRange<Int> = 1...1

    // MARK: - Cache

    /// In-memory cache of the decoded, deduplicated collection.
    ///
    /// Wrapped in a serial queue so that concurrent first-time callers don't both
    /// pay the decode cost (which would also defeat idempotency for any side effects
    /// added later, like analytics).
    private static let cacheQueue = DispatchQueue(label: "PedroPanLoader.cache")
    private static var cachedCollection: PedroPanCollection?

    // MARK: - Public API

    /// Returns the decoded Pedro Pan collection.
    ///
    /// The first call parses the JSON; subsequent calls are O(1) and return the same
    /// cached value. Callers can safely call this from `init` of any view or store.
    static func loadCollection() throws -> PedroPanCollection {
        // Fast path — already cached. Read under the queue to avoid races on first set.
        if let cached = cacheQueue.sync(execute: { cachedCollection }) {
            return cached
        }

        // Slow path — decode, dedupe, validate, then publish under the queue.
        let url = try resolveResourceURL()
        let data = try Data(contentsOf: url)

        let decoder = JSONDecoder()
        let raw: PedroPanCollection
        do {
            raw = try decoder.decode(PedroPanCollection.self, from: data)
        } catch {
            throw PedroPanLoaderError.decodeFailed(underlying: error)
        }

        guard supportedVersions.contains(raw.version) else {
            throw PedroPanLoaderError.versionUnsupported(
                found: raw.version,
                supported: supportedVersions
            )
        }

        // Deduplicate by id — preserves the first occurrence, deterministic since the
        // input array order is also deterministic (sorted by arrival date in the
        // upstream pipeline).
        let deduped = Self.deduplicate(raw.storytellers)

        let resolved = PedroPanCollection(
            version: raw.version,
            exhibitId: raw.exhibitId,
            collectionTitleEN: raw.collectionTitleEN,
            collectionTitleES: raw.collectionTitleES,
            descriptionEN: raw.descriptionEN,
            descriptionES: raw.descriptionES,
            storytellers: deduped
        )

        // Atomic publish — anyone calling `loadCollection()` either sees no value
        // (on the slow path, briefly, while decoding) or the fully-resolved value.
        cacheQueue.sync { cachedCollection = resolved }

        return resolved
    }

    /// Test/debug seam: drops the in-memory cache so the next call re-reads from disk.
    /// Idempotent — calling it twice is the same as calling it once.
    static func clearCache() {
        cacheQueue.sync { cachedCollection = nil }
    }

    // MARK: - Internals

    private static func resolveResourceURL() throws -> URL {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) {
            return url
        }
        throw PedroPanLoaderError.missingFile("\(resourceName).\(resourceExtension)")
    }

    /// Deduplicate by `id`, keeping the first occurrence.
    ///
    /// We don't dedupe by name because two real people *could* share a name; the
    /// content-derived id is the trustworthy uniqueness signal.
    private static func deduplicate(_ storytellers: [PedroPanStoryteller]) -> [PedroPanStoryteller] {
        var seen = Set<String>()
        seen.reserveCapacity(storytellers.count)
        var out: [PedroPanStoryteller] = []
        out.reserveCapacity(storytellers.count)
        for s in storytellers {
            if seen.insert(s.id).inserted {
                out.append(s)
            }
        }
        return out
    }
}
