import Foundation
import SwiftUI

@main
struct AppearanceThemeChecks {
    static func main() {
        let suiteName = "AppearanceThemeChecks.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Could not create isolated preferences.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let themes = AppTheme.allCases
        precondition(themes.count == 8)
        precondition(Set(themes.map(\.rawValue)).count == 8)
        precondition(Set(themes.map(\.palette.accentHex)).count == 8)
        precondition(themes.allSatisfy { !$0.name.isEmpty && !$0.description.isEmpty })

        let settings = AppearanceSettings(defaults: defaults)
        precondition(settings.selectedTheme == .frutigerAero)
        precondition(settings.palette.accentHex == AppTheme.frutigerAero.palette.accentHex)

        settings.preview(.darkAero)
        precondition(settings.activeTheme == .darkAero)
        precondition(settings.selectedTheme == .frutigerAero)
        settings.applyPreview()
        precondition(settings.selectedTheme == .darkAero)

        settings.useSystemAppearance = true
        settings.animationIntensity = .off
        settings.interfaceEffectsEnabled = false
        let restored = AppearanceSettings(defaults: defaults)
        precondition(restored.selectedTheme == .darkAero)
        precondition(restored.useSystemAppearance)
        precondition(restored.animationIntensity == .off)
        precondition(!restored.interfaceEffectsEnabled)

        restored.preview(.mcBlingOldWeb)
        restored.cancelPreview()
        precondition(restored.activeTheme == .darkAero)
        restored.resetToDefaults()
        precondition(restored.selectedTheme == .frutigerAero)
        precondition(!restored.useSystemAppearance)
        precondition(restored.animationIntensity == .subtle)
        precondition(restored.interfaceEffectsEnabled)

        print("Appearance theme checks passed.")
    }
}
