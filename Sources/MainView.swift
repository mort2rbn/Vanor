import SwiftUI

struct MainView: View {
    @State private var page = 0
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase

    private let tabs = [("Задачи", "checklist"), ("Привычки", "flame"), ("Расходы", "creditcard"), ("Заметки", "note.text"), ("Фокус", "timer")]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                TasksView().modifier(PageBlur()).tag(0)
                HabitsView().modifier(PageBlur()).tag(1)
                ExpensesView().modifier(PageBlur()).tag(2)
                NotesView().modifier(PageBlur()).tag(3)
                FocusView().modifier(PageBlur()).tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .coordinateSpace(name: "pager")
            .ignoresSafeArea(edges: .top)

            HStack {
                ForEach(tabs.indices, id: \.self) { i in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { page = i }
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: tabs[i].1).font(.system(size: 20))
                            Text(tabs[i].0).font(.caption2)
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundColor(page == i ? .blue : .secondary)
                    }
                }
            }
            .padding(.vertical, 6)
            .background(.ultraThinMaterial)
        }
        .onAppear { store.cleanUp() }
        .onChange(of: phase) { if $0 == .active { store.cleanUp() } }
    }
}

// Размытие растёт, пока страница движется. Системный материал почти не грузит телефон
struct PageBlur: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { geo in
            let shift = abs(geo.frame(in: .named("pager")).minX)
            let p = Double(min(shift / max(geo.size.width, 1), 1))
            content
                .overlay(Rectangle().fill(.ultraThinMaterial)
                    .opacity(min(p * 1.8, 1))
                    .ignoresSafeArea()
                    .allowsHitTesting(false))
                .scaleEffect(1 - p * 0.06)
        }
    }
}
