import SwiftUI

struct GoalCardView: View {
    let goal: Goal
    @ObservedObject var timerService: GoalTimerService

    private var isThisGoalActive: Bool {
        timerService.activeGoalID == goal.id
    }

    private var currentDisplayElapsedTime: TimeInterval {
        isThisGoalActive ? timerService.currentElapsedTimeForActiveGoal : goal.todayProgress
    }

    private var statusBarFillPercentage: Double {
        if goal.isCompletedToday || isThisGoalActive {
            return 1.0
        }
        return currentDisplayElapsedTime > 0 ? 0.5 : 0.0
    }

    private var statusBarColor: Color {
        if goal.isCompletedToday {
            return .green
        }
        return isThisGoalActive ? goal.color : goal.color.opacity(0.5)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Text(goal.name)
                        .font(.appFont(size: 16, weight: .medium))
                        .foregroundColor(.primaryText)
                        .lineLimit(2)
                        .frame(height: 45, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 10) {
                        // Play/Pause button
                        Button(action: {
                            if isThisGoalActive {
                                timerService.pauseTimer()
                            } else {
                                timerService.startTimer(for: goal.id)
                            }
                        }) {
                            Image(systemName: isThisGoalActive ? "pause.fill" : "play.fill")
                                .font(.system(size: 20))
                                .foregroundColor(isThisGoalActive ? .orange : .appAccent)
                        }
                        .buttonStyle(.plain)
                        .help(isThisGoalActive ? "Пауза" : (goal.isCompletedToday ? "Возобновить" : "Старт"))

                        // Full stop / Complete task button
                        if !goal.isCompletedToday {
                            Button(action: {
                                timerService.completeGoal(for: goal.id)
                            }) {
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(
                                        (isThisGoalActive || currentDisplayElapsedTime > 0)
                                            ? .destructiveAction
                                            : .secondaryText.opacity(0.5)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help("Завершить задачу")
                        }
                    }
                    .padding(.top, 2)
                }

                // Status bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background track
                        Rectangle()
                            .fill(goal.color.opacity(0.2))
                            .frame(height: 6)
                            .cornerRadius(3)

                        // Active / paused / completed indicator bar
                        Rectangle()
                            .fill(statusBarColor)
                            .frame(width: geometry.size.width * statusBarFillPercentage, height: 6)
                            .cornerRadius(3)
                    }
                }
                .frame(height: 6)

                // Stopwatch time & state
                HStack {
                    Text(formatStopwatchTime(currentDisplayElapsedTime))
                        .font(.appCaption.monospacedDigit())
                        .foregroundColor(.secondaryText)
                    Spacer()
                    if goal.isCompletedToday {
                        HStack(spacing: 4) {
                            Text("Завершено")
                                .font(.appCaption)
                                .foregroundColor(.green)
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                    } else if isThisGoalActive {
                        Text("Идёт")
                            .font(.appCaption)
                            .foregroundColor(goal.color)
                    } else if currentDisplayElapsedTime > 0 {
                        Text("Пауза")
                            .font(.appCaption)
                            .foregroundColor(.orange)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 16)
            .background(
                ZStack {
                    // Very translucent background using the goal's color
                    RoundedRectangle(cornerRadius: 16)
                        .fill(goal.color.opacity(0.08))

                    // Active indicator on the leading edge
                    if isThisGoalActive {
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(goal.color)
                                .frame(width: 4)
                            Spacer()
                        }
                        .mask(
                            RoundedRectangle(cornerRadius: 16)
                        )
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.bottom, 8)
    }
}