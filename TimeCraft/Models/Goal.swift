import SwiftUI

struct Goal: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var targetDuration: TimeInterval = 3600 // Kept for backwards-compatible decoding
    var elapsedTime: TimeInterval = 0 // in seconds
    var colorHex: String
    var iconName: String // Not being used right now

    // Store daily progress with date as key
    var dailyProgress: [String: TimeInterval] = [:]

    // Store daily completion status with date as key
    var dailyCompleted: [String: Bool] = [:]

    // Track the last date this goal was reset
    var lastResetDate: String = Goal.dayKey()

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case targetDuration
        case elapsedTime
        case colorHex
        case iconName
        case dailyProgress
        case dailyCompleted
        case lastResetDate
    }

    init(
        id: UUID = UUID(),
        name: String,
        targetDuration: TimeInterval = 3600,
        elapsedTime: TimeInterval = 0,
        colorHex: String,
        iconName: String = "list.star",
        dailyProgress: [String: TimeInterval] = [:],
        dailyCompleted: [String: Bool] = [:],
        lastResetDate: String = Goal.dayKey()
    ) {
        self.id = id
        self.name = name
        self.targetDuration = targetDuration
        self.elapsedTime = elapsedTime
        self.colorHex = colorHex
        self.iconName = iconName
        self.dailyProgress = dailyProgress
        self.dailyCompleted = dailyCompleted
        self.lastResetDate = lastResetDate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decode(String.self, forKey: .name)
        targetDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .targetDuration) ?? 3600
        elapsedTime = try container.decodeIfPresent(TimeInterval.self, forKey: .elapsedTime) ?? 0
        colorHex = try container.decode(String.self, forKey: .colorHex)
        iconName = try container.decodeIfPresent(String.self, forKey: .iconName) ?? "list.star"
        dailyProgress = try container.decodeIfPresent([String: TimeInterval].self, forKey: .dailyProgress) ?? [:]
        dailyCompleted = try container.decodeIfPresent([String: Bool].self, forKey: .dailyCompleted) ?? [:]
        lastResetDate = try container.decodeIfPresent(String.self, forKey: .lastResetDate) ?? Goal.dayKey()
    }

    static func dayKey(for date: Date = Date()) -> String {
        Calendar.current.startOfDay(for: date).formatted(date: .numeric, time: .omitted)
    }

    // Computed property to get today's progress
    var todayProgress: TimeInterval {
        dailyProgress[Goal.dayKey()] ?? 0
    }

    // Computed property to check if task is completed today
    var isCompletedToday: Bool {
        dailyCompleted[Goal.dayKey()] ?? false
    }

    // Computed property to get total progress (sum of all days)
    var totalProgress: TimeInterval {
        dailyProgress.values.reduce(0, +)
    }

    // Computed property to get SwiftUI Color from hex string
    var color: Color {
        Color(hex: colorHex) ?? .blue // Fallback to blue if hex is invalid
    }

    // Helper to update today's progress
    mutating func updateTodayProgress(_ newTime: TimeInterval) {
        dailyProgress[Goal.dayKey()] = newTime
    }

    // Helper to mark today's task as completed or active
    mutating func setCompletedToday(_ completed: Bool) {
        dailyCompleted[Goal.dayKey()] = completed
    }

    // Helper to check if we need to reset for a new day
    mutating func checkAndResetForNewDay() {
        let today = Goal.dayKey()
        if lastResetDate != today {
            // It's a new day, reset the progress marker while keeping history
            lastResetDate = today
        }
    }
}

struct DailyTaskBlock: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var goalIDs: [UUID]
    var title: String
    var colorHexes: [String]
    var elapsedTime: TimeInterval = 0
    var isCompleted: Bool = false

    var primaryColor: Color {
        colorHexes.first.flatMap { Color(hex: $0) } ?? .blue
    }

    var colors: [Color] {
        let resolved = colorHexes.compactMap { Color(hex: $0) }
        return resolved.isEmpty ? [.blue] : resolved
    }
}