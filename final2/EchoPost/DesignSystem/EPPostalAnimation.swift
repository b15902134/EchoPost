import SwiftUI
import AVFoundation

@MainActor
enum EPPaperSound {
    static func play() {
        guard !UserDefaults.standard.bool(forKey: "EchoPost.mutePostalSound") else { return }
        Task { await EPAVAudioBackend.shared.playPostalSound() }
    }


}

struct EPPostalRitual: View {
    let card: EPCard
    @State private var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 4).fill(EPStyle.card)
                    .overlay(Text("SOUND POSTCARD").font(.caption.monospaced()).foregroundStyle(EPStyle.green))
                    .frame(width: 190, height: 110)
                    .offset(y: phase < 1 ? -65 : 5)
                    .rotationEffect(.degrees(phase < 1 ? -7 : 0))
                    .opacity(phase < 2 ? 1 : 0)
                EPEnvelope(sender: card.sender, style: card.cardDesign.studioOptions.envelope, postmark: card.cardDesign.studioOptions.postmark)
                    .scaleEffect(phase >= 4 ? 0.65 : 1)
                    .offset(y: phase >= 4 ? 115 : 25)
                    .opacity(phase >= 4 ? 0 : 1)
                EPStamp(motif: card.cardDesign.stamp, tint: card.cardDesign.palette.accent)
                    .scaleEffect(phase < 2 ? 1.5 : 1)
                    .opacity(phase >= 2 ? 1 : 0)
                    .offset(x: 105, y: -50)
                EPVariantPostmark(kind: card.cardDesign.studioOptions.postmark)
                    .foregroundStyle(EPStyle.rust)
                    .scaleEffect(phase < 3 ? 1.6 : 1)
                    .opacity(phase >= 3 ? 0.8 : 0)
                    .offset(x: 65, y: -35)
                if phase >= 4 {
                    VStack(spacing: 13) {
                        RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.35)).frame(width: 100, height: 7)
                        Text("ECHOPOST").font(.caption.monospaced()).tracking(3)
                        Image(systemName: "envelope").font(.title2)
                    }
                    .foregroundStyle(EPStyle.paper).padding(24)
                    .background(EPStyle.green, in: UnevenRoundedRectangle(topLeadingRadius: 35, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 35))
                    .offset(y: 40).transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }.frame(height: 285).clipped()
            Text([epText("把這一刻放進信封", "Enclosing this moment"), epText("封好想念", "Sealing the envelope"), epText("貼上郵票", "Adding a stamp"), epText("蓋上今日郵戳", "Postmarking"), epText("心意已投入聲音郵筒", "Postcard deposited")][phase])
                .font(.system(.caption, design: .serif)).foregroundStyle(EPStyle.muted)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: reduceMotion ? 0 : phase)
        .task {
            if reduceMotion { phase = 0; return }
            for value in 1...4 {
                do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.35)) { phase = value }
                if value == 2 || value == 3 { EPPaperSound.play() }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "明信片已保存，封裝與郵戳動畫", bundle: EPInterfaceLanguage.bundle))
    }
}

struct EPDigitalPostcard: View {
    let card: EPCard
    let imageURL: URL?
    @Binding var back: Bool
    @Binding var page: Int
    var audio: EPAudio? = nil
    var audioURL: URL? = nil
    private var count: Int { (card.albumPhotos?.count ?? 0) + 1 }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(back ? String(localized: "明信片背面", bundle: EPInterfaceLanguage.bundle) : String(localized: "明信片正面", bundle: EPInterfaceLanguage.bundle)).font(.headline)
                Spacer()
                Button(back ? String(localized: "翻回正面", bundle: EPInterfaceLanguage.bundle) : card.audioFile == nil ? String(localized: "翻到背面", bundle: EPInterfaceLanguage.bundle) : String(localized: "翻面聽聲音", bundle: EPInterfaceLanguage.bundle), systemImage: "arrow.triangle.2.circlepath") {
                    back.toggle()
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("flipPostcard")
            }
            EPPostcardSides(card: card, back: back, audio: audio, audioURL: audioURL) {
                EPPostcardFront(card: card, imageURL: imageURL)
                    .environment(\.epAlbumPage, $page)
            }
            if count > 1 {
                HStack {
                    Button(String(localized: "上一張照片", bundle: EPInterfaceLanguage.bundle), systemImage: "chevron.left") { page = max(0, page - 1) }
                        .disabled(page <= 0)
                    Spacer()
                    Text(String(localized: "照片 \(page + 1) / \(count) · 左右滑動換照片", bundle: EPInterfaceLanguage.bundle))
                        .font(.caption.monospacedDigit())
                    Spacer()
                    Button(String(localized: "下一張照片", bundle: EPInterfaceLanguage.bundle), systemImage: "chevron.right") { page = min(count - 1, page + 1) }
                        .disabled(page >= count - 1)
                }.labelStyle(.iconOnly).buttonStyle(.bordered)
                .opacity(back ? 0 : 1).allowsHitTesting(!back).accessibilityHidden(back)
            }
        }
        .onChange(of: count, initial: true) { _, value in page = min(max(0, page), value - 1) }
    }
}

extension EnvironmentValues {
    @Entry var epAlbumPage: Binding<Int>? = nil
}

// Only the image inside the frame pages. The postcard and its design layers stay in place.
struct EPPostcardPhoto: View {
    let card: EPCard
    let imageURL: URL?
    @Environment(\.epAlbumPage) private var page

    var body: some View {
        if let page, let photos = card.albumPhotos, !photos.isEmpty {
            #if os(iOS)
            TabView(selection: page) {
                photo(card.cardDesign).tag(0)
                ForEach(1..<(photos.count + 1), id: \.self) { index in
                    photo(card.displayingPhoto(index).cardDesign)
                        .environment(\.epExportPhoto, EPExportPhoto.albumImage(photos[index - 1]))
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            #else
            let index = min(photos.count, max(0, page.wrappedValue))
            photo(card.displayingPhoto(index).cardDesign)
                .environment(\.epExportPhoto, index == 0 ? nil : EPExportPhoto.albumImage(photos[index - 1]))
                .gesture(DragGesture(minimumDistance: 20).onEnded { drag in
                    guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    page.wrappedValue = min(photos.count, max(0, index + (drag.translation.width < 0 ? 1 : -1)))
                })
            #endif
        } else {
            photo(card.cardDesign)
        }
    }

    private func photo(_ design: EPCardDesign) -> some View {
        EPPhoto(url: imageURL, template: card.template, zoom: design.photoZoom ?? 1,
                focalX: design.photoX, focalY: design.photoY, allowsArtwork: card.isDemo)
            .overlay {
                if let warmth = design.studioOptions.warmth, warmth != 0 {
                    (warmth > 0 ? Color.orange : Color.blue).opacity(abs(warmth) * 0.18).allowsHitTesting(false)
                }
            }
    }
}

extension EPExportPhoto {
    static func albumImage(_ data: Data) -> EPExportPhoto? {
        #if os(iOS)
        guard let photo = UIImage(data: data) else { return nil }
        let image = Image(uiImage: photo)
        #else
        guard let photo = NSImage(data: data) else { return nil }
        let image = Image(nsImage: photo)
        #endif
        return EPExportPhoto(image: image, aspect: photo.size.width / max(1, photo.size.height))
    }
}
