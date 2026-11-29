#if os(macOS)
import AppKit
import SwiftUI

@MainActor final class DockDate: NSObject, NSApplicationDelegate {
    private var midnight: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        for name in [NSNotification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange, NSLocale.currentLocaleDidChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(changed(_:)), name: name, object: nil)
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(changed(_:)), name: NSWorkspace.didWakeNotification, object: nil)
        refresh()
    }

    @objc nonisolated private func changed(_ notification: Notification) {
        // System notifications may arrive outside the main run loop.
        Task { @MainActor in self.refresh() }
    }

    private func refresh() {
        midnight?.invalidate()
        let now = Date()
        let face = DayFace(date: now).frame(width: 424, height: 424)
            .clipShape(RoundedRectangle(cornerRadius: 90, style: .continuous))
            .frame(width: 512, height: 512)
        let renderer = ImageRenderer(content: face)
        renderer.scale = 2
        if let image = renderer.nsImage { NSApp.applicationIconImage = image }
        let next = LocalDay.nextBoundary(after: now, in: LocalDay.calendar())
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        midnight = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func applicationWillTerminate(_ notification: Notification) {
        midnight?.invalidate()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NSApp.applicationIconImage = nil
    }
}
#endif
