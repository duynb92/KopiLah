//
//  CountryPreferences.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import Foundation

@Observable
class CountryPreferences {
    private static let userDefaultsKey = "preferredCountryIds"

    var preferredCountryIds: Set<Int> {
        didSet { save() }
    }

    init() {
        let saved = UserDefaults.standard.array(forKey: Self.userDefaultsKey) as? [Int] ?? []
        self.preferredCountryIds = Set(saved)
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

    private func save() {
        UserDefaults.standard.set(Array(preferredCountryIds), forKey: Self.userDefaultsKey)
    }
}
