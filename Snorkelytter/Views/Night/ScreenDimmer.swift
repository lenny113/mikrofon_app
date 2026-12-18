import UIKit

/// Turns the screen brightness down for the night and restores it afterwards.
/// iOS also restores the brightness by itself when the phone is locked.
@MainActor
enum ScreenDimmer {
    static let enabledKey = "dimScreenAtNight"
    static let nightBrightness: CGFloat = 0.02

    private static var savedBrightness: CGFloat?

    private static var screen: UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen
    }

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    static func dim() {
        guard isEnabled, let screen else { return }
        if savedBrightness == nil { savedBrightness = screen.brightness }
        screen.brightness = nightBrightness
    }

    static func restore() {
        guard let saved = savedBrightness, let screen else { return }
        screen.brightness = saved
        savedBrightness = nil
    }
}
