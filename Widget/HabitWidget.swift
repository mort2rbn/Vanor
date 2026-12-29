import WidgetKit
import SwiftUI

private let palette: [Color] = [.blue, .orange, .green, .purple]
private let dark = LinearGradient(
    colors: [Color(red: 0.32, green: 0.42, blue: 0.55), Color(red: 0.10, green: 0.13, blue: 0.19)],
    startPoint: .topLeading, endPoint: .bottomTrailing)

struct HabitBoard: View {
    let entry: Entry

    var body: some View {
        let cal = Calendar.current
        let all = entry.data?.habits ?? []
        let habits = Array(all.prefix(4))
        let today = cal.startOfDay(for: entry.date)
        let shift = (cal.component(.weekday, from: today) + 5) % 7
        let week = (0..<7).map { cal.date(byAdding: .day, value: $0 - shift, to: today)! }
        let done = all.filter { $0.days.contains(Habit.key(today)) }.count

        // Серия: дни подряд, когда отмечены все привычки
        func full(_ offset: Int) -> Bool {
            let key = Habit.key(Habit.day(offset))
            return !all.isEmpty && all.contains { $0.days.contains(key) } &&
                all.allSatisfy { $0.days.contains(key) || !$0.planned(Habit.day(offset)) }
        }
        var streak = full(0) ? 1 : 0
        var offset = -1
        while full(offset) {
            streak += 1
            offset -= 1
        }

        return VStack(spacing: 6) {
            HStack {
                Text("ПРИВЫЧКИ").font(.system(size: 13, weight: .bold))
                Text(entry.date, format: .dateTime.weekday(.abbreviated).day().month())
                    .font(.system(size: 11)).foregroundColor(.gray)
                Spacer()
                Text("Серия \(streak) 🔥").font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
            }
            Divider()
            if habits.isEmpty {
                Spacer()
                Text(entry.connected ? "Добавьте привычку в Vanor" : "Нет доступа к данным приложения")
                    .font(.caption)
                Spacer()
            } else {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(habits.enumerated()), id: \.element.id) { i, habit in
                            HStack(spacing: 5) {
                                Image(systemName: habit.days.contains(Habit.key(today)) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(palette[i])
                                Text(habit.name).lineLimit(1)
                            }
                            .font(.system(size: 12, weight: .medium))
                        }
                        Spacer(minLength: 0)
                        ProgressView(value: Double(done), total: Double(all.count))
                            .accentColor(.white)
                        Text("\(done)/\(all.count) сегодня").font(.system(size: 10)).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 2) {
                        ForEach(week, id: \.self) { date in
                            VStack(spacing: 4) {
                                Text(date, format: .dateTime.weekday(.narrow))
                                    .font(.system(size: 9)).foregroundColor(.gray)
                                Text("\(cal.component(.day, from: date))")
                                    .font(.system(size: 11, weight: date == today ? .bold : .regular))
                                ForEach(Array(habits.enumerated()), id: \.element.id) { i, habit in
                                    let marked = habit.days.contains(Habit.key(date))
                                    Circle()
                                        .strokeBorder(marked ? palette[i] : Color.white.opacity(0.2), lineWidth: marked ? 5 : 1.5)
                                        .frame(width: 10, height: 10)
                                }
                            }
                            .frame(width: 19)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 7)
                                .fill(Color.white.opacity(date == today ? 0.14 : 0)))
                        }
                    }
                }
            }
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(
            LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)],
                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
    }
}

extension View {
    @ViewBuilder func darkBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(dark, for: .widget)
        } else {
            padding(6).background(dark)
        }
    }
}

struct HabitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HabitWidget", provider: Provider()) {
            HabitBoard(entry: $0).darkBackground()
        }
        .configurationDisplayName("Привычки за неделю")
        .description("Отметки и серия")
        .supportedFamilies([.systemMedium])
    }
}
