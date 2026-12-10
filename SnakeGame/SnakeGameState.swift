//
//  SnakeGameState.swift
//  SnakeGame
//
//  Created by Shahad on 16/11/2026.
//

import Foundation
import CoreGraphics

/// How a match ended.
enum MatchEndReason: Equatable {
    case humanHitSelf
    case aiHitSelf
    case humanHitAI
    case aiHitHuman
    case headOn
    case bothCrashed
}

enum MatchResult: Equatable {
    case humanWon
    case aiWon
    case draw
}

/// What happened during one tick, used for sound, haptics and VoiceOver.
struct TickEvents {
    var humanAte = false
    var aiAte = false
    var ended = false
}

@MainActor
@Observable
final class SnakeGameState {

    let gridSize = 10

    var humanPlayer = SnakeGameState.startingHuman
    var aiPlayer = SnakeGameState.startingAI
    var food = CGPoint(x: 5, y: 5)

    /// The direction the human asked for; applied on the next tick.
    var pendingHumanDirection: SnakeDirection = .right

    var isGameOver = false
    var endReason: MatchEndReason?
    var elapsedSeconds = 0

    // AI decision strip
    var lastAIDirection: SnakeDirection?
    var lastAITurned = false
    var lastAILatencyMs: Double?

    // Inference and safety metrics
    var totalPredictions = 0
    var safetyOverrides = 0

    var interventionRate: Double {
        guard totalPredictions > 0 else { return 0 }
        return Double(safetyOverrides) / Double(totalPredictions) * 100
    }

    var result: MatchResult? {
        switch endReason {
        case .none: nil
        case .humanHitSelf, .humanHitAI: .aiWon
        case .aiHitSelf, .aiHitHuman: .humanWon
        case .headOn, .bothCrashed: .draw
        }
    }

    // MARK: - Starting positions

    private static var startingHuman: SnakePlayer {
        SnakePlayer(
            type: .human,
            body: [CGPoint(x: 3, y: 8), CGPoint(x: 2, y: 8), CGPoint(x: 1, y: 8)],
            direction: .right
        )
    }

    private static var startingAI: SnakePlayer {
        SnakePlayer(
            type: .ai,
            body: [CGPoint(x: 7, y: 4), CGPoint(x: 7, y: 5), CGPoint(x: 7, y: 6)],
            direction: .up
        )
    }

    func restartCompetition() {
        humanPlayer = Self.startingHuman
        aiPlayer = Self.startingAI
        pendingHumanDirection = .right
        isGameOver = false
        endReason = nil
        elapsedSeconds = 0
        lastAIDirection = nil
        lastAITurned = false
        lastAILatencyMs = nil
        totalPredictions = 0
        safetyOverrides = 0
        spawnFood()
    }

    // MARK: - Human steering

    /// The direction the human snake cannot turn to (straight back into itself).
    var blockedHumanDirection: SnakeDirection {
        humanPlayer.direction.opposite
    }

    /// Queues a turn for the human snake. Returns false if it would reverse.
    @discardableResult
    func steerHuman(_ direction: SnakeDirection) -> Bool {
        guard !isGameOver, direction != blockedHumanDirection else {
            return false
        }
        pendingHumanDirection = direction
        return true
    }

    // MARK: - Board helpers

    func nextCell(from cell: CGPoint, moving direction: SnakeDirection) -> CGPoint {
        let size = CGFloat(gridSize)
        let offset = direction.offset
        return CGPoint(
            x: (cell.x + offset.dx + size).truncatingRemainder(dividingBy: size),
            y: (cell.y + offset.dy + size).truncatingRemainder(dividingBy: size)
        )
    }

    /// Shortest distance between two cells on a board whose edges wrap.
    private func wrappedDistance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let size = CGFloat(gridSize)
        let dx = abs(a.x - b.x)
        let dy = abs(a.y - b.y)
        return min(dx, size - dx) + min(dy, size - dy)
    }

    func spawnFood() {
        var emptyCells: [CGPoint] = []

        for y in 0..<gridSize {
            for x in 0..<gridSize {
                let cell = CGPoint(x: x, y: y)
                if !humanPlayer.body.contains(cell) && !aiPlayer.body.contains(cell) {
                    emptyCells.append(cell)
                }
            }
        }

        if let newFood = emptyCells.randomElement() {
            food = newFood
        }
    }

    // MARK: - AI

    func makeAIPlayerInput() -> [Float] {
        guard let head = aiPlayer.head else { return [] }

        let scale = Float(gridSize - 1)

        let snakeX = Float(head.x) / scale
        let snakeY = Float(head.y) / scale
        let foodX = Float(food.x) / scale
        let foodY = Float(food.y) / scale

        // Same 16-feature ordering the model was trained with
        let features: [Float] = [
            snakeY, 1 - snakeY,
            snakeX, 1 - snakeX,
            foodX - snakeX, foodY - snakeY,
            0, 0, 0, 0,
            0, 0, 0, 0,
            0, 0
        ]

        // The model expects [1, 5, 16]
        return Array(repeating: features, count: 5).flatMap { $0 }
    }

    /// Used if Core AI inference fails: closest-to-the-apple first.
    func fallbackRanking() -> [SnakeDirection] {
        guard let head = aiPlayer.head else { return SnakeDirection.allCases }
        return SnakeDirection.allCases.sorted {
            wrappedDistance(nextCell(from: head, moving: $0), food)
                < wrappedDistance(nextCell(from: head, moving: $1), food)
        }
    }

    func isSafeMove(_ direction: SnakeDirection, for player: SnakePlayer) -> Bool {
        guard !isGameOver, let head = player.head else { return false }

        if player.body.count > 1 && direction == player.direction.opposite {
            return false
        }

        let next = nextCell(from: head, moving: direction)

        // The tail moves away unless the snake eats
        let occupied = next == food
            ? Array(player.body.dropFirst())
            : Array(player.body.dropFirst().dropLast())

        return !occupied.contains(next)
    }

    func wouldHitOpponent(_ direction: SnakeDirection, for player: SnakePlayer) -> Bool {
        guard let head = player.head else { return false }
        let next = nextCell(from: head, moving: direction)
        let opponent = player.type == .human ? aiPlayer : humanPlayer
        return opponent.body.contains(next)
    }

    /// Picks the model's highest-ranked direction that passes the safety layer.
    func chooseAIDirection(from ranked: [SnakeDirection]) -> SnakeDirection {
        totalPredictions += 1

        let safe = ranked.first {
            isSafeMove($0, for: aiPlayer) && !wouldHitOpponent($0, for: aiPlayer)
        }

        // No safe move: keep the model's choice (unless it reverses) and let it crash.
        let selected = safe
            ?? ranked.first { $0 != aiPlayer.direction.opposite }
            ?? aiPlayer.direction

        if let preferred = ranked.first, preferred != selected {
            safetyOverrides += 1
        }

        return selected
    }

    /// Plain-language description of the AI's latest move.
    var aiDecisionText: String {
        guard let direction = lastAIDirection, let head = aiPlayer.head else {
            return String(localized: "AI: getting ready")
        }

        let verb = lastAITurned
            ? String(localized: "turning \(direction.name)")
            : String(localized: "heading \(direction.name)")

        // Is the next step in this direction getting closer to the apple?
        let closer = wrappedDistance(nextCell(from: head, moving: direction), food)
            < wrappedDistance(head, food)

        return closer
            ? String(localized: "AI: \(verb) toward the apple")
            : String(localized: "AI: \(verb)")
    }

    // MARK: - One tick

    /// Moves both snakes one cell at the same time and resolves collisions.
    func advance(aiDirection: SnakeDirection) -> TickEvents {
        var events = TickEvents()

        guard !isGameOver,
              let humanHead = humanPlayer.head,
              let aiHead = aiPlayer.head else {
            return events
        }

        lastAITurned = aiDirection != aiPlayer.direction
        lastAIDirection = aiDirection

        humanPlayer.direction = pendingHumanDirection
        aiPlayer.direction = aiDirection

        let humanNext = nextCell(from: humanHead, moving: humanPlayer.direction)
        let aiNext = nextCell(from: aiHead, moving: aiPlayer.direction)

        let humanEats = humanNext == food
        let aiEats = aiNext == food

        // After the move, each tail leaves its cell unless that snake eats
        let humanStays = humanEats ? humanPlayer.body : Array(humanPlayer.body.dropLast())
        let aiStays = aiEats ? aiPlayer.body : Array(aiPlayer.body.dropLast())

        // Head-on: same cell, or the two heads swap places
        if humanNext == aiNext || (humanNext == aiHead && aiNext == humanHead) {
            end(.headOn)
            events.ended = true
            return events
        }

        let humanHitSelf = humanStays.contains(humanNext)
        let humanHitAI = aiStays.contains(humanNext)
        let aiHitSelf = aiStays.contains(aiNext)
        let aiHitHuman = humanStays.contains(aiNext)

        let humanCrashed = humanHitSelf || humanHitAI
        let aiCrashed = aiHitSelf || aiHitHuman

        switch (humanCrashed, aiCrashed) {
        case (true, true):
            end(.bothCrashed)
        case (true, false):
            end(humanHitSelf ? .humanHitSelf : .humanHitAI)
        case (false, true):
            end(aiHitSelf ? .aiHitSelf : .aiHitHuman)
        case (false, false):
            break
        }

        if isGameOver {
            events.ended = true
            return events
        }

        humanPlayer.body = [humanNext] + humanStays
        aiPlayer.body = [aiNext] + aiStays

        if humanEats {
            humanPlayer.score += 1
            events.humanAte = true
        }
        if aiEats {
            aiPlayer.score += 1
            events.aiAte = true
        }
        if humanEats || aiEats {
            spawnFood()
        }

        return events
    }

    private func end(_ reason: MatchEndReason) {
        isGameOver = true
        endReason = reason
        print(String(
            format: "🏁 Match over: %@ · AI predictions %d · overrides %d (%.1f%%)",
            String(describing: reason), totalPredictions, safetyOverrides, interventionRate
        ))
    }
}
