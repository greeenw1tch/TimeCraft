import SwiftUI

struct GoalCardView: View {
    let block: DailyTaskBlock
    @ObservedObject var timerService: GoalTimerService

    private var isThisBlockActive: Bool {
        timerService.activeBlockID == block.id
    }

    private var currentDisplayElapsedTime: TimeInterval {
        isThisBlockActive ? timerService.currentElapsedTimeForActiveBlock : block.elapsedTime
    }

    private var blockTitle: String {
        timerService.displayTitle(for: block)
    }

    private var blockColors: [Color] {
        timerService.displayColors(for: block)
    }

    private var primaryColor: Color {
        blockColors.first ?? .blue
    }

    private var statusBarFillPercentage: Double {
        if block.isCompleted || isThisBlockActive {
            return 1.0
        }
        return currentDisplayElapsedTime > 0 ? 0.5 : 0.0
    }

    private var statusBarFill: AnyShapeStyle {
        if block.isCompleted {
            return AnyShapeStyle(Color.green)
        }
        if blockColors.count > 1 {
            let colors = isThisBlockActive ? blockColors : blockColors.map { $0.opacity(0.5) }
            return AnyShapeStyle(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
        }
        return AnyShapeStyle(isThisBlockActive ? primaryColor : primaryColor.opacity(0.5))
    }

    private var canReset: Bool {
        isThisBlockActive || currentDisplayElapsedTime > 0 || block.isCompleted
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(blockTitle)
                            .font(.appFont(size: 16, weight: .medium))
                            .foregroundColor(.primaryText)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if blockColors.count > 1 {
                            HStack(spacing: 4) {
                                ForEach(Array(blockColors.enumerated()), id: \.offset) { _, color in
                                    Circle()
                                        .fill(color)
                                        .frame(width: 7, height: 7)
                                }
                            }
                        }
                    }
                    .frame(minHeight: 45, alignment: .topLeading)

                    HStack(spacing: 4) {
                        // Play/Pause button
                        Button(action: {
                            if isThisBlockActive {
                                timerService.pauseTimer()
                            } else {
                                timerService.startTimer(for: block.id)
                            }
                        }) {
                            Image(systemName: isThisBlockActive ? "pause.fill" : "play.fill")
                                .font(.system(size: 18))
                                .foregroundColor(isThisBlockActive ? .orange : .appAccent)
                                .frame(width: 28, height: 28)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(isThisBlockActive ? "Пауза" : (block.isCompleted ? "Возобновить" : "Старт"))

                        // Full stop / Complete task button
                        if !block.isCompleted {
                            Button(action: {
                                timerService.completeBlock(for: block.id)
                            }) {
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(
                                        (isThisBlockActive || currentDisplayElapsedTime > 0)
                                            ? .destructiveAction
                                            : .secondaryText.opacity(0.5)
                                    )
                                    .frame(width: 28, height: 28)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Завершить задачу")
                        }

                        // Reset stopwatch button
                        if canReset {
                            Button(action: {
                                timerService.resetBlock(for: block.id)
                            }) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.secondaryText)
                                    .frame(width: 28, height: 28)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Сбросить время")
                        }
                    }
                    .padding(.top, 2)
                }

                // Status bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(primaryColor.opacity(0.2))
                            .frame(height: 6)
                            .cornerRadius(3)

                        Rectangle()
                            .fill(statusBarFill)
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
                    if block.isCompleted {
                        HStack(spacing: 4) {
                            Text("Завершено")
                                .font(.appCaption)
                                .foregroundColor(.green)
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                    } else if isThisBlockActive {
                        Text("Идёт")
                            .font(.appCaption)
                            .foregroundColor(primaryColor)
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
                    RoundedRectangle(cornerRadius: 16)
                        .fill(primaryColor.opacity(0.08))

                    if isThisBlockActive {
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(primaryColor)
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
            .contextMenu {
                Button("Убрать из плана на сегодня", role: .destructive) {
                    timerService.removeTodayBlock(id: block.id)
                }
            }
        }
        .padding(.bottom, 8)
    }
}
