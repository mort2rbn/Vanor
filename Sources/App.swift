import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        return true
    }
    // Показывать напоминание, даже если приложение открыто
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .sound])
    }
}

@main
struct PlannerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            TabView {
                TasksView().tabItem { Label("Задачи", systemImage: "checklist") }
                HabitsView().tabItem { Label("Привычки", systemImage: "flame") }
                StatsView().tabItem { Label("Статистика", systemImage: "chart.bar") }
                ExpensesView().tabItem { Label("Расходы", systemImage: "creditcard") }
            }
            .environmentObject(store)
        }
    }
}
