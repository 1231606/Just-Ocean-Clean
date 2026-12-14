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
        for theme in themes {
            let palette = theme.palette
            precondition(
                hasAccessibleContrast(palette.actionTextHex, palette.accentHex),
                "\(theme.name): selected tab text needs accessible contrast."
            )
            precondition(
                hasAccessibleContrast(palette.primaryHex, palette.surfaceHex),
                "\(theme.name): unselected tab text needs accessible contrast."
            )
        }
        for theme in [AppTheme.darkAero, .cybercoreMetalheart] {
            let palette = theme.palette
            precondition(
                hasAccessibleContrast(palette.primaryHex, palette.canvasHex),
                "\(theme.name): gallery title needs accessible contrast."
            )
            precondition(
                hasAccessibleContrast(palette.secondaryHex, palette.canvasHex),
                "\(theme.name): gallery description and status need accessible contrast."
            )
            precondition(
                hasAccessibleContrast(palette.accentHex, palette.canvasHex),
                "\(theme.name): selected gallery status needs accessible contrast."
            )
            precondition(
                hasAccessibleContrast(palette.actionTextHex, palette.accentHex),
                "\(theme.name): gallery action sample needs accessible contrast."
            )
        }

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

    private static func hasAccessibleContrast(_ foreground: UInt32, _ background: UInt32) -> Bool {
        func luminance(_ hex: UInt32) -> Double {
            let channels = [
                Double((hex >> 16) & 0xFF) / 255,
                Double((hex >> 8) & 0xFF) / 255,
                Double(hex & 0xFF) / 255
            ].map { value in
                value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
        }

        let first = luminance(foreground)
        let second = luminance(background)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05) >= 4.5
    }
}
