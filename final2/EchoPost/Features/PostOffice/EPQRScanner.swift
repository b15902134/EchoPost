import SwiftUI
import PhotosUI
import Vision
#if os(iOS)
import VisionKit
import AVFoundation
#endif

struct EPQRScanner: View {
    let scanned: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var photo: PhotosPickerItem?
    @State private var notice: String?
    @State private var cameraReady = false
    @State private var processing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Text(String(localized: "掃描明信片編號", bundle: EPInterfaceLanguage.bundle)).font(.system(.title2, design: .serif))
                    Text(String(localized: "只接受 EchoPost 編號；辨識後先回到領取頁確認。", bundle: EPInterfaceLanguage.bundle))
                        .font(.callout).foregroundStyle(EPStyle.muted)
                    #if os(iOS)
                    if cameraReady && DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                        EPLiveQRScanner(found: accept, failed: { notice = $0 })
                            .frame(height: 330).clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityLabel(String(localized: "將明信片 QR Code 放入鏡頭", bundle: EPInterfaceLanguage.bundle))
                    } else {
                        EPBrandIllustration(chapter: 1)
                        Button(String(localized: "開啟相機掃描", bundle: EPInterfaceLanguage.bundle), systemImage: "camera") {
                            Task {
                                guard DataScannerViewController.isSupported else {
                                    notice = String(localized: "此裝置不支援即時掃描，請選擇 QR 圖片或手動輸入。", bundle: EPInterfaceLanguage.bundle)
                                    return
                                }
                                let permitted = await AVCaptureDevice.requestAccess(for: .video)
                                cameraReady = permitted
                                if !permitted { notice = String(localized: "相機未獲授權。可選擇 QR 圖片，或回到領取頁手動輸入。", bundle: EPInterfaceLanguage.bundle) }
                            }
                        }.buttonStyle(EPPrimaryButton())
                    }
                    #endif
                    PhotosPicker(selection: $photo, matching: .images) {
                        Label(String(localized: "從圖片讀取 QR Code", bundle: EPInterfaceLanguage.bundle), systemImage: "photo")
                    }.buttonStyle(EPPrimaryButton(filled: false)).disabled(processing)
                    if processing { ProgressView(String(localized: "正在辨識…", bundle: EPInterfaceLanguage.bundle)) }
                    if let notice { Text(notice).font(.callout).foregroundStyle(EPStyle.muted) }
                    Button(String(localized: "返回手動輸入", bundle: EPInterfaceLanguage.bundle)) { dismiss() }.padding(.vertical, 10)
                }.padding(26).frame(maxWidth: 560).frame(maxWidth: .infinity)
            }.background(EPStyle.paper)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(localized: "關閉", bundle: EPInterfaceLanguage.bundle)) { dismiss() } } }
                .onChange(of: photo) { _, item in
                    Task {
                        processing = true
                        defer { processing = false }
                        do {
                            guard let data = try await item?.loadTransferable(type: Data.self) else { return }
                            guard data.count <= 20_000_000 else { throw EPFailure.message(String(localized: "圖片太大，請裁成 QR Code 區域再試。", bundle: EPInterfaceLanguage.bundle)) }
                            let values = try await Task.detached {
                                let request = VNDetectBarcodesRequest()
                                request.symbologies = [.qr]
                                try VNImageRequestHandler(data: data).perform([request])
                                return request.results?.compactMap(\.payloadStringValue) ?? []
                            }.value
                            guard let code = values.compactMap(EPCode.scannedCode).first else {
                                notice = String(localized: "圖片中沒有可用的 EchoPost 編號。", bundle: EPInterfaceLanguage.bundle)
                                return
                            }
                            accept(code)
                        } catch { notice = String(localized: "辨識未完成：\(error.localizedDescription)", bundle: EPInterfaceLanguage.bundle) }
                    }
                }
        }.tint(EPStyle.green).foregroundStyle(EPStyle.ink)
    }

    private func accept(_ payload: String) {
        guard let value = EPCode.scannedCode(payload) else {
            notice = String(localized: "這不是 EchoPost 領取編號，請掃描寄件人的明信片 QR Code。", bundle: EPInterfaceLanguage.bundle)
            return
        }
        scanned(value)
        dismiss()
    }
}

#if os(iOS)
private struct EPLiveQRScanner: UIViewControllerRepresentable {
    let found: (String) -> Void
    let failed: (String) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(found: found, failed: failed) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced, recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false, isPinchToZoomEnabled: true,
            isGuidanceEnabled: true, isHighlightingEnabled: true)
        controller.delegate = context.coordinator
        do { try controller.startScanning() } catch { failed(error.localizedDescription) }
        return controller
    }
    func updateUIViewController(_ controller: DataScannerViewController, context: Context) { }
    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Coordinator) { controller.stopScanning() }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let found: (String) -> Void
        let failed: (String) -> Void
        private var delivered = false
        init(found: @escaping (String) -> Void, failed: @escaping (String) -> Void) { self.found = found; self.failed = failed }
        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                guard !delivered, case .barcode(let barcode) = item,
                      let value = barcode.payloadStringValue, EPCode.scannedCode(value) != nil else { continue }
                delivered = true
                dataScanner.stopScanning()
                found(value)
            }
        }
        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            failed(String(localized: "相機掃描暫時不可用，請改從圖片辨識或手動輸入。", bundle: EPInterfaceLanguage.bundle))
        }
    }
}
#endif
