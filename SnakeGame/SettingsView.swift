//
//  SettingsView.swift
//  SnakeGame
//
//  Opened as a sheet from the Play screen. Changes apply right away.
//

import SwiftUI

struct SettingsView: View {

    @Environment(\.dismiss) private var dismiss

    @AppStorage(StorageKey.soundEffects) private var soundEffects = true
    @AppStorage(StorageKey.haptics) private var haptics = true
    @AppStorage(StorageKey.swipeToSteer) private var swipeToSteer = false
    @AppStorage(StorageKey.showAIDecisions) private var showAIDecisions = true
    @AppStorage(StorageKey.matchesPlayed) private var matchesPlayed = 0
    @AppStorage(StorageKey.bestScore) private var bestScore = 0

    @State private var confirmReset = false
    @State private var didReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $soundEffects) {
                        Label("Sound effects", systemImage: "speaker.wave.2.fill")
                    }
                    Toggle(isOn: $haptics) {
                        Label("Haptics", systemImage: "iphone.radiowaves.left.and.right")
                    }
                    Toggle(isOn: $swipeToSteer) {
                        Label("Swipe to steer", systemImage: "hand.draw")
                    }
                } header: {
                    Text("Game")
                } footer: {
                    Text("The arrows always work. Swipe adds a quicker way to turn.")
                }

                Section {
                    Toggle(isOn: $showAIDecisions) {
                        Label {
                            Text("Show AI decisions")
                        } icon: {
                            Image(systemName: "cpu")
                                .foregroundStyle(Color.snakeAI)
                        }
                    }
                } header: {
                    Text("AI opponent")
                } footer: {
                    Text("Shows the AI’s latest move under the board during a match.")
                }

                Section {
                    NavigationLink {
                        HowToPlayView()
                    } label: {
                        Label("How to play", systemImage: "questionmark.circle")
                    }

                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Label("Reset Record", systemImage: "trash")
                            .foregroundStyle(.red)
                    }
                    .confirmationDialog(
                        "Reset your record? This can’t be undone.",
                        isPresented: $confirmReset,
                        titleVisibility: .visible
                    ) {
                        Button("Reset Record", role: .destructive) {
                            matchesPlayed = 0
                            bestScore = 0
                            didReset = true
                        }
                    }
                } footer: {
                    Text(didReset
                         ? "Record cleared."
                         : "Clears matches played and best score. You’ll be asked to confirm.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", role: .confirm) {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
