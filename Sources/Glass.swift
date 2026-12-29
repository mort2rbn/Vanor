import SwiftUI

// Цветные пятна под стеклом: без них размытие почти не заметно
struct GlassBackdrop: View {
    @Environment(\.colorScheme) var scheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                (scheme == .dark ? Color(red: 0.05, green: 0.08, blue: 0.14) : Color(red: 0.90, green: 0.95, blue: 1.0))
                Circle().fill(Color.blue.opacity(0.55))
                    .frame(width: 280, height: 280)
                    .blur(radius: 60)
                    .position(x: geo.size.width * 0.1, y: geo.size.height * 0.2)
                Circle().fill(Color.purple.opacity(0.35))
                    .frame(width: 260, height: 260)
                    .blur(radius: 70)
                    .position(x: geo.size.width * 0.95, y: geo.size.height * 0.55)
                Circle().fill(Color.green.opacity(0.3))
                    .frame(width: 240, height: 240)
                    .blur(radius: 70)
                    .position(x: geo.size.width * 0.25, y: geo.size.height * 0.95)
            }
        }
        .ignoresSafeArea()
    }
}

struct GlassRow: View {
    var body: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .overlay(LinearGradient(colors: [.white.opacity(0.25), .white.opacity(0.02)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}

extension View {
    @ViewBuilder func glassScreen() -> some View {
        if #available(iOS 16.0, *) {
            scrollContentBackground(.hidden).background(GlassBackdrop())
        } else {
            background(GlassBackdrop())
                .onAppear { UITableView.appearance().backgroundColor = .clear }
        }
    }
}
