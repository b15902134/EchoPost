import SwiftUI

struct EPRecordingPanel: View {
    let phase: EPRecordingPhase
    let duration: Double
    let samples: [Double]
    let inputLevel: Double
    let inputName: String
    let hint: String?
    var guided = false
    var errorMessage: String? = nil
    let record: () -> Void
    let stop: () -> Void
    let cancel: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var timeText: String {
        EPTime.string(phase == .ready ? duration.rounded() : duration)
    }

    private var buttonTitle: String {
        switch phase {
        case .preparing: String(localized: "取消準備", bundle: EPInterfaceLanguage.bundle)
        case .recording: String(localized: "停止錄音", bundle: EPInterfaceLanguage.bundle)
        case .finishing: String(localized: "正在驗證錄音", bundle: EPInterfaceLanguage.bundle)
        case .ready: String(localized: "重新錄音", bundle: EPInterfaceLanguage.bundle)
        case .failed: String(localized: "重試錄音", bundle: EPInterfaceLanguage.bundle)
        case .idle: String(localized: "開始錄音", bundle: EPInterfaceLanguage.bundle)
        }
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                if !dynamicTypeSize.isAccessibilitySize {
                    Text("SOUND / ECHOPOST").font(.caption2.monospaced()).tracking(2).accessibilityHidden(true)
                }
                Spacer()
                Text(String(localized: "最長 60 秒", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            }.foregroundStyle(EPStyle.muted)
            Text(phase.title).font(.system(.title3, design: .serif))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if phase == .failed, let errorMessage {
                Text(errorMessage).font(.callout).foregroundStyle(EPStyle.rust)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ZStack {
                EPRecordingDial(samples: samples, level: inputLevel, reduceMotion: reduceMotion)
                    .foregroundStyle(EPStyle.green)
                Circle().trim(from: 0, to: min(1, max(0, duration / 60)))
                    .stroke(EPStyle.tan, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90)).padding(8).accessibilityHidden(true)
                Button {
                    switch phase {
                    case .preparing: cancel()
                    case .recording: stop()
                    case .finishing: break
                    default: record()
                    }
                } label: {
                    Image(systemName: phase == .recording ? "stop.fill" : phase == .preparing ? "xmark" : "mic.fill")
                        .font(.title).frame(width: 88, height: 88)
                        .foregroundStyle(EPStyle.paper)
                        .background(phase == .recording ? EPStyle.rust : EPStyle.green, in: Circle())
                }
                .buttonStyle(.plain).disabled(phase == .finishing)
                .guideHighlight(guided && phase != .preparing && phase != .finishing)
                .accessibilityLabel(buttonTitle).accessibilityIdentifier("recordPostcard")
            }.frame(width: 200, height: 200).frame(maxWidth: .infinity)
            Text(timeText).font(.system(.largeTitle, design: .monospaced, weight: .light))
                .monospacedDigit().accessibilityLabel(String(localized: "錄音時間 \(timeText)", bundle: EPInterfaceLanguage.bundle))
            if phase == .preparing || phase == .finishing {
                ProgressView(phase == .preparing ? String(localized: "可取消準備，回到這一刻。", bundle: EPInterfaceLanguage.bundle) : String(localized: "正在讀取實際長度，確認音檔可播放。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption)
            } else {
                Text(buttonTitle).font(.callout.weight(.medium)).foregroundStyle(EPStyle.green)
            }
            VStack(alignment: .leading, spacing: 9) {
                Label(inputName, systemImage: "mic").font(.caption).foregroundStyle(EPStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
                ProgressView(value: min(1, max(0, inputLevel)))
                    .tint(EPStyle.green).accessibilityLabel(String(localized: "即時收音強度", bundle: EPInterfaceLanguage.bundle))
                    .accessibilityValue("\(Int(inputLevel * 100))%")
                Text(phase == .recording ? (inputLevel < 0.06 ? String(localized: "聲音很輕，安靜也值得留下。", bundle: EPInterfaceLanguage.bundle) : String(localized: "偵測到聲音，請在完成後試聽。", bundle: EPInterfaceLanguage.bundle)) : String(localized: "收音強度是振幅提示，不是音質判定。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption2).foregroundStyle(EPStyle.muted)
            }
            if let hint {
                Text(hint).font(.callout).foregroundStyle(EPStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(22).frame(maxWidth: .infinity)
        .background(EPStyle.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(EPStyle.line))
        .sensoryFeedback(.selection, trigger: reduceMotion ? EPRecordingPhase.idle : phase)
    }
}

private struct EPRecordingDial: View {
    let samples: [Double]
    let level: Double
    let reduceMotion: Bool
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            var path = Path()
            for index in 0..<64 {
                let angle = Double(index) / 64 * .pi * 2 - .pi / 2
                let amplitude = reduceMotion ? 0.1 : samples.isEmpty ? 0.04 : min(1, samples[index * samples.count / 64] * 3)
                let inner = size.width * 0.31
                let outer = inner + 4 + amplitude * 18
                path.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                path.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
            }
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }.opacity(0.65).allowsHitTesting(false).accessibilityHidden(true)
    }
}

#Preview("錄音 · 日光") {
    ScrollView {
        EPRecordingPanel(phase: .recording, duration: 24,
            samples: (0..<64).map { abs(sin(Double($0) * 0.23)) * 0.2 },
            inputLevel: 0.45, inputName: String(localized: "內建麥克風", bundle: EPInterfaceLanguage.bundle), hint: nil, record: {}, stop: {}, cancel: {})
            .padding(24)
    }.background(EPStyle.paper).preferredColorScheme(.light)
}
#Preview("錄音 · 午夜") {
    ScrollView {
        EPRecordingPanel(phase: .ready, duration: 30, samples: [0.01, 0.1, 0.05, 0.2],
            inputLevel: 0, inputName: String(localized: "內建麥克風", bundle: EPInterfaceLanguage.bundle), hint: String(localized: "聲音已驗證，請試聽這一刻。", bundle: EPInterfaceLanguage.bundle), record: {}, stop: {}, cancel: {})
            .padding(24)
    }.background(EPStyle.paper).preferredColorScheme(.dark)
}
