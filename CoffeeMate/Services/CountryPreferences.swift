//
//  CountryPreferences.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import Foundation

@Observable
class CountryPreferences {
    private static let preferredIdsKey = "preferredCountryIds"
    private static let showOnlyFavoritesKey = "showOnlyFavoriteCountries"

    var preferredCountryIds: Set<Int> {
        didSet { savePreferredIds() }
    }

    var showOnlyFavorites: Bool {
        didSet { saveShowOnlyFavorites() }
    }

    init() {
        let saved = UserDefaults.standard.array(forKey: Self.preferredIdsKey) as? [Int] ?? []
        self.preferredCountryIds = Set(saved)
        self.showOnlyFavorites = UserDefaults.standard.bool(forKey: Self.showOnlyFavoritesKey)
    }

    func isPreferred(_ countryId: Int) -> Bool {
        preferredCountryIds.contains(countryId)
    }

    func toggle(_ countryId: Int) {
        if preferredCountryIds.contains(countryId) {
            preferredCountryIds.remove(countryId)
        } else {
            preferredCountryIds.insert(countryId)
        }
    }

    private func savePreferredIds() {
        UserDefaults.standard.set(Array(preferredCountryIds), forKey: Self.preferredIdsKey)
    }

    private func saveShowOnlyFavorites() {
        UserDefaults.standard.set(showOnlyFavorites, forKey: Self.showOnlyFavoritesKey)
    }
}
