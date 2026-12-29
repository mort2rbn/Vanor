import Foundation
import UserNotifications
import WidgetKit

final class Store: ObservableObject {
    @Published var tasks: [TaskItem] = [] { didSet { save() } }
    @Published var habits: [Habit] = [] { didSet { save(); remindHabits(old: oldValue) } }
    @Published var expenses: [Expense] = [] { didSet { save() } }

    private let url = dataURL()

    init() {
        if let data = (try? Data(contentsOf: url)) ?? (try? Data(contentsOf: documentsURL())),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            habits = saved.habits
            expenses = saved.expenses ?? []
            save() // переносит старые данные в общую папку для виджета
        }
    }

    private func save() {
        let data = try? JSONEncoder().encode(Saved(tasks: tasks, habits: habits, expenses: expenses))
        try? data?.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func remindHabits(old: [Habit]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: old.map { $0.id.uuidString })
        for habit in habits {
            guard let time = habit.remindAt else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Привычка"
            content.body = habit.name
            content.sound = .default
            let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
            center.add(UNNotificationRequest(identifier: habit.id.uuidString, content: content, trigger: trigger))
        }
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
