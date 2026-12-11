import CoreLocation
import GoogleMaps
import GooglePlaces
import Observation

struct NearbyCoordinate: Equatable, Sendable {
    let latitude: CLLocationDegrees
    let longitude: CLLocationDegrees

    init(_ coordinate: CLLocationCoordinate2D) {
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    var clLocationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }
}

@MainActor
enum GoogleMapsPlatform {
    private(set) static var isConfigured = false

    static func configure() {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_MAPS_API_KEY") as? String,
              !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            isConfigured = false
            return
        }

        let mapsReady = GMSServices.provideAPIKey(key)
        let placesReady = GMSPlacesClient.provideAPIKey(key)
        isConfigured = mapsReady && placesReady
    }
}

@Observable
@MainActor
final class LocationAccessModel: NSObject, CLLocationManagerDelegate {
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var location: NearbyCoordinate?
    private(set) var updateID = UUID()
    private(set) var errorMessage: String?

    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        authorization = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        authorization == .authorizedAlways || authorization == .authorizedWhenInUse
    }

    func requestLocation() {
        errorMessage = nil
        guard CLLocationManager.locationServicesEnabled() else {
            errorMessage = "Location Services are turned off. You can enable them in Settings or search for a place manually."
            return
        }

        switch authorization {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Location access is unavailable. You can change permission in Settings or search manually."
        @unknown default:
            errorMessage = "Location access is unavailable. Search for a place manually."
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if isAuthorized {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        location = NearbyCoordinate(coordinate)
        updateID = UUID()
        errorMessage = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = "Couldn't get your location: \(error.localizedDescription)"
    }
}

struct PlacesSuggestion: Identifiable {
    let id: String
    let title: String
    let subtitle: String
}

struct NearbyPlace: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let description: String
    let address: String?
    let coordinate: NearbyCoordinate
    let distanceMeters: CLLocationDistance?

    static func == (lhs: NearbyPlace, rhs: NearbyPlace) -> Bool {
        lhs.id == rhs.id
    }
}

@Observable
@MainActor
final class NearbyPlacesModel {
    private(set) var suggestions: [PlacesSuggestion] = []
    private(set) var places: [NearbyPlace] = []
    private(set) var selectedPlace: NearbyPlace?
    private(set) var mapCenter: NearbyCoordinate?
    private(set) var isLoadingSuggestions = false
    private(set) var isLoadingPlaces = false
    private(set) var errorMessage: String?
    private(set) var areaNeedsRefresh = false
    let isConfigured: Bool

    @ObservationIgnored private let client: GMSPlacesClient?
    @ObservationIgnored private var sessionToken: GMSAutocompleteSessionToken?
    @ObservationIgnored private var autocompleteTask: Task<Void, Never>?
    @ObservationIgnored private var lastSearchCenter: NearbyCoordinate?

    init() {
        isConfigured = GoogleMapsPlatform.isConfigured
        client = isConfigured ? GMSPlacesClient.shared() : nil
        if !isConfigured {
            errorMessage = "Google Maps and Places aren't configured yet."
        }
    }

    func updateAutocomplete(query: String, origin: NearbyCoordinate?) {
        autocompleteTask?.cancel()
        suggestions = []
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isConfigured, query.count >= 2 else {
            isLoadingSuggestions = false
            return
        }

        autocompleteTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 300_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.fetchAutocomplete(query: query, origin: origin)
        }
    }

    private func fetchAutocomplete(query: String, origin: NearbyCoordinate?) {
        guard let client else { return }
        if sessionToken == nil {
            sessionToken = GMSAutocompleteSessionToken()
        }
        let request = GMSAutocompleteRequest(query: query)
        request.sessionToken = sessionToken
        if let origin {
            let filter = GMSAutocompleteFilter()
            filter.origin = origin.location
            request.filter = filter
        }
        isLoadingSuggestions = true
        errorMessage = nil

        client.fetchAutocompleteSuggestions(from: request, callback: { [weak self] results, error in
            guard let self else { return }
            self.isLoadingSuggestions = false
            if let error {
                self.errorMessage = "Place search failed: \(error.localizedDescription)"
                self.suggestions = []
                return
            }
            self.suggestions = (results ?? []).compactMap { result in
                guard let suggestion = result.placeSuggestion else { return nil }
                return PlacesSuggestion(
                    id: suggestion.placeID,
                    title: suggestion.attributedPrimaryText.string,
                    subtitle: suggestion.attributedSecondaryText?.string ?? ""
                )
            }
        })
    }

    func selectSuggestion(_ suggestion: PlacesSuggestion, origin: NearbyCoordinate?) {
        guard let client else { return }
        isLoadingSuggestions = false
        isLoadingPlaces = true
        suggestions = []
        errorMessage = nil

        let properties: [GMSPlaceProperty] = [
            .name,
            .formattedAddress,
            .coordinate,
            .primaryTypeDisplayName,
            .editorialSummary
        ]
        let request = GMSFetchPlaceRequest(
            placeID: suggestion.id,
            placeProperties: properties.map(\.rawValue),
            sessionToken: sessionToken
        )
        client.fetchPlace(with: request, callback: { [weak self] place, error in
            guard let self else { return }
            self.isLoadingPlaces = false
            self.sessionToken = nil
            if let error {
                self.errorMessage = "Couldn't load this place: \(error.localizedDescription)"
                return
            }
            guard let place else {
                self.errorMessage = "Google Places returned no details for this result."
                return
            }
            let coordinate = NearbyCoordinate(place.coordinate)
            let distance = origin.map { $0.location.distance(from: coordinate.location) }
            let selected = NearbyPlace(
                id: place.placeID ?? suggestion.id,
                name: place.name ?? suggestion.title,
                description: place.editorialSummary ?? place.primaryTypeDisplayName ?? "Place details from Google Maps",
                address: place.formattedAddress,
                coordinate: coordinate,
                distanceMeters: distance
            )
            self.selectedPlace = selected
            self.mapCenter = coordinate
            self.places = [selected]
            self.lastSearchCenter = coordinate
            self.areaNeedsRefresh = false
        })
    }

    func searchNearby(at center: NearbyCoordinate) {
        guard let client else {
            errorMessage = "Add a restricted Google Maps API key to enable nearby place search."
            return
        }
        mapCenter = center
        lastSearchCenter = center
        areaNeedsRefresh = false
        isLoadingPlaces = true
        errorMessage = nil
        selectedPlace = nil

        let restriction = GMSPlaceCircularLocationOption(center.clLocationCoordinate, 5_000)
        let properties: [GMSPlaceProperty] = [
            .name,
            .formattedAddress,
            .coordinate,
            .primaryTypeDisplayName,
            .editorialSummary
        ]
        let request = GMSPlaceSearchNearbyRequest(
            locationRestriction: restriction,
            placeProperties: properties.map(\.rawValue)
        )
        request.includedTypes = ["park", "national_park", "beach"]
        request.maxResultCount = 20

        client.searchNearby(with: request, completion: { [weak self] response, error in
            let failure = error.map { "Nearby search failed: \($0.localizedDescription)" }
            let places = (response?.places ?? []).compactMap { place -> NearbyPlace? in
                let coordinate = NearbyCoordinate(place.coordinate)
                guard CLLocationCoordinate2DIsValid(coordinate.clLocationCoordinate) else { return nil }
                let distance = center.location.distance(from: coordinate.location)
                return NearbyPlace(
                    id: place.placeID ?? "\(coordinate.latitude),\(coordinate.longitude)",
                    name: place.name ?? "Unnamed place",
                    description: place.editorialSummary ?? place.primaryTypeDisplayName ?? "Place details from Google Maps",
                    address: place.formattedAddress,
                    coordinate: coordinate,
                    distanceMeters: distance
                )
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isLoadingPlaces = false
                if let failure {
                    self.errorMessage = failure
                    self.places = []
                    return
                }
                self.places = places
                self.selectedPlace = nil
            }
        })
    }

    func selectPlace(id: String) {
        selectedPlace = places.first { $0.id == id }
    }

    func mapMoved(to center: NearbyCoordinate) {
        mapCenter = center
        guard let lastSearchCenter else { return }
        areaNeedsRefresh = lastSearchCenter.location.distance(from: center.location) > 400
    }

    func refreshMapArea() {
        guard let mapCenter else { return }
        searchNearby(at: mapCenter)
    }
}
