import UIKit

/// The iPhone's own battery for the panel's `Android.battery()`: the clock status line, the Phone battery widget,
/// the battery list and the agent's charge guard read it there, as they do on Android.
///
/// iOS gives the level and whether a charger is attached, nothing more: no temperature, no charger type and no
/// view of the USB data link, so those fields are left out and the panel shows only what it has. The level is
/// readable only while battery monitoring is on, so it stays on while the panel is open.
final class PhoneBattery {
    private var observers: [NSObjectProtocol] = []

    /// The fields the Android bridge returns; `level` is -1 when iOS does not know it (the Simulator).
    static func snapshot() -> [String: Any] {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let level = device.batteryLevel
        let state = device.batteryState
        return [
            "level": level < 0 ? -1 : Int((level * 100).rounded()),
            "plugged": state == .charging || state == .full,
            "source": "",
        ]
    }

    static func json() -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: snapshot(), options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    /// Calls `onChange` with the battery as JSON whenever the level or the charging state changes, and when the
    /// app comes back to the front (iOS sends no battery notifications to a suspended app).
    func start(onChange: @escaping (String) -> Void) {
        guard observers.isEmpty else { return }
        UIDevice.current.isBatteryMonitoringEnabled = true
        let center = NotificationCenter.default
        let names = [
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification,
            UIApplication.willEnterForegroundNotification,
        ]
        for name in names {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in
                onChange(Self.json())
            })
        }
    }

    func stop() {
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        UIDevice.current.isBatteryMonitoringEnabled = false
    }
}
