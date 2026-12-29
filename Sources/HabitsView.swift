import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var adding = false
    @State private var reminding: Habit?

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
                                Button { reminding = habit } label: {
                                    Image(systemName: habit.remindAt == nil ? "gearshape" : "bell.fill")
                                }
                                .buttonStyle(.borderless)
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
            .sheet(item: $reminding) { ReminderEditor(habit: $0) }
        }
        .navigationViewStyle(.stack)
    }
}

struct HabitAdder: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationView {
            Form {
                TextField("Название привычки", text: $name)
            }
            .navigationTitle("Привычка")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        withAnimation(.spring()) {
                            store.habits.append(Habit(name: name.trimmingCharacters(in: .whitespaces)))
                        }
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct ReminderEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var habit: Habit

    var body: some View {
        NavigationView {
            Form {
                Group {
                    Section(header: Text("Дни недели")) {
                    ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
                        Toggle(Calendar.current.standaloneWeekdaySymbols[day - 1], isOn: Binding(
                            get: { habit.weekdays?.contains(day) ?? true },
                            set: { on in
                                var set = habit.weekdays ?? Set(1...7)
                                if on { set.insert(day) } else if set.count > 1 { set.remove(day) }
                                habit.weekdays = set.count == 7 ? nil : set
                            }))
                    }
                }
                Toggle("Напоминать", isOn: Binding(
                        get: { habit.remindAt != nil },
                        set: { habit.remindAt = $0 ? Date() : nil }))
                    if habit.remindAt != nil {
                        DatePicker("Время", selection: Binding(
                            get: { habit.remindAt ?? Date() },
                            set: { habit.remindAt = $0 }), displayedComponents: .hourAndMinute)
                    }
                }
            }
            .navigationTitle(habit.name)
            .toolbar {
                Button("Готово") {
                    if let i = store.habits.firstIndex(where: { $0.id == habit.id }) {
                        store.habits[i].remindAt = habit.remindAt
                        store.habits[i].weekdays = habit.weekdays
                    }
                    dismiss()
                }
            }
        }
    }
}
