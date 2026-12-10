//
//  CompetitionBoardView.swift
//  SnakeGame
//
//  Created by Shahad on 17/11/2026.
//

import SwiftUI

/// Tile board: every cell is a rounded tile. Each head is the solid colour,
/// its body the same colour at 45% so direction reads at a glance, and the
/// apple is a dark grey tile.
struct BoardView: View {
    var columns: Int = 10
    var rows: Int = 10
    var blue: [CGPoint] = []
    var red: [CGPoint] = []
    var food: CGPoint?

    var body: some View {
        Canvas { context, size in
            let cell = min(size.width / CGFloat(columns), size.height / CGFloat(rows))
            let gap = cell * 0.045
            let radius = (cell - cell * 0.09) * 0.2

            func tile(_ point: CGPoint, _ color: Color) {
                guard Int(point.y) < rows, Int(point.x) < columns else { return }
                let rect = CGRect(
                    x: point.x * cell + gap,
                    y: point.y * cell + gap,
                    width: cell - 2 * gap,
                    height: cell - 2 * gap
                )
                context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
            }

            for x in 0..<columns {
                for y in 0..<rows {
                    tile(CGPoint(x: x, y: y), .boardTile)
                }
            }

            if let food { tile(food, .boardFood) }

            for (snake, color) in [(red, Color.snakeAI), (blue, Color.snakeYou)] {
                for (index, point) in snake.enumerated() {
                    tile(point, .boardTile)
                    tile(point, index == 0 ? color : color.opacity(0.45))
                }
            }
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Game board")
    }
}

/// The board inside its soft rounded frame.
struct FramedBoard: View {
    var columns: Int = 10
    var rows: Int = 10
    var blue: [CGPoint] = []
    var red: [CGPoint] = []
    var food: CGPoint?
    var cornerRadius: CGFloat = 28
    var padding: CGFloat = 13

    var body: some View {
        BoardView(columns: columns, rows: rows, blue: blue, red: red, food: food)
            .padding(padding)
            .background(Color.boardFrame, in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color(.separator), lineWidth: 0.5)
            }
    }
}

/// The match board, drawn from the live game state.
struct CompetitionBoardView: View {
    let game: SnakeGameState

    var body: some View {
        FramedBoard(
            columns: game.gridSize,
            rows: game.gridSize,
            blue: game.humanPlayer.body,
            red: game.aiPlayer.body,
            food: game.food
        )
    }
}

// MARK: - Direction pad

/// Four glass arrows in a cross. The current direction is filled blue and the
/// arrow that would reverse the snake is disabled. Never mirrored in RTL:
/// board directions are physical.
struct DirectionPad: View {
    let current: SnakeDirection
    let blocked: SnakeDirection?
    var size: CGFloat = 60
    let onTap: (SnakeDirection) -> Void

    var body: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                spacer
                arrow(.up)
                spacer
            }
            GridRow {
                arrow(.left)
                spacer
                arrow(.right)
            }
            GridRow {
                spacer
                arrow(.down)
                spacer
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private var spacer: some View {
        Color.clear.frame(width: size, height: size)
    }

    private func arrow(_ direction: SnakeDirection) -> some View {
        let isOn = direction == current
        let isBlocked = direction == blocked

        return Button {
            onTap(direction)
        } label: {
            Image(systemName: direction.symbolName)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(
            isOn ? .regular.tint(.snakeYou).interactive() : .regular.interactive(),
            in: .circle
        )
        .disabled(isBlocked)
        .opacity(isBlocked ? 0.3 : 1)
        .accessibilityLabel(accessibilityLabel(direction, isOn: isOn, isBlocked: isBlocked))
    }

    private func accessibilityLabel(
        _ direction: SnakeDirection,
        isOn: Bool,
        isBlocked: Bool
    ) -> String {
        if isOn { return String(localized: "Moving \(direction.name)") }
        if isBlocked { return String(localized: "Turn \(direction.name), unavailable") }
        return String(localized: "Turn \(direction.name)")
    }
}
