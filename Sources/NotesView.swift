import SwiftUI

struct NotesView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Note?

    var body: some View {
        NavigationView {
            List {
                ForEach(store.notes) { note in
                    Button { editing = note } label: {
                        VStack(alignment: .leading) {
                            Text(note.title.isEmpty ? "Без названия" : note.title).foregroundColor(.primary)
                            Text(note.text).font(.caption).foregroundColor(.secondary).lineLimit(2)
                        }
                    }
                    .contextMenu {
                        Button("Удалить", role: .destructive) { store.notes.removeAll { $0.id == note.id } }
                    }
                }
                .listRowBackground(GlassRow())
            }
            .glassScreen()
            .navigationTitle("Заметки")
            .toolbar {
                Button { editing = Note() } label: { Image(systemName: "plus") }
            }
            .sheet(item: $editing) { NoteEditor(note: $0) }
        }
        .navigationViewStyle(.stack)
    }
}

struct NoteEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var note: Note

    var body: some View {
        NavigationView {
            Form {
                TextField("Название", text: $note.title)
                TextEditor(text: $note.text).frame(minHeight: 300)
            }
            .navigationTitle("Заметка")
            .toolbar {
                Button("Готово") { dismiss() }
            }
        }
        // Сохраняется и при закрытии свайпом вниз
        .onDisappear {
            if let i = store.notes.firstIndex(where: { $0.id == note.id }) {
                store.notes[i] = note
            } else if !note.title.isEmpty || !note.text.isEmpty {
                store.notes.insert(note, at: 0)
            }
        }
    }
}
