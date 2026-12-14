import SwiftUI

struct AppearanceThemesView: View {
    @Environment(AppearanceSettings.self) private var appearance
    @Binding var path: [AppRoute]
    @State private var showingResetConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FlowHeader(title: "Appearance & Themes", path: $path)
                Text("Choose a color style. Preview changes across the app before applying.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)

                ForEach(AppTheme.allCases) { theme in
                    ThemePreviewCard(
                        theme: theme,
                        isSelected: appearance.activeTheme == theme,
                        isApplied: appearance.selectedTheme == theme
                    ) {
                        appearance.preview(theme)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Use system appearance", isOn: appearanceBinding(\.useSystemAppearance))
                        .font(.subheadline.weight(.medium))
                    Text("Native controls follow your device appearance. Theme colors stay consistent.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)

                    Divider()

                    Picker("Animation intensity", selection: appearanceBinding(\.animationIntensity)) {
                        ForEach(AnimationIntensity.allCases) { intensity in
                            Text(intensity.label).tag(intensity)
                        }
                    }
                    .font(.subheadline)
                    Text("Controls theme transitions. Reduce Motion is always respected.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)

                    Toggle("Interface effects", isOn: appearanceBinding(\.interfaceEffectsEnabled))
                        .font(.subheadline.weight(.medium))
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))

                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Label("Reset appearance", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 12) {
                Button("Cancel") {
                    appearance.cancelPreview()
                    leavePage()
                }
                .buttonStyle(.bordered)
                .tint(OceanTheme.blue)

                Button {
                    appearance.applyPreview()
                    leavePage()
                } label: {
                    Text("Apply theme")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(OceanTheme.actionText)
                        .background(OceanTheme.blue, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(appearance.activeTheme == appearance.selectedTheme)
                .opacity(appearance.activeTheme == appearance.selectedTheme ? 0.55 : 1)
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(OceanTheme.canvas)
        }
        .confirmationDialog("Reset appearance?", isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button("Reset to Frutiger Aero", role: .destructive) {
                appearance.resetToDefaults()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This restores Frutiger Aero and the default animation and interface-effect settings.")
        }
        .onAppear { appearance.cancelPreview() }
        .onDisappear { appearance.cancelPreview() }
    }

    private func appearanceBinding<Value>(_ keyPath: ReferenceWritableKeyPath<AppearanceSettings, Value>) -> Binding<Value> {
        Binding(
            get: { appearance[keyPath: keyPath] },
            set: { appearance[keyPath: keyPath] = $0 }
        )
    }

    private func leavePage() {
        if !path.isEmpty { path.removeLast() }
    }
}

private struct ThemePreviewCard: View {
    let theme: AppTheme
    let isSelected: Bool
    let isApplied: Bool
    let action: () -> Void

    private var palette: ThemePalette { theme.palette }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(theme.name)
                            .font(.headline)
                            .foregroundStyle(palette.primary)
                        Text(theme.description)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? palette.accent : palette.secondary)
                        .accessibilityHidden(true)
                }

                HStack(spacing: 8) {
                    Circle().fill(palette.canvas)
                    Circle().fill(palette.surfaceAlt)
                    Circle().fill(palette.accent)
                    Circle().fill(palette.accentSecondary)
                }
                .frame(height: 22)
                .overlay(alignment: .bottom) {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(palette.surface)
                            .overlay(alignment: .leading) {
                                Text("Cleanup")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.primary)
                                    .padding(.horizontal, 9)
                            }
                        RoundedRectangle(cornerRadius: 8)
                            .fill(palette.accent)
                            .overlay {
                                Text("Action")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.actionText)
                            }
                    }
                    .frame(height: 34)
                    .offset(y: 42)
                }
                .padding(.bottom, 42)

                Text(isApplied ? "Currently applied" : (isSelected ? "Previewing" : "Tap to preview"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isSelected ? palette.accent : palette.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.canvas, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? palette.accent : palette.border, lineWidth: isSelected ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.name)
        .accessibilityValue(isSelected ? (isApplied ? "Applied" : "Previewing") : "Not selected")
        .accessibilityHint("Preview this theme across the app.")
    }
}
