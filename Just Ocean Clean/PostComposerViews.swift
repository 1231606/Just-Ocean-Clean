import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct PickedVideo: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            PickedVideo(url: received.file)
        }
    }
}

struct CommunityComposerView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let onPublished: () -> Void
    @State private var caption = ""
    @State private var imageSelection: PhotosPickerItem?
    @State private var videoSelection: PhotosPickerItem?
    @State private var mediaFilename: String?
    @State private var mediaKind: MediaKind?
    @State private var isImporting = false
    @State private var errorMessage: String?

    init(initialCaption: String = "", path: Binding<[AppRoute]>, onPublished: @escaping () -> Void) {
        self._path = path
        self.onPublished = onPublished
        _caption = State(initialValue: initialCaption)
    }

    private var canPublish: Bool {
        !caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || mediaFilename != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FlowHeader(title: "Create post", path: $path)
                Text("Share a cleanup moment or a note with the community.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your update")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    TextEditor(text: $caption)
                        .frame(minHeight: 220)
                        .scrollContentBackground(.hidden)
                        .padding(10)
                        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
                        .overlay(alignment: .topLeading) {
                            if caption.isEmpty {
                                Text("What did you clean up today?")
                                    .font(.subheadline)
                                    .foregroundStyle(OceanTheme.muted.opacity(0.75))
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 17)
                                    .allowsHitTesting(false)
                            }
                        }
                        .overlay(RoundedRectangle(cornerRadius: 15).stroke(OceanTheme.border, lineWidth: 1))
                }

                if let preview = selectedImage {
                    preview
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else if mediaKind == .video, mediaFilename != nil {
                    Label("Video attached", systemImage: "video.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.blue)
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 15))
                }

                HStack(spacing: 10) {
                    PhotosPicker(selection: $imageSelection, matching: .images) {
                        attachmentButton("Add photo", symbol: "photo")
                    }
                    PhotosPicker(selection: $videoSelection, matching: .videos) {
                        attachmentButton("Add video", symbol: "video")
                    }
                }
                .disabled(isImporting)
                if mediaFilename != nil {
                    Button("Remove attachment", systemImage: "trash") {
                        mediaFilename = nil
                        mediaKind = nil
                        imageSelection = nil
                        videoSelection = nil
                    }
                    .font(.caption.weight(.semibold))
                    .tint(.red)
                }
                if isImporting {
                    ProgressView("Adding media…")
                        .font(.caption)
                }
                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                if !canPublish {
                    Text("Write an update or attach a photo or video to publish.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                PrimaryActionButton(
                    title: "Publish to Feed",
                    symbol: "paperplane",
                    disabled: !canPublish || isImporting,
                    action: publish
                )
            }
            .padding(18)
            .padding(.bottom, 12)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: imageSelection) { _, item in
            guard let item else { return }
            Task { await importImage(item) }
        }
        .onChange(of: videoSelection) { _, item in
            guard let item else { return }
            Task { await importVideo(item) }
        }
    }

    private var selectedImage: Image? {
        guard mediaKind == .image,
              let url = store.mediaURL(for: mediaFilename),
              let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else { return nil }
        return Image(uiImage: image)
    }

    private func attachmentButton(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 13))
    }

    @MainActor
    private func importImage(_ item: PhotosPickerItem) async {
        beginImport()
        defer { finishImport() }
        do {
            guard let imageData = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "The selected photo couldn't be read."
                return
            }
            mediaFilename = try store.saveImage(imageData)
            mediaKind = .image
            videoSelection = nil
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't save the photo: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func importVideo(_ item: PhotosPickerItem) async {
        beginImport()
        defer { finishImport() }
        do {
            guard let video = try await item.loadTransferable(type: PickedVideo.self) else {
                errorMessage = "The selected video couldn't be read."
                return
            }
            mediaFilename = try store.saveVideo(from: video.url)
            mediaKind = .video
            imageSelection = nil
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't save the video: \(error.localizedDescription)"
        }
    }

    private func beginImport() {
        isImporting = true
        errorMessage = nil
        mediaFilename = nil
        mediaKind = nil
    }

    private func finishImport() {
        isImporting = false
        imageSelection = nil
        videoSelection = nil
    }

    private func publish() {
        let trimmedCaption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCaption.isEmpty || mediaFilename != nil else {
            errorMessage = "Write an update or attach a photo or video to publish."
            return
        }
        let post = CommunityPost(
            author: store.data.profile.displayName,
            caption: trimmedCaption,
            mediaFilename: mediaFilename,
            mediaKind: mediaKind
        )
        guard store.publishCommunityPost(post) else {
            errorMessage = "This post has already been published."
            return
        }
        onPublished()
    }
}

private struct OrganizationPreset: Identifiable {
    let id: String
    let name: String
    let summary: String
    let bio: String
    let eventDetails: String
    let sourceURL: URL

    static let oceanWise = OrganizationPreset(
        id: "ocean-wise",
        name: "Ocean Wise",
        summary: "Global environmental charity with a shoreline cleanup program.",
        bio: "Ocean Wise is a global environmental charity that addresses overfishing, ocean pollution, and climate change.",
        eventDetails: "Ocean Wise Shoreline Cleanups engage communities in removing shoreline litter and collecting data that can inform action.",
        sourceURL: URL(string: "https://ocean.org/about-us/")!
    )

    static let surfriderSouthVancouverIsland = OrganizationPreset(
        id: "surfrider-south-vancouver-island",
        name: "Surfrider Foundation South Vancouver Island",
        summary: "Volunteer-run chapter focused on Victoria and South Vancouver Island coastlines.",
        bio: "Surfrider Foundation South Vancouver Island is a volunteer-run team that hosts monthly events to engage the Greater Victoria and South Vancouver Island community in protecting the coastline.",
        eventDetails: "This local chapter hosts community events, including beach cleanups, to support coastal protection.",
        sourceURL: URL(string: "https://vancouverisland.surfrider.ca/")!
    )

    static let all: [OrganizationPreset] = [.oceanWise, .surfriderSouthVancouverIsland]
}

struct OrganizationComposerView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let onPublished: () -> Void
    @State private var title = ""
    @State private var eventDescription = ""
    @State private var location = ""
    @State private var startsAt = Date.now.addingTimeInterval(3600)
    @State private var peopleNeeded = 1
    @State private var groupName = ""
    @State private var organizerName = ""
    @State private var bio = ""
    @State private var errorMessage: String?
    @State private var selectedPresetID: String?
    @State private var pendingPreset: OrganizationPreset?
    @State private var showingPresetConfirmation = false

    private var presetWouldReplaceEnteredDetails: Bool {
        guard let pendingPreset else { return false }
        return [
            (groupName, pendingPreset.name),
            (bio, pendingPreset.bio),
            (eventDescription, pendingPreset.eventDetails)
        ].contains { entry in
            let (current, replacement) = entry
            return !current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && current != replacement
        }
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !organizerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && peopleNeeded > 0
            && startsAt > .now
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                FlowHeader(title: "Organize a cleanup", path: $path)
                Text("Create a volunteer event. Published events appear in Organize Times, separate from Feed posts.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)

                organizationPresets

                field("Cleanup name *") {
                    TextField("Beach cleanup", text: $title)
                        .textInputAutocapitalization(.words)
                }
                field("Location *") {
                    TextField("Meeting point or address", text: $location)
                        .textContentType(.location)
                        .textInputAutocapitalization(.words)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Date *")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    DatePicker("Date", selection: $startsAt, in: Date.now..., displayedComponents: .date)
                        .datePickerStyle(.compact)
                    Divider()
                    Text("Time *")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    DatePicker("Time", selection: $startsAt, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.compact)
                }
                .padding(14)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 7) {
                    Text("People needed *")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    Stepper(value: $peopleNeeded, in: 1...200) {
                        Label("\(peopleNeeded) \(peopleNeeded == 1 ? "volunteer" : "volunteers")", systemImage: "person.2")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(OceanTheme.navy)
                    }
                }
                .padding(14)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))

                field("Group or organization name *") {
                    TextField("Your group", text: $groupName)
                        .textInputAutocapitalization(.words)
                }
                field("Your name *") {
                    TextField("Organizer name", text: $organizerName)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                }

                textArea("Event details", placeholder: "What should volunteers know? (optional)", text: $eventDescription, height: 110)
                textArea("Your bio (optional)", placeholder: "A little about you or your organization", text: $bio, height: 90)

                if !isValid {
                    Text("Add a cleanup name, location, future date and time, at least one volunteer, group name, and your name.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                PrimaryActionButton(
                    title: "Publish to Organize Times",
                    symbol: "calendar.badge.plus",
                    disabled: !isValid,
                    action: publish
                )
            }
            .padding(18)
            .padding(.bottom, 12)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if groupName.isEmpty { groupName = store.data.profile.groupName }
            if organizerName.isEmpty { organizerName = store.data.profile.displayName }
        }
        .confirmationDialog(
            "Apply \(pendingPreset?.name ?? "organization") details?",
            isPresented: $showingPresetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Replace organization details") {
                if let pendingPreset { apply(pendingPreset, onlyFillEmptyFields: false) }
            }
            Button("Fill empty fields only") {
                if let pendingPreset { apply(pendingPreset, onlyFillEmptyFields: true) }
            }
            Button("Cancel", role: .cancel) { pendingPreset = nil }
        } message: {
            Text("This preset can update the organization name, event details, and bio. Your cleanup name, location, date, time, volunteer count, and organizer name are never changed.")
        }
    }

    private var organizationPresets: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Organization preset")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(OceanTheme.navy)
                Text("Use verified organization details as editable starting text.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
            }

            ForEach(OrganizationPreset.all) { preset in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(preset.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(OceanTheme.navy)
                            Text(preset.summary)
                                .font(.caption)
                                .foregroundStyle(OceanTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 4)
                        Button {
                            requestPreset(preset)
                        } label: {
                            Text(selectedPresetID == preset.id ? "Applied" : "Use preset")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(OceanTheme.blue)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(OceanTheme.paleBlue, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Use \(preset.name) organization preset")
                    }
                    Link("Organization source ↗", destination: preset.sourceURL)
                        .font(.caption.weight(.semibold))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                .overlay {
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(selectedPresetID == preset.id ? OceanTheme.blue : OceanTheme.border, lineWidth: 1)
                }
            }

            Button {
                selectedPresetID = nil
            } label: {
                Label("Custom organization", systemImage: selectedPresetID == nil ? "checkmark.circle.fill" : "circle")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(OceanTheme.navy)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Lets you enter organization details manually. Existing field contents are kept.")

            Text("Choosing a custom organization keeps the current fields intact. Edit or clear them below as needed.")
                .font(.caption2)
                .foregroundStyle(OceanTheme.muted)
        }
        .padding(14)
        .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 16))
    }

    private func requestPreset(_ preset: OrganizationPreset) {
        pendingPreset = preset
        guard presetWouldReplaceEnteredDetails else {
            apply(preset, onlyFillEmptyFields: false)
            return
        }
        showingPresetConfirmation = true
    }

    private func apply(_ preset: OrganizationPreset, onlyFillEmptyFields: Bool) {
        if !onlyFillEmptyFields || groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            groupName = preset.name
        }
        if !onlyFillEmptyFields || eventDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            eventDescription = preset.eventDetails
        }
        if !onlyFillEmptyFields || bio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            bio = preset.bio
        }
        selectedPresetID = preset.id
        pendingPreset = nil
    }

    private func field<Field: View>(
        _ title: String,
        @ViewBuilder content: () -> Field
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.muted)
            content()
                .font(.subheadline)
                .padding(13)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(OceanTheme.border, lineWidth: 1))
        }
    }

    private func textArea(_ title: String, placeholder: String, text: Binding<String>, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.muted)
            TextEditor(text: text)
                .frame(minHeight: height)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: .topLeading) {
                    if text.wrappedValue.isEmpty {
                        Text(placeholder)
                            .font(.subheadline)
                            .foregroundStyle(OceanTheme.muted.opacity(0.75))
                            .padding(.horizontal, 13)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(OceanTheme.border, lineWidth: 1))
        }
    }

    private func publish() {
        guard isValid else { return }
        let event = OrganizationEvent(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            description: eventDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            startsAt: startsAt,
            organizer: organizerName.trimmingCharacters(in: .whitespacesAndNewlines),
            peopleNeeded: peopleNeeded,
            groupName: groupName.trimmingCharacters(in: .whitespacesAndNewlines),
            bio: bio.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        guard store.publishEvent(event) else {
            errorMessage = "This event has already been published."
            return
        }
        onPublished()
    }
}
