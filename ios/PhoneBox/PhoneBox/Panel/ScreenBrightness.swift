import UIKit

/// The panel's `Android.setBrightness()`: the night screen dims the phone and the screen flashlight lights it fully.
///
/// On Android the level belongs to the panel's window and ends with it. `UIScreen.brightness` is the phone's own
/// setting and outlives the app, so the user's level is kept while the panel holds the screen and put back when the
/// panel hands control back (a negative value), when the app leaves the front and when the panel closes; the
/// panel's level comes back with the app.
///
/// One instance for the app: a panel rebuilt for another computer may start before the old one shuts down, and
/// only the panel that set the level last can release it.
final class ScreenBrightness {
    static let shared = ScreenBrightness()

    /// The user's level while the panel holds the screen.
    private var saved: CGFloat?
    /// The panel's level; nil when the phone's own setting applies.
    private var wanted: CGFloat?
    private weak var owner: AnyObject?

    private init() {
        let center = NotificationCenter.default
        // Control Center and the app switcher resign the app too: the user sees and changes their own level there.
        center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.restore()
        }
        center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.apply()
        }
    }

    /// 0...1 sets the screen (at least 1 %, as on Android); a negative value gives it back to the user's level.
    func set(_ value: Double, for owner: AnyObject) {
        self.owner = owner
        if value < 0 {
            wanted = nil
            restore()
        } else {
            wanted = CGFloat(min(max(value, 0.01), 1))
            apply()
        }
    }

    /// The panel `owner` closes: the user's level comes back unless a newer panel has set its own since.
    func release(for owner: AnyObject) {
        guard self.owner === owner else { return }
        wanted = nil
        restore()
    }

    private func apply() {
        guard let wanted, UIApplication.shared.applicationState == .active else { return }
        if saved == nil { saved = UIScreen.main.brightness }
        UIScreen.main.brightness = wanted
    }

    private func restore() {
        guard let saved else { return }
        UIScreen.main.brightness = saved
        self.saved = nil
    }
}
