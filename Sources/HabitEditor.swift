import SwiftUI

struct HabitForm: View {
    @Binding var habit: Habit
    private let names = ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]

    var body: some View {
        Form {
            TextField("Название привычки", text: $habit.name)
                .font(.title2.bold())
            Section(header: Text("Дни недели")) {
                HStack(spacing: 0) {
                    ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
                        let on = habit.weekdays?.contains(day) ?? true
                        Button { toggle(day) } label: {
                            Text(names[day - 1])
                                .font(.system(size: 14))
                                .foregroundColor(on ? .white : .primary)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(on ? Color.green : Color(.systemGray5)))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, 6)
                Button("Повторять каждый день") { habit.weekdays = nil }
                    .foregroundColor(.secondary)
            }
            Section {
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
    }

    private func toggle(_ day: Int) {
        var set = habit.weekdays ?? Set(1...7)
        if !set.contains(day) {
            set.insert(day)
        } else if set.count > 1 {
            set.remove(day)
        }
        habit.weekdays = set.count == 7 ? nil : set
    }
}

struct HabitAdder: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var habit = Habit(name: "")

    var body: some View {
        NavigationView {
            HabitForm(habit: $habit)
                .navigationTitle("Новая привычка")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Отмена") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Готово") {
                            withAnimation(.spring()) { store.habits.append(habit) }
                            dismiss()
                        }
                        .disabled(habit.name.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
        }
    }
}

struct HabitList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        List {
            ForEach(store.habits) { habit in
                NavigationLink(habit.name, destination: HabitEditor(habit: habit))
            }
            if store.habits.isEmpty {
                Text("Пока нет привычек").foregroundColor(.secondary)
            }
        }
        .navigationTitle("Привычки")
    }
}

struct HabitEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var habit: Habit

    var body: some View {
        HabitForm(habit: $habit)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Готово") {
                    if let i = store.habits.firstIndex(where: { $0.id == habit.id }) {
                        // отметки берём из хранилища, меняем только настройки
                        var updated = store.habits[i]
                        updated.name = habit.name
                        updated.weekdays = habit.weekdays
                        updated.remindAt = habit.remindAt
                        store.habits[i] = updated
                    }
                    dismiss()
                }
                .disabled(habit.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
    }
}
