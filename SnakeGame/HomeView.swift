//
//  HomeView.swift
//  SnakeGame
//
//  Created by Shahad on 17/11/2026.
//

import SwiftUI

struct HomeView: View {

    let onStartGame: () -> Void
    let onHowToPlay: () -> Void

    @AppStorage(StorageKey.matchesPlayed) private var matchesPlayed = 0
    @AppStorage(StorageKey.bestScore) private var bestScore = 0
    @AppStorage(StorageKey.difficulty) private var difficulty: Difficulty = .normal
    @State private var showSettings = false

    // A frozen moment of a match: two snakes, one apple, one board.
    private let previewBlue: [CGPoint] = [
        CGPoint(x: 5, y: 5), CGPoint(x: 4, y: 5), CGPoint(x: 3, y: 5), CGPoint(x: 2, y: 5)
    ]
    private let previewRed: [CGPoint] = [
        CGPoint(x: 7, y: 3), CGPoint(x: 7, y: 4), CGPoint(x: 7, y: 5), CGPoint(x: 8, y: 5),
        CGPoint(x: 9, y: 5), CGPoint(x: 0, y: 5), CGPoint(x: 0, y: 4), CGPoint(x: 0, y: 3)
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 14) {
                        FramedBoard(
                            columns: 10,
                            rows: 6,
                            blue: previewBlue,
                            red: previewRed,
                            food: CGPoint(x: 7, y: 1),
                            cornerRadius: 22
                        )

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Text(difficulty.title)) match")
                                .font(.headline)
                            Text("You vs on-device AI · same speed · edges wrap")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .accessibilityElement(children: .combine)
                }

                Section {
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(Difficulty.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } header: {
                    Text("Difficulty")
                } footer: {
                    Text(difficulty.summary)
                }

                Section {
                    LabeledContent("Matches") {
                        Text(matchesPlayed == 0 ? "None yet" : "\(matchesPlayed)")
                    }
                    LabeledContent("Best score") {
                        Text(matchesPlayed == 0 ? "—" : "\(bestScore)")
                    }
                } header: {
                    Text("Your record")
                } footer: {
                    if matchesPlayed == 0 {
                        Text("Finish a match to start your record.")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Play")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("How to play", systemImage: "questionmark.circle", action: onHowToPlay)
                    Button("Settings", systemImage: "gearshape") {
                        showSettings = true
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                PrimaryCapsuleButton(
                    title: "Start Match",
                    systemImage: "play.fill",
                    action: onStartGame
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }
}

#Preview {
    HomeView(onStartGame: {}, onHowToPlay: {})
}
