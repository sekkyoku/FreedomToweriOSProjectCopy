//
//  PedroPanModels.swift
//  MuseumCompanion
//
//  Models for the "Voices of Operation Pedro Pan" feature suite.
//
//  These types are pure value types (Codable, Hashable, Identifiable),
//  which makes equality cheap and lets us deduplicate aggressively.
//

import Foundation

// MARK: - Top-level dataset

/// The full Pedro Pan voices collection, decoded once from `pedro_pan_voices.json`.
///
/// The structure matches the JSON exactly so that decoding is atomic — if any
/// required field is malformed, decoding throws and the whole load is rejected
/// rather than producing a half-populated store. This is the "atomic operation"
/// principle applied at the boundary between disk and memory.
struct PedroPanCollection: Decodable, Hashable {
    let version: Int
    let exhibitId: String
    let collectionTitleEN: String
    let collectionTitleES: String
    let descriptionEN: String
    let descriptionES: String
    let storytellers: [PedroPanStoryteller]

    enum CodingKeys: String, CodingKey {
        case version
        case exhibitId            = "exhibit_id"
        case collectionTitleEN    = "collection_title_en"
        case collectionTitleES    = "collection_title_es"
        case descriptionEN        = "description_en"
        case descriptionES        = "description_es"
        case storytellers
    }
}

// MARK: - Storyteller

/// A single Pedro Pan storyteller, with quotes in two languages and photo asset names.
///
/// `id` is a content-derived hash from the upstream pipeline, so the same person in
/// the same dataset always gets the same id across builds — that's what makes
/// favorites and "voice of the day" choices stable across app upgrades.
struct PedroPanStoryteller: Decodable, Identifiable, Hashable {
    let id: String
    let firstName: String
    let secondName: String
    let fullName: String
    let arrivalEN: String
    let arrivalES: String
    let arrivalISO: String
    let arrivalYear: Int?
    let quote1EN: String
    let quote2EN: String
    let quote1ES: String
    let quote2ES: String
    /// Asset names without `.png`, in stable order (1..6).
    let photos: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case firstName    = "first_name"
        case secondName   = "second_name"
        case fullName     = "full_name"
        case arrivalEN    = "arrival_en"
        case arrivalES    = "arrival_es"
        case arrivalISO   = "arrival_iso"
        case arrivalYear  = "arrival_year"
        case quote1EN     = "quote1_en"
        case quote2EN     = "quote2_en"
        case quote1ES     = "quote1_es"
        case quote2ES     = "quote2_es"
        case photos
    }

    // MARK: Display helpers

    func displayName(language: String) -> String {
        // Name doesn't translate; keeping a single helper means callers don't
        // branch on language for naming. Returned for symmetry with other helpers.
        fullName
    }

    func arrival(language: String) -> String {
        language == "es" ? arrivalES : arrivalEN
    }

    func quotes(language: String) -> [String] {
        let pair = language == "es" ? [quote1ES, quote2ES] : [quote1EN, quote2EN]
        return pair.filter { !$0.isEmpty }
    }

    /// Quote used for short cards — first non-empty quote in the requested language,
    /// trimmed of the typographic quotation marks if present.
    func featuredQuote(language: String) -> String {
        let raw = quotes(language: language).first ?? ""
        return raw.trimmingCharacters(in: CharacterSet(charactersIn: "“”\"' \n\t"))
    }

    /// First photo (the "portrait") — falls back to nil if the dataset entry has none.
    var portraitAssetName: String? { photos.first }
}
