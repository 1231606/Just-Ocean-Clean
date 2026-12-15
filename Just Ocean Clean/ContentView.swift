import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case feed = "Feed"
    case nearby = "Nearby"
    case cleanup = "Clean up"
    case organize = "Organize"
    case account = "Account"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .home: "house"
        case .feed: "play.rectangle"
        case .nearby: "map"
        case .cleanup: "sparkles"
        case .organize: "calendar"
        case .account: "person.crop.circle"
        }
    }
}

enum AppRoute: Hashable {
    case cleanupSetup(UUID)
    case cleanupTracker(UUID)
    case cleanupReview(UUID)
    case cleanupComplete(UUID)
    case settings
    case appearanceThemes
    case googleSDKLicenses
    case createCommunityPost(String?)
    case createOrganizationEvent

    var showsBottomDock: Bool {
        switch self {
        case .createCommunityPost(_), .createOrganizationEvent: true
        default: false
        }
    }
}

struct OceanTheme {
    static var canvas: Color { AppearanceSettings.shared.palette.canvas }
    static var surface: Color { AppearanceSettings.shared.palette.surface }
    static var surfaceAlt: Color { AppearanceSettings.shared.palette.surfaceAlt }
    static var navy: Color { AppearanceSettings.shared.palette.navy }
    static var blue: Color { AppearanceSettings.shared.palette.blue }
    static var paleBlue: Color { AppearanceSettings.shared.palette.paleBlue }
    static var teal: Color { AppearanceSettings.shared.palette.teal }
    static var paleTeal: Color { AppearanceSettings.shared.palette.paleTeal }
    static var muted: Color { AppearanceSettings.shared.palette.muted }
    static var border: Color { AppearanceSettings.shared.palette.border }
    static var actionText: Color { AppearanceSettings.shared.palette.actionText }
    static var shadow: Color { AppearanceSettings.shared.palette.shadow }
}

struct ContentView: View {
    @State private var store = AppStore()
    @State private var appearance = AppearanceSettings.shared
    @State private var selectedTab: MainTab = .home
    @State private var path: [AppRoute] = []
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if store.isAppLocked {
                AppLockView(store: store, onLogOut: endSession)
            } else if store.isLoggedIn {
                mainNavigation
            } else {
                LocalWelcomeView(store: store)
            }
        }
        .environment(store)
        .environment(appearance)
        .tint(OceanTheme.blue)
        .preferredColorScheme(appearance.useSystemAppearance ? nil : appearance.activeTheme.colorScheme)
        .animation(themeAnimation, value: appearance.activeTheme)
        .transaction { transaction in
            if appearance.animationIntensity == .off || reduceMotion {
                transaction.disablesAnimations = true
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                store.lockForBackground()
            } else if phase == .active, store.isAppLocked {
                Task { await store.unlockWithBiometrics() }
            }
        }
        .task {
            if store.isAppLocked {
                await store.unlockWithBiometrics()
            }
        }
        .overlay(alignment: .top) {
            if let message = store.persistenceError {
                Text(message)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color.red.opacity(0.9))
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
            }
        }
        .overlay {
            if appearance.interfaceEffectsEnabled {
                LinearGradient(
                    colors: [
                        appearance.palette.accent.opacity(0.025),
                        .clear,
                        appearance.palette.accentSecondary.opacity(0.02)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    private var mainNavigation: some View {
        NavigationStack(path: $path) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView(
                        onStartCleanup: startCleanup,
                        onComposeCommunity: startCommunityPost,
                        onOrganize: startOrganizationEvent
                    )
                case .feed:
                    FeedView(onCompose: startCommunityPost)
                case .nearby:
                    NearbyView(
                        onOrganizeEvent: startOrganizationEvent
                    )
                case .cleanup:
                    CleanupLandingView(
                        onStart: startCleanup,
                        onOpenDraft: { path.append(.cleanupSetup($0)) }
                    )
                case .organize:
                    OrganizeTimesView(onCompose: startOrganizationEvent)
                case .account:
                    AccountView(onOpenSettings: { path.append(.settings) })
                }
            }
            .background(OceanTheme.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if path.isEmpty || path.last?.showsBottomDock == true {
                    BottomDock(selection: $selectedTab, onSelect: selectTab)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppRoute.self) { route in
                Group {
                    switch route {
                    case .cleanupSetup(let id):
                        CleanupSetupView(path: $path, draftID: id)
                    case .cleanupTracker(let id):
                        CleanupTrackerView(path: $path, draftID: id)
                    case .cleanupReview(let id):
                        CleanupReviewView(path: $path, draftID: id)
                    case .cleanupComplete(let id):
                        CleanupCompleteView(
                            recordID: id,
                            onFinish: {
                                selectedTab = .home
                                path.removeAll()
                            },
                            onShareImpact: { record in
                                path.removeAll()
                                selectedTab = .feed
                                let location = record.location.isEmpty ? record.cleanupType.rawValue : record.location
                                let caption = "I collected \(record.itemTotal) pieces of litter at \(location) with Just Ocean Clean."
                                path.append(.createCommunityPost(caption))
                            }
                        )
                    case .settings:
                        SettingsView(path: $path, onLogOut: endSession, onDeleteData: deleteAllData)
                    case .appearanceThemes:
                        AppearanceThemesView(path: $path)
                    case .googleSDKLicenses:
                        GoogleSDKLicensesView(path: $path)
                    case .createCommunityPost(let initialCaption):
                        CommunityComposerView(
                            initialCaption: initialCaption ?? "",
                            path: $path,
                            onPublished: {
                                path.removeAll()
                                selectedTab = .feed
                            }
                        )
                    case .createOrganizationEvent:
                        OrganizationComposerView(
                            path: $path,
                            onPublished: {
                                path.removeAll()
                                selectedTab = .organize
                            }
                        )
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
            }
        }
    }

    private func startCleanup() {
        var draft = CleanupDraft.fresh(environment: store.data.preferences.preferredEnvironment)
        draft.groupName = store.data.profile.groupName
        store.saveDraft(draft)
        path.append(.cleanupSetup(draft.id))
    }

    private func startCommunityPost() {
        selectedTab = .feed
        path.append(.createCommunityPost(nil))
    }

    private func startOrganizationEvent() {
        selectedTab = .organize
        path.append(.createOrganizationEvent)
    }

    private func selectTab(_ tab: MainTab) {
        path.removeAll()
        selectedTab = tab
    }

    private func endSession() {
        store.logOut()
        path.removeAll()
        selectedTab = .home
    }

    private func deleteAllData() {
        do {
            try store.deleteAllLocalData()
            appearance.resetToDefaults()
            path.removeAll()
            selectedTab = .home
        } catch {
            store.reportAccountError("Local data couldn't be fully deleted: \(error.localizedDescription)")
        }
    }

    private var themeAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return switch appearance.animationIntensity {
        case .off: nil
        case .subtle: .easeInOut(duration: 0.18)
        case .full: .spring(response: 0.38, dampingFraction: 0.78)
        }
    }
}

struct LocalWelcomeView: View {
    let store: AppStore
    @State private var email = ""
    @State private var errorMessage: String?

    private var validEmail: String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let emailPattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        guard trimmed.range(of: emailPattern, options: .regularExpression) != nil else { return nil }
        return trimmed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Spacer(minLength: 46)
                Image(systemName: "water.waves")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(OceanTheme.blue)
                    .frame(width: 76, height: 76)
                    .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 23))
                VStack(alignment: .leading, spacing: 8) {
                    Text("Just Ocean Clean")
                        .font(.system(size: 31, weight: .bold, design: .rounded))
                        .foregroundStyle(OceanTheme.navy)
                    Text("Track cleanups, share updates, and find local events.")
                        .font(.subheadline)
                        .foregroundStyle(OceanTheme.muted)
                }
                VStack(alignment: .leading, spacing: 9) {
                    Text("Email")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    TextField("you@example.com", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.continue)
                        .padding(14)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(OceanTheme.border, lineWidth: 1))
                        .onSubmit(continueLocally)
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    PrimaryActionButton(
                        title: "Continue",
                        symbol: "arrow.right",
                        disabled: validEmail == nil,
                        action: continueLocally
                    )
                    Button("Continue without email") {
                        store.startGuestSession()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    Text("Cleanups and drafts are stored on this device and work offline.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                VStack(alignment: .leading, spacing: 7) {
                    Label("Stored securely on this device", systemImage: "lock.shield")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    Text("This is a local-only experience. Your email is saved in Keychain and is not verified or sent to a server. It does not confirm your identity or create an online account.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(15)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
                Spacer(minLength: 30)
            }
            .padding(.horizontal, 22)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(OceanTheme.canvas.ignoresSafeArea())
        .onAppear { email = store.storedEmail ?? "" }
    }

    private func continueLocally() {
        guard let validEmail else {
            errorMessage = "Enter a valid email address to continue."
            return
        }
        do {
            try store.startSession(email: validEmail)
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't securely save your email: \(error.localizedDescription)"
        }
    }
}

struct AppLockView: View {
    let store: AppStore
    let onLogOut: () -> Void
    @State private var isUnlocking = false

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "faceid")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(OceanTheme.blue)
                .frame(width: 82, height: 82)
                .background(OceanTheme.paleBlue, in: Circle())
            Text("App locked")
                .font(.title2.weight(.bold))
                .foregroundStyle(OceanTheme.navy)
            Text("Use this device's biometrics to reopen your local Just Ocean Clean session.")
                .font(.subheadline)
                .foregroundStyle(OceanTheme.muted)
                .multilineTextAlignment(.center)
            if let error = store.biometricError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                Button("Turn off app lock and continue") {
                    store.disableBiometricLockAndUnlock()
                }
                .font(.subheadline.weight(.semibold))
            }
            PrimaryActionButton(title: isUnlocking ? "Checking…" : "Unlock with biometrics", symbol: "faceid", disabled: isUnlocking) {
                Task {
                    isUnlocking = true
                    await store.unlockWithBiometrics()
                    isUnlocking = false
                }
            }
            Button("Sign out", action: onLogOut)
                .font(.subheadline.weight(.semibold))
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(OceanTheme.canvas.ignoresSafeArea())
    }
}

struct BottomDock: View {
    @Binding var selection: MainTab
    let onSelect: (MainTab) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 18, weight: selection == tab ? .semibold : .regular))
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: selection == tab ? .semibold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(selection == tab ? OceanTheme.blue : OceanTheme.muted)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 11)
        .padding(.bottom, 5)
        .background(OceanTheme.surface)
        .shadow(color: OceanTheme.shadow.opacity(0.08), radius: 12, y: -3)
    }
}

struct ScreenHeader: View {
    var eyebrow: String?
    let title: String
    var subtitle: String?
    var trailingTitle: String?
    var trailingSymbol: String?
    var onTrailingTap: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                if let eyebrow {
                    Text(eyebrow.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(OceanTheme.blue)
                }
                Text(title)
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(OceanTheme.navy)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(OceanTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            if let onTrailingTap {
                Button(action: onTrailingTap) {
                    Group {
                        if let trailingTitle {
                            Label(trailingTitle, systemImage: trailingSymbol ?? "plus")
                        } else {
                            Image(systemName: trailingSymbol ?? "plus")
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, trailingTitle == nil ? 12 : 14)
                    .padding(.vertical, 11)
                    .background(OceanTheme.paleBlue, in: Capsule())
                }
                .accessibilityLabel(trailingTitle ?? "Add")
            }
        }
        .padding(.top, 18)
    }
}

struct SectionHeading: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(OceanTheme.navy)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
            }
        }
    }
}

struct PrimaryActionButton: View {
    let title: String
    var symbol: String?
    var disabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Text(title)
                if let symbol {
                    Image(systemName: symbol)
                }
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(OceanTheme.actionText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(disabled ? OceanTheme.muted.opacity(0.4) : OceanTheme.blue, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

struct ThemedSegmentedControl<Option: Identifiable & Equatable>: View {
    @Environment(AppearanceSettings.self) private var appearance
    let label: String
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let isSelected = selection == option
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(
                            isSelected ? appearance.palette.actionText : appearance.palette.primary
                        )
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(
                            isSelected ? appearance.palette.accent : appearance.palette.surface,
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(appearance.palette.surfaceAlt, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(OceanTheme.blue)
                .frame(width: 66, height: 66)
                .background(OceanTheme.paleBlue, in: Circle())
            Text(title)
                .font(.headline)
                .foregroundStyle(OceanTheme.navy)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(OceanTheme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct InformationLinksSection: View {
    private let links: [(String, String, String)] = [
        ("Marine debris basics", "Learn how marine debris affects ocean habitats.", "https://marinedebris.noaa.gov/"),
        ("Trash Free Seas", "Explore community actions to keep our coasts clean.", "https://oceanconservancy.org/trash-free-seas/"),
        ("International Coastal Cleanup", "Find out about the global cleanup community.", "https://oceanconservancy.org/trash-free-seas/international-coastal-cleanup/")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: "Information")
            ForEach(links, id: \.0) { link in
                if let url = URL(string: link.2) {
                    Link(destination: url) {
                        HStack(spacing: 12) {
                            Image(systemName: "book.closed")
                                .foregroundStyle(OceanTheme.blue)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(link.0)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(OceanTheme.navy)
                                Text(link.1)
                                    .font(.caption)
                                    .foregroundStyle(OceanTheme.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 3)
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(OceanTheme.muted)
                        }
                        .padding(14)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
    }
}

struct HomeView: View {
    @Environment(AppStore.self) private var store
    let onStartCleanup: () -> Void
    let onComposeCommunity: () -> Void
    let onOrganize: () -> Void

    private var totalItems: Int { store.data.cleanupRecords.reduce(0) { $0 + $1.itemTotal } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(
                    eyebrow: "JUST OCEAN CLEAN",
                    title: "Just Ocean Clean",
                    subtitle: "Track cleanups, share updates, and find local events."
                )
                impactCard
                VStack(spacing: 10) {
                    PrimaryActionButton(title: "Start a cleanup", symbol: "arrow.right", action: onStartCleanup)
                    HStack(spacing: 10) {
                        secondaryAction("Share an update", symbol: "square.and.pencil", action: onComposeCommunity)
                        secondaryAction("Organize a cleanup", symbol: "calendar.badge.plus", action: onOrganize)
                    }
                }
                if !store.data.cleanupDrafts.isEmpty {
                    SectionHeading(title: "Pick up where you left off", trailing: "\(store.data.cleanupDrafts.count) saved")
                    Text("Your saved cleanups are waiting in the Clean up tab.")
                        .font(.subheadline)
                        .foregroundStyle(OceanTheme.muted)
                }
                InformationLinksSection()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var impactCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Your impact", systemImage: "leaf")
                    .font(.headline.weight(.bold))
                Spacer()
                Text("ON THIS DEVICE")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(OceanTheme.actionText.opacity(0.16), in: Capsule())
            }
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                impactValue("\(totalItems)", label: "items collected")
                Spacer()
                impactValue("\(store.data.cleanupRecords.count)", label: "cleanups completed")
            }
        }
        .foregroundStyle(OceanTheme.actionText)
        .padding(18)
        .background(OceanTheme.blue, in: RoundedRectangle(cornerRadius: 20))
    }

    private func impactValue(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.system(size: 25, weight: .bold, design: .rounded))
            Text(label).font(.caption).foregroundStyle(OceanTheme.actionText.opacity(0.82))
        }
    }

    private func secondaryAction(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.horizontal, 7)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(OceanTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct CleanupLandingView: View {
    @Environment(AppStore.self) private var store
    let onStart: () -> Void
    let onOpenDraft: (UUID) -> Void
    @State private var draftToDelete: UUID?
    @State private var showingDeleteConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(
                    eyebrow: "YOUR ACTIVITY",
                    title: "Clean up",
                    subtitle: "Plan a cleanup, track what you collect, and celebrate the impact."
                )
                PrimaryActionButton(title: "Start a new cleanup", symbol: "arrow.right", action: onStart)
                if !store.data.cleanupDrafts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeading(title: "Saved drafts", trailing: "Saved on this device")
                        ForEach(store.data.cleanupDrafts) { draft in
                            draftCard(draft)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "Completed cleanups", trailing: "\(store.data.cleanupRecords.count)")
                    if store.data.cleanupRecords.isEmpty {
                        EmptyState(
                            symbol: "water.waves",
                            title: "Your impact starts here",
                            message: "Finished cleanups will appear here with the items you collected."
                        )
                    } else {
                        ForEach(store.data.cleanupRecords.sorted(by: { $0.completedAt > $1.completedAt })) { record in
                            cleanupRecordCard(record)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .alert("Delete this draft?", isPresented: $showingDeleteConfirmation) {
            Button("Delete draft", role: .destructive) {
                if let draftToDelete { store.deleteDraft(id: draftToDelete) }
            }
            Button("Keep draft", role: .cancel) {}
        } message: {
            Text("This removes the saved cleanup from this device.")
        }
    }

    private func draftCard(_ draft: CleanupDraft) -> some View {
        HStack(spacing: 12) {
            Button { onOpenDraft(draft.id) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "doc.text")
                        .font(.title3)
                        .foregroundStyle(OceanTheme.blue)
                        .frame(width: 42, height: 42)
                        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(draft.location.isEmpty ? "Untitled cleanup" : draft.location)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(OceanTheme.navy)
                        Text("\(draft.itemTotal) items · \(draft.cleanupType.rawValue)")
                            .font(.caption)
                            .foregroundStyle(OceanTheme.muted)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                Button("Edit draft", systemImage: "pencil") { onOpenDraft(draft.id) }
                Button("Delete draft", systemImage: "trash", role: .destructive) {
                    draftToDelete = draft.id
                    showingDeleteConfirmation = true
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.headline)
                    .foregroundStyle(OceanTheme.muted)
                    .frame(width: 36, height: 42)
                    .contentShape(Rectangle())
            }
        }
        .padding(12)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func cleanupRecordCard(_ record: CleanupRecord) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title3)
                .foregroundStyle(OceanTheme.teal)
                .frame(width: 42, height: 42)
                .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(record.location.isEmpty ? record.cleanupType.rawValue : record.location)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(OceanTheme.navy)
                Text("\(record.itemTotal) items · \(record.completedAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
                if let duration = record.durationSeconds {
                    Label(CleanupTimer.formatted(duration), systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
            }
            Spacer()
            Text("\(record.peopleCount) \(record.peopleCount == 1 ? "person" : "people")")
                .font(.caption.weight(.bold))
                .foregroundStyle(OceanTheme.blue)
        }
        .padding(12)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct OrganizeTimesView: View {
    @Environment(AppStore.self) private var store
    let onCompose: () -> Void

    private var upcomingEvents: [OrganizationEvent] {
        store.data.organizationEvents
            .filter { $0.startsAt > .now }
            .sorted { $0.startsAt < $1.startsAt }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(
                    eyebrow: "COMMUNITY EVENTS",
                    title: "Organize Times",
                    subtitle: "Create a cleanup event or find one hosted by your community."
                )
                PrimaryActionButton(title: "Post an event", symbol: "calendar.badge.plus", action: onCompose)
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "Cleanup events", trailing: "\(upcomingEvents.count)")
                    if upcomingEvents.isEmpty {
                        EmptyState(
                            symbol: "calendar",
                            title: "No events yet",
                            message: "Be the first to organize a cleanup. Published events will show up here."
                        )
                    } else {
                        ForEach(upcomingEvents) { event in
                            eventCard(event)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
    }

    private func eventCard(_ event: OrganizationEvent) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(event.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(OceanTheme.navy)
                    Label(event.startsAt.formatted(date: .complete, time: .shortened), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.blue)
                }
                Spacer(minLength: 8)
                Image(systemName: "water.waves")
                    .font(.title2)
                    .foregroundStyle(OceanTheme.blue)
            }
            if !event.description.isEmpty {
                Text(event.description)
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 14) {
                Label(event.location, systemImage: "mappin.and.ellipse")
                Label(event.organizer, systemImage: "person")
            }
            .font(.caption)
            .foregroundStyle(OceanTheme.muted)
            HStack(spacing: 14) {
                Label("\(event.peopleNeeded) needed", systemImage: "person.2")
                if !event.groupName.isEmpty {
                    Label(event.groupName, systemImage: "building.2")
                }
            }
            .font(.caption)
            .foregroundStyle(OceanTheme.muted)
            if !event.bio.isEmpty {
                Text(event.bio)
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct AccountView: View {
    @Environment(AppStore.self) private var store
    let onOpenSettings: () -> Void
    @State private var displayName = ""
    @State private var groupName = ""
    @State private var showingSaved = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(eyebrow: "YOUR SPACE", title: "Account", subtitle: "Keep your profile and impact up to date.")
                VStack(spacing: 14) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(OceanTheme.blue)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Display name")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(OceanTheme.muted)
                        TextField("Your name", text: $displayName)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.name)
                        Text("Group name (optional)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(OceanTheme.muted)
                        TextField("Your group", text: $groupName)
                            .textFieldStyle(.roundedBorder)
                    }
                    PrimaryActionButton(title: "Save profile", symbol: "checkmark") {
                        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.data.profile.displayName = name.isEmpty ? "Ocean Cleaner" : name
                        store.data.profile.groupName = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
                        showingSaved = true
                    }
                }
                .padding(18)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 20))
                .onAppear {
                    displayName = store.data.profile.displayName
                    groupName = store.data.profile.groupName
                }
                HStack(spacing: 10) {
                    accountStat("\(store.data.cleanupRecords.count)", title: "cleanups")
                    accountStat("\(store.data.communityPosts.count)", title: "feed posts")
                    accountStat("\(store.data.organizationEvents.count)", title: "events")
                }
                Button(action: onOpenSettings) {
                    Label("Settings", systemImage: "gearshape")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .alert("Profile saved", isPresented: $showingSaved) {
            Button("Done", role: .cancel) {}
        } message: {
            Text("Your profile details are saved on this device.")
        }
    }

    private func accountStat(_ value: String, title: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.weight(.bold)).foregroundStyle(OceanTheme.navy)
            Text(title).font(.caption).foregroundStyle(OceanTheme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
    }
}

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let onLogOut: () -> Void
    let onDeleteData: () -> Void
    @State private var showingDeleteConfirmation = false
    @State private var accountActionError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                FlowHeader(title: "Settings", path: $path)
                Text("Your local account and app preferences.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)
                VStack(alignment: .leading, spacing: 6) {
                    Text("EMAIL ON THIS DEVICE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(OceanTheme.muted)
                    Label(store.storedEmail ?? "No email stored", systemImage: "envelope")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    Text("Stored in Keychain. It isn't verified or linked to a server account.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                Button {
                    path.append(.appearanceThemes)
                } label: {
                    Label("Appearance & Themes", systemImage: "paintpalette")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Default cleanup environment")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    ThemedSegmentedControl(
                        label: "Default cleanup environment",
                        options: CleanupEnvironment.allCases,
                        selection: Binding(
                            get: { store.data.preferences.preferredEnvironment },
                            set: { store.data.preferences.preferredEnvironment = $0 }
                        ),
                        title: \.rawValue
                    )
                }
                .padding(16)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 10) {
                    Text("Weight display")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    ThemedSegmentedControl(
                        label: "Weight display",
                        options: WeightUnit.allCases,
                        selection: Binding(
                            get: { store.data.preferences.weightUnit },
                            set: { store.data.preferences.weightUnit = $0 }
                        ),
                        title: \.label
                    )
                }
                .padding(16)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))

                Button {
                    path.append(.googleSDKLicenses)
                } label: {
                    Label("Google SDK open-source licenses", systemImage: "doc.text")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 10) {
                    Label("Biometric app lock", systemImage: store.data.preferences.biometricLockEnabled ? "lock.fill" : "lock.open")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    Text("Optional device biometrics protect this app while it is in the background. Availability depends on device setup.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                    Button {
                        if store.data.preferences.biometricLockEnabled {
                            store.disableBiometricLock()
                        } else {
                            Task {
                                do {
                                    try await store.enableBiometricLock()
                                } catch {
                                    accountActionError = error.localizedDescription
                                }
                            }
                        }
                    } label: {
                        Label(
                            store.data.preferences.biometricLockEnabled ? "Turn off app lock" : "Enable Face ID / Touch ID",
                            systemImage: store.data.preferences.biometricLockEnabled ? "lock.open" : "faceid"
                        )
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    Text("If biometrics are unavailable or not enrolled, the app lock remains off and an explanation is shown.")
                        .font(.caption2)
                        .foregroundStyle(OceanTheme.muted)
                }
                .padding(16)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))

                Button(action: onLogOut) {
                    Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                Text("Logging out ends this local session but keeps your email and app content on this device.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)

                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete all local data", systemImage: "trash")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                Text("This removes the saved email, profile, preferences, cleanup drafts and records, posts, events, and attached media from this device. It does not delete anything from a server.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .confirmationDialog("Delete all local data?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete all local data", role: .destructive, action: onDeleteData)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes the email and all saved app data and media from this device. This cannot be undone.")
        }
        .alert("Couldn't complete account action", isPresented: accountErrorIsPresented) {
            Button("OK", role: .cancel) { accountActionError = nil }
        } message: {
            Text(accountActionError ?? "")
        }
    }

    private var accountErrorIsPresented: Binding<Bool> {
        Binding(
            get: { accountActionError != nil },
            set: { if !$0 { accountActionError = nil } }
        )
    }
}

struct FlowHeader: View {
    let title: String
    @Binding var path: [AppRoute]

    var body: some View {
        HStack(spacing: 12) {
            Button {
                if !path.isEmpty { path.removeLast() }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundStyle(OceanTheme.blue)
                    .frame(width: 42, height: 42)
                    .background(OceanTheme.paleBlue, in: Circle())
            }
            .accessibilityLabel("Go back")
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.title2.weight(.bold)).foregroundStyle(OceanTheme.navy)
                Text("JUST OCEAN CLEAN").font(.system(size: 10, weight: .bold)).tracking(0.8).foregroundStyle(OceanTheme.blue)
            }
            Spacer()
        }
        .padding(.top, 12)
    }
}

func weightText(_ pounds: Double, unit: WeightUnit) -> String {
    let value = unit == .pounds ? pounds : pounds * 0.453592
    return String(format: "%.1f %@", value, unit.shortLabel)
}
