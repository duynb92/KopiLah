//
//  CountrySelectionViewModel.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import Foundation
internal import Combine

@MainActor
class CountrySelectionViewModel: ObservableObject {
    @Published var countries: [Country] = []
    @Published var isLoading = true

    func loadCountries() {
        isLoading = true
        Task {
            let fetched = await DatabaseManager.shared.fetchAllCountries()
            self.countries = fetched
            self.isLoading = false
        }
    }

    func sortedCountries(preferences: CountryPreferences) -> (preferred: [Country], other: [Country]) {
        let preferred = countries.filter { preferences.isPreferred($0.id) }
        let other = countries.filter { !preferences.isPreferred($0.id) }
        return (preferred, other)
    }
}
