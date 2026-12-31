import Foundation
import CoreLocation
import MapKit
import Observation

@MainActor @Observable
final class EPLocation: NSObject, CLLocationManagerDelegate {
    var coordinate: CLLocationCoordinate2D?
    var error: String?
    var locating = false
    private let manager = CLLocationManager()
    private var serviceCheck: Task<Void, Never>?
    private var timeout: Task<Void, Never>?
    private var authorizationTimeout: Task<Void, Never>?
    var waitingForPermission = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    var denied = false

    func locate() {
        stop()
        coordinate = nil
        error = nil
        denied = false
        locating = true
        if manager.authorizationStatus == .notDetermined {
            waitingForPermission = true
            manager.requestWhenInUseAuthorization()
            authorizationTimeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(30)) } catch { return }
                guard let self, self.waitingForPermission else { return }
                self.stop()
                self.error = String(localized: "尚未取得定位權限，請確認系統設定或在地圖上選點。", bundle: EPInterfaceLanguage.bundle)
                self.denied = true
            }
        } else {
            requestIfAuthorized()
        }
    }

    private func stop() {
        serviceCheck?.cancel()
        serviceCheck = nil
        authorizationTimeout?.cancel()
        authorizationTimeout = nil
        waitingForPermission = false
        timeout?.cancel()
        timeout = nil
        locating = false
        manager.stopUpdatingLocation()
    }

    func cancel() {
        stop()
        coordinate = nil
        error = nil
        denied = false
    }

    private func requestIfAuthorized() {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            waitingForPermission = false
            authorizationTimeout?.cancel()
            authorizationTimeout = nil
            guard timeout == nil else { return }
            if let fix = manager.location, (0...100).contains(fix.horizontalAccuracy),
               abs(fix.timestamp.timeIntervalSinceNow) < 15,
               CLLocationCoordinate2DIsValid(fix.coordinate) {
                stop()
                coordinate = fix.coordinate
                error = nil
                return
            }
            manager.startUpdatingLocation()
            timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(30)) } catch { return }
                self?.stop()
                self?.error = Self.signalError
            }
        case .notDetermined:
            break
        case .restricted:
            stop()
            error = String(localized: "此裝置限制了定位權限，請檢查螢幕使用時間或裝置管理設定，或在地圖上選點。", bundle: EPInterfaceLanguage.bundle)
        default:
            explainDenial()
        }
    }

    private func explainDenial() {
        stop()
        denied = true
        error = String(localized: "正在確認定位服務狀態…", bundle: EPInterfaceLanguage.bundle)
        serviceCheck = Task { [weak self] in
            let enabled = await Task.detached {
                CLLocationManager.locationServicesEnabled()
            }.value
            guard !Task.isCancelled, let self, self.denied else { return }
            self.error = enabled
                ? String(localized: "請在設定中將 EchoPost 的位置權限改為「使用 App 期間」。", bundle: EPInterfaceLanguage.bundle)
                : String(localized: "裝置定位服務已關閉。請到「設定 → 隱私權與安全性 → 定位服務」開啟。", bundle: EPInterfaceLanguage.bundle)
        }
    }

    private static var signalError: String {
        #if targetEnvironment(simulator)
        String(localized: "模擬器未提供位置。請在 Simulator 的 Features → Location 選擇模擬位置，再點重新定位。", bundle: EPInterfaceLanguage.bundle)
        #else
        String(localized: "未收到定位訊號，請確認定位服務已開啟，或在地圖上選點。", bundle: EPInterfaceLanguage.bundle)
        #endif
    }

    func resumeIfNeeded() {
        if waitingForPermission || denied {
            locationManagerDidChangeAuthorization(manager)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus != .notDetermined else { return }
        if locating || denied {
            locating = true
            denied = false
            error = nil
            requestIfAuthorized()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard locating else { return }
        guard let fix = locations.filter({
            $0.horizontalAccuracy >= 0 && abs($0.timestamp.timeIntervalSinceNow) < 60 &&
                CLLocationCoordinate2DIsValid($0.coordinate)
        }).min(by: { $0.horizontalAccuracy < $1.horizontalAccuracy }) else { return }
        stop()
        coordinate = fix.coordinate
        error = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        guard locating else { return }
        switch (error as? CLError)?.code {
        case .locationUnknown:
            return
        case .denied:
            explainDenial()
        case .network:
            stop()
            self.error = String(localized: "定位服務連線失敗，請確認網路後重新定位，或在地圖上選點。", bundle: EPInterfaceLanguage.bundle)
        default:
            stop()
            self.error = Self.signalError
        }
    }
}
