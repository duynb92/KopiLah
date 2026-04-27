//
//  CoffeeTranslationViewModel.swift
//  CoffeeMate
//
//  Created by Duy on 5/1/26.
//

import Foundation
import SwiftUI
internal import Combine

@MainActor
class CoffeeTranslationViewModel: ObservableObject {
    @Published var equivalents: [(equivalent: CoffeeEquivalent, country: Country)] = []
    @Published var isLoading = true
    @Published var errorMessage: String?

    let coffee: Coffee
    let speechService: any SpeechServiceProtocol

    init(coffee: Coffee, speechService: any SpeechServiceProtocol = SpeechService.shared) {
        self.coffee = coffee
        self.speechService = speechService
    }

    func sortedEquivalents(preferredIds: Set<Int>) -> [(equivalent: CoffeeEquivalent, country: Country)] {
        let preferred = equivalents.filter { preferredIds.contains($0.country.id) }
        let other = equivalents.filter { !preferredIds.contains($0.country.id) }
        return preferred + other
    }

    func visibleEquivalents(preferredIds: Set<Int>, showOnlyFavorites: Bool) -> [(equivalent: CoffeeEquivalent, country: Country)] {
        guard showOnlyFavorites else { return sortedEquivalents(preferredIds: preferredIds) }
        return equivalents.filter { preferredIds.contains($0.country.id) }
    }

    func loadEquivalents() {
        speechService.stop()
        isLoading = true
        errorMessage = nil

        Task {
            let fetchedEquivalents = await DatabaseManager.shared.fetchEquivalents(forCoffeeId: coffee.id)
            self.equivalents = fetchedEquivalents
            self.isLoading = false

            if fetchedEquivalents.isEmpty {
                self.errorMessage = "This coffee doesn't have international equivalents yet"
            }
        }
    }
}
