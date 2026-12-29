import Foundation
import UserNotifications
import WidgetKit

final class Store: ObservableObject {
    @Published var tasks: [TaskItem] = [] { didSet { save() } }
    @Published var habits: [Habit] = [] { didSet { save(); remindHabits(old: oldValue) } }
    @Published var notes: [Note] = [] { didSet { save() } }
    @Published var expenses: [Expense] = [] { didSet { save() } }

    private let url = dataURL()

    init() {
        if let data = (try? Data(contentsOf: url)) ?? (try? Data(contentsOf: documentsURL())),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            habits = saved.habits
            expenses = saved.expenses ?? []
            notes = saved.notes ?? []
            save() // переносит старые данные в общую папку для виджета
        }
    }

    private func save() {
        let data = try? JSONEncoder().encode(Saved(tasks: tasks, habits: habits, notes: notes, expenses: expenses))
        try? data?.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func remindHabits(old: [Habit]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: old.flatMap { habit in
            (0...7).map { "\(habit.id.uuidString)-\($0)" } + [habit.id.uuidString]
        })
        for habit in habits {
            guard let time = habit.remindAt else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Привычка"
            content.body = habit.name
            content.sound = .default
            // 0 означает каждый день
            for day in habit.weekdays.map(Array.init) ?? [0] {
                var parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                if day > 0 { parts.weekday = day }
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
                center.add(UNNotificationRequest(identifier: "\(habit.id.uuidString)-\(day)", content: content, trigger: trigger))
            }
        }
    }

    // Выполненные задачи убираются на следующий день, невыполненные остаются
    func cleanUp() {
        let today = Calendar.current.startOfDay(for: Date())
        var list = tasks
        for i in list.indices where list[i].done && list[i].doneAt == nil {
            list[i].doneAt = Date()
        }
        list.removeAll { $0.done && ($0.doneAt ?? today) < today }
        tasks = list
    }

    func upsert(_ item: TaskItem) {
        var task = item
        task.doneAt = task.done ? (task.doneAt ?? Date()) : nil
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
