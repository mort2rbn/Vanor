import WidgetKit
import SwiftUI

struct Entry: TimelineEntry {
    let date: Date
    let data: Saved?
    let connected: Bool
}

struct Provider: TimelineProvider {
    func load() -> Entry {
        let data = (try? Data(contentsOf: dataURL())).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
        return Entry(date: Date(), data: data, connected: sharedFolder() != nil)
    }
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), data: nil, connected: true) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(load()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [load()], policy: .after(Date().addingTimeInterval(1800))))
    }
}

struct PlanView: View {
    @Environment(\.widgetFamily) var family
    let entry: Entry

    var body: some View {
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: entry.date))!
        let tasks = (entry.data?.tasks ?? [])
            .filter { !$0.done && (!$0.hasDate || $0.due < end) }
            .sorted { $0.important && !$1.important }
        let habits = entry.data?.habits ?? []
        let marked = habits.filter { $0.days.contains(Habit.key(entry.date)) }.count

        VStack(alignment: .leading, spacing: 4) {
            Text("Сегодня").font(.headline)
            if !entry.connected {
                Text("Нет доступа к данным приложения").font(.caption)
            } else if tasks.isEmpty {
                Text("Задач нет").font(.caption).foregroundColor(.secondary)
            }
            ForEach(tasks.prefix(family == .systemLarge ? 10 : 3)) { task in
                Text("○ " + task.title).font(.caption).lineLimit(1)
                    .foregroundColor(task.important ? .orange : .primary)
            }
            Spacer(minLength: 0)
            Text("Привычки: \(marked)/\(habits.count)").font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension View {
    @ViewBuilder func widgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(.background, for: .widget)
        } else {
            padding()
        }
    }
}

@main
struct VanorWidgets: WidgetBundle {
    var body: some Widget {
        PlanWidget()
        HabitWidget()
    }
}

struct PlanWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlanWidget", provider: Provider()) {
            PlanView(entry: $0).widgetBackground()
        }
        .configurationDisplayName("Vanor")
        .description("Задачи на сегодня и привычки")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
