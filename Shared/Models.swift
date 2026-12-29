import Foundation

func documentsURL() -> URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("data.json")
}

// AltStore переименовывает группу и записывает новое имя в ALTAppGroups
func sharedFolder() -> URL? {
    let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String]
    let id = groups?.first { $0.contains("com.personal.planner") } ?? "group.com.personal.planner"
    return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
}

func dataURL() -> URL {
    sharedFolder()?.appendingPathComponent("data.json") ?? documentsURL()
}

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
    var remindAt: Date?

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

struct Saved: Codable {
    var tasks: [TaskItem]
    var habits: [Habit]
    var expenses: [Expense]? // optional: старые файлы без расходов тоже читаются
}

struct Expense: Identifiable, Codable {
    var id = UUID()
    var amount: Double
    var category: String
    var note: String
    var date: Date
}

