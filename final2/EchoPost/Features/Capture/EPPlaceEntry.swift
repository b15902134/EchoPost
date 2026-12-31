import SwiftUI
import MapKit
struct EPPlaceEntry: View {
    @Binding var place: String
    let select: (CLLocationCoordinate2D) -> Void
    @State private var results: [MKMapItem] = []
    @State private var search: MKLocalSearch?
    @State private var message: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "明信片地點", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            HStack {
                TextField(String(localized: "輸入地名或地址", bundle: EPInterfaceLanguage.bundle), text: $place)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit { searchPlaces() }
                Button(String(localized: "搜尋", bundle: EPInterfaceLanguage.bundle), systemImage: "magnifyingglass") { searchPlaces() }
                    .buttonStyle(.bordered)
                    .disabled(place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || search != nil)
            }
            Text(String(localized: "只填文字也可以。選取搜尋結果會在私人地圖標記位置，無需開啟 GPS。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
            if search != nil { ProgressView(String(localized: "正在搜尋地點…", bundle: EPInterfaceLanguage.bundle)) }
            if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
            ForEach(results, id: \.self) { item in
                Button {
                    if let name = item.name, !name.isEmpty { place = name }
                    if #available(iOS 26.0, macOS 26.0, *) {
                        select(item.location.coordinate)
                    } else {
                        select(item.placemark.coordinate)
                    }
                    clearSearch()
                } label: {
                    HStack {
                        Image(systemName: "mappin.circle")
                        VStack(alignment: .leading) {
                            Text(item.name ?? place).font(.subheadline.bold())
                            if #available(iOS 26.0, macOS 26.0, *) {
                                Text(item.address?.fullAddress ?? "").font(.caption)
                            } else {
                                Text(item.placemark.title ?? "").font(.caption)
                            }
                        }
                        Spacer()
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
                Divider()
            }
        }
        .onChange(of: place) { _, _ in clearSearch() }
        .onDisappear { clearSearch() }
    }

    private func clearSearch() {
        search?.cancel()
        search = nil
        results = []
        message = nil
    }

    private func searchPlaces() {
        let query = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        focused = false
        clearSearch()
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        let active = MKLocalSearch(request: request)
        search = active
        Task {
            do {
                let response = try await active.start()
                guard search === active else { return }
                results = Array(response.mapItems.prefix(6))
                if results.isEmpty { message = String(localized: "找不到符合的地點，已保留輸入的文字。", bundle: EPInterfaceLanguage.bundle) }
            } catch {
                guard search === active else { return }
                message = String(localized: "目前無法搜尋地圖，仍可使用輸入的文字。", bundle: EPInterfaceLanguage.bundle)
            }
            search = nil
        }
    }
}

struct EPRecordedLocation: View {
    let latitude: Double
    let longitude: Double
    @Binding var place: String
    @Binding var city: String?

    var body: some View {
        let point = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let region = MKCoordinateRegion(center: point, latitudinalMeters: 1200, longitudinalMeters: 1200)
        VStack(alignment: .leading, spacing: 8) {
            Map(initialPosition: .region(region), interactionModes: []) {
                Marker(String(localized: "私人位置", bundle: EPInterfaceLanguage.bundle), coordinate: point)
            }
            .frame(height: 165)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .id([latitude, longitude])
            if let city, city != place {
                Button(String(localized: "將「\(city)」填入明信片地點", bundle: EPInterfaceLanguage.bundle)) { place = city }
            }
        }
        .task(id: [latitude, longitude]) {
            let location = CLLocation(latitude: latitude, longitude: longitude)
            if #available(iOS 26.0, macOS 26.0, *) {
                guard let request = MKReverseGeocodingRequest(location: location) else { return }
                let items = try? await request.mapItems
                guard !Task.isCancelled else { return }
                city = items?.first?.addressRepresentations?.cityName
            } else {
                let places = try? await CLGeocoder().reverseGeocodeLocation(location)
                guard !Task.isCancelled else { return }
                city = places?.first?.locality
            }
        }
    }
}

struct EPPrivateLocationPicker: View {
    let save: (CLLocationCoordinate2D) -> Void
    @State private var position: MapCameraPosition
    @State private var center: CLLocationCoordinate2D
    @Environment(\.dismiss) private var dismiss

    init(latitude: Double?, longitude: Double?, save: @escaping (CLLocationCoordinate2D) -> Void) {
        self.save = save
        let initial = CLLocationCoordinate2D(latitude: latitude ?? 23.7, longitude: longitude ?? 120.95)
        let span = latitude == nil ? 4.5 : 0.012
        _center = State(initialValue: initial)
        _position = State(initialValue: .region(MKCoordinateRegion(
            center: initial, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text(String(localized: "拖曳或縮放地圖，將紅色標記對準想記錄的位置。", bundle: EPInterfaceLanguage.bundle))
                    .font(.callout).padding(.horizontal)
                Map(position: $position, interactionModes: [.pan, .zoom]) {}
                    .onMapCameraChange(frequency: .continuous) { context in
                        center = context.region.center
                    }
                    .overlay {
                        Image(systemName: "mappin.circle.fill")
                            .font(.largeTitle).symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .red).shadow(radius: 2)
                            .allowsHitTesting(false)
                    }
                Text("\(center.latitude.formatted(.number.precision(.fractionLength(5)))), \(center.longitude.formatted(.number.precision(.fractionLength(5))))")
                    .font(.caption.monospacedDigit()).padding(.bottom)
            }
            .navigationTitle(String(localized: "選擇私人位置", bundle: EPInterfaceLanguage.bundle))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(String(localized: "取消", bundle: EPInterfaceLanguage.bundle)) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "使用此位置", bundle: EPInterfaceLanguage.bundle)) {
                        save(center)
                        dismiss()
                    }
                }
            }
        }
    }
}
