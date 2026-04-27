//
//  SettingsView.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import SwiftUI

struct SettingsView: View {
    @Environment(CountryPreferences.self) private var countryPreferences

    var body: some View {
        @Bindable var prefs = countryPreferences
        NavigationStack {
            Form {
                Section("Preferences") {
                    NavigationLink {
                        CountrySelectionView()
                    } label: {
                        Label("Country Selection", systemImage: "globe")
                    }
                }

                Section("Display") {
                    Toggle(isOn: $prefs.showOnlyFavorites) {
                        Label("Show favorite countries only", systemImage: "star.fill")
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
        .environment(CountryPreferences())
}
