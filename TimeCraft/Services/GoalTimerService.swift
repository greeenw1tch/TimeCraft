import SwiftUI
import Combine
import os.log
import AppKit

class GoalTimerService: ObservableObject {
    private let logger = Logger(subsystem: "com.timecraft", category: "GoalTimerService")
    @AppStorage("goals") private var goalsData: Data = Data()
    @AppStorage("dailyPlans") private var dailyPlansData: Data = Data()

    @Published private(set) var goals: [Goal] = []
    @Published private(set) var todayBlocks: [DailyTaskBlock] = []

    @Published var activeBlockID: UUID? = nil
    @Published var currentElapsedTimeForActiveBlock: TimeInterval = 0

    private var dailyPlans: [String: [DailyTaskBlock]] = [:]
    private var currentDayKey: String = Goal.dayKey()
    private var isSavingInternally = false

    private var timer: Timer? = nil
    private var cancellables = Set<AnyCancellable>()
    private var lastSaveTime: Date = Date()
    private let saveInterval: TimeInterval = 60.0 // Save every 60 seconds
    private var workspace = NSWorkspace.shared
    private var distributedCenter = DistributedNotificationCenter.default()

    init() {
        loadGoals()
        loadDailyPlans()
        migrateLegacyTodayGoalsIfNeeded()
        checkAndResetForNewDay()
        setupNotificationObservers()
    }

    // MARK: - Persistence

    private func loadGoals() {
        do {
            if goalsData.isEmpty {
                logger.info("No goals data found in storage")
                assignGoalsOnMain([])
                return
            }

            let decodedGoals = try JSONDecoder().decode([Goal].self, from: goalsData)
            logger.info("Successfully loaded \(decodedGoals.count) goals from storage")
            assignGoalsOnMain(decodedGoals)
        } catch {
            logger.error("Failed to decode goals: \(error.localizedDescription)")
            assignGoalsOnMain([])
        }
    }

    private func loadDailyPlans() {
        let dayKey = Goal.dayKey()
        currentDayKey = dayKey

        do {
            if dailyPlansData.isEmpty {
                dailyPlans = [:]
                assignTodayBlocksOnMain([])
                return
            }

            let decodedPlans = try JSONDecoder().decode([String: [DailyTaskBlock]].self, from: dailyPlansData)
            dailyPlans = decodedPlans
            assignTodayBlocksOnMain(decodedPlans[dayKey] ?? [])
        } catch {
            logger.error("Failed to decode daily plans: \(error.localizedDescription)")
            dailyPlans = [:]
            assignTodayBlocksOnMain([])
        }
    }

    private func assignGoalsOnMain(_ updatedGoals: [Goal]) {
        if Thread.isMainThread {
            self.goals = updatedGoals
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.goals = updatedGoals
            }
        }
    }

    private func assignTodayBlocksOnMain(_ updatedBlocks: [DailyTaskBlock]) {
        if Thread.isMainThread {
            self.todayBlocks = updatedBlocks
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.todayBlocks = updatedBlocks
            }
        }
    }

    func saveGoals(_ updatedGoals: [Goal]) {
        do {
            let encodedGoals = try JSONEncoder().encode(updatedGoals)
            isSavingInternally = true
            goalsData = encodedGoals
            isSavingInternally = false
            logger.info("Successfully saved \(updatedGoals.count) goals to storage")
            assignGoalsOnMain(updatedGoals)
        } catch {
            isSavingInternally = false
            logger.error("Failed to encode goals: \(error.localizedDescription)")
        }
    }

    private func saveTodayBlocks(_ updatedBlocks: [DailyTaskBlock]) {
        let dayKey = Goal.dayKey()
        currentDayKey = dayKey
        dailyPlans[dayKey] = updatedBlocks

        do {
            let encodedPlans = try JSONEncoder().encode(dailyPlans)
            isSavingInternally = true
            dailyPlansData = encodedPlans
            isSavingInternally = false
            assignTodayBlocksOnMain(updatedBlocks)
        } catch {
            isSavingInternally = false
            logger.error("Failed to encode daily plans: \(error.localizedDescription)")
        }
    }

    private func migrateLegacyTodayGoalsIfNeeded() {
        let dayKey = Goal.dayKey()
        guard dailyPlans[dayKey] == nil else { return }

        let activeLegacyGoals = goals.filter { $0.todayProgress > 0 || $0.isCompletedToday }
        guard !activeLegacyGoals.isEmpty else { return }

        let migratedBlocks = activeLegacyGoals.map { goal in
            DailyTaskBlock(
                goalIDs: [goal.id],
                title: goal.name,
                colorHexes: [goal.colorHex],
                elapsedTime: goal.todayProgress,
                isCompleted: goal.isCompletedToday
            )
        }
        saveTodayBlocks(migratedBlocks)
    }

    private func checkAndResetForNewDay() {
        let today = Goal.dayKey()
        var updatedGoals = self.goals
        var needsSave = false

        for i in 0..<updatedGoals.count {
            if updatedGoals[i].lastResetDate != today {
                updatedGoals[i].checkAndResetForNewDay()
                needsSave = true
            }
        }

        if needsSave {
            saveGoals(updatedGoals)
        }

        if currentDayKey != today {
            currentDayKey = today
            assignTodayBlocksOnMain(dailyPlans[today] ?? [])
        }
    }

    private func ensureCurrentDay() {
        let today = Goal.dayKey()
        guard today != currentDayKey else { return }

        if activeBlockID != nil {
            pauseTimer()
        }
        checkAndResetForNewDay()
    }

    // MARK: - Goal & Block Lookups

    func goal(with id: UUID) -> Goal? {
        goals.first(where: { $0.id == id })
    }

    func block(with id: UUID) -> DailyTaskBlock? {
        todayBlocks.first(where: { $0.id == id })
    }

    func displayTitle(for block: DailyTaskBlock) -> String {
        let resolvedNames = block.goalIDs.compactMap { goal(with: $0)?.name }
        if resolvedNames.count == block.goalIDs.count && !resolvedNames.isEmpty {
            return resolvedNames.joined(separator: " + ")
        }
        return block.title
    }

    func displayColors(for block: DailyTaskBlock) -> [Color] {
        let resolvedColors = block.goalIDs.compactMap { goal(with: $0)?.color }
        if !resolvedColors.isEmpty {
            return resolvedColors
        }
        return block.colors
    }

    func isGoalInTodayPlan(_ goalID: UUID) -> Bool {
        todayBlocks.contains { $0.goalIDs.contains(goalID) }
    }

    // MARK: - Today's Plan Management

    func addTodayBlock(from selectedGoals: [Goal]) {
        ensureCurrentDay()
        guard !selectedGoals.isEmpty else { return }

        let newBlock = DailyTaskBlock(
            goalIDs: selectedGoals.map(\.id),
            title: selectedGoals.map(\.name).joined(separator: " + "),
            colorHexes: selectedGoals.map(\.colorHex)
        )

        var updatedBlocks = todayBlocks
        updatedBlocks.append(newBlock)
        saveTodayBlocks(updatedBlocks)
        logger.info("Added today block: \(newBlock.title)")
    }

    func removeTodayBlock(id blockID: UUID) {
        ensureCurrentDay()
        if activeBlockID == blockID {
            pauseTimer()
        }

        var updatedBlocks = todayBlocks
        updatedBlocks.removeAll { $0.id == blockID }
        saveTodayBlocks(updatedBlocks)
        syncGoalsProgressFromTodayBlocks()
        logger.info("Removed today block: \(blockID)")
    }

    // MARK: - Stopwatch Controls

    func startTimer(for blockID: UUID) {
        ensureCurrentDay()
        guard var blockToStart = block(with: blockID) else {
            logger.error("Attempted to start stopwatch for non-existent block: \(blockID)")
            return
        }

        if let currentActiveID = activeBlockID, currentActiveID != blockID {
            pauseTimer()
        }

        if blockToStart.isCompleted {
            var updatedBlocks = todayBlocks
            if let index = updatedBlocks.firstIndex(where: { $0.id == blockID }) {
                updatedBlocks[index].isCompleted = false
                blockToStart = updatedBlocks[index]
                saveTodayBlocks(updatedBlocks)
                syncGoalsProgressFromTodayBlocks()
            }
        }

        activeBlockID = blockID
        currentElapsedTimeForActiveBlock = blockToStart.elapsedTime
        lastSaveTime = Date()

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.currentElapsedTimeForActiveBlock += 1

            if let currentActiveID = self.activeBlockID {
                self.updateBlockElapsedTimeInMemory(
                    blockID: currentActiveID,
                    newTime: self.currentElapsedTimeForActiveBlock
                )

                let now = Date()
                if now.timeIntervalSince(self.lastSaveTime) >= self.saveInterval {
                    self.saveActiveBlockProgress()
                    self.lastSaveTime = now
                }
            }
        }
    }

    func pauseTimer() {
        timer?.invalidate()
        timer = nil

        if activeBlockID != nil {
            saveActiveBlockProgress()
        }
        activeBlockID = nil
        currentElapsedTimeForActiveBlock = 0
    }

    func completeBlock(for blockID: UUID) {
        ensureCurrentDay()
        let elapsedToSave: TimeInterval?
        if activeBlockID == blockID {
            timer?.invalidate()
            timer = nil
            elapsedToSave = currentElapsedTimeForActiveBlock
            activeBlockID = nil
            currentElapsedTimeForActiveBlock = 0
        } else {
            elapsedToSave = nil
        }

        var updatedBlocks = todayBlocks
        if let index = updatedBlocks.firstIndex(where: { $0.id == blockID }) {
            if let elapsedToSave {
                updatedBlocks[index].elapsedTime = elapsedToSave
            }
            updatedBlocks[index].isCompleted = true
            saveTodayBlocks(updatedBlocks)
            syncGoalsProgressFromTodayBlocks()
            logger.info("Completed block: \(blockID)")
        }
    }

    func resetBlock(for blockID: UUID) {
        ensureCurrentDay()
        if activeBlockID == blockID {
            timer?.invalidate()
            timer = nil
            activeBlockID = nil
            currentElapsedTimeForActiveBlock = 0
        }

        var updatedBlocks = todayBlocks
        if let index = updatedBlocks.firstIndex(where: { $0.id == blockID }) {
            updatedBlocks[index].elapsedTime = 0
            updatedBlocks[index].isCompleted = false
            saveTodayBlocks(updatedBlocks)
            syncGoalsProgressFromTodayBlocks()
            logger.info("Reset block: \(blockID)")
        }
    }

    private func updateBlockElapsedTimeInMemory(blockID: UUID, newTime: TimeInterval) {
        if let index = todayBlocks.firstIndex(where: { $0.id == blockID }) {
            todayBlocks[index].elapsedTime = newTime
        }
    }

    private func saveActiveBlockProgress() {
        guard let activeID = activeBlockID else { return }

        var updatedBlocks = todayBlocks
        if let index = updatedBlocks.firstIndex(where: { $0.id == activeID }) {
            updatedBlocks[index].elapsedTime = currentElapsedTimeForActiveBlock
            saveTodayBlocks(updatedBlocks)
            syncGoalsProgressFromTodayBlocks()
            logger.info("Saved progress for active block: \(activeID)")
        }
    }

    private func syncGoalsProgressFromTodayBlocks() {
        var updatedGoals = goals
        var changed = false

        for i in 0..<updatedGoals.count {
            let goalID = updatedGoals[i].id
            let matchingBlocks = todayBlocks.filter { $0.goalIDs.contains(goalID) }
            let totalToday = matchingBlocks.reduce(0) { $0 + $1.elapsedTime }
            let completedToday = !matchingBlocks.isEmpty && matchingBlocks.allSatisfy(\.isCompleted)

            if updatedGoals[i].todayProgress != totalToday || updatedGoals[i].isCompletedToday != completedToday {
                updatedGoals[i].updateTodayProgress(totalToday)
                updatedGoals[i].setCompletedToday(completedToday)
                changed = true
            }
        }

        if changed {
            saveGoals(updatedGoals)
        }
    }

    // MARK: - Master Goal List Management

    func createNewGoal(name: String = "Новая задача", targetDuration: TimeInterval = 3600) {
        let randomColorGoal = Color.predefinedGoalColors.randomElement() ?? Color.predefinedGoalColors[0]

        let newGoal = Goal(
            name: name,
            targetDuration: targetDuration,
            colorHex: randomColorGoal.hex,
            iconName: "list.star"
        )

        var updatedGoals = self.goals
        updatedGoals.insert(newGoal, at: 0)
        saveGoals(updatedGoals)
        logger.info("Created new goal: \(name)")
    }

    func reorderGoals(from source: IndexSet, to destination: Int) {
        var updatedGoals = self.goals
        updatedGoals.move(fromOffsets: source, toOffset: destination)
        saveGoals(updatedGoals)
        logger.info("Reordered goals: moved from \(source) to \(destination)")
    }

    @objc func saveCurrentStateAndStopTimer() {
        logger.info("Saving current state and pausing stopwatch")
        if activeBlockID != nil {
            pauseTimer()
        }
    }

    private func setupNotificationObservers() {
        let notificationCenter = NotificationCenter.default

        notificationCenter.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                guard let self, !self.isSavingInternally else { return }
                self.loadGoals()
                self.loadDailyPlans()
            }
            .store(in: &cancellables)

        notificationCenter.addObserver(
            self,
            selector: #selector(saveCurrentStateAndStopTimer),
            name: NSApplication.willTerminateNotification,
            object: nil
        )

        let workspaceNotifications: [NSNotification.Name] = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification
        ]

        workspaceNotifications.forEach { notification in
            workspace.notificationCenter.addObserver(
                self,
                selector: #selector(saveCurrentStateAndStopTimer),
                name: notification,
                object: nil
            )
        }

        let systemNotifications: [NSNotification.Name] = [
            NSNotification.Name("com.apple.screensaver.didstart"),
            NSNotification.Name("com.apple.screenIsLocked")
        ]

        systemNotifications.forEach { notification in
            distributedCenter.addObserver(
                self,
                selector: #selector(saveCurrentStateAndStopTimer),
                name: notification,
                object: nil
            )
        }
    }
}
