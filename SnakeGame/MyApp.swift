import SwiftUI

enum AppScreen {
    case howToPlay
    case home
    case match
}

@main struct MyApp: App {

    // First launch opens How to play; after that the app opens on Play.
    @State private var screen: AppScreen = UserDefaults.standard.bool(
        forKey: StorageKey.hasSeenHowToPlay
    ) ? .home : .howToPlay

    @AppStorage(StorageKey.hasSeenHowToPlay) private var hasSeenHowToPlay = false
    @AppStorage(StorageKey.matchesPlayed) private var matchesPlayed = 0

    var body: some Scene {
        WindowGroup {
            Group {
                switch screen {
                case .howToPlay:
                    NavigationStack {
                        HowToPlayView(
                            onSkip: { finishHowToPlay(then: .home) },
                            onStart: { finishHowToPlay(then: .match) },
                            startTitle: matchesPlayed == 0 ? "Start First Match" : "Start Match"
                        )
                    }

                case .home:
                    HomeView(
                        onStartGame: { show(.match) },
                        onHowToPlay: { show(.howToPlay) }
                    )

                case .match:
                    ContentView(onGoHome: { show(.home) })
                }
            }
            .animation(.smooth, value: screen)
        }
    }

    private func show(_ next: AppScreen) {
        screen = next
    }

    private func finishHowToPlay(then next: AppScreen) {
        hasSeenHowToPlay = true
        show(next)
    }
}
