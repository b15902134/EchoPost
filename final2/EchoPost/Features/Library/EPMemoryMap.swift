import SwiftUI
import MapKit

struct EPMemoryMap: View {
    let store: EPStore
    let audio: EPAudio
    @State private var selected: EPCard?
    @Environment(\.dismiss) private var dismiss
    private var mapped: [EPCard] {
        store.cards.filter { !$0.isDemo && $0.latitude != nil && $0.longitude != nil && !$0.isLocked && $0.kind == .memory }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if mapped.isEmpty {
                    ContentUnavailableView(String(localized: "讓回憶，有個位置。", bundle: EPInterfaceLanguage.bundle), systemImage: "map", description: Text(String(localized: "製作明信片時，開啟私人位置紀錄，就能在這裡看見。", bundle: EPInterfaceLanguage.bundle)))
                } else {
                    let places = Dictionary(grouping: mapped.filter { !$0.place.isEmpty }, by: \.place)
                    let cities = Set(mapped.compactMap(\.privateCity))
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            Label(EPInterfaceLanguage.postcardCount(mapped.count), systemImage: "envelope")
                            Spacer()
                            Label(epText("\(cities.count) 座城市", "\(cities.count) cities"), systemImage: "building.2")
                            Spacer()
                            Label(epText("\(places.count) 個地點", "\(places.count) places"), systemImage: "mappin.and.ellipse")
                        }
                        VStack(alignment: .leading) {
                            Label(EPInterfaceLanguage.postcardCount(mapped.count), systemImage: "envelope")
                            Label(epText("\(cities.count) 座城市", "\(cities.count) cities"), systemImage: "building.2")
                            Label(epText("\(places.count) 個地點", "\(places.count) places"), systemImage: "mappin.and.ellipse")
                        }
                    }.font(.subheadline).padding()
                    Map {
                        ForEach(mapped) { card in
                            Annotation(card.displayTitle, coordinate: CLLocationCoordinate2D(latitude: card.latitude ?? 0, longitude: card.longitude ?? 0)) {
                                Button { selected = card } label: {
                                    Image(systemName: "envelope.fill").padding(12).foregroundStyle(EPStyle.paper).background(EPStyle.green, in: Circle())
                                }.accessibilityLabel(card.displayTitle)
                            }
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(mapped) { card in
                                Button { selected = card } label: {
                                    Label(card.place.isEmpty ? card.displayTitle : card.place, systemImage: "mappin")
                                }.buttonStyle(.bordered)
                            }
                        }.padding(.horizontal)
                    }.padding(.top)
                    Text(String(localized: "這些座標只保存在本機，不會包含在分享檔案中。", bundle: EPInterfaceLanguage.bundle)).font(.caption).padding(16)
                }
            }
            .background { EPPaperBackground() }.navigationTitle(String(localized: "回憶地圖", bundle: EPInterfaceLanguage.bundle))
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(String(localized: "完成", bundle: EPInterfaceLanguage.bundle)) { dismiss() } } }
            .sheet(item: $selected) { card in EPDetailView(initial: card, store: store, audio: audio) }
        }
    }
}
