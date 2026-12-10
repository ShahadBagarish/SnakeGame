//
//  HowToPlayView.swift
//  SnakeGame
//
//  Teach by doing: a live 7×7 board where each arrow tap turns the snake
//  and moves it one step.
//

import SwiftUI

struct HowToPlayView: View {

    /// Nil when shown from Settings: then there is no Skip or Start button.
    var onSkip: (() -> Void)? = nil
    var onStart: (() -> Void)? = nil
    var startTitle: LocalizedStringKey = "Start First Match"

    var body: some View {
        List {
            Section {
                Text("You’re Blue. The AI is Red. Both snakes move on their own — you only steer.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            }

            Section {
                TutorialDemo()
            }

            Section("The rules") {
                Label {
                    Text("Eat the apple for 1 point; a new one appears")
                } icon: {
                    AppleTileIcon()
                }

                Label {
                    Text("Hitting yourself, the AI, or head-on ends the match")
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }

                Label("Edges wrap to the other side", systemImage: "arrow.left.and.right")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("How to play")
        .toolbar {
            if let onSkip {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip", action: onSkip)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let onStart {
                PrimaryCapsuleButton(title: startTitle, action: onStart)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Interactive demo

private struct TutorialDemo: View {

    private enum Feedback {
        case start, turned, apple, hit

        var text: LocalizedStringKey {
            switch self {
            case .start: "Try it: tap an arrow"
            case .turned: "Turned — it keeps going that way"
            case .apple: "Apple! +1 and you grew"
            case .hit: "You hit yourself — that ends a match. Try again"
            }
        }
    }

    private let size = 7

    @State private var snake = TutorialDemo.startSnake
    @State private var direction: SnakeDirection = .right
    @State private var apple = CGPoint(x: 5, y: 1)
    @State private var feedback: Feedback = .start
    @AppStorage(StorageKey.haptics) private var hapticsOn = true

    private static let startSnake = [
        CGPoint(x: 3, y: 3), CGPoint(x: 2, y: 3), CGPoint(x: 1, y: 3)
    ]

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 16) {
                FramedBoard(
                    columns: size,
                    rows: size,
                    blue: snake,
                    food: apple,
                    cornerRadius: 20,
                    padding: 8
                )
                .frame(maxWidth: 180)

                DirectionPad(
                    current: direction,
                    blocked: direction.opposite,
                    size: 44,
                    onTap: step
                )
            }
            .frame(maxWidth: .infinity)

            Text(feedback.text)
                .font(.headline)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 34)
                .accessibilityAddTraits(.updatesFrequently)
        }
        .padding(.vertical, 8)
        .sensoryFeedback(trigger: snake) { _, _ in
            hapticsOn ? .selection : nil
        }
    }

    private func step(_ newDirection: SnakeDirection) {
        direction = newDirection

        let offset = newDirection.offset
        let head = snake[0]
        let next = CGPoint(
            x: (head.x + offset.dx + CGFloat(size)).truncatingRemainder(dividingBy: CGFloat(size)),
            y: (head.y + offset.dy + CGFloat(size)).truncatingRemainder(dividingBy: CGFloat(size))
        )

        if snake.dropLast().contains(next) {
            snake = Self.startSnake
            direction = .right
            announce(.hit)
            return
        }

        snake.insert(next, at: 0)

        if next == apple {
            var cell: CGPoint
            repeat {
                cell = CGPoint(x: Int.random(in: 0..<size), y: Int.random(in: 0..<size))
            } while snake.contains(cell)
            apple = cell
            announce(.apple)
        } else {
            snake.removeLast()
            announce(.turned)
        }
    }

    private func announce(_ value: Feedback) {
        feedback = value
    }
}

#Preview {
    NavigationStack {
        HowToPlayView(onSkip: {}, onStart: {})
    }
}
