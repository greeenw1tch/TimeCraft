//
//  TimeCraftTests.swift
//  TimeCraftTests
//
//  Created by Bhrigu Srivastava on 5/6/25.
//

import Foundation
import Testing
@testable import TimeCraft

struct TimeCraftTests {

    @Test func formatStopwatchTimeFormatsHoursMinutesSeconds() {
        #expect(formatStopwatchTime(0) == "00:00:00")
        #expect(formatStopwatchTime(-5) == "00:00:00")
        #expect(formatStopwatchTime(59) == "00:00:59")
        #expect(formatStopwatchTime(65) == "00:01:05")
        #expect(formatStopwatchTime(3661) == "01:01:01")
    }

    @Test func goalDecodesLegacyPayloadWithoutDailyCompleted() throws {
        let legacyJSON = """
        {
            "id": "11111111-1111-1111-1111-111111111111",
            "name": "Deep Work",
            "targetDuration": 3600,
            "elapsedTime": 0,
            "colorHex": "#5E5CE6",
            "iconName": "list.star",
            "dailyProgress": {},
            "lastResetDate": "2026-12-08"
        }
        """.data(using: .utf8)!

        let goal = try JSONDecoder().decode(Goal.self, from: legacyJSON)
        #expect(goal.name == "Deep Work")
        #expect(goal.isCompletedToday == false)
    }

    @Test func stopwatchStartPauseCompleteAndResume() {
        UserDefaults.standard.removeObject(forKey: "goals")
        let service = GoalTimerService()
        service.createNewGoal(name: "Тестовая задача")

        guard let goal = service.goals.first else {
            Issue.record("Goal should have been created")
            return
        }

        service.startTimer(for: goal.id)
        #expect(service.activeGoalID == goal.id)

        service.currentElapsedTimeForActiveGoal = 42
        service.pauseTimer()
        #expect(service.activeGoalID == nil)
        #expect(service.goal(with: goal.id)?.todayProgress == 42)
        #expect(service.goal(with: goal.id)?.isCompletedToday == false)

        service.startTimer(for: goal.id)
        #expect(service.activeGoalID == goal.id)
        #expect(service.currentElapsedTimeForActiveGoal == 42)

        service.currentElapsedTimeForActiveGoal = 90
        service.completeGoal(for: goal.id)
        #expect(service.activeGoalID == nil)
        #expect(service.goal(with: goal.id)?.todayProgress == 90)
        #expect(service.goal(with: goal.id)?.isCompletedToday == true)

        // Resuming a completed task clears completion and keeps recorded time
        service.startTimer(for: goal.id)
        #expect(service.activeGoalID == goal.id)
        #expect(service.currentElapsedTimeForActiveGoal == 90)
        #expect(service.goal(with: goal.id)?.isCompletedToday == false)
        service.pauseTimer()
    }
}
