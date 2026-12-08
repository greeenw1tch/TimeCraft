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

    @Test func combinedBlockStopwatchStartPauseCompleteReset() {
        UserDefaults.standard.removeObject(forKey: "goals")
        UserDefaults.standard.removeObject(forKey: "dailyPlans")

        let service = GoalTimerService()
        service.createNewGoal(name: "Задача 1")
        service.createNewGoal(name: "Задача 2")

        let g2 = service.goals[0]
        let g1 = service.goals[1]

        service.addTodayBlock(from: [g1, g2])
        guard let block = service.todayBlocks.first else {
            Issue.record("Daily block should have been created")
            return
        }

        #expect(service.displayTitle(for: block) == "Задача 1 + Задача 2")

        service.startTimer(for: block.id)
        #expect(service.activeBlockID == block.id)

        service.currentElapsedTimeForActiveBlock = 42
        service.pauseTimer()
        #expect(service.activeBlockID == nil)
        #expect(service.block(with: block.id)?.elapsedTime == 42)
        #expect(service.goal(with: g1.id)?.todayProgress == 42)
        #expect(service.goal(with: g2.id)?.todayProgress == 42)

        service.startTimer(for: block.id)
        service.currentElapsedTimeForActiveBlock = 90
        service.completeBlock(for: block.id)
        #expect(service.block(with: block.id)?.isCompleted == true)
        #expect(service.goal(with: g1.id)?.todayProgress == 90)
        #expect(service.goal(with: g2.id)?.todayProgress == 90)
        #expect(service.goal(with: g1.id)?.isCompletedToday == true)

        service.resetBlock(for: block.id)
        #expect(service.activeBlockID == nil)
        #expect(service.block(with: block.id)?.elapsedTime == 0)
        #expect(service.block(with: block.id)?.isCompleted == false)
        #expect(service.goal(with: g1.id)?.todayProgress == 0)
        #expect(service.goal(with: g2.id)?.todayProgress == 0)
    }
}
