import SwiftUI

struct MainView: View {
    @State private var page = 0
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase

    var body: some View {
        // Обычные вкладки iOS: они стоят на месте
        TabView(selection: $page) {
            TasksView().tabItem { Label("Задачи", systemImage: "checklist") }.tag(0)
            HabitsView().tabItem { Label("Привычки", systemImage: "flame") }.tag(1)
            ExpensesView().tabItem { Label("Расходы", systemImage: "creditcard") }.tag(2)
        }
        .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { drag in
            let x = drag.translation.width
            guard abs(x) > 80, abs(x) > abs(drag.translation.height) * 2 else { return }
            page = min(max(page + (x < 0 ? 1 : -1), 0), 2)
        })
        .onAppear { store.cleanUp() }
        .onChange(of: phase) { if $0 == .active { store.cleanUp() } }
    }
}

struct MenuView: View {
    var body: some View {
        NavigationView {
            List {
                NavigationLink(destination: StatsView()) { Label("Статистика", systemImage: "chart.bar") }
                NavigationLink(destination: NotesView()) { Label("Заметки", systemImage: "note.text") }
                NavigationLink(destination: FocusView().navigationTitle("Фокус")) { Label("Фокус", systemImage: "timer") }
            }
            .navigationTitle("Меню")
        }
        .navigationViewStyle(.stack)
    }
}
