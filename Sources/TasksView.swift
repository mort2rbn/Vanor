import SwiftUI

struct TasksView: View {
    @EnvironmentObject var store: Store
    @State private var filter = 0
    @State private var editing: TaskItem?

    private var visible: [TaskItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: filter == 0 ? 1 : 7, to: today)!
        return store.tasks
            .filter { filter == 2 || !$0.hasDate || $0.due < end }
            .filter { !$0.done || filter == 2 || ($0.hasDate && $0.due >= today) }
            .sorted {
                if $0.done != $1.done { return !$0.done }
                if $0.important != $1.important { return $0.important }
                return ($0.hasDate ? $0.due : .distantFuture) < ($1.hasDate ? $1.due : .distantFuture)
            }
    }

    var body: some View {
        NavigationView {
            List {
                Picker("Период", selection: $filter) {
                    Text("Сегодня").tag(0)
                    Text("Неделя").tag(1)
                    Text("Все").tag(2)
                }
                .pickerStyle(.segmented)

                ForEach(visible) { task in
                    HStack {
                        Button {
                            var t = task
                            t.done.toggle()
                            store.upsert(t)
                        } label: {
                            Image(systemName: task.done ? "checkmark.circle.fill" : "circle").font(.title2)
                        }
                        Button { editing = task } label: {
                            VStack(alignment: .leading) {
                                Text(task.title)
                                    .strikethrough(task.done)
                                    .foregroundColor(.primary)
                                if task.hasDate {
                                    Text(task.due, format: .dateTime.day().month().hour().minute())
                                        .font(.caption)
                                        .foregroundColor(!task.done && task.due < Date() ? .red : .secondary)
                                }
                            }
                            Spacer()
                            if task.important {
                                Image(systemName: "exclamationmark").foregroundColor(.orange)
                            }
                        }
                    }
                    .buttonStyle(.borderless)
                    .swipeActions {
                        Button("Удалить", role: .destructive) { store.delete(task) }
                    }
                }
            }
            .navigationTitle("Задачи")
            .toolbar {
                Button { editing = TaskItem() } label: { Image(systemName: "plus") }
            }
            .sheet(item: $editing) { TaskEditor(task: $0) }
        }
        .navigationViewStyle(.stack)
    }
}

struct TaskEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var task: TaskItem

    var body: some View {
        NavigationView {
            Form {
                TextField("Что нужно сделать?", text: $task.title)
                Toggle("Важная", isOn: $task.important)
                Toggle("Со сроком", isOn: $task.hasDate)
                if task.hasDate {
                    DatePicker("Срок", selection: $task.due)
                    Toggle("Напомнить", isOn: $task.remind)
                }
            }
            .navigationTitle("Задача")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        store.upsert(task)
                        dismiss()
                    }
                    .disabled(task.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
