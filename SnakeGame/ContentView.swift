//
//  ContentView.swift
//  SnakeGame
//
//  Created by Shahad on 16/11/2026.
//
//  The match screen: both snakes move every tick; the human only steers.
//

import SwiftUI
import CoreAI

struct ContentView: View {

    let onGoHome: () -> Void

    @State private var game = SnakeGameState()
    @State private var aiService = SnakeAIService()
    @State private var gameLoopTask: Task<Void, Never>?
    @State private var isPaused = false
    @State private var pendingConfirmation: Confirmation?

    @AppStorage(StorageKey.soundEffects) private var soundEffects = true
    @AppStorage(StorageKey.haptics) private var haptics = true
    @AppStorage(StorageKey.swipeToSteer) private var swipeToSteer = false
    @AppStorage(StorageKey.showAIDecisions) private var showAIDecisions = true
    @AppStorage(StorageKey.matchesPlayed) private var matchesPlayed = 0
    @AppStorage(StorageKey.bestScore) private var bestScore = 0
    @AppStorage(StorageKey.difficulty) private var difficulty: Difficulty = .normal

    private enum Confirmation: Identifiable {
        case restart, end
        var id: Self { self }
    }

    var body: some View {
        ZStack {
            if let result = game.result, let reason = game.endReason {
                GameOverView(
                    result: result,
                    reason: reason,
                    humanScore: game.humanPlayer.score,
                    aiScore: game.aiPlayer.score,
                    humanLength: game.humanPlayer.body.count,
                    aiLength: game.aiPlayer.body.count,
                    survivalSeconds: game.elapsedSeconds,
                    onPlayAgain: restart,
                    onHome: goHome
                )
                .transition(.opacity)
            } else {
                matchScreen
            }
        }
        .animation(.smooth, value: game.isGameOver)
        .onAppear(perform: startGameLoop)
        .onDisappear(perform: stopGameLoop)
        .onChange(of: game.isGameOver) { _, isOver in
            guard isOver else { return }
            stopGameLoop()
            recordFinishedMatch()
        }
        .sensoryFeedback(trigger: game.humanPlayer.score) { old, new in
            haptics && new > old ? .impact(weight: .medium) : nil
        }
        .sensoryFeedback(trigger: game.result) { _, result in
            guard haptics, let result else { return nil }
            return result == .humanWon ? .success : .error
        }
    }

    // MARK: - Match screen

    private var matchScreen: some View {
        VStack(spacing: 8) {
            header
            scoreboard

            CompetitionBoardView(game: game)
                .overlay {
                    if isPaused {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(.black.opacity(0.15))
                    }
                }

            if showAIDecisions {
                aiDecisionStrip
            }

            Spacer(minLength: 0)

            DirectionPad(
                current: game.pendingHumanDirection,
                blocked: game.blockedHumanDirection,
                onTap: steer
            )

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .contentShape(Rectangle())
        .gesture(swipeGesture)
        .overlay(alignment: .topLeading) {
            if isPaused {
                pauseOverlay
            }
        }
        .confirmationDialog(
            confirmationTitle,
            isPresented: Binding(
                get: { pendingConfirmation != nil },
                set: { if !$0 { pendingConfirmation = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingConfirmation
        ) { confirmation in
            switch confirmation {
            case .restart:
                Button("Restart Match", role: .destructive, action: restart)
            case .end:
                Button("End Match", role: .destructive, action: goHome)
            }
        }
    }

    private var header: some View {
        HStack {
            Button("Pause match", systemImage: "pause.fill", action: pause)
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)

            Spacer()

            Label(formatClock(game.elapsedSeconds), systemImage: "timer")
                .font(.headline)
                .monospacedDigit()
                .contentTransition(.numericText())
                .accessibilityLabel("Time \(formatClock(game.elapsedSeconds))")

            Spacer()

            Color.clear.frame(width: 44, height: 44)
        }
        .frame(height: 52)
    }

    private var scoreboard: some View {
        HStack(spacing: 8) {
            scorePill("You", systemImage: "person.fill", score: game.humanPlayer.score, color: .snakeYou)
            scorePill("AI", systemImage: "cpu", score: game.aiPlayer.score, color: .snakeAI)
        }
    }

    private func scorePill(
        _ title: LocalizedStringKey,
        systemImage: String,
        score: Int,
        color: Color
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer()
            Text("\(score)")
                .font(.title2.bold())
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(score)))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 16)
        .frame(height: 48)
        .glassEffect(.regular, in: Capsule())
        .animation(.snappy, value: score)
        .accessibilityElement(children: .combine)
    }

    private var aiDecisionStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: "cpu")
                .foregroundStyle(Color.snakeAI)
            Text(game.aiDecisionText)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            if let latency = game.lastAILatencyMs {
                Text(String(format: "%.1f ms", latency))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .glassEffect(.regular, in: Capsule())
        // VoiceOver doesn't read every tick; score changes are announced instead
        .accessibilityHidden(true)
    }

    private var pauseOverlay: some View {
        ZStack(alignment: .topLeading) {
            // Tapping anywhere outside the menu resumes
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture(perform: resume)
                .accessibilityLabel("Resume")
                .accessibilityAddTraits(.isButton)

            PauseView(
                elapsedSeconds: game.elapsedSeconds,
                difficulty: difficulty,
                onResume: resume,
                onRestart: { pendingConfirmation = .restart },
                onEnd: { pendingConfirmation = .end }
            )
            .padding(.leading, 16)
            .padding(.top, 56)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
    }

    private var confirmationTitle: LocalizedStringKey {
        switch pendingConfirmation {
        case .restart: "Restart this match? Your current score will be lost."
        case .end, .none: "End this match? Your current score will be lost."
        }
    }

    // MARK: - Steering

    private func steer(_ direction: SnakeDirection) {
        guard !isPaused else { return }
        game.steerHuman(direction)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                guard swipeToSteer else { return }
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dx) > abs(dy) {
                    steer(dx > 0 ? .right : .left)
                } else {
                    steer(dy > 0 ? .down : .up)
                }
            }
    }

    // MARK: - Pause, restart, home

    private func pause() {
        stopGameLoop()
        withAnimation(.snappy) { isPaused = true }
    }

    private func resume() {
        withAnimation(.snappy) { isPaused = false }
        startGameLoop()
    }

    private func restart() {
        stopGameLoop()
        game.restartCompetition()
        isPaused = false
        pendingConfirmation = nil
        startGameLoop()
    }

    private func goHome() {
        stopGameLoop()
        onGoHome()
    }

    private func recordFinishedMatch() {
        matchesPlayed += 1
        bestScore = max(bestScore, game.humanPlayer.score)
        if soundEffects {
            let sound: SoundEffect = game.result == .aiWon ? .gameOver : .matchOver
            sound.play()
        }
    }

    // MARK: - Tick

    private func tick() async {
        let ranked: [SnakeDirection]

        do {
            let prediction = try await aiService.predictDirection(
                inputValues: game.makeAIPlayerInput()
            )
            ranked = prediction.rankedDirections
            game.lastAILatencyMs = prediction.latencyMs
        } catch {
            print("❌ Core AI inference failed:", error)
            ranked = game.fallbackRanking()
            game.lastAILatencyMs = nil
        }

        // Paused or ended while the model was thinking
        guard !Task.isCancelled, !game.isGameOver else { return }

        let direction = game.chooseAIDirection(from: ranked)
        let events = game.advance(aiDirection: direction)

        if events.humanAte || events.aiAte {
            if soundEffects { SoundEffect.apple.play() }
            AccessibilityNotification.Announcement(
                "You \(game.humanPlayer.score), AI \(game.aiPlayer.score)"
            ).post()
        }
    }

    // MARK: - Game loop

    private func startGameLoop() {
        guard gameLoopTask == nil, !game.isGameOver, !isPaused else { return }

        let clock = ContinuousClock()
        let start = clock.now
        let baseSeconds = game.elapsedSeconds
        let tickInterval = difficulty.tickInterval

        gameLoopTask = Task {
            while !Task.isCancelled && !game.isGameOver {
                do {
                    try await Task.sleep(for: tickInterval)
                } catch {
                    break
                }

                guard !Task.isCancelled, !game.isGameOver else { break }

                await tick()

                guard !Task.isCancelled else { break }
                game.elapsedSeconds = baseSeconds
                    + Int(start.duration(to: clock.now).components.seconds)
            }
        }
    }

    private func stopGameLoop() {
        gameLoopTask?.cancel()
        gameLoopTask = nil
    }
}

#Preview {
    ContentView(onGoHome: {})
}
