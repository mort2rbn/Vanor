import SwiftUI

struct TasksView: View {
    @EnvironmentObject var store: Store
    @State private var filter = 0
    @State private var showStats = false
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
                Group {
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
                                    if let subs = task.subtasks, !subs.isEmpty {
                                    Text("Пункты: \(subs.filter { $0.done }.count)/\(subs.count)")
                                        .font(.caption).foregroundColor(.secondary)
                                }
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
                        .contextMenu {
                        Button("Удалить", role: .destructive) { store.delete(task) }
                    }
                    .swipeActions {
                            Button("Удалить", role: .destructive) { store.delete(task) }
                        }
                    }
                }
                .listRowBackground(GlassRow())
            }
            .glassScreen()
            .navigationTitle("Задачи")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { showStats = true } label: { Image(systemName: "gearshape") }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { editing = TaskItem() } label: { Image(systemName: "plus") }
                }
            }
            .background(EmptyView().sheet(isPresented: $showStats) { StatsView() })
            .sheet(item: $editing) { TaskEditor(task: $0) }
        }
        .navigationViewStyle(.stack)
    }
}

struct TaskEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var task: TaskItem
    @State private var step = ""

    var body: some View {
        NavigationView {
            Form {
                Group {
                    TextField("Что нужно сделать?", text: $task.title)
                    Toggle("Важная", isOn: $task.important)
                    Section(header: Text("Подзадачи")) {
                        ForEach(task.subtasks ?? []) { sub in
                            Button {
                                if let i = task.subtasks?.firstIndex(where: { $0.id == sub.id }) {
                                    task.subtasks?[i].done.toggle()
                                }
                            } label: {
                                Label(sub.title, systemImage: sub.done ? "checkmark.circle.fill" : "circle")
                            }
                        }
                        .onDelete { task.subtasks?.remove(atOffsets: $0) }
                        HStack {
                            TextField("Новый пункт", text: $step)
                            Button("Добавить") {
                                task.subtasks = (task.subtasks ?? []) + [Subtask(title: step)]
                                step = ""
                            }
                            .buttonStyle(.borderless)
                            .disabled(step.isEmpty)
                        }
                    }
                    Toggle("Со сроком", isOn: $task.hasDate)
                    if task.hasDate {
                        DatePicker("Срок", selection: $task.due)
                        Toggle("Напомнить", isOn: $task.remind)
                    }
                }
                .listRowBackground(GlassRow())
            }
            .glassScreen()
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
