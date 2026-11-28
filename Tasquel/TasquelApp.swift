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
    @State private var store = ChecklistStore.makeDefault()
    @State private var calendarService = CalendarService.makeDefault()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        ExpiryNotifications.shared.start()
        RetroCaret.install()
        EscapeKey.install()  // Escape cancels a rename
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, calendarService: calendarService)
                // The pending reminders follow the tasks: set, changed, checked off, deleted.
                .onChange(of: store.expiryReminders, initial: true) { _, reminders in
                    ExpiryNotifications.shared.update(reminders)
                }
                // Back from iOS Settings, where notifications may have been turned on.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { ExpiryNotifications.shared.recheck() }
                }
                // Retro's DOS cursor in every text field.
                .onChange(of: store.appearanceMode, initial: true) { _, mode in
                    RetroCaret.isOn = Theme.isRetro(mode)
                }
        }
    }
}
