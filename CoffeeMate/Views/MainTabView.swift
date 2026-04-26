//
//  MainTabView.swift
//  CoffeeMate
//
//  Created by Duy on 2026-03-28.
//

import SwiftUI

struct MainTabView: View {
    @State private var countryPreferences = CountryPreferences()

    var body: some View {
        TabView {
            RootSplitView()
                .tabItem {
                    Label("Coffee", systemImage: "cup.and.saucer.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        .environment(countryPreferences)
        .environment(SpeechService.shared)
    }
}

#Preview {
    MainTabView()
}
