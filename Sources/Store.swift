import Foundation
import UserNotifications

struct TaskItem: Identifiable, Codable {
    var id = UUID()
    var title = ""
    var hasDate = true
    var due = Date().addingTimeInterval(3600)
    var remind = false
    var important = false
    var done = false
}

struct Habit: Identifiable, Codable {
    var id = UUID()
    var name: String
    var days: Set<String> = []

    static func key(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year!)-\(c.month!)-\(c.day!)"
    }
    static func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: Date())!
    }
    // Серия не обрывается, пока сегодняшний день ещё не закончился
    var streak: Int {
        var offset = days.contains(Habit.key(Date())) ? 0 : -1
        var count = 0
        while days.contains(Habit.key(Habit.day(offset))) {
            count += 1
            offset -= 1
        }
        return count
    }
}

private struct Saved: Codable {
    var tasks: [TaskItem]
    var habits: [Habit]
}

final class Store: ObservableObject {
    @Published var tasks: [TaskItem] = [] { didSet { save() } }
    @Published var habits: [Habit] = [] { didSet { save() } }

    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("data.json")

    init() {
        if let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            habits = saved.habits
        }
    }

    private func save() {
        let data = try? JSONEncoder().encode(Saved(tasks: tasks, habits: habits))
        try? data?.write(to: url, options: .atomic)
    }

    func upsert(_ task: TaskItem) {
        if let i = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[i] = task
        } else {
            tasks.append(task)
        }
        schedule(task)
    }

    func delete(_ task: TaskItem) {
        tasks.removeAll { $0.id == task.id }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
    }

    private func schedule(_ task: TaskItem) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
        guard task.hasDate, task.remind, !task.done, task.due > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Напоминание"
        content.body = task.title
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: task.due)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        center.add(UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger))
    }
}
