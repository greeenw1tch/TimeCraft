import SwiftUI

struct GoalsView: View {
    @ObservedObject var timerService: GoalTimerService
    @Binding var navigationState: NavigationState

    var body: some View {
        VStack(spacing: 0) {
            if timerService.todayBlocks.isEmpty {
                VStack(spacing: 14) {
                    if timerService.goals.isEmpty {
                        Text("Нет добавленных задач")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Button(action: {
                            navigationState = .configuration
                        }) {
                            HStack {
                                Image(systemName: "wrench")
                                    .font(.system(size: 16))
                                    .foregroundColor(.gray)
                                Text("Настроить задачи")
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("План на сегодня пока пуст")
                            .font(.title3)
                            .fontWeight(.semibold)

                        Button(action: {
                            navigationState = .planToday
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Выбрать задачи на сегодня")
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.appAccent.opacity(0.12))
                            .foregroundColor(.appAccent)
                            .cornerRadius(10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            navigationState = .configuration
                        }) {
                            Text("Редактировать список задач")
                                .font(.appCaption)
                                .foregroundColor(.secondaryText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.appBackground)
            } else {
                VStack(spacing: 0) {
                    Button(action: {
                        navigationState = .planToday
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .imageScale(.medium)
                            Text("Выбрать или объединить задачи")
                                .font(.appFont(size: 14, weight: .medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(.ultraThinMaterial)
                        .cornerRadius(10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.appAccent)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(timerService.todayBlocks) { block in
                                GoalCardView(block: block, timerService: timerService)
                            }
                        }
                        .padding()
                    }
                }
                .background(Color.appBackground)
            }
        }
    }
}
