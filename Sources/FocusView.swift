import SwiftUI
import UserNotifications

struct FocusView: View {
    // Храним время окончания, поэтому таймер идёт и при закрытом приложении
    @AppStorage("timerEnd") private var end = 0.0

    @AppStorage("focusMinutes") private var work = 25
    @AppStorage("breakMinutes") private var rest = 5

    var body: some View {
        ZStack {
            TimelineView(.periodic(from: Date(), by: 1)) { context in
                let left = max(0, Int((end - context.date.timeIntervalSince1970).rounded(.up)))
                VStack(spacing: 20) {
                    Text(String(format: "%02d:%02d", left / 60, left % 60))
                        .font(.system(size: 72, weight: .light).monospacedDigit())
                    if left > 0 {
                        Button("Остановить") { start(0, "") }
                    } else {
                        Stepper("Фокус: \(work) мин", value: $work, in: 1...180)
                        Button("Начать фокус") { start(work, "Пора отдохнуть") }
                        Stepper("Перерыв: \(rest) мин", value: $rest, in: 1...60)
                        Button("Начать перерыв") { start(rest, "Перерыв окончен") }
                    }
                }
                .font(.title3)
                .padding(.horizontal, 32)
            }
        }
    }

    private func start(_ minutes: Int, _ message: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["focus"])
        end = minutes == 0 ? 0 : Date().timeIntervalSince1970 + Double(minutes * 60)
        guard minutes > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Таймер"
        content.body = message
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Double(minutes * 60), repeats: false)
        center.add(UNNotificationRequest(identifier: "focus", content: content, trigger: trigger))
    }
}
