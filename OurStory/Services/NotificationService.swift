import UserNotifications

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let dailyReminderPrefix = "daily_story_reminder_"
    private let memoryReminderID = "memory_reminder"
    private let scheduleDays = 14
    private static let lastRescheduleKey = "lastNotificationRescheduleDate"
    private static let memoryDateKey = "scheduledMemoryNotificationDate"
    private static let lastMemoryDateKey = "lastMemoryNotificationDate"
    private var schedulingTask: Task<Void, Never>?

    private init() {}

    func rescheduleIfNeeded() {
        let defaults = UserDefaultsManager()
        guard defaults.isNotificationsEnabled, defaults.isDailyReminderEnabled else { return }
        let lastDate = UserDefaults.standard.object(forKey: Self.lastRescheduleKey) as? Date
        if let lastDate, Calendar.current.isDateInToday(lastDate) { return }
        scheduleDailyReminder(hour: defaults.dailyReminderHour, minute: defaults.dailyReminderMinute)
        UserDefaults.standard.set(Date(), forKey: Self.lastRescheduleKey)
    }

    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            Logger.log("Notification permission: \(granted)", location: .unowned, event: granted ? .success : .error())
            return granted
        } catch {
            Logger.log("Notification permission error", location: .unowned, event: .error(error))
            return false
        }
    }

    func currentAuthorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    private func enqueue(_ operation: @escaping @MainActor () async -> Void) {
        let previous = schedulingTask
        schedulingTask = Task {
            await previous?.value
            await operation()
        }
    }

    func scheduleDailyReminder(hour: Int, minute: Int) {
        enqueue { [self] in
            let defaults = UserDefaultsManager()
            guard defaults.isNotificationsEnabled, defaults.isDailyReminderEnabled else { return }
            let pending = await center.pendingNotificationRequests()
            let memoryDate = pending.first { $0.identifier == memoryReminderID }
                .flatMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
            let ids = (0..<scheduleDays).map { "\(dailyReminderPrefix)\($0)" }
            center.removePendingNotificationRequests(withIdentifiers: ids)
            let calendar = Calendar.current
            for offset in 0..<scheduleDays {
                guard let day = calendar.date(byAdding: .day, value: offset, to: .now),
                      memoryDate.map({ !calendar.isDate($0, inSameDayAs: day) }) ?? true else { continue }
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = hour
                components.minute = minute
                guard let fireDate = calendar.date(from: components), fireDate > .now else { continue }
                let content = UNMutableNotificationContent()
                content.title = L10n.notificationReminderTitles.randomElement() ?? ""
                content.body = L10n.notificationReminderBodies.randomElement() ?? ""
                content.sound = .default
                let request = UNNotificationRequest(identifier: "\(dailyReminderPrefix)\(offset)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
                do {
                    try await center.add(request)
                    Logger.log("Story reminder scheduled for \(fireDate.formatted(date: .numeric, time: .shortened))", location: .unowned, event: .success)
                } catch {
                    Logger.log("Schedule reminder failed", location: .unowned, event: .error(error))
                }
            }
        }
    }

    func cancelDailyReminder() {
        let ids = (0..<scheduleDays).map { "\(dailyReminderPrefix)\($0)" }
        enqueue { [self] in center.removePendingNotificationRequests(withIdentifiers: ids) }
    }

    func scheduleMemoriesIfNeeded(notes: [Note], memoriesService: MemoriesServiceProtocol?) {
        guard let memoriesService else { return }
        enqueue { [self] in
            let defaults = UserDefaultsManager()
            guard defaults.isNotificationsEnabled, defaults.isMemoryReminderEnabled else { return }
            let status = await currentAuthorizationStatus()
            guard status == .authorized || status == .provisional || status == .ephemeral else { return }
            let pending = await center.pendingNotificationRequests()
            recordPastMemoryDate()
            guard !pending.contains(where: { $0.identifier == memoryReminderID }) else { return }

            let calendar = Calendar.current
            let now = Date()
            let lastDate = UserDefaults.standard.object(forKey: Self.lastMemoryDateKey) as? Date
            var best: (date: Date, count: Int)?
            for offset in 0..<7 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = defaults.dailyReminderHour
                components.minute = defaults.dailyReminderMinute
                guard let fireDate = calendar.date(from: components), fireDate > now else { continue }
                if let lastDate, let nextAllowed = calendar.date(byAdding: .day, value: 5, to: lastDate),
                   fireDate < nextAllowed { continue }
                let memories = await memoriesService.memories(notes: notes, on: day)
                guard !memories.isEmpty else { continue }
                if memories.count == 1 {
                    guard let cutoff = calendar.date(byAdding: .day, value: -10, to: day),
                          memories[0].note.date < cutoff else { continue }
                }
                if best.map({ memories.count > $0.count }) ?? true {
                    best = (fireDate, memories.count)
                }
            }
            guard let best, defaults.isNotificationsEnabled, defaults.isMemoryReminderEnabled else { return }
            let content = UNMutableNotificationContent()
            content.title = L10n.memoryNotificationTitle
            content.body = L10n.memoryNotificationBody
            content.sound = .default
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: best.date)
            let request = UNNotificationRequest(identifier: memoryReminderID, content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
            do {
                try await center.add(request)
                Logger.log("Memory reminder scheduled for \(best.date.formatted(date: .numeric, time: .shortened)); memories: \(best.count)", location: .unowned, event: .success)
                UserDefaults.standard.set(best.date, forKey: Self.memoryDateKey)
                let matchingIDs = pending.compactMap { request -> String? in
                    guard request.identifier.hasPrefix(dailyReminderPrefix),
                          let date = (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate(),
                          calendar.isDate(date, inSameDayAs: best.date) else { return nil }
                    return request.identifier
                }
                center.removePendingNotificationRequests(withIdentifiers: matchingIDs)
            } catch {
                Logger.log("Schedule memory reminder failed", location: .unowned, event: .error(error))
            }
        }
    }

    private func recordPastMemoryDate() {
        let defaults = UserDefaults.standard
        guard let date = defaults.object(forKey: Self.memoryDateKey) as? Date, date <= .now else { return }
        if let previous = defaults.object(forKey: Self.lastMemoryDateKey) as? Date, previous >= date {
            defaults.removeObject(forKey: Self.memoryDateKey)
            return
        }
        defaults.set(date, forKey: Self.lastMemoryDateKey)
        defaults.removeObject(forKey: Self.memoryDateKey)
    }

    func cancelMemoryReminder() {
        enqueue { [self] in
            recordPastMemoryDate()
            let pending = await center.pendingNotificationRequests()
            if pending.contains(where: { $0.identifier == memoryReminderID }) {
                UserDefaults.standard.removeObject(forKey: Self.memoryDateKey)
            }
            center.removePendingNotificationRequests(withIdentifiers: [memoryReminderID])
            let defaults = UserDefaultsManager()
            if defaults.isNotificationsEnabled && defaults.isDailyReminderEnabled {
                scheduleDailyReminder(hour: defaults.dailyReminderHour, minute: defaults.dailyReminderMinute)
            }
        }
    }
}
