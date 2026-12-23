import Foundation

// Regression test: the Mac slept through midnight, so the app still holds an
// earlier day's times. The next clock tick must load today's times.
// Run with: Tests/run.sh
@main
struct StaleDayTest {
    @MainActor
    static func main() async throws {
        // UNUserNotificationCenter crashes outside an app bundle
        UserDefaults.standard.set(false, forKey: "notificationsEnabled")

        let viewModel = MenuBarViewModel()
        try await Task.sleep(nanoseconds: 1_000_000_000) // let the launch load finish

        let twoDaysAgo = Calendar.current.date(byAdding: .day, value: -2, to: Date())!
        viewModel.prayerTimes = try await PrayerTimeService.shared.fetchPrayerTimes(for: .default, date: twoDaysAgo)

        viewModel.updateCurrentTime()
        print("Before reload: \(viewModel.menuBarText)")
        try await Task.sleep(nanoseconds: 2_000_000_000)
        viewModel.updateCurrentTime()
        print("After reload:  \(viewModel.menuBarText)")

        guard let loaded = viewModel.prayerTimes, Calendar.current.isDateInToday(loaded.date) else {
            print("FAIL: still showing an earlier day's times")
            exit(1)
        }
        print("PASS")
    }
}
