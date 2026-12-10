//
//  Theme.swift
//  SnakeGame
//
//  Colours, settings keys and small shared pieces used by every screen.
//

import SwiftUI
import UIKit
import AudioToolbox
import AVFoundation

// MARK: - Colours (light / dark pairs from the design)

extension Color {
    /// The human (blue) snake.
    static let snakeYou = Color(light: 0x3563E0, dark: 0x5B85FF)
    /// The AI (red) snake.
    static let snakeAI = Color(light: 0xCC4A3A, dark: 0xFF6A55)
    /// The frame around the board.
    static let boardFrame = Color(light: 0xFAFAFC, dark: 0x1C1C1E)
    /// An empty board tile.
    static let boardTile = Color(light: 0xE9E9EC, dark: 0x2C2C2E)
    /// The apple tile.
    static let boardFood = Color(light: 0x6E6E73, dark: 0xAEAEB2)

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Stored settings and record

enum StorageKey {
    static let hasSeenHowToPlay = "hasSeenHowToPlay"
    static let soundEffects = "soundEffects"
    static let haptics = "haptics"
    static let swipeToSteer = "swipeToSteer"
    static let showAIDecisions = "showAIDecisions"
    static let matchesPlayed = "matchesPlayed"
    static let bestScore = "bestScore"
    static let difficulty = "difficulty"
}

// MARK: - Difficulty

/// How fast both snakes move. The AI and the human always share one speed.
enum Difficulty: String, CaseIterable, Identifiable {
    case easy
    case normal
    case hard

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .easy: "Easy"
        case .normal: "Normal"
        case .hard: "Hard"
        }
    }

    /// Time between moves.
    var tickInterval: Duration {
        switch self {
        case .easy: .milliseconds(700)
        case .normal: .milliseconds(500)
        case .hard: .milliseconds(300)
        }
    }

    var summary: LocalizedStringKey {
        switch self {
        case .easy: "Slow snakes · plenty of time to turn"
        case .normal: "The standard speed"
        case .hard: "Fast snakes · quick reactions needed"
        }
    }
}

// MARK: - Sound effects

enum SoundEffect {
    case apple
    /// Win or draw.
    case matchOver
    /// The human snake lost: retro arcade "game over" jingle.
    case gameOver

    func play() {
        switch self {
        case .apple: AudioServicesPlaySystemSound(1057)
        case .matchOver: AudioServicesPlaySystemSound(1073)
        case .gameOver: Self.playBundled("game_over", extension: "wav")
        }
    }

    /// Kept alive while it plays; a local AVAudioPlayer would stop immediately.
    private static var player: AVAudioPlayer?

    private static func playBundled(_ name: String, extension ext: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            print("❌ Missing sound \(name).\(ext)")
            return
        }
        do {
            // Ambient: mixes with other audio and respects the silent switch
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        } catch {
            print("❌ Could not play \(name).\(ext):", error)
        }
    }
}

// MARK: - Formatting

func formatClock(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}

// MARK: - Shared controls

/// A filled 52pt capsule, the primary action at the bottom of a screen.
struct PrimaryCapsuleButton: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let systemImage {
                    Label(title, systemImage: systemImage)
                } else {
                    Text(title)
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
    }
}

/// The rounded-tile apple used in rule lists.
struct AppleTileIcon: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color.boardFood)
            .frame(width: 15, height: 15)
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}
