//
//  NotificationManager.swift
//  RangePlan
//
//  Local notifications via UNUserNotificationCenter — rotation digest,
//  close-range-by-sunset, and per-paddock "ripe" one-shots.
//

import Foundation
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    private let digestID = "rangeplan.digest"
    private let sunsetID = "rangeplan.sunset"
    private let ripePrefix = "rangeplan.ripe."

    @Published var isAuthorized = false

    init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized
                                     || settings.authorizationStatus == .provisional)
            }
        }
    }

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion(granted)
            }
        }
    }

    // MARK: - Daily rotation digest

    func scheduleDigest(hour: Int, minute: Int = 0, body: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [digestID])

        let content = UNMutableNotificationContent()
        content.title = "Range Plan — Rotation Check"
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: digestID, content: content, trigger: trigger))
    }

    func cancelDigest() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [digestID])
    }

    // MARK: - Close range by sunset

    func scheduleSunsetReminder(hour: Int, minute: Int = 0) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [sunsetID])

        let content = UNMutableNotificationContent()
        content.title = "Close the range"
        content.body = "Predator risk rises soon — bring the flock in for the night."
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: sunsetID, content: content, trigger: trigger))
    }

    func cancelSunsetReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [sunsetID])
    }

    // MARK: - Paddock ripe (one-shot)

    func schedulePaddockRipe(id: UUID, name: String, fireDate: Date) {
        let interval = fireDate.timeIntervalSinceNow
        guard interval > 1 else { return }   // already ripe — nothing to schedule

        let content = UNMutableNotificationContent()
        content.title = "\(name) is ready"
        content.body = "Grass has rested enough. You can rotate the flock back in."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: ripePrefix + id.uuidString, content: content, trigger: trigger))
    }

    func cancelPaddockRipe(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [ripePrefix + id.uuidString])
    }

    // MARK: - Test

    func sendTest() {
        let content = UNMutableNotificationContent()
        content.title = "Range Plan"
        content.body = "Notifications are on. We'll nudge you when a paddock is ripe."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger))
    }
}
