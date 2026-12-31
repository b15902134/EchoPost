import Foundation
import Observation

typealias EPEditorDocument = EPCard
enum EPEditorTool: String, CaseIterable, Identifiable {
    case templates = "模板", add = "新增", color = "色彩", adjust = "調整", layers = "圖層"
    var id: String { rawValue }
    var symbol: String {
        switch self { case .templates: "rectangle.grid.2x2"; case .layers: "square.3.layers.3d"; case .add: "plus"; case .color: "paintpalette"; case .adjust: "slider.horizontal.3" }
    }
}
enum EPEditorSelection: Equatable { case none, photo, background, typography, waveform, layer(String) }
struct EPEditorViewport: Equatable {
    var scale = 1.0
    var x = 0.0
    var y = 0.0
    mutating func zoom(_ value: Double) {
        scale = value.isFinite ? min(2.5, max(0.5, value)) : 1
        if scale <= 1 { x = 0; y = 0 }
    }
    mutating func pan(x: Double, y: Double) {
        self.x = x.isFinite ? min(400,max(-400,x)) : 0
        self.y = y.isFinite ? min(400,max(-400,y)) : 0
    }
    mutating func reset() { self = Self() }
}
@MainActor @Observable
final class EPEditorSession {
    var tool = EPEditorTool.adjust
    var selection = EPEditorSelection.none
    var viewport = EPEditorViewport()
    var hasOpenedStudio = false
    var inspectorVisible = true
    var panning = false

    func inspect(_ object: EPEditorSelection) {
        switch object {
        case .typography: adjustSection = "排版"
        case .waveform: adjustSection = "音波"
        case .photo: adjustSection = "照片"
        case .background: open(.color)
        case .layer(let id): selectedLayer = id
        case .none: break
        }
        if [.typography, .waveform, .photo].contains(object) {
            tool = .adjust
        }
        selection = object
        inspectorVisible = true
        panning = false
    }

    func open(_ next: EPEditorTool) {
        panning = false
        if next == .add { showBack = false }
        if next == .adjust { adjustSection = showBack ? "音波" : "照片" }
        inspectorVisible = true
        tool = next
        if next != .add { selection = .none }
    }
    var showBack = false
    var albumPage = 0
    var adjustSection = "照片"
    var savedAt: Date?
    var saveError: String?
    var saving = false
    private(set) var past: [EPEditorDocument] = []
    private(set) var future: [EPEditorDocument] = []
    private var ignored: EPEditorDocument?
    private var previousWasStructural = false
    private var lastRecord = Date.distantPast

    var selectedLayer: String? {
        get { if case .layer(let id) = selection { id } else { nil } }
        set {
            selection = newValue.map(EPEditorSelection.layer) ?? .none
            if newValue != nil {
                inspectorVisible = true
                tool = .add
                showBack = false
                panning = false
            }
        }
    }
    var saveLabel: String {
        if saveError != nil { return String(localized: "保存失敗", bundle: EPInterfaceLanguage.bundle) }
        if saving { return String(localized: "正在保存…", bundle: EPInterfaceLanguage.bundle) }
        return savedAt == nil ? String(localized: "尚未保存", bundle: EPInterfaceLanguage.bundle) : String(localized: "草稿已保存", bundle: EPInterfaceLanguage.bundle)
    }
    func record(old: EPEditorDocument, new: EPEditorDocument, now: Date = .now) {
        guard old != new else { return }
        let replay = ignored
        ignored = nil
        if new == replay { return }
        // Asynchronous waveform analysis is derived data, not an edit.
        if old.waveform != new.waveform {
            var comparison = old
            comparison.waveform = new.waveform
            if comparison == new { return }
        }
        let structural = old.albumPhotos != new.albumPhotos || old.usePhotoStamp != new.usePhotoStamp ||
            (old.unlockAt == nil) != (new.unlockAt == nil) ||
            old.template != new.template || old.imageFile != new.imageFile || old.audioFile != new.audioFile ||
            old.cardDesign.studioOptions.layers.map(\.id) != new.cardDesign.studioOptions.layers.map(\.id)
        defer { previousWasStructural = structural }
        if structural || previousWasStructural || !future.isEmpty || now.timeIntervalSince(lastRecord) > 0.35 || past.isEmpty {
            past.append(old)
            if past.count > 60 { past.removeFirst() }
        }
        lastRecord = now
        future.removeAll()
    }
    func undo(current: EPEditorDocument) -> EPEditorDocument? {
        guard let previous = past.popLast() else { return nil }
        future.append(current); ignored = previous; lastRecord = .distantPast
        selectedLayer = nil
        return previous
    }
    func redo(current: EPEditorDocument) -> EPEditorDocument? {
        guard let next = future.popLast() else { return nil }
        past.append(current); ignored = next; lastRecord = .distantPast
        selectedLayer = nil
        return next
    }
}
