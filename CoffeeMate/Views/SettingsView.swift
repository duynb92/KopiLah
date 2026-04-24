//
//  SettingsView.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            Form {
                Section("Preferences") {
                    NavigationLink {
                        CountrySelectionView()
                    } label: {
                        Label("Country Selection", systemImage: "globe")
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
