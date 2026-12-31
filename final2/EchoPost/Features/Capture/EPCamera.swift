import SwiftUI
import ImageIO
import UniformTypeIdentifiers
#if os(iOS)
import AVFoundation
#endif

enum EPImages {
    nonisolated static func jpeg(_ data: Data) throws -> Data {
        try jpeg(data, pixels: 1600, limit: 2_000_000)
    }

    nonisolated static func jpeg(_ data: Data, pixels: Int, limit: Int) throws -> Data {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw EPFailure.message(String(localized: "無法讀取照片。", bundle: EPInterfaceLanguage.bundle))
        }
        for quality in [0.84, 0.72, 0.56, 0.4] {
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { break }
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            if CGImageDestinationFinalize(destination), output.length <= limit { return output as Data }
        }
        throw EPFailure.message(String(localized: "照片太大，請選擇另一張。", bundle: EPInterfaceLanguage.bundle))
    }
}

#if os(iOS)
struct EPCameraButton: View {
    @Binding var presented: Bool
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @State private var requesting = false
    @State private var problem: String?
    @State private var showSettings = false

    private var english: Bool { locale.language.languageCode?.identifier == "en" }

    var body: some View {
        Button(String(localized: "拍下現在", bundle: EPInterfaceLanguage.bundle), systemImage: "camera") {
            requesting = true
        }
        .buttonStyle(EPPrimaryButton(filled: false))
        .disabled(requesting)
        .task(id: requesting) {
            guard requesting else { return }
            defer { requesting = false }
            await openCamera()
        }
        .alert(english ? "Camera unavailable" : "無法開啟相機", isPresented: Binding(
            get: { problem != nil }, set: { if !$0 { problem = nil } }
        )) {
            if showSettings {
                Button(english ? "Open Settings" : "開啟設定") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
            Button(english ? "OK" : "好", role: .cancel) {}
        } message: {
            Text(problem ?? "")
        }
    }

    private func openCamera() async {
        showSettings = false
        #if targetEnvironment(simulator)
        problem = english
            ? "Simulator can’t take photos. Choose a photo from the library or run EchoPost on an iPhone or iPad."
            : "模擬器無法拍照。請從相簿選擇照片，或在實體 iPhone、iPad 上使用相機。"
        #else
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard !Task.isCancelled else { return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied:
            showSettings = true
            problem = english ? "Allow camera access for EchoPost in Settings." : "請到設定開啟 EchoPost 的相機權限。"
        case .restricted:
            problem = english ? "Camera access is restricted. Check Screen Time or device management." : "相機使用受限，請檢查螢幕使用時間或裝置管理設定。"
        case .authorized where UIImagePickerController.isSourceTypeAvailable(.camera):
            presented = true
        default:
            problem = english ? "The camera is unavailable. Try again or choose a photo from your library." : "相機暫時無法使用，請稍後再試或從相簿選擇照片。"
        }
        #endif
    }
}

struct EPCamera: UIViewControllerRepresentable {
    let onImage: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) { }
    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: EPCamera
        init(parent: EPCamera) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.9) { parent.onImage(data) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
#endif

