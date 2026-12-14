import Observation
import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case y2kFuturism
    case darkAero
    case frutigerMetro
    case cybercoreMetalheart
    case mcBlingOldWeb
    case genXSoftClub
    case dORFic
    case frutigerAero

    var id: String { rawValue }

    var name: String {
        switch self {
        case .y2kFuturism: "Y2K Futurism"
        case .darkAero: "Dark Aero"
        case .frutigerMetro: "Frutiger Metro / Vectordelia"
        case .cybercoreMetalheart: "Cybercore & Metalheart"
        case .mcBlingOldWeb: "McBling & Old Web"
        case .genXSoftClub: "Gen X Soft Club"
        case .dORFic: "DORFic"
        case .frutigerAero: "Frutiger Aero"
        }
    }

    var description: String {
        switch self {
        case .y2kFuturism: "Silver-blue surfaces with crisp, early-digital color."
        case .darkAero: "Deep blue-green panels and luminous aqua accents."
        case .frutigerMetro: "Clean geometric violet with warm orange highlights."
        case .cybercoreMetalheart: "Dark graphite with electric magenta and cyan."
        case .mcBlingOldWeb: "Soft pink, chrome-like neutrals, and saturated rose."
        case .genXSoftClub: "Muted club tones: moss, plum, and warm stone."
        case .dORFic: "Earthy greens, sky blue, and sun-warmed ochre."
        case .frutigerAero: "A restrained, airy blue-green interface."
        }
    }

    var palette: ThemePalette {
        switch self {
        case .y2kFuturism:
            ThemePalette(
                canvas: 0xEEF5F8, surface: 0xFFFFFF, surfaceAlt: 0xE2EDF2,
                primary: 0x1D3445, secondary: 0x617786, accent: 0x276F87,
                accentSecondary: 0x7666A8, accentSoft: 0xE2F0F5,
                accentSecondarySoft: 0xEEEAF7, border: 0xCFDDE4,
                positive: 0x3D8D78, actionText: 0xFFFFFF, shadow: 0x23475A
            )
        case .darkAero:
            ThemePalette(
                canvas: 0x0C1920, surface: 0x152832, surfaceAlt: 0x1B3540,
                primary: 0xEAF5F7, secondary: 0xA4BBC2, accent: 0x4CC4D4,
                accentSecondary: 0x6AD6B6, accentSoft: 0x1C3C47,
                accentSecondarySoft: 0x1C3B37, border: 0x31515D,
                positive: 0x6AD6B6, actionText: 0x08232B, shadow: 0x02090D
            )
        case .frutigerMetro:
            ThemePalette(
                canvas: 0xF3F1F8, surface: 0xFFFFFF, surfaceAlt: 0xEAE6F2,
                primary: 0x302B3A, secondary: 0x716A7D, accent: 0x7056B3,
                accentSecondary: 0xD97746, accentSoft: 0xEBE5F8,
                accentSecondarySoft: 0xF8EAE2, border: 0xDAD4E4,
                positive: 0x54876C, actionText: 0xFFFFFF, shadow: 0x403755
            )
        case .cybercoreMetalheart:
            ThemePalette(
                canvas: 0x15141A, surface: 0x211F28, surfaceAlt: 0x2C2934,
                primary: 0xF2EDF5, secondary: 0xB7ACBE, accent: 0xDF4CB8,
                accentSecondary: 0x46C9DB, accentSoft: 0x45223E,
                accentSecondarySoft: 0x1D3A43, border: 0x49424F,
                positive: 0x74C9A3, actionText: 0x1E1120, shadow: 0x08070A
            )
        case .mcBlingOldWeb:
            ThemePalette(
                canvas: 0xFFF4F8, surface: 0xFFFFFF, surfaceAlt: 0xF8E7EF,
                primary: 0x432C3A, secondary: 0x8B7182, accent: 0xBD3275,
                accentSecondary: 0x9A76AA, accentSoft: 0xF9E4EF,
                accentSecondarySoft: 0xF0E8F4, border: 0xEBD3E0,
                positive: 0x548873, actionText: 0xFFFFFF, shadow: 0x63384F
            )
        case .genXSoftClub:
            ThemePalette(
                canvas: 0xF1F0EA, surface: 0xFFFFFF, surfaceAlt: 0xE8E7DE,
                primary: 0x343936, secondary: 0x70766F, accent: 0x527360,
                accentSecondary: 0x806B87, accentSoft: 0xE4EEE8,
                accentSecondarySoft: 0xEEE8F0, border: 0xD8D9D0,
                positive: 0x4F8469, actionText: 0xFFFFFF, shadow: 0x39463F
            )
        case .dORFic:
            ThemePalette(
                canvas: 0xF8F3DE, surface: 0xFFFEF7, surfaceAlt: 0xEEE8CC,
                primary: 0x3E4A3F, secondary: 0x727866, accent: 0x8D592B,
                accentSecondary: 0x4C8A91, accentSoft: 0xF2E5CF,
                accentSecondarySoft: 0xDDECEF, border: 0xDDD6B9,
                positive: 0x4B8058, actionText: 0xFFFFFF, shadow: 0x5A5236
            )
        case .frutigerAero:
            ThemePalette(
                canvas: 0xF2F7F6, surface: 0xFFFFFF, surfaceAlt: 0xEAF1F0,
                primary: 0x293C3D, secondary: 0x687B7B, accent: 0x3E7774,
                accentSecondary: 0x417C6E, accentSoft: 0xE4EFED,
                accentSecondarySoft: 0xEAF2ED, border: 0xD7E2DF,
                positive: 0x4C8974, actionText: 0xFFFFFF, shadow: 0x2E5550
            )
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .darkAero, .cybercoreMetalheart: .dark
        default: .light
        }
    }
}

struct ThemePalette {
    let accentHex: UInt32
    let surfaceHex: UInt32
    let canvasHex: UInt32
    let primaryHex: UInt32
    let secondaryHex: UInt32
    let actionTextHex: UInt32
    let canvas: Color
    let surface: Color
    let surfaceAlt: Color
    let primary: Color
    let secondary: Color
    let accent: Color
    let accentSecondary: Color
    let accentSoft: Color
    let accentSecondarySoft: Color
    let border: Color
    let positive: Color
    let actionText: Color
    let shadow: Color

    var navy: Color { primary }
    var muted: Color { secondary }
    var blue: Color { accent }
    var teal: Color { accentSecondary }
    var paleBlue: Color { accentSoft }
    var paleTeal: Color { accentSecondarySoft }

    init(
        canvas: UInt32,
        surface: UInt32,
        surfaceAlt: UInt32,
        primary: UInt32,
        secondary: UInt32,
        accent: UInt32,
        accentSecondary: UInt32,
        accentSoft: UInt32,
        accentSecondarySoft: UInt32,
        border: UInt32,
        positive: UInt32,
        actionText: UInt32,
        shadow: UInt32
    ) {
        accentHex = accent
        surfaceHex = surface
        canvasHex = canvas
        primaryHex = primary
        secondaryHex = secondary
        actionTextHex = actionText
        self.canvas = Color(hex: canvas)
        self.surface = Color(hex: surface)
        self.surfaceAlt = Color(hex: surfaceAlt)
        self.primary = Color(hex: primary)
        self.secondary = Color(hex: secondary)
        self.accent = Color(hex: accent)
        self.accentSecondary = Color(hex: accentSecondary)
        self.accentSoft = Color(hex: accentSoft)
        self.accentSecondarySoft = Color(hex: accentSecondarySoft)
        self.border = Color(hex: border)
        self.positive = Color(hex: positive)
        self.actionText = Color(hex: actionText)
        self.shadow = Color(hex: shadow)
    }
}

enum AnimationIntensity: String, CaseIterable, Identifiable {
    case off
    case subtle
    case full

    var id: String { rawValue }

    var label: String {
        switch self {
        case .off: "Off"
        case .subtle: "Subtle"
        case .full: "Full"
        }
    }
}

@Observable
final class AppearanceSettings {
    static let shared = AppearanceSettings()

    private(set) var selectedTheme: AppTheme
    private(set) var previewTheme: AppTheme?
    var useSystemAppearance: Bool {
        didSet { defaults.set(useSystemAppearance, forKey: Key.systemAppearance) }
    }
    var animationIntensity: AnimationIntensity {
        didSet { defaults.set(animationIntensity.rawValue, forKey: Key.animationIntensity) }
    }
    var interfaceEffectsEnabled: Bool {
        didSet { defaults.set(interfaceEffectsEnabled, forKey: Key.interfaceEffects) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    var activeTheme: AppTheme { previewTheme ?? selectedTheme }
    var palette: ThemePalette { activeTheme.palette }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selectedTheme = defaults.string(forKey: Key.selectedTheme)
            .flatMap(AppTheme.init(rawValue:)) ?? .frutigerAero
        useSystemAppearance = defaults.object(forKey: Key.systemAppearance) as? Bool ?? false
        animationIntensity = defaults.string(forKey: Key.animationIntensity)
            .flatMap(AnimationIntensity.init(rawValue:)) ?? .subtle
        interfaceEffectsEnabled = defaults.object(forKey: Key.interfaceEffects) as? Bool ?? true
    }

    func preview(_ theme: AppTheme) {
        previewTheme = theme
    }

    func applyPreview() {
        guard let previewTheme else { return }
        selectedTheme = previewTheme
        defaults.set(previewTheme.rawValue, forKey: Key.selectedTheme)
        self.previewTheme = nil
    }

    func cancelPreview() {
        previewTheme = nil
    }

    func resetToDefaults() {
        previewTheme = nil
        selectedTheme = .frutigerAero
        useSystemAppearance = false
        animationIntensity = .subtle
        interfaceEffectsEnabled = true
        defaults.set(selectedTheme.rawValue, forKey: Key.selectedTheme)
    }

    private enum Key {
        static let selectedTheme = "appearance.selectedTheme"
        static let systemAppearance = "appearance.useSystemAppearance"
        static let animationIntensity = "appearance.animationIntensity"
        static let interfaceEffects = "appearance.interfaceEffects"
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
