import Foundation

// Run with: Tests/run.sh
@main
struct RegressionTests {
    @MainActor
    static func main() async throws {
        testKosovoTimesInOtherYears()
        try await testReloadsAfterSleepingPastMidnight()
        print("PASS")
    }

    static func expect(_ actual: String?, _ expected: String?, _ name: String) {
        guard actual == expected else {
            print("FAIL: \(name): got \(actual ?? "nil"), expected \(expected ?? "nil")")
            exit(1)
        }
    }

    static func testKosovoTimesInOtherYears() {
        func maghrib(_ year: Int, _ month: Int, _ day: Int, _ cityId: String = "prishtina") -> String? {
            let date = Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
            return PrayerTimesData2026.getPrayerTimes(for: date, city: City.find(by: cityId)!)
                .map { TimeFormatter.shared.formatTime($0.maghrib) }
        }
        func anHourLater(_ time: String?) -> String? {
            guard let parts = time?.split(separator: ":"), let hour = Int(parts[0]) else { return nil }
            return "\(hour + 1):\(parts[1])"
        }

        expect(maghrib(2027, 1, 1), "16:21", "1 January 2027 uses the official table")
        expect(maghrib(2027, 7, 1), maghrib(2026, 7, 1), "summer is unchanged")
        // 2027 clocks change on 28 March and 31 October (2026: 29 March and 25 October)
        expect(maghrib(2027, 3, 27), maghrib(2026, 3, 27), "day before the 2027 spring change")
        expect(maghrib(2027, 3, 28), anHourLater(maghrib(2026, 3, 28)), "2027 spring change")
        expect(maghrib(2027, 10, 25), anHourLater(maghrib(2026, 10, 25)), "still summer time in 2027")
        expect(maghrib(2027, 10, 31), maghrib(2026, 10, 31), "2027 autumn change")
        expect(maghrib(2028, 2, 29), maghrib(2028, 2, 28), "leap day")
        expect(maghrib(2027, 1, 1, "zurich"), nil, "cities outside Kosovo do not get Kosovo times")
    }

    // The Mac slept through midnight, so the app still holds an earlier day's
    // times. The next clock tick must load today's times.
    @MainActor
    static func testReloadsAfterSleepingPastMidnight() async throws {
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
    }
}
