import Foundation
import LocalAuthentication
import Observation
import Security

enum CleanupCategory: String, CaseIterable, Identifiable, Codable {
    case plasticBags = "Plastic bags"
    case plasticBottles = "Plastic bottles"
    case drinkCans = "Drink cans"
    case glassBottles = "Glass bottles"
    case foamPieces = "Foam pieces"
    case fishingGear = "Fishing gear"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .plasticBags: "bag"
        case .plasticBottles: "waterbottle"
        case .drinkCans: "cylinder"
        case .glassBottles: "wineglass"
        case .foamPieces: "shippingbox"
        case .fishingGear: "fish"
        }
    }

}

enum CleanupType: String, CaseIterable, Identifiable, Codable {
    case beach = "Beach & shoreline"
    case park = "Park"
    case neighborhood = "Neighborhood"
    case river = "River or lake"
    case other = "Other"

    var id: String { rawValue }
}

enum CleanupEnvironment: String, CaseIterable, Identifiable, Codable {
    case saltwater = "Saltwater"
    case freshwater = "Freshwater"
    case land = "Land"

    var id: String { rawValue }
}

enum MediaKind: String, Codable {
    case image
    case video
}

enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case pounds
    case kilograms

    var id: String { rawValue }
    var label: String { self == .pounds ? "Pounds (lb)" : "Kilograms (kg)" }
    var shortLabel: String { self == .pounds ? "lb" : "kg" }
}

struct CleanupTimer: Codable, Equatable {
    private(set) var accumulatedSeconds: TimeInterval = 0
    private(set) var startedAt: Date?
    private(set) var hasStarted = false
    private(set) var isFinished = false

    var isRunning: Bool { startedAt != nil }

    func elapsed(at date: Date = .now) -> TimeInterval {
        accumulatedSeconds + (startedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }

    mutating func start(at date: Date = .now) {
        guard !isRunning else { return }
        hasStarted = true
        isFinished = false
        startedAt = date
    }

    mutating func pause(at date: Date = .now) {
        guard isRunning else { return }
        accumulatedSeconds = elapsed(at: date)
        startedAt = nil
    }

    mutating func finish(at date: Date = .now) {
        guard hasStarted else { return }
        pause(at: date)
        isFinished = true
    }

    static func formatted(_ interval: TimeInterval) -> String {
        let seconds = Int(max(0, interval))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }
}

struct CleanupDraft: Identifiable, Codable, Equatable {
    var id: UUID
    var peopleCount: Int
    var groupName: String
    var cleanupType: CleanupType
    var environment: CleanupEnvironment
    var location: String
    var itemCounts: [String: Int]
    var weightInPounds: Double?
    var photoFilename: String?
    var createdAt: Date
    var timer: CleanupTimer?

    static func fresh(environment: CleanupEnvironment = .saltwater) -> CleanupDraft {
        CleanupDraft(
            id: UUID(),
            peopleCount: 1,
            groupName: "",
            cleanupType: .beach,
            environment: environment,
            location: "",
            itemCounts: [:],
            weightInPounds: nil,
            photoFilename: nil,
            createdAt: .now
        )
    }

    var itemTotal: Int {
        itemCounts.values.reduce(0) { $0 + max(0, $1) }
    }

}

struct CleanupRecord: Identifiable, Codable {
    var id: UUID
    var peopleCount: Int
    var groupName: String
    var cleanupType: CleanupType
    var environment: CleanupEnvironment
    var location: String
    var itemCounts: [String: Int]
    var weightInPounds: Double?
    var photoFilename: String?
    var completedAt: Date
    var durationSeconds: TimeInterval?

    init(draft: CleanupDraft, completedAt: Date = .now) {
        id = draft.id
        peopleCount = draft.peopleCount
        groupName = draft.groupName
        cleanupType = draft.cleanupType
        environment = draft.environment
        location = draft.location
        itemCounts = draft.itemCounts
        weightInPounds = draft.weightInPounds
        photoFilename = draft.photoFilename
        durationSeconds = draft.timer.flatMap { $0.hasStarted ? $0.elapsed(at: completedAt) : nil }
        self.completedAt = completedAt
    }

    var itemTotal: Int {
        itemCounts.values.reduce(0) { $0 + max(0, $1) }
    }

}

struct CommunityPost: Identifiable, Codable {
    var id: UUID
    var author: String
    var caption: String
    var createdAt: Date
    var mediaFilename: String?
    var mediaKind: MediaKind?
    var likedByViewer: Bool
    var likes: Int

    init(
        id: UUID = UUID(),
        author: String,
        caption: String,
        createdAt: Date = .now,
        mediaFilename: String? = nil,
        mediaKind: MediaKind? = nil,
        likedByViewer: Bool = false,
        likes: Int = 0
    ) {
        self.id = id
        self.author = author
        self.caption = caption
        self.createdAt = createdAt
        self.mediaFilename = mediaFilename
        self.mediaKind = mediaKind
        self.likedByViewer = likedByViewer
        self.likes = likes
    }
}

struct OrganizationEvent: Identifiable, Codable {
    var id: UUID
    var title: String
    var description: String
    var location: String
    var startsAt: Date
    var peopleNeeded: Int
    var groupName: String
    var organizer: String
    var bio: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        location: String,
        startsAt: Date,
        organizer: String,
        peopleNeeded: Int = 1,
        groupName: String = "",
        bio: String = "",
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.location = location
        self.startsAt = startsAt
        self.peopleNeeded = peopleNeeded
        self.groupName = groupName
        self.organizer = organizer
        self.bio = bio
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, description, location, startsAt, peopleNeeded, groupName, organizer, bio, createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        location = try container.decode(String.self, forKey: .location)
        startsAt = try container.decode(Date.self, forKey: .startsAt)
        peopleNeeded = try container.decodeIfPresent(Int.self, forKey: .peopleNeeded) ?? 1
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName) ?? ""
        organizer = try container.decode(String.self, forKey: .organizer)
        bio = try container.decodeIfPresent(String.self, forKey: .bio) ?? ""
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}

struct UserProfile: Codable {
    var displayName = "Ocean Cleaner"
    var groupName = ""
}

struct AppPreferences: Codable {
    var weightUnit: WeightUnit = .pounds
    var preferredEnvironment: CleanupEnvironment = .saltwater
    var biometricLockEnabled = false

    private enum CodingKeys: String, CodingKey {
        case weightUnit
        case preferredEnvironment
        case biometricLockEnabled
    }

    init(
        weightUnit: WeightUnit = .pounds,
        preferredEnvironment: CleanupEnvironment = .saltwater,
        biometricLockEnabled: Bool = false
    ) {
        self.weightUnit = weightUnit
        self.preferredEnvironment = preferredEnvironment
        self.biometricLockEnabled = biometricLockEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weightUnit = try container.decodeIfPresent(WeightUnit.self, forKey: .weightUnit) ?? .pounds
        preferredEnvironment = try container.decodeIfPresent(CleanupEnvironment.self, forKey: .preferredEnvironment) ?? .saltwater
        biometricLockEnabled = try container.decodeIfPresent(Bool.self, forKey: .biometricLockEnabled) ?? false
    }
}

struct AppData: Codable {
    var cleanupDrafts: [CleanupDraft] = []
    var cleanupRecords: [CleanupRecord] = []
    var communityPosts: [CommunityPost] = []
    var organizationEvents: [OrganizationEvent] = []
    var profile = UserProfile()
    var preferences = AppPreferences()
}

@Observable
@MainActor
final class AppStore {
    var data: AppData {
        didSet { persist() }
    }
    private(set) var persistenceError: String?
    private(set) var storedEmail: String?
    private(set) var isLoggedIn = false
    private(set) var isAppLocked = false
    private(set) var biometricError: String?

    private let appDirectory: URL
    private let mediaDirectory: URL
    private let stateFile: URL

    init() {
        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        appDirectory = supportDirectory.appendingPathComponent("JustOceanClean", isDirectory: true)
        mediaDirectory = appDirectory.appendingPathComponent("Media", isDirectory: true)
        stateFile = appDirectory.appendingPathComponent("app-data.json")

        do {
            try FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
            let savedData = try Data(contentsOf: stateFile)
            data = try JSONDecoder().decode(AppData.self, from: savedData)
        } catch {
            if (error as NSError).code == NSFileReadNoSuchFileError {
                data = AppData()
            } else {
                data = AppData()
                persistenceError = "Saved app data could not be loaded: \(error.localizedDescription)"
            }
        }

        do {
            storedEmail = try EmailKeychain.read()
        } catch {
            storedEmail = nil
            persistenceError = "The locally stored email couldn't be read from Keychain: \(error.localizedDescription)"
        }
        isLoggedIn = UserDefaults.standard.bool(forKey: Self.sessionKey)
            && (storedEmail != nil || UserDefaults.standard.bool(forKey: Self.guestSessionKey))
        isAppLocked = isLoggedIn && data.preferences.biometricLockEnabled
    }

    private static let sessionKey = "JustOceanClean.sessionActive"
    private static let guestSessionKey = "JustOceanClean.guestSession"

    func startSession(email: String) throws {
        try EmailKeychain.save(email)
        storedEmail = email
        UserDefaults.standard.set(false, forKey: Self.guestSessionKey)
        UserDefaults.standard.set(true, forKey: Self.sessionKey)
        isLoggedIn = true
        isAppLocked = data.preferences.biometricLockEnabled
        biometricError = nil
    }

    func startGuestSession() {
        UserDefaults.standard.set(true, forKey: Self.guestSessionKey)
        UserDefaults.standard.set(true, forKey: Self.sessionKey)
        isLoggedIn = true
        isAppLocked = data.preferences.biometricLockEnabled
        biometricError = nil
    }

    func logOut() {
        UserDefaults.standard.set(false, forKey: Self.sessionKey)
        UserDefaults.standard.removeObject(forKey: Self.guestSessionKey)
        isLoggedIn = false
        isAppLocked = false
        biometricError = nil
    }

    func deleteAllLocalData() throws {
        try EmailKeychain.delete()
        if FileManager.default.fileExists(atPath: appDirectory.path) {
            try FileManager.default.removeItem(at: appDirectory)
        }
        try FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        UserDefaults.standard.removeObject(forKey: Self.sessionKey)
        UserDefaults.standard.removeObject(forKey: Self.guestSessionKey)
        data = AppData()
        storedEmail = nil
        isLoggedIn = false
        isAppLocked = false
        biometricError = nil
        persistenceError = nil
    }

    func lockForBackground() {
        guard isLoggedIn, data.preferences.biometricLockEnabled else { return }
        isAppLocked = true
    }

    func unlockWithBiometrics() async {
        let context = LAContext()
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError) else {
            biometricError = Self.biometricUnavailableMessage(for: policyError)
            return
        }

        do {
            let authenticated = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Unlock Just Ocean Clean on this device."
            )
            guard authenticated else {
                biometricError = "Biometric authentication was not approved. Try again or sign out."
                return
            }
            biometricError = nil
            isAppLocked = false
        } catch {
            biometricError = "Biometric authentication failed: \(error.localizedDescription)"
        }
    }

    func enableBiometricLock() async throws {
        let context = LAContext()
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError) else {
            throw BiometricLockError.unavailable(Self.biometricUnavailableMessage(for: policyError))
        }
        let authenticated = try await context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Confirm your device biometrics to enable the app lock."
        )
        guard authenticated else {
            throw BiometricLockError.denied("Biometric authentication was not approved.")
        }
        data.preferences.biometricLockEnabled = true
        biometricError = nil
    }

    func disableBiometricLock() {
        data.preferences.biometricLockEnabled = false
        biometricError = nil
    }

    func disableBiometricLockAndUnlock() {
        disableBiometricLock()
        isAppLocked = false
    }

    func reportAccountError(_ message: String) {
        persistenceError = message
    }

    private static func biometricUnavailableMessage(for error: NSError?) -> String {
        guard let error else { return "Biometric authentication is unavailable on this device." }
        return switch LAError.Code(rawValue: error.code) {
        case .biometryNotAvailable:
            "Face ID or Touch ID isn't available on this device."
        case .biometryNotEnrolled:
            "Set up Face ID or Touch ID in device settings before enabling the app lock."
        case .biometryLockout:
            "Biometrics are temporarily locked. Unlock your device and try again."
        default:
            "Biometric authentication is unavailable: \(error.localizedDescription)"
        }
    }

    func mediaURL(for filename: String?) -> URL? {
        guard let filename, !filename.isEmpty else { return nil }
        return mediaDirectory.appendingPathComponent(filename)
    }

    private enum EmailKeychain {
        private static let service = Bundle.main.bundleIdentifier ?? "JustOceanClean"
        private static let account = "local-account-email"

        static func read() throws -> String? {
            var query = baseQuery
            query[kSecReturnData as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne

            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            if status == errSecItemNotFound { return nil }
            guard status == errSecSuccess else { throw KeychainError(status: status) }
            guard let data = result as? Data, let email = String(data: data, encoding: .utf8) else {
                throw KeychainError(status: errSecDecode)
            }
            return email
        }

        static func save(_ email: String) throws {
            let value = Data(email.utf8)
            let update = [kSecValueData as String: value]
            let status = SecItemUpdate(baseQuery as CFDictionary, update as CFDictionary)
            if status == errSecSuccess { return }
            guard status == errSecItemNotFound else { throw KeychainError(status: status) }

            var query = baseQuery
            query[kSecValueData as String] = value
            query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(query as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw KeychainError(status: addStatus) }
        }

        static func delete() throws {
            let status = SecItemDelete(baseQuery as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else {
                throw KeychainError(status: status)
            }
        }

        private static var baseQuery: [String: Any] {
            [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account
            ]
        }
    }

    private struct KeychainError: LocalizedError {
        let status: OSStatus

        var errorDescription: String? {
            SecCopyErrorMessageString(status, nil) as String? ?? "Keychain error \(status)"
        }
    }

    enum BiometricLockError: LocalizedError {
        case unavailable(String)
        case denied(String)

        var errorDescription: String? {
            switch self {
            case .unavailable(let message), .denied(let message): message
            }
        }
    }

    func saveImage(_ imageData: Data) throws -> String {
        try saveMedia(imageData, fileExtension: "jpg")
    }

    func saveVideo(from sourceURL: URL) throws -> String {
        let filename = "\(UUID().uuidString).mov"
        let destination = mediaDirectory.appendingPathComponent(filename)
        try FileManager.default.copyItem(at: sourceURL, to: destination)
        return filename
    }

    func saveDraft(_ draft: CleanupDraft) {
        if let index = data.cleanupDrafts.firstIndex(where: { $0.id == draft.id }) {
            data.cleanupDrafts[index] = draft
        } else {
            data.cleanupDrafts.insert(draft, at: 0)
        }
    }

    func deleteDraft(id: UUID) {
        data.cleanupDrafts.removeAll { $0.id == id }
    }

    @discardableResult
    func publishCleanup(_ draft: CleanupDraft) -> Bool {
        guard !data.cleanupRecords.contains(where: { $0.id == draft.id }) else { return false }
        data.cleanupRecords.insert(CleanupRecord(draft: draft), at: 0)
        data.cleanupDrafts.removeAll { $0.id == draft.id }
        return true
    }

    @discardableResult
    func publishCommunityPost(_ post: CommunityPost) -> Bool {
        guard !data.communityPosts.contains(where: { $0.id == post.id }) else { return false }
        data.communityPosts.insert(post, at: 0)
        return true
    }

    func toggleLike(for postID: UUID) {
        guard let index = data.communityPosts.firstIndex(where: { $0.id == postID }) else { return }
        data.communityPosts[index].likedByViewer.toggle()
        data.communityPosts[index].likes = max(
            0,
            data.communityPosts[index].likes + (data.communityPosts[index].likedByViewer ? 1 : -1)
        )
    }

    @discardableResult
    func publishEvent(_ event: OrganizationEvent) -> Bool {
        guard !data.organizationEvents.contains(where: { $0.id == event.id }) else { return false }
        data.organizationEvents.append(event)
        data.organizationEvents.sort { $0.startsAt < $1.startsAt }
        return true
    }

    private func saveMedia(_ bytes: Data, fileExtension: String) throws -> String {
        let filename = "\(UUID().uuidString).\(fileExtension)"
        try bytes.write(to: mediaDirectory.appendingPathComponent(filename), options: .atomic)
        return filename
    }

    private func persist() {
        do {
            let encoded = try JSONEncoder().encode(data)
            try encoded.write(to: stateFile, options: .atomic)
            persistenceError = nil
        } catch {
            persistenceError = "Your changes could not be saved: \(error.localizedDescription)"
        }
    }
}
