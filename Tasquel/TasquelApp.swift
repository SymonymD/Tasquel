//
//  TasquelApp.swift
//  Tasquel
//
//  Created by John Fentner on 2/8/26.
//

import SwiftUI

@main
struct TasquelApp: App {
    // The app's one store. One window only (Info.plist: UIApplicationSupportsMultipleScenes
    // NO, 1.2): two iPad windows shared this store's week shown, keyboard and open trash.
    @State private var store: ChecklistStore
    @State private var calendarService = CalendarService.makeDefault()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG && targetEnvironment(simulator)
        PhoneStack.install()
        #endif
        let store = ChecklistStore.makeDefault()
        _store = State(initialValue: store)
        TaskNotifications.shared.start()
        // A time alert's Mark Done, maybe with Tasquel in the background and no screen: the
        // store checks the task off, and its alerts on the days after go at once.
        TaskNotifications.shared.onMarkDone = { line, day in
            store.completeFromAlert(line: line, day: day)
            TaskNotifications.shared.update(alerts: store.timeAlerts)
        }
        TaskNotifications.shared.onSnooze = { line, day, hour, moment in
            store.snoozeAlert(line: line, from: day, hour: hour, alertMoment: moment)
            TaskNotifications.shared.update(alerts: store.timeAlerts)
        }
        // A tap on one: ContentView shows the task, now or once it appears (a cold launch).
        TaskNotifications.shared.onShow = { line, day in
            store.alertTapped = ChecklistStore.AlertTap(line: line, day: day)
        }
        RetroCaret.install()
        EscapeKey.install()  // Escape cancels a rename
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, calendarService: calendarService)
                // The pending reminders follow the tasks: set, changed, checked off, deleted.
                .onChange(of: store.expiryReminders, initial: true) { _, reminders in
                    TaskNotifications.shared.update(reminders)
                }
                .onChange(of: store.timeAlerts, initial: true) { _, alerts in
                    TaskNotifications.shared.update(alerts: alerts)
                }
                // Back from iOS Settings, where notifications may have been turned on; and the
                // alerts' week ahead moves on with the days.
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    TaskNotifications.shared.update(alerts: store.timeAlerts)
                    TaskNotifications.shared.recheck()
                }
                // Retro's DOS cursor in every text field.
                .onChange(of: store.appearanceMode, initial: true) { _, mode in
                    RetroCaret.isOn = Theme.isRetro(mode)
                }
        }
    }
}
