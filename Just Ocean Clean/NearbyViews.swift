import CoreLocation
import GoogleMaps
import GooglePlaces
import MapKit
import SwiftUI
import UIKit

private enum NearbySearchMode: String, CaseIterable, Identifiable {
    case places = "Places"
    case events = "Events"

    var id: String { rawValue }
}

struct NearbyView: View {
    @Environment(AppStore.self) private var store
    let onOrganizeEvent: () -> Void

    @State private var location = LocationAccessModel()
    @State private var places = NearbyPlacesModel()
    @State private var mode: NearbySearchMode = .places
    @State private var placeQuery = ""
    @State private var eventQuery = ""
    @State private var reportSearchError: String?
    @State private var showingSettingsHelp = false
    @FocusState private var placeSearchFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(
                    eyebrow: "EXPLORE YOUR AREA",
                    title: "Nearby",
                    subtitle: "Find places and Vancouver Island cleanup opportunities."
                )
                modePicker

                switch mode {
                case .places:
                    placesContent
                case .events:
                    eventsContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(OceanTheme.canvas.ignoresSafeArea())
        .onChange(of: location.updateID) { _, _ in
            guard places.isConfigured, let coordinate = location.location else { return }
            places.searchNearby(at: coordinate)
        }
        .onChange(of: placeQuery) { _, query in
            places.updateAutocomplete(query: query, origin: location.location)
        }
        .onChange(of: places.selectedPlace?.id) { _, _ in
            reportSearchError = nil
        }
        .task {
            if location.isAuthorized, location.location == nil {
                location.requestLocation()
            }
        }
        .alert("Open Settings?", isPresented: $showingSettingsHelp) {
            Button("Not now", role: .cancel) {}
            Button("Open Settings") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
        } message: {
            Text("Allow location access in Settings, or continue searching without sharing your location.")
        }
    }

    private var modePicker: some View {
        HStack(spacing: 7) {
            ForEach(NearbySearchMode.allCases) { option in
                Button {
                    mode = option
                    placeSearchFocused = false
                } label: {
                    Text(option.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(mode == option ? OceanTheme.actionText : OceanTheme.navy)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(mode == option ? OceanTheme.blue : .white, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(OceanTheme.paleBlue, in: Capsule())
    }

    private var placesContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !places.isConfigured {
                configurationCard
            }

            locationAccessCard

            VStack(alignment: .leading, spacing: 10) {
                SectionHeading(title: "Explore places", trailing: "Google Places")
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(OceanTheme.muted)
                    TextField(
                        places.isConfigured ? "Search beaches, parks, or places" : "Place search needs an API key",
                        text: $placeQuery
                    )
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused($placeSearchFocused)
                    .disabled(!places.isConfigured)
                    if places.isLoadingSuggestions {
                        ProgressView()
                    }
                }
                .padding(13)
                .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(OceanTheme.border, lineWidth: 1))

                if !places.suggestions.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(places.suggestions) { suggestion in
                            Button {
                                placeSearchFocused = false
                                places.selectSuggestion(suggestion, origin: location.location)
                                placeQuery = ""
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(suggestion.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(OceanTheme.navy)
                                    if !suggestion.subtitle.isEmpty {
                                        Text(suggestion.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(OceanTheme.muted)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                            }
                            .buttonStyle(.plain)
                            if suggestion.id != places.suggestions.last?.id {
                                Divider().padding(.leading, 12)
                            }
                        }
                    }
                    .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
            }

            if places.isLoadingPlaces {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Finding places…")
                        .font(.subheadline)
                        .foregroundStyle(OceanTheme.muted)
                }
                .padding(.vertical, 4)
            }

            if let error = places.errorMessage, places.isConfigured {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let center = places.mapCenter {
                NearbyPlaceMap(
                    places: places.places,
                    center: center,
                    selectedPlaceID: places.selectedPlace?.id,
                    markerColor: UIColor(OceanTheme.blue),
                    secondaryMarkerColor: UIColor(OceanTheme.teal),
                    onSelect: places.selectPlace,
                    onCameraIdle: places.mapMoved
                )
                .frame(height: 285)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(alignment: .top) {
                    if places.areaNeedsRefresh {
                        Button {
                            places.refreshMapArea()
                        } label: {
                            Label("Search this area", systemImage: "arrow.clockwise")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(OceanTheme.surface, in: Capsule())
                                .shadow(color: OceanTheme.shadow.opacity(0.14), radius: 5, y: 2)
                        }
                        .padding(10)
                    }
                }
            } else {
                EmptyState(
                    symbol: "map",
                    title: "Choose an area to explore",
                    message: places.isConfigured
                        ? "Allow location access or search for a place to load a real map and nearby results."
                        : "Configure the Google Maps key to enable autocomplete, maps, and live place results."
                )
            }

            if places.selectedPlace != nil, let center = places.mapCenter {
                Button {
                    places.searchNearby(at: center)
                } label: {
                    Label("Find nearby places", systemImage: "scope")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(13)
                        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
            }

            if !places.places.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "Nearby places", trailing: "\(places.places.count)")
                    ForEach(places.places) { place in
                        placeCard(place)
                    }
                    Text("Place information provided by Google Maps.")
                        .font(.caption2)
                        .foregroundStyle(OceanTheme.muted)
                }
            } else if places.mapCenter != nil, !places.isLoadingPlaces, places.isConfigured, places.errorMessage == nil {
                EmptyState(
                    symbol: "mappin.slash",
                    title: "No places found nearby",
                    message: "Try a different search or move the map and search this area."
                )
            }

            reportsSearchCard
            environmentalReportsCard
        }
    }

    private var locationAccessCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "location.circle.fill")
                    .font(.title2)
                    .foregroundStyle(OceanTheme.blue)
                VStack(alignment: .leading, spacing: 4) {
                    Text(locationTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OceanTheme.navy)
                    Text(locationDescription)
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !location.isAuthorized {
                HStack(spacing: 12) {
                    Button {
                        location.requestLocation()
                        if location.authorization == .denied || location.authorization == .restricted {
                            showingSettingsHelp = true
                        }
                    } label: {
                        Label(
                            location.authorization == .notDetermined ? "Use my location" : "Location Settings",
                            systemImage: location.authorization == .notDetermined ? "location.fill" : "gear"
                        )
                        .font(.caption.weight(.semibold))
                    }
                    if location.authorization == .denied || location.authorization == .restricted {
                        Button("Search manually") {
                            placeSearchFocused = true
                        }
                        .font(.caption.weight(.semibold))
                    }
                }
            } else if location.location == nil {
                HStack(spacing: 12) {
                    Button("Try again") {
                        location.requestLocation()
                    }
                    .font(.caption.weight(.semibold))
                    if location.errorMessage != nil {
                        Button("Settings") {
                            showingSettingsHelp = true
                        }
                        .font(.caption.weight(.semibold))
                    }
                }
            }
            if let error = location.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var locationTitle: String {
        if location.isAuthorized { return location.location == nil ? "Getting your location…" : "Using your current area" }
        return switch location.authorization {
        case .notDetermined: "Location is optional"
        case .denied: "Location permission is off"
        case .restricted: "Location access is restricted"
        default: "Search without location"
        }
    }

    private var locationDescription: String {
        if location.isAuthorized {
            return "Your location is used only to search nearby places. You can also search another area."
        }
        return switch location.authorization {
        case .notDetermined:
            "Share location only if you want nearby results. Permission is requested when you tap the button."
        case .denied, .restricted:
            "Nearby-by-location is unavailable. You can open Settings or use manual place search."
        default:
            "You can search for places manually without sharing your location."
        }
    }

    private var configurationCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Live map search isn't configured", systemImage: "key.horizontal")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
            Text("Copy Config/GoogleMaps.local.xcconfig.example to Config/GoogleMaps.local.xcconfig, then add a restricted key with Maps SDK for iOS and Places API (New) enabled. The local override is ignored by git.")
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 16))
    }

    private var environmentalReportsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("External search is unverified", systemImage: "info.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
            Text("Search results open in your default browser. Just Ocean Clean does not fetch or verify articles, and search results cannot confirm current conditions. The app does not label places as clean or dirty.")
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 16))
    }

    private var reportsSearchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(
                title: places.selectedPlace.map { "Search reports for \($0.name)" } ?? "Search for litter reports",
                trailing: "Opens browser"
            )
            if let place = places.selectedPlace {
                Button {
                    openReportSearch(for: place)
                } label: {
                    Label("Search the web for recent litter reports", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(13)
                        .background(OceanTheme.paleBlue, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
                if let reportSearchError {
                    Label(reportSearchError, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("The query uses the selected place and area, litter/trash/unclean terms, and a past-12-month date range. The search engine may interpret date filters differently. Results are external and unverified; the app does not display matches or infer current cleanliness.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                EmptyState(
                    symbol: "newspaper",
                    title: "Select a nearby place",
                    message: "Choose a place result or map marker to open a location-specific web search."
                )
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func openReportSearch(for place: NearbyPlace) {
        reportSearchError = nil
        guard let url = NearbyReportSearchURL.make(placeName: place.name, address: place.address) else {
            reportSearchError = "Couldn't create a valid web search URL."
            return
        }

        UIApplication.shared.open(url, options: [:]) { didOpen in
            guard !didOpen else { return }
            Task { @MainActor in
                reportSearchError = "The web search couldn't be opened. Check your browser and try again."
            }
        }
    }

    private func placeCard(_ place: NearbyPlace) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                places.selectPlace(id: place.id)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(place.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(OceanTheme.navy)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 4)
                        if let distance = place.distanceMeters {
                            Text(formatDistance(distance))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(OceanTheme.blue)
                        }
                    }
                    Text(place.description)
                        .font(.caption)
                        .foregroundStyle(OceanTheme.teal)
                    if let address = place.address {
                        Text(address)
                            .font(.caption)
                            .foregroundStyle(OceanTheme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                let item = MKMapItem(location: place.coordinate.location, address: nil)
                item.name = place.name
                item.openInMaps()
            } label: {
                Label("Open in Maps", systemImage: "arrow.up.right.square")
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(14)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 15))
    }

    private var eventsContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeading(title: "Vancouver Island opportunities", trailing: CleanupCatalog.checkedOnText)
            searchField("Search events, groups, or locations", text: $eventQuery)
            PrimaryActionButton(title: "Organize a cleanup", symbol: "calendar.badge.plus", action: onOrganizeEvent)

            let opportunities = matchingOpportunities
            if opportunities.isEmpty && matchingEvents.isEmpty {
                EmptyState(
                    symbol: "calendar",
                    title: "No matching cleanup opportunities",
                    message: "Try a different search, or organize a cleanup for your community."
                )
            }

            if !opportunities.isEmpty {
                SectionHeading(title: "Beach & shoreline", trailing: "\(opportunities.count) listed")
                ForEach(opportunities) { opportunity in
                    opportunityCard(opportunity)
                }
            }

            trailOpportunitiesCard

            if !matchingEvents.isEmpty {
                SectionHeading(title: "Community events", trailing: "\(matchingEvents.count)")
                ForEach(matchingEvents) { event in
                    eventCard(event)
                }
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(OceanTheme.teal)
                Text("Dates, meeting points and availability can change. Confirm details with the organization before heading out.")
                    .font(.caption)
                    .foregroundStyle(OceanTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var matchingOpportunities: [CleanupOpportunity] {
        CleanupCatalog.opportunities
            .filter(\.isValid)
            .filter(\.isUpcoming)
            .filter {
                matches(eventQuery, in: [$0.title, $0.organization, $0.region, $0.details])
            }
    }

    private var trailOpportunitiesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: CleanupOpportunityCategory.trail.symbol)
                    .foregroundStyle(OceanTheme.teal)
                Text("Trail cleanups")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(OceanTheme.navy)
            }

            Text("No upcoming public Vancouver Island trail-cleanup dates were verified in the official calendars we checked.")
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text("Check these Island event calendars for new listings:")
                .font(.caption.weight(.medium))
                .foregroundStyle(OceanTheme.muted)
            Link("Capital Regional District events ↗", destination: CleanupCatalog.crdEventsURL)
                .font(.caption.weight(.semibold))
            Link("Regional District of Nanaimo events ↗", destination: CleanupCatalog.rdnEventsURL)
                .font(.caption.weight(.semibold))
            Text(CleanupCatalog.checkedOnText)
                .font(.caption2)
                .foregroundStyle(OceanTheme.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func opportunityCard(_ opportunity: CleanupOpportunity) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: opportunity.category.symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(OceanTheme.teal)
                    .frame(width: 42, height: 42)
                    .background(OceanTheme.paleTeal, in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 5) {
                    Text(opportunity.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(OceanTheme.navy)
                    Text("\(opportunity.organization) · \(opportunity.region)")
                        .font(.caption)
                        .foregroundStyle(OceanTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Label(opportunity.schedule.dateText, systemImage: "calendar")
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
            Label(opportunity.schedule.timeText, systemImage: "clock")
                .font(.caption.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
            Text(opportunity.details)
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                Link(destination: opportunity.sourceURL) {
                    Label("Official source", systemImage: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                }
                Text(CleanupCatalog.checkedOnText)
                    .font(.caption2)
                    .foregroundStyle(OceanTheme.muted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var matchingEvents: [OrganizationEvent] {
        store.data.organizationEvents
            .filter { $0.startsAt >= .now }
            .filter { matches(eventQuery, in: [$0.title, $0.description, $0.location, $0.organizer, $0.groupName]) }
            .sorted { $0.startsAt < $1.startsAt }
    }

    private func eventCard(_ event: OrganizationEvent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(event.title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(OceanTheme.navy)
            Label(event.startsAt.formatted(date: .complete, time: .shortened), systemImage: "calendar")
                .font(.caption)
                .foregroundStyle(OceanTheme.blue)
            Label(event.location, systemImage: "mappin.and.ellipse")
                .font(.caption)
                .foregroundStyle(OceanTheme.muted)
            HStack {
                Label(event.organizer, systemImage: "person")
                Spacer()
                Label("\(event.peopleNeeded) needed", systemImage: "person.2")
            }
            .font(.caption)
            .foregroundStyle(OceanTheme.muted)
            if !event.groupName.isEmpty {
                Text(event.groupName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(OceanTheme.teal)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func searchField(_ prompt: String, text: Binding<String>) -> some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(OceanTheme.muted)
            TextField(prompt, text: text)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
        }
        .padding(13)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(OceanTheme.border, lineWidth: 1))
    }

    private func matches(_ query: String, in fields: [String]) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return fields.contains { $0.localizedCaseInsensitiveContains(query) }
    }

    private func formatDistance(_ meters: CLLocationDistance) -> String {
        if meters < 1_000 {
            return "\(Int(meters.rounded())) m"
        }
        return String(format: "%.1f km", meters / 1_000)
    }
}

private struct NearbyPlaceMap: UIViewRepresentable {
    let places: [NearbyPlace]
    let center: NearbyCoordinate
    let selectedPlaceID: String?
    let markerColor: UIColor
    let secondaryMarkerColor: UIColor
    let onSelect: (String) -> Void
    let onCameraIdle: (NearbyCoordinate) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect, onCameraIdle: onCameraIdle)
    }

    func makeUIView(context: Context) -> GMSMapView {
        let camera = GMSCameraPosition(target: center.clLocationCoordinate, zoom: 12)
        let mapView = GMSMapView()
        mapView.camera = camera
        mapView.delegate = context.coordinator
        mapView.settings.compassButton = true
        mapView.settings.myLocationButton = false
        context.coordinator.lastCameraCenter = center
        return mapView
    }

    func updateUIView(_ mapView: GMSMapView, context: Context) {
        context.coordinator.onSelect = onSelect
        context.coordinator.onCameraIdle = onCameraIdle

        if context.coordinator.lastCameraCenter != center {
            mapView.animate(toLocation: center.clLocationCoordinate)
            context.coordinator.lastCameraCenter = center
        }

        let ids = Set(places.map(\.id))
        let removedIDs = context.coordinator.markers.keys.filter { !ids.contains($0) }
        for id in removedIDs {
            context.coordinator.markers.removeValue(forKey: id)?.map = nil
        }
        for place in places {
            let marker = context.coordinator.markers[place.id] ?? GMSMarker()
            marker.position = place.coordinate.clLocationCoordinate
            marker.title = place.name
            marker.snippet = place.description
            marker.userData = place.id
            marker.icon = GMSMarker.markerImage(with: place.id == selectedPlaceID ? markerColor : secondaryMarkerColor)
            marker.map = mapView
            context.coordinator.markers[place.id] = marker
        }
    }

    final class Coordinator: NSObject, GMSMapViewDelegate {
        var onSelect: (String) -> Void
        var onCameraIdle: (NearbyCoordinate) -> Void
        var lastCameraCenter: NearbyCoordinate?
        var markers: [String: GMSMarker] = [:]

        init(onSelect: @escaping (String) -> Void, onCameraIdle: @escaping (NearbyCoordinate) -> Void) {
            self.onSelect = onSelect
            self.onCameraIdle = onCameraIdle
        }

        func mapView(_ mapView: GMSMapView, didTap marker: GMSMarker) -> Bool {
            guard let id = marker.userData as? String else { return false }
            onSelect(id)
            return true
        }

        func mapView(_ mapView: GMSMapView, idleAt position: GMSCameraPosition) {
            onCameraIdle(NearbyCoordinate(position.target))
        }
    }
}

struct GoogleSDKLicensesView: View {
    @Binding var path: [AppRoute]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FlowHeader(title: "Google SDK licenses", path: $path)
                Text("Open-source notices for the Google Maps and Places SDKs.")
                    .font(.subheadline)
                    .foregroundStyle(OceanTheme.muted)
                licenseSection("Google Maps SDK", text: GMSServices.openSourceLicenseInfo())
                licenseSection("Google Places SDK", text: GMSPlacesClient.openSourceLicenseInfo())
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .background(OceanTheme.canvas.ignoresSafeArea())
    }

    private func licenseSection(_ title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(OceanTheme.navy)
            Text(text)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(OceanTheme.muted)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(OceanTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}
