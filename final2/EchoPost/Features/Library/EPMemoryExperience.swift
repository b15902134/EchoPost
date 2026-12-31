import MapKit
import SwiftUI

#if os(iOS)
    import SceneKit

    private enum EPMemoryMode: Int, CaseIterable {
        case annual, calendar, records, radio, globe, room
        var title: String {
            switch self {
            case .annual: epText("聲音年鑑", "Yearbook")
            case .calendar: epText("聲音日曆", "Calendar")
            case .records: epText("收藏唱片機", "Turntable")
            case .radio: epText("回憶電台", "Radio")
            case .globe: epText("回憶地球儀", "Globe")
            case .room: epText("收藏展間", "Gallery room")
            }
        }
    }

    struct EPMemoryExperience: View {
        let store: EPStore
        let audio: EPAudio
        let open: (EPCard) -> Void
        @State private var mode = EPMemoryMode.annual
        @State private var date = Date()
        @State private var year: Int?
        @State private var wall = 0
        @State private var queue: [String] = []
        @State private var current: String?
        @State private var selected: String?
        @State private var camera = MapCameraPosition.camera(
            MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: 23, longitude: 121), distance: 30_000_000))
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var cards: [EPCard] {
            store.cards.filter {
                !$0.isDemo && !$0.isLocked && !$0.needsMediaDownload && [.memory, .capsule].contains($0.kind)
            }
            .sorted { $0.createdAt > $1.createdAt }
        }

        private func play(_ item: EPCard) {
            guard let url = store.fileURL(item.audioFile), !audio.preparingPlayback else { return }
            current = item.id
            audio.play(url)
        }

        private func next(_ items: [EPCard]) {
            guard !items.isEmpty, !audio.preparingPlayback else { return }
            if mode == .records, let index = items.firstIndex(where: { $0.id == current }) {
                let item = items[(index + 1) % items.count]
                if item.id == current { audio.stopPlayback() }
                play(item)
                return
            }
            if queue.isEmpty {
                queue = items.map(\.id).shuffled()
                if queue.count > 1 && queue.last == current { queue.swapAt(0, queue.count - 1) }
            }
            while let id = queue.popLast() {
                if let item = items.first(where: { $0.id == id }) {
                    if item.id == current { audio.stopPlayback() }
                    play(item)
                    break
                }
            }
        }

        var body: some View {
            let all = cards
            let calendar = Calendar.current
            let years = Set(all.map { calendar.component(.year, from: $0.createdAt) }).sorted(by: >)
            let chosen = year ?? years.first ?? calendar.component(.year, from: date)
            let playable = all.filter { $0.audioFile != nil }
            let located = all.filter { item in
                guard let lat = item.latitude, let lon = item.longitude else { return false }
                return CLLocationCoordinate2DIsValid(.init(latitude: lat, longitude: lon))
            }
            List {
                Picker(epText("探索方式", "Explore"), selection: $mode) {
                    ForEach(EPMemoryMode.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                switch mode {
                case .annual:
                    let entries = all.filter { calendar.component(.year, from: $0.createdAt) == chosen }
                    if !years.isEmpty {
                        Picker(epText("年份", "Year"), selection: Binding(get: { chosen }, set: { year = $0 })) {
                            ForEach(years, id: \.self) { Text(String($0)).tag($0) }
                        }
                    }
                    if let cover = entries.first(where: { $0.favorite }) ?? entries.first {
                        let places = Set(entries.map(\.place).filter { !$0.isEmpty }).count
                        VStack(alignment: .leading, spacing: 14) {
                            Text("ECHOPOST   /   \(String(chosen))").font(.caption.monospaced().bold()).tracking(2)
                                .foregroundStyle(Color(red: 0.94, green: 0.8, blue: 0.57))
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 7) {
                                    Text(EPInterfaceLanguage.postcardCount(entries.count)).font(.title2.bold())
                                    Label(
                                        EPTime.string(entries.reduce(0) { $0 + $1.duration }), systemImage: "waveform"
                                    ).monospacedDigit()
                                    Label(
                                        epText("\(places) 個地點", "\(places) places"), systemImage: "mappin.and.ellipse")
                                }
                                Spacer(minLength: 0)
                                EPYearThumbnail(item: cover, url: store.fileURL(cover.imageFile)).frame(
                                    width: 96, height: 108
                                ).rotationEffect(.degrees(5))
                            }
                            if let sample = entries.first(where: { !$0.waveform.isEmpty }) {
                                EPArtWave(samples: sample.waveform, style: .bars, color: .white).frame(height: 26)
                            }
                        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                            .foregroundStyle(.white)
                            .background(Color(red: 0.08, green: 0.22, blue: 0.19)).listRowInsets(EdgeInsets())
                    }
                    ForEach(1...12, id: \.self) { month in
                        let batch = entries.filter { calendar.component(.month, from: $0.createdAt) == month }
                        if let first = batch.first {
                            Section(first.createdAt.formatted(.dateTime.month(.wide))) { rows(batch) }
                        }
                    }
                case .calendar:
                    DatePicker(epText("日期", "Date"), selection: $date, displayedComponents: .date).datePickerStyle(
                        .graphical)
                    rows(all.filter { calendar.isDate($0.createdAt, inSameDayAs: date) })
                case .records, .radio:
                    if let item = playable.first(where: { $0.id == current }) ?? playable.first {
                        VStack(spacing: 12) {
                            TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion || !audio.playing)) {
                                time in
                                ZStack {
                                    Circle().fill(Color.black)
                                    EPArtWave(samples: item.waveform, style: .vinyl, color: .white).padding(6)
                                    Circle().fill(EPStyle.rust).scaleEffect(0.38)
                                    Circle().fill(Color.white).scaleEffect(0.05)
                                }
                                .rotationEffect(
                                    .degrees(
                                        reduceMotion
                                            ? 0
                                            : time.date.timeIntervalSinceReferenceDate.truncatingRemainder(
                                                dividingBy: 4) * 90))
                            }.frame(width: 200, height: 200).accessibilityHidden(true)
                            Text(item.displayTitle).font(.headline)
                            ProgressView(value: current == item.id ? audio.progress : 0)
                            HStack {
                                Button(audio.playing ? epText("暫停", "Pause") : epText("播放", "Play")) {
                                    if current == nil && mode == .radio { next(playable) } else { play(item) }
                                }
                                Button(epText("下一首", "Next")) { next(playable) }
                            }.buttonStyle(.bordered).disabled(audio.preparingPlayback)
                        }.frame(maxWidth: .infinity)
                    }
                    rows(playable)
                case .globe:
                    if !located.isEmpty {
                        if selected != nil {
                            Button(epText("顯示所有地點", "All locations")) { selected = nil }
                        }
                        Map(position: $camera, selection: $selected) {
                            ForEach(located) { item in
                                if let lat = item.latitude, let lon = item.longitude {
                                    Marker(item.displayTitle, coordinate: .init(latitude: lat, longitude: lon)).tag(
                                        item.id)
                                }
                            }
                        }.mapStyle(.imagery(elevation: .realistic)).frame(height: 350)
                    }
                    rows(located.filter { selected == nil || $0.id == selected })
                case .room:
                    let lastWall = max(0, (all.count - 1) / 8)
                    let page = min(wall, lastWall)
                    let exhibits = Array(all.dropFirst(page * 8).prefix(8))
                    if lastWall > 0 {
                        HStack {
                            Button(epText("上一面", "Previous")) { wall = page - 1 }.disabled(page == 0)
                            Spacer()
                            Text("\(page+1) / \(lastWall+1)").monospacedDigit()
                            Spacer()
                            Button(epText("下一面", "Next")) { wall = page + 1 }.disabled(page == lastWall)
                        }.buttonStyle(.bordered)
                    }
                    if !exhibits.isEmpty {
                        EPGalleryRoom(items: exhibits, store: store).frame(height: 360).clipShape(
                            RoundedRectangle(cornerRadius: 12))
                    }
                    rows(exhibits)
                }
                if all.isEmpty && mode == .annual { empty }
            }
            .navigationTitle(mode.title)
            .onChange(of: mode) { _, _ in
                stop()
                selected = nil
            }
            .onChange(of: audio.playing) { previous, playing in
                if previous && !playing && mode == .radio && audio.progress >= 0.999 && current != nil {
                    next(playable)
                }
            }
            .onDisappear { stop() }
        }

        private func stop() {
            if current != nil {
                current = nil
                audio.stopPlayback()
            }
            queue.removeAll()
        }

        private var empty: some View {
            ContentUnavailableView(epText("沒有符合的收藏", "No matching postcards"), systemImage: "tray")
        }

        @ViewBuilder private func rows(_ items: [EPCard]) -> some View {
            if items.isEmpty { empty }
            ForEach(items) { item in
                HStack {
                    Button {
                        if mode == .records || mode == .radio { play(item) } else { open(item) }
                    } label: {
                        HStack {
                            EPYearThumbnail(item: item, url: store.fileURL(item.imageFile)).frame(width: 66, height: 76)
                            VStack(alignment: .leading) {
                                Text(item.displayTitle).font(.headline)
                                Text(item.createdAt.formatted(date: .abbreviated, time: .omitted) + " " + item.place)
                                    .font(.caption)
                                if mode == .annual { Text(item.message).lineLimit(2).font(.callout) }
                            }
                        }
                    }.buttonStyle(.plain)
                    Spacer()
                    if item.audioFile != nil {
                        Button {
                            play(item)
                        } label: {
                            Image(systemName: current == item.id && audio.playing ? "pause.circle" : "play.circle")
                                .frame(width: 44, height: 44)
                        }.buttonStyle(.borderless).accessibilityLabel(epText("播放或暫停", "Play or pause"))
                    }
                }
            }
        }
    }

    private struct EPYearThumbnail: View {
        let item: EPCard
        let url: URL?
        @State private var image: Image?
        var body: some View {
            ZStack {
                if let image { image.resizable().scaledToFit() } else { ProgressView().controlSize(.small) }
            }
            .accessibilityHidden(true)
            .task(id: EPThumbnailCache.key(card: item, imageURL: url)) {
                let result = await EPThumbnailCache.image(card: item, imageURL: url)
                if !Task.isCancelled { image = result }
            }
        }
    }

    private struct EPGalleryRoom: UIViewRepresentable {
        let items: [EPCard]
        let store: EPStore

        func makeUIView(context: Context) -> SCNView {
            let view = SCNView()
            view.allowsCameraControl = true
            view.autoenablesDefaultLighting = true
            return view
        }

        func updateUIView(_ view: SCNView, context: Context) {
            let key = items.map {
                $0.id + String($0.cardDesign.studioOptions.layers.count) + $0.displayTitle + ($0.imageFile ?? "")
                    + $0.template.rawValue
            }.joined(separator: ",")
            guard view.scene?.rootNode.name != key else { return }
            let scene = SCNScene()
            scene.rootNode.name = key
            scene.background.contents = UIColor(white: 0.92, alpha: 1)
            func box(_ size: SCNVector3, _ point: SCNVector3, _ color: UIColor) -> SCNNode {
                let mesh = SCNBox(
                    width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.01)
                mesh.firstMaterial?.diffuse.contents = color
                let node = SCNNode(geometry: mesh)
                node.position = point
                scene.rootNode.addChildNode(node)
                return node
            }
            _ = box(.init(13, 7, 0.2), .init(0, 1, -3), .systemGray5)
            _ = box(.init(14, 0.2, 10), .init(0, -2.5, 1), .brown)
            for (i, item) in items.enumerated() {
                let x = Float(i % 4) * 2.85 - 4.275
                let y: Float = i < 4 ? 2.35 : -0.55
                guard
                    let file = try? EPCardImageDocument(
                        card: item, imageURL: store.fileURL(item.imageFile), back: false, forWeb: true),
                    let preview = UIImage(data: file.data)
                else { continue }
                let scale = min(2.55 / preview.size.width, 2.45 / preview.size.height)
                let w = Float(preview.size.width * scale)
                let h = Float(preview.size.height * scale)
                _ = box(.init(w + 0.12, h + 0.12, 0.12), .init(x, y, -2.8), .darkGray)
                let node = box(.init(w, h, 0.05), .init(x, y, -2.7), .white)
                node.geometry?.firstMaterial?.diffuse.contents = preview
            }
            let camera = SCNNode()
            camera.camera = SCNCamera()
            camera.camera?.projectionDirection = .horizontal
            camera.position = SCNVector3(0, 1, 9)
            scene.rootNode.addChildNode(camera)
            view.scene = scene
            view.pointOfView = camera
        }
    }
#endif
