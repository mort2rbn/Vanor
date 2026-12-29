import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var store: Store
    @State private var name = ""

    var body: some View {
        NavigationView {
            List {
                HStack {
                    TextField("Новая привычка", text: $name, onCommit: add)
                    Button("Добавить", action: add).buttonStyle(.borderless)
                }
                ForEach($store.habits) { $habit in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(habit.name).font(.headline)
                            Spacer()
                            Text("Серия: \(habit.streak)").foregroundColor(.secondary)
                        }
                        HStack {
                            ForEach(-6...0, id: \.self) { offset in
                                let date = Habit.day(offset)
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
                            }
                        }
                    }
                }
                .onDelete { store.habits.remove(atOffsets: $0) }
            }
            .navigationTitle("Привычки")
        }
        .navigationViewStyle(.stack)
    }

    private func add() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        store.habits.append(Habit(name: trimmed))
        name = ""
    }
}
