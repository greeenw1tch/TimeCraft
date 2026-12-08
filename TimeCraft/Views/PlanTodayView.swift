import SwiftUI

struct PlanTodayView: View {
    @ObservedObject var timerService: GoalTimerService
    @Binding var navigationState: NavigationState

    @State private var selectedGoalIDs: [UUID] = []
    @State private var lastAddedMessage: String? = nil

    private var addButtonTitle: String {
        if selectedGoalIDs.isEmpty {
            return "Выберите задачи выше"
        } else if selectedGoalIDs.count == 1 {
            return "Добавить задачу на сегодня"
        } else {
            return "Объединить в 1 секундомер (\(selectedGoalIDs.count))"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if timerService.goals.isEmpty {
                VStack(spacing: 16) {
                    Text("Список задач пока пуст")
                        .font(.title3)
                        .fontWeight(.medium)

                    Button(action: {
                        navigationState = .configuration
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Создать задачи")
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.appAccent.opacity(0.12))
                        .foregroundColor(.appAccent)
                        .cornerRadius(10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Отметьте 1 задачу или несколько, чтобы объединить их под один секундомер")
                            .font(.appCaption)
                            .foregroundColor(.secondaryText)

                        VStack(spacing: 6) {
                            ForEach(timerService.goals) { goal in
                                let isSelected = selectedGoalIDs.contains(goal.id)
                                let inTodayPlan = timerService.isGoalInTodayPlan(goal.id)

                                Button(action: {
                                    toggleSelection(for: goal.id)
                                }) {
                                    HStack(spacing: 12) {
                                        Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                                            .font(.system(size: 16))
                                            .foregroundColor(isSelected ? .appAccent : .secondaryText)

                                        Circle()
                                            .fill(goal.color)
                                            .frame(width: 12, height: 12)

                                        Text(goal.name)
                                            .font(.appFont(size: 14, weight: .medium))
                                            .foregroundColor(.primaryText)
                                            .lineLimit(1)

                                        Spacer()

                                        if inTodayPlan {
                                            Text("в плане")
                                                .font(.system(size: 11))
                                                .foregroundColor(.secondaryText)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.secondary.opacity(0.12))
                                                .cornerRadius(4)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(isSelected ? Color.appAccent.opacity(0.12) : goal.color.opacity(0.06))
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Button(action: addSelectedToToday) {
                            HStack {
                                Image(systemName: selectedGoalIDs.count > 1 ? "link.badge.plus" : "plus.circle.fill")
                                Text(addButtonTitle)
                                    .font(.appFont(size: 14, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(selectedGoalIDs.isEmpty ? Color.gray.opacity(0.15) : Color.appAccent)
                            .foregroundColor(selectedGoalIDs.isEmpty ? .secondaryText : .white)
                            .cornerRadius(10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedGoalIDs.isEmpty)

                        if let message = lastAddedMessage {
                            Text(message)
                                .font(.appCaption)
                                .foregroundColor(.green)
                        }

                        if !timerService.todayBlocks.isEmpty {
                            Divider()
                                .padding(.vertical, 4)

                            Text("Сегодня в плане")
                                .font(.appFont(size: 13, weight: .semibold))
                                .foregroundColor(.secondaryText)

                            VStack(spacing: 6) {
                                ForEach(timerService.todayBlocks) { block in
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(timerService.displayColors(for: block).first ?? .blue)
                                            .frame(width: 8, height: 8)

                                        Text(timerService.displayTitle(for: block))
                                            .font(.appFont(size: 13, weight: .regular))
                                            .foregroundColor(.primaryText)
                                            .lineLimit(1)

                                        Spacer()

                                        Button(action: {
                                            timerService.removeTodayBlock(id: block.id)
                                        }) {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(.secondaryText)
                                                .frame(width: 28, height: 28)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .help("Убрать из плана на сегодня")
                                    }
                                    .padding(.leading, 10)
                                    .padding(.trailing, 4)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.secondary.opacity(0.08))
                                    )
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .background(Color.appBackground)
    }

    private func toggleSelection(for goalID: UUID) {
        if let index = selectedGoalIDs.firstIndex(of: goalID) {
            selectedGoalIDs.remove(at: index)
        } else {
            selectedGoalIDs.append(goalID)
        }
    }

    private func addSelectedToToday() {
        let selectedGoals = selectedGoalIDs.compactMap { timerService.goal(with: $0) }
        guard !selectedGoals.isEmpty else { return }

        let title = selectedGoals.map(\.name).joined(separator: " + ")
        timerService.addTodayBlock(from: selectedGoals)
        selectedGoalIDs.removeAll()
        lastAddedMessage = "Добавлено: \(title)"
    }
}
