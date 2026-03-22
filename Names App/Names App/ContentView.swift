//
//  ContentView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var groupsViewModel = GroupsViewModel()
    @StateObject private var namesViewModel = NamesViewModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            GroupsListView(groupsViewModel: groupsViewModel, namesViewModel: namesViewModel)
                .tabItem {
                    Label("People", systemImage: "person.2.fill")
                }
                .tag(0)

            FavoritesListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)
                .tabItem {
                    Label("Favorites", systemImage: "star.fill")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .tint(AppColors.terracotta)
    }
}

#Preview {
    ContentView()
}
