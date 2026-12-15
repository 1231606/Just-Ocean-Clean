import PhotosUI
import SwiftUI
import UIKit

struct CleanupSetupView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let draftID: UUID
    @State private var draft = CleanupDraft.fresh()
    @State private var showingExitConfirmation = false
    @State private var showingLoadError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button { showingExitConfirmation = true } label: {
                        Label("Cancel", systemImage: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                    }
                    Spacer()
                    Text("01 / 03")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                }
                .padding(.top, 16)
                Text("Set up a cleanup")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(OceanTheme.navy)
                Text("Set up your cleanup. Your progress is saved as a draft on this device.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)

                VStack(alignment: .leading, spacing: 14) {
                    Stepper(value: $draft.peopleCount, in: 1...100) {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Number of people")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(OceanTheme.navy)
                                Text("\(draft.peopleCount) \(draft.peopleCount == 1 ? "person" : "people")")
                                    .font(.caption)
                                    .foregroundStyle(OceanTheme.muted)
                            }
                        } icon: {
                            Image(systemName: "person.2")
                                .foregroundStyle(OceanTheme.blue)
                        }
                    }
                    formField("Group name", hint: "Optional") {
                        TextField("Your group", text: $draft.groupName)
                            .textInputAutocapitalization(.words)
                    }
                    formField("Cleanup type", hint: "Required") {
                        Picker("Cleanup type", selection: $draft.cleanupType) {
                            ForEach(CleanupType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(OceanTheme.navy)
                    }
                    formField("Environment", hint: "Required") {
                        Picker("Environment", selection: $draft.environment) {
                            ForEach(CleanupEnvironment.allCases) { environment in
                                Text(environment.rawValue).tag(environment)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(OceanTheme.navy)
                    }
                    formField("Location", hint: "Required") {
                        TextField("Beach, park, or nearby area", text: $draft.location)
                            .textContentType(.location)
                            .textInputAutocapitalization(.words)
                    }
                    Text("Location is stored with this cleanup on your device.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                .padding(16)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))

                PrimaryActionButton(title: "Start collecting", symbol: "arrow.right") {
                    saveDraft()
                    path.append(.cleanupTracker(draftID))
                }
                Button("Save draft and exit") {
                    saveDraft()
                    leaveFlow()
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .onAppear(perform: loadDraft)
        .onChange(of: draft) { _, updated in store.saveDraft(updated) }
        .confirmationDialog("Leave this cleanup?", isPresented: $showingExitConfirmation, titleVisibility: .visible) {
            Button("Save draft and exit") {
                saveDraft()
                leaveFlow()
            }
            Button("Discard draft", role: .destructive) {
                store.deleteDraft(id: draftID)
                leaveFlow()
            }
            Button("Continue editing", role: .cancel) {}
        } message: {
            Text("Save your progress to finish later, or discard this cleanup draft.")
        }
        .alert("Couldn't open this draft", isPresented: $showingLoadError) {
            Button("Go back", role: .cancel) { leaveFlow() }
        } message: {
            Text("The saved cleanup is no longer available.")
        }
    }

    private func formField<Field: View>(
        _ title: String,
        hint: String,
        @ViewBuilder content: () -> Field
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(OceanTheme.muted)
                Spacer()
                Text(hint).font(.caption2).foregroundStyle(OceanTheme.muted)
            }
            content()
                .font(.subheadline)
                .foregroundStyle(OceanTheme.navy)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background(OceanTheme.canvas, in: RoundedRectangle(cornerRadius: 11))
        }
    }

    private func loadDraft() {
        guard let savedDraft = store.data.cleanupDrafts.first(where: { $0.id == draftID }) else {
            showingLoadError = true
            return
        }
        draft = savedDraft
    }

    private func saveDraft() {
        store.saveDraft(draft)
    }

    private func leaveFlow() {
        if !path.isEmpty { path.removeLast() }
    }
}

struct CleanupTrackerView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let draftID: UUID
    @State private var draft = CleanupDraft.fresh()
    @State private var showingLoadError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FlowHeader(title: "Track your impact", path: $path)
                HStack {
                    Label("CLEANUP IN PROGRESS", systemImage: "circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(OceanTheme.teal)
                    Spacer()
                    Text("02 / 03").font(.caption.weight(.semibold)).foregroundStyle(OceanTheme.muted)
                }
                timerCard
                Text("Add collected items")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(OceanTheme.navy)
                HStack(spacing: 0) {
                    stat("\(draft.itemTotal)", label: "ITEMS COLLECTED")
                    Spacer()
                    stat(
                        "\(draft.itemCounts.values.filter { $0 > 0 }.count)",
                        label: "CATEGORIES"
                    )
                }
                .foregroundStyle(OceanTheme.actionText)
                .padding(18)
                .background(OceanTheme.blue, in: RoundedRectangle(cornerRadius: 18))

                HStack(alignment: .firstTextBaseline) {
                    Text("Most common")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(OceanTheme.navy)
                    Spacer()
                    Text("Tap + or − to update")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(CleanupCategory.allCases) { category in
                        categoryCounter(category)
                    }
                }
                HStack(spacing: 10) {
                    Image(systemName: "info.circle")
                    Text("Weight is estimated from your item count.")
                }
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
                PrimaryActionButton(title: "Review cleanup", symbol: "arrow.right") {
                    finishTimer()
                    store.saveDraft(draft)
                    path.append(.cleanupReview(draftID))
                }
                Button("Save draft and exit") {
                    store.saveDraft(draft)
                    if !path.isEmpty { path.removeLast(path.count) }
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .onAppear(perform: loadDraft)
        .onChange(of: draft) { _, updated in store.saveDraft(updated) }
        .alert("Couldn't open this cleanup", isPresented: $showingLoadError) {
            Button("Go back", role: .cancel) { if !path.isEmpty { path.removeLast() } }
        } message: {
            Text("The saved cleanup is no longer available.")
        }
    }

    private var timerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Cleanup timer", systemImage: "timer")
                    .font(.headline)
                    .foregroundStyle(OceanTheme.navy)
                Spacer()
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = CleanupTimer.formatted(draft.timer?.elapsed(at: context.date) ?? 0)
                    Text(elapsed)
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                        .accessibilityLabel("Elapsed cleanup time")
                        .accessibilityValue(elapsed)
                }
            }
            Text(timerStatus)
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
            HStack(spacing: 10) {
                Button {
                    if draft.timer?.isRunning == true {
                        pauseTimer()
                    } else {
                        var timer = draft.timer ?? CleanupTimer()
                        timer.start()
                        draft.timer = timer
                        store.saveDraft(draft)
                    }
                } label: {
                    Label(
                        draft.timer?.isRunning == true ? "Pause" : (draft.timer?.hasStarted == true ? "Resume" : "Start"),
                        systemImage: draft.timer?.isRunning == true ? "pause.fill" : "play.fill"
                    )
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                if draft.timer?.hasStarted == true {
                    Button("Finish timer") {
                        finishTimer()
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(.bordered)
                    .disabled(draft.timer?.isFinished == true)
                }
            }
        }
        .padding(16)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var timerStatus: String {
        guard let timer = draft.timer, timer.hasStarted else {
            return "Start the timer to record cleanup time. Works offline."
        }
        if timer.isRunning {
            return "Running even when the app is closed. Pause or finish when you stop."
        }
        return timer.isFinished ? "Timer finished. Resume to add more time." : "Timer paused. Resume or finish when ready."
    }

    private func pauseTimer() {
        guard var timer = draft.timer else { return }
        timer.pause()
        draft.timer = timer
        store.saveDraft(draft)
    }

    private func finishTimer() {
        guard var timer = draft.timer else { return }
        timer.finish()
        draft.timer = timer
        store.saveDraft(draft)
    }

    private func stat(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.system(size: 24, weight: .bold, design: .rounded))
            Text(label).font(.system(size: 9, weight: .medium)).foregroundStyle(OceanTheme.actionText.opacity(0.8))
        }
    }

    private func categoryCounter(_ category: CleanupCategory) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: category.symbol)
                    .font(.title3)
                    .foregroundStyle(OceanTheme.blue)
                Spacer()
                Text("\(draft.itemCounts[category.rawValue, default: 0])")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(OceanTheme.blue)
                    .contentTransition(.numericText())
            }
            Text(category.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
                .lineLimit(1)
            HStack(spacing: 8) {
                countButton("minus", disabled: draft.itemCounts[category.rawValue, default: 0] == 0) {
                    draft.itemCounts[category.rawValue, default: 0] -= 1
                }
                countButton("plus", disabled: false) {
                    draft.itemCounts[category.rawValue, default: 0] += 1
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
    }

    private func countButton(_ symbol: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(disabled ? OceanTheme.muted.opacity(0.4) : OceanTheme.blue)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func loadDraft() {
        guard let savedDraft = store.data.cleanupDrafts.first(where: { $0.id == draftID }) else {
            showingLoadError = true
            return
        }
        draft = savedDraft
    }
}

struct CleanupReviewView: View {
    @Environment(AppStore.self) private var store
    @Binding var path: [AppRoute]
    let draftID: UUID
    @State private var draft = CleanupDraft.fresh()
    @State private var photoSelection: PhotosPickerItem?
    @State private var enteredWeight = ""
    @State private var isImportingPhoto = false
    @State private var errorMessage: String?
    @State private var showingPublishConfirmation = false
    @State private var showingLoadError = false

    private var canPublish: Bool {
        draft.itemTotal > 0
            && !draft.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && weightEntryIsValid
    }

    private var weightEntryIsValid: Bool {
        let value = enteredWeight.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return true }
        return Double(value.replacingOccurrences(of: ",", with: ".")) ?? 0 > 0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FlowHeader(title: "Review cleanup", path: $path)
                Text("03 / 03")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(OceanTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text("Look at your impact.")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(OceanTheme.navy)
                Text("One last look before you finish.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)

                VStack(alignment: .leading, spacing: 10) {
                    Label(draft.location.isEmpty ? "Add a location" : draft.location, systemImage: "mappin.and.ellipse")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    Text("\(draft.groupName.isEmpty ? "Just Ocean Clean" : draft.groupName) · \(draft.peopleCount) \(draft.peopleCount == 1 ? "person" : "people") · \(draft.environment.rawValue)")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                    Divider()
                    HStack {
                        Text("Items collected")
                        Spacer()
                        Text("\(draft.itemTotal)").fontWeight(.bold).foregroundStyle(OceanTheme.blue)
                    }
                    HStack {
                        Text("Cleanup duration")
                        Spacer()
                        Text(draft.timer.flatMap { $0.hasStarted ? CleanupTimer.formatted($0.elapsed()) : nil } ?? "Not recorded")
                            .foregroundStyle(OceanTheme.muted)
                    }
                    ForEach(CleanupCategory.allCases.filter { draft.itemCounts[$0.rawValue, default: 0] > 0 }) { category in
                        HStack {
                            Text(category.rawValue)
                            Spacer()
                            Text("\(draft.itemCounts[category.rawValue, default: 0])")
                        }
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                    }
                    Divider()
                    HStack {
                        Text("Measured weight")
                        Spacer()
                        Text(draft.weightInPounds.map {
                            weightText($0, unit: store.data.preferences.weightUnit)
                        } ?? "Not recorded")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(draft.weightInPounds == nil ? OceanTheme.muted : OceanTheme.blue)
                    }
                }
                .font(.subheadline)
                .padding(16)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Add measured weight (optional)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OceanTheme.muted)
                    HStack {
                        TextField("0.0", text: $enteredWeight)
                            .keyboardType(.decimalPad)
                            .accessibilityLabel("Measured cleanup weight")
                        Text(store.data.preferences.weightUnit.shortLabel)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(OceanTheme.muted)
                    }
                    .padding(13)
                    .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    Text("Only enter a weight you measured; this value is saved with the cleanup.")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        SectionHeading(title: "Photos", trailing: "Optional")
                        Spacer()
                    }
                    if let image = savedPhoto {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        Button("Remove photo", systemImage: "trash") {
                            draft.photoFilename = nil
                            store.saveDraft(draft)
                        }
                        .font(.caption.weight(.semibold))
                        .tint(.red)
                    }
                    PhotosPicker(selection: $photoSelection, matching: .images) {
                        Label(isImportingPhoto ? "Adding photo…" : "Add a cleanup photo", systemImage: "camera")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 13))
                    }
                    .disabled(isImportingPhoto)
                }
                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                if !canPublish {
                    Text(validationMessage)
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                }
                Text("Your cleanup will be saved to your activity on this device.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
                PrimaryActionButton(title: "Publish cleanup", symbol: "checkmark", disabled: !canPublish) {
                    showingPublishConfirmation = true
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
        .onAppear(perform: loadDraft)
        .onChange(of: photoSelection) { _, item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
        .onChange(of: enteredWeight) { _, value in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                draft.weightInPounds = nil
                return
            }
            guard let amount = Double(trimmed.replacingOccurrences(of: ",", with: ".")), amount > 0 else {
                return
            }
            draft.weightInPounds = store.data.preferences.weightUnit == .pounds
                ? amount
                : amount / 2.20462
        }
        .onChange(of: draft) { _, updated in store.saveDraft(updated) }
        .confirmationDialog("Publish this cleanup?", isPresented: $showingPublishConfirmation, titleVisibility: .visible) {
            Button("Publish cleanup") {
                guard store.publishCleanup(draft) else {
                    errorMessage = "This cleanup has already been published."
                    return
                }
                path.append(.cleanupComplete(draftID))
            }
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text("This cleanup will be added to your completed activity.")
        }
        .alert("Couldn't open this cleanup", isPresented: $showingLoadError) {
            Button("Go back", role: .cancel) { if !path.isEmpty { path.removeLast() } }
        } message: {
            Text("The saved cleanup is no longer available.")
        }
    }

    private var savedPhoto: Image? {
        guard let url = store.mediaURL(for: draft.photoFilename),
              let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else { return nil }
        return Image(uiImage: image)
    }

    private var validationMessage: String {
        if draft.itemTotal == 0 { return "Add at least one collected item to finish." }
        if draft.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Add a location to finish."
        }
        return "Enter a valid measured weight or leave it blank."
    }

    private func loadDraft() {
        guard let savedDraft = store.data.cleanupDrafts.first(where: { $0.id == draftID }) else {
            showingLoadError = true
            return
        }
        draft = savedDraft
        if let weight = savedDraft.weightInPounds {
            let displayedWeight = store.data.preferences.weightUnit == .pounds ? weight : weight * 2.20462
            enteredWeight = String(format: "%.1f", displayedWeight)
        }
    }

    @MainActor
    private func importPhoto(_ item: PhotosPickerItem) async {
        isImportingPhoto = true
        defer {
            isImportingPhoto = false
            photoSelection = nil
        }
        do {
            guard let imageData = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "The selected photo couldn't be read."
                return
            }
            draft.photoFilename = try store.saveImage(imageData)
            store.saveDraft(draft)
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't save the photo: \(error.localizedDescription)"
        }
    }
}

struct CleanupCompleteView: View {
    @Environment(AppStore.self) private var store
    let recordID: UUID
    let onFinish: () -> Void
    let onShareImpact: (CleanupRecord) -> Void

    private var record: CleanupRecord? {
        store.data.cleanupRecords.first(where: { $0.id == recordID })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(OceanTheme.teal)
                    Text("Cleanup complete")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(OceanTheme.navy)
                    Spacer()
                }
                .padding(.top, 16)
                if let record {
                    VStack(spacing: 10) {
                        Text("03 / 03 · CLEANUP COMPLETE")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(OceanTheme.teal)
                        Image(systemName: "checkmark")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(OceanTheme.teal)
                            .frame(width: 58, height: 58)
                            .background(OceanTheme.paleTeal, in: Circle())
                        Text("A cleaner shore.\nThanks to you.")
                            .font(.system(size: 27, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(OceanTheme.navy)
                        Text("\(record.itemTotal) fewer pieces of litter in nature. That's a difference worth celebrating.")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(OceanTheme.muted)
                    }
                    .padding(.top, 20)
                    HStack(spacing: 0) {
                        metric("\(record.itemTotal)", title: "Items collected")
                        Spacer()
                        if let weight = record.weightInPounds {
                            metric(weightText(weight, unit: store.data.preferences.weightUnit), title: "Measured weight")
                        } else {
                            metric("\(record.peopleCount)", title: "People helping")
                        }
                    }
                    .foregroundStyle(OceanTheme.actionText)
                    .padding(18)
                    .background(OceanTheme.blue, in: RoundedRectangle(cornerRadius: 18))
                    HStack {
                        Image(systemName: "mappin.and.ellipse").foregroundStyle(OceanTheme.blue)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(record.location.isEmpty ? record.cleanupType.rawValue : record.location)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(OceanTheme.navy)
                            Text("\(record.groupName.isEmpty ? "Just Ocean Clean" : record.groupName) · \(record.peopleCount) \(record.peopleCount == 1 ? "person" : "people")")
                                .font(.caption)
                                .foregroundStyle(OceanTheme.muted)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(OceanTheme.teal)
                    }
                    .padding(15)
                    .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
                    HStack(spacing: 10) {
                        Image(systemName: "leaf.fill").foregroundStyle(OceanTheme.teal)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Less litter. More life.")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(OceanTheme.teal)
                            Text("Every item removed helps protect places and wildlife we love.")
                                .font(.caption)
                                .foregroundStyle(OceanTheme.teal)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 15))
                    PrimaryActionButton(title: "Share your impact", symbol: "square.and.arrow.up") {
                        onShareImpact(record)
                    }
                    Button("Back to Home", action: onFinish)
                        .font(.subheadline.weight(.semibold))
                } else {
                    EmptyState(symbol: "exclamationmark.triangle", title: "Cleanup not found", message: "This activity is no longer available.")
                    Button("Back to Home", action: onFinish)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 25)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
    }

    private func metric(_ value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.system(size: 24, weight: .bold, design: .rounded))
            Text(title).font(.caption).foregroundStyle(OceanTheme.actionText.opacity(0.82))
        }
    }
}
