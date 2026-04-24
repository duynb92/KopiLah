//
//  CountrySelectionView.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import SwiftUI

struct CountrySelectionView: View {
    @StateObject private var viewModel = CountrySelectionViewModel()
    @Environment(CountryPreferences.self) private var countryPreferences

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading countries...")
            } else {
                let sorted = viewModel.sortedCountries(preferences: countryPreferences)
                List {
                    if !sorted.preferred.isEmpty {
                        Section("Preferred Countries") {
                            ForEach(sorted.preferred) { country in
                                CountryToggleRow(
                                    country: country,
                                    isOn: true,
                                    onToggle: { countryPreferences.toggle(country.id) }
                                )
                            }
                        }
                    }

                    Section("All Countries") {
                        ForEach(sorted.other) { country in
                            CountryToggleRow(
                                country: country,
                                isOn: false,
                                onToggle: { countryPreferences.toggle(country.id) }
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle("Country Selection")
        .onAppear {
            viewModel.loadCountries()
        }
    }
}

// MARK: - Country Toggle Row
private struct CountryToggleRow: View {
    let country: Country
    let isOn: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(flagEmoji(for: country.code))
                .font(.system(size: 28))
                .frame(width: 36)

            Text(country.name)
                .font(.body)

            Spacer()

            Toggle("", isOn: Binding(
                get: { isOn },
                set: { _ in onToggle() }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 2)
    }
}
