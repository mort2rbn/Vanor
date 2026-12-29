import SwiftUI
import UserNotifications

// Ждём, пока закроется меню долгого нажатия, иначе анимация удаления дёргается
func smoothly(_ change: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85), change)
    }
}

private let slide = Animation.spring(response: 0.38, dampingFraction: 0.86)

struct MainView: View {
    @State private var page = 0
    @GestureState private var drag: CGFloat = 0
    @Namespace private var pill
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase

    private let tabs = [("Задачи", "checklist"), ("Привычки", "flame"), ("Расходы", "creditcard")]

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                ZStack {
                    TasksView().offset(x: offset(0, geo.size.width))
                    HabitsView().offset(x: offset(1, geo.size.width))
                    ExpensesView().offset(x: offset(2, geo.size.width))
                }
                .animation(slide, value: page)
                .animation(slide, value: drag)
                .simultaneousGesture(DragGesture(minimumDistance: 20)
                    .updating($drag) { value, state, _ in
                        let x = value.translation.width
                        if state != 0 || abs(x) > abs(value.translation.height) * 2 {
                            // на крайних вкладках тянется туже
                            let edge = (page == 0 && x > 0) || (page == 2 && x < 0)
                            state = edge ? x / 4 : x
                        }
                    }
                    .onEnded { value in
                        let x = value.predictedEndTranslation.width
                        guard abs(value.translation.width) > abs(value.translation.height) * 2,
                              abs(x) > geo.size.width / 3 else { return }
                        page = min(max(page + (x < 0 ? 1 : -1), 0), 2)
                    })
            }
            bar
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            store.cleanUp()
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["focus"])
        }
        .onChange(of: phase) { if $0 == .active { store.cleanUp() } }
    }

    private func offset(_ index: Int, _ width: CGFloat) -> CGFloat {
        CGFloat(index - page) * (width + 100) + drag
    }

    private var bar: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { i in
                Button { page = i } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tabs[i].1).font(.system(size: 21, weight: .medium))
                        Text(tabs[i].0).font(.system(size: 12, weight: page == i ? .semibold : .medium))
                    }
                    .foregroundColor(page == i ? .blue : .primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(ZStack {
                        if page == i {
                            Capsule().fill(Color.blue.opacity(0.12))
                                .matchedGeometryEffect(id: "pill", in: pill)
                        }
                    })
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Capsule().fill(Color(.secondarySystemGroupedBackground))
            .shadow(color: .black.opacity(0.12), radius: 10, y: 3))
        .animation(slide, value: page)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }
}

struct MenuView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                NavigationLink(destination: HabitList()) { Label("Редактор привычек", systemImage: "slider.horizontal.3") }
                NavigationLink(destination: StatsView()) { Label("Статистика", systemImage: "chart.bar") }
                NavigationLink(destination: NotesView()) { Label("Заметки", systemImage: "note.text") }
            }
            .navigationTitle("Меню")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
