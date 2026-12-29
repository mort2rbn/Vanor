import Foundation
import UserNotifications
import WidgetKit

final class Store: ObservableObject {
    @Published var tasks: [TaskItem] = [] { didSet { save() } }
    @Published var habits: [Habit] = [] { didSet { save() } }

    private let url = dataURL()

    init() {
        if let data = (try? Data(contentsOf: url)) ?? (try? Data(contentsOf: documentsURL())),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            habits = saved.habits
            save() // переносит старые данные в общую папку для виджета
        }
    }

    private func save() {
        let data = try? JSONEncoder().encode(Saved(tasks: tasks, habits: habits))
        try? data?.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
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
