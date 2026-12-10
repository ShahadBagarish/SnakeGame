//
//  GameOverView.swift
//  SnakeGame
//
//  Created by Shahad on 17/11/2026.
//

import SwiftUI

struct GameOverView: View {

    let result: MatchResult
    let reason: MatchEndReason
    let humanScore: Int
    let aiScore: Int
    let humanLength: Int
    let aiLength: Int
    let survivalSeconds: Int

    let onPlayAgain: () -> Void
    let onHome: () -> Void

    var body: some View {
        NavigationStack {
            List {
                // Outcome first
                Section {
                    VStack(spacing: 4) {
                        Image(systemName: badgeSymbol)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 72, height: 72)
                            .background(badgeColor, in: Circle())
                            .padding(.bottom, 6)
                            .accessibilityHidden(true)

                        Text(title)
                            .font(.largeTitle.bold())

                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .listRowBackground(Color.clear)
                }

                // Why it ended
                Section {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(reasonTitle).font(.headline)
                            Text(reasonDetail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "burst.fill")
                            .foregroundStyle(reasonColor)
                    }
                }

                Section("Match stats") {
                    statRow(nil, you: nil, ai: nil)
                    statRow("Score", you: "\(humanScore)", ai: "\(aiScore)")
                    statRow("Apples eaten", you: "\(humanScore)", ai: "\(aiScore)")
                    statRow("Final length", you: "\(humanLength)", ai: "\(aiLength)")
                    statRow(
                        "Survival time",
                        you: formatClock(survivalSeconds),
                        ai: formatClock(survivalSeconds)
                    )
                }
            }
            .listStyle(.insetGrouped)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    // Home keeps its natural width; Play Again takes the rest
                    Button(action: onHome) {
                        Label("Home", systemImage: "house")
                            .font(.headline)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .frame(height: 52)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                    .fixedSize()

                    Button(action: onPlayAgain) {
                        Label("Play Again", systemImage: "arrow.counterclockwise")
                            .font(.headline)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: - Stats row

    @ViewBuilder
    private func statRow(_ label: LocalizedStringKey?, you: String?, ai: String?) -> some View {
        HStack {
            if let label {
                Text(label)
                Spacer()
                Text(you ?? "").frame(width: 70, alignment: .trailing)
                Text(ai ?? "").frame(width: 70, alignment: .trailing)
            } else {
                // Column headers pair icon and name, never colour alone
                Spacer()
                Label("You", systemImage: "person.fill")
                    .foregroundStyle(Color.snakeYou)
                    .frame(width: 70, alignment: .trailing)
                Label("AI", systemImage: "cpu")
                    .foregroundStyle(Color.snakeAI)
                    .frame(width: 70, alignment: .trailing)
            }
        }
        // Start every divider at the row's leading edge, not at the first text
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .font(label == nil ? .footnote.weight(.semibold) : .body)
        .fontWeight(label == nil ? .semibold : .regular)
        .monospacedDigit()
        .labelStyle(CompactLabelStyle())
    }

    // MARK: - Copy

    private var badgeSymbol: String {
        switch result {
        case .humanWon: "trophy.fill"
        case .aiWon: "cpu"
        case .draw: "equal"
        }
    }

    private var badgeColor: Color {
        switch result {
        case .humanWon: .snakeYou
        case .aiWon: .snakeAI
        case .draw: .gray
        }
    }

    private var title: LocalizedStringKey {
        switch result {
        case .humanWon: "You won!"
        case .aiWon: "AI won"
        case .draw: "Draw"
        }
    }

    private var subtitle: LocalizedStringKey {
        "\(humanScore) to \(aiScore) against the AI"
    }

    private var reasonColor: Color {
        switch reason {
        case .aiHitSelf, .aiHitHuman: .snakeAI
        case .humanHitSelf, .humanHitAI: .snakeYou
        case .headOn, .bothCrashed: .secondary
        }
    }

    private var reasonTitle: LocalizedStringKey {
        switch reason {
        case .humanHitSelf: "You hit yourself"
        case .aiHitSelf: "AI hit itself"
        case .humanHitAI: "You hit the AI"
        case .aiHitHuman: "AI hit your body"
        case .headOn: "Head-on collision"
        case .bothCrashed: "Both snakes crashed"
        }
    }

    private var reasonDetail: LocalizedStringKey {
        let time = formatClock(survivalSeconds)
        switch reason {
        case .humanHitSelf: return "Blue ran into its own body at \(time)"
        case .aiHitSelf: return "Red ran into its own body at \(time)"
        case .humanHitAI: return "Blue ran into the red snake at \(time)"
        case .aiHitHuman: return "Red ran into your snake at \(time)"
        case .headOn: return "The two heads met at \(time)"
        case .bothCrashed: return "Both snakes hit something at \(time)"
        }
    }
}

private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

#Preview {
    GameOverView(
        result: .humanWon,
        reason: .aiHitHuman,
        humanScore: 12,
        aiScore: 9,
        humanLength: 15,
        aiLength: 12,
        survivalSeconds: 168,
        onPlayAgain: {},
        onHome: {}
    )
}
