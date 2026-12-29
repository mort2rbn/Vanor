import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var adding = false

    // Дни текущей недели с понедельника
    private var week: [Date] {
        let today = Calendar.current.startOfDay(for: Date())
        let shift = (Calendar.current.component(.weekday, from: today) + 5) % 7
        return (0..<7).map { Calendar.current.date(byAdding: .day, value: $0 - shift, to: today)! }
    }

    var body: some View {
        NavigationView {
            List {
                Group {
                    ForEach($store.habits) { $habit in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(habit.name).font(.headline)
                                .contextMenu {
                                    Button("Удалить привычку", role: .destructive) {
                                        smoothly { store.habits.removeAll { $0.id == habit.id } }
                                    }
                                }
                                Spacer()
                                Text("\(week.filter { habit.days.contains(Habit.key($0)) }.count)/\(habit.weekdays?.count ?? 7) · серия \(habit.streak)")
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                ForEach(week, id: \.self) { date in
                                    let key = Habit.key(date)
                                    Button {
                                        if habit.days.contains(key) {
                                            habit.days.remove(key)
                                        } else {
                                            habit.days.insert(key)
                                        }
                                    } label: {
                                        VStack {
                                            Text(date, format: .dateTime.weekday(.narrow)).font(.caption2)
                                            Image(systemName: habit.days.contains(key) ? "checkmark.circle.fill" : "circle")
                                                .font(.title2)
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.borderless)
                                    .disabled(date > Date())
                                .opacity(habit.planned(date) ? 1 : 0.25)
                                }
                            }
                        }
                    }
                    }
            }
            .navigationTitle("Привычки")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }
            }
            .background(EmptyView().sheet(isPresented: $adding) { HabitAdder() })
            .id(phase) // обновляет неделю при возвращении в приложение
        }
        .navigationViewStyle(.stack)
    }
}
