import SwiftUI

struct Bar: View {
    let title: String
    let value: Double
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.caption)
                Spacer()
                Text(text).font(.caption).foregroundColor(.secondary)
            }
            ProgressView(value: min(max(value, 0), 1))
        }
    }
}

struct StatsView: View {
    @EnvironmentObject var store: Store

    private func count(_ habit: Habit, weeksAgo: Int) -> Int {
        let shift = (Calendar.current.component(.weekday, from: Date()) + 5) % 7
        let start = -shift - 7 * weeksAgo
        return (start..<start + 7).filter { habit.days.contains(Habit.key(Habit.day($0))) }.count
    }

    var body: some View {
        NavigationView {
            List {
                Group {
                    Section(header: Text("Задачи за сегодня и открытые")) {
                        let done = store.tasks.filter { $0.done }.count
                        Bar(title: "Выполнено",
                            value: Double(done) / Double(max(store.tasks.count, 1)),
                            text: "\(done) из \(store.tasks.count)")
                    }
                    ForEach(store.habits) { habit in
                        Section(header: Text("\(habit.name): всего отметок \(habit.days.count)")) {
                            ForEach(0..<4, id: \.self) { ago in
                                let n = count(habit, weeksAgo: ago)
                                Bar(title: ago == 0 ? "Эта неделя" : "Недель назад: \(ago)",
                                    value: Double(n) / 7, text: "\(n)/7")
                            }
                        }
                    }
                }
                .listRowBackground(GlassRow())
            }
            .glassScreen()
            .navigationTitle("Статистика")
        }
        .navigationViewStyle(.stack)
    }
}
