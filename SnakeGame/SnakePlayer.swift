//
//  SnakePlayer.swift
//  SnakeGame
//
//  Created by Shahad on 17/11/2026.
//

import Foundation
import CoreGraphics

enum SnakePlayerType {
    case human
    case ai
}

enum SnakeDirection: CaseIterable {
    case up
    case down
    case left
    case right

    var opposite: SnakeDirection {
        switch self {
        case .up: .down
        case .down: .up
        case .left: .right
        case .right: .left
        }
    }

    var offset: (dx: CGFloat, dy: CGFloat) {
        switch self {
        case .up: (0, -1)
        case .down: (0, 1)
        case .left: (-1, 0)
        case .right: (1, 0)
        }
    }

    var symbolName: String {
        switch self {
        case .up: "chevron.up"
        case .down: "chevron.down"
        case .left: "chevron.left"
        case .right: "chevron.right"
        }
    }

    var name: String {
        switch self {
        case .up: String(localized: "up")
        case .down: String(localized: "down")
        case .left: String(localized: "left")
        case .right: String(localized: "right")
        }
    }
}

struct SnakePlayer {
    let type: SnakePlayerType

    var body: [CGPoint]
    var direction: SnakeDirection
    var score: Int = 0

    var head: CGPoint? {
        body.first
    }
}
