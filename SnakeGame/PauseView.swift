//
//  PauseView.swift
//  SnakeGame
//
//  Created by Shahad on 17/11/2026.
//

import SwiftUI

/// A glass menu that opens next to the pause button. Tapping outside resumes.
struct PauseView: View {

    let elapsedSeconds: Int
    let difficulty: Difficulty

    let onResume: () -> Void
    let onRestart: () -> Void
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Paused at \(formatClock(elapsedSeconds)) · \(Text(difficulty.title))")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 4)

            item("Resume", systemImage: "play.fill", action: onResume)
            item("Restart Match", systemImage: "arrow.counterclockwise", action: onRestart)
            item("End Match", systemImage: "house", isDestructive: true, action: onEnd)

            Text("Restart and End Match ask before discarding this match.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 8)
        }
        .padding(8)
        .frame(width: 280)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28))
    }

    private func item(
        _ title: LocalizedStringKey,
        systemImage: String,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 18))
                    .frame(width: 24)
                Text(title)
                Spacer()
            }
            .font(.body)
            .foregroundStyle(isDestructive ? Color.red : Color.primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PauseView(elapsedSeconds: 102, difficulty: .normal, onResume: {}, onRestart: {}, onEnd: {})
}
