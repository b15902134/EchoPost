import SwiftUI

struct EPVariantPostmark: View {
    let kind: Int
    var body: some View {
        ZStack {
            if kind % 3 == 0 { Circle().strokeBorder(lineWidth: 1) }
            else if kind % 3 == 1 { RoundedRectangle(cornerRadius: 5).strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3,2])) }
            else { Rectangle().strokeBorder(lineWidth: 1) }
            if kind.isMultiple(of: 2) { Circle().inset(by: 5).strokeBorder(lineWidth: 0.5) }
            VStack(spacing: 3) {
                Text(["ECHOPOST","BY AIR","SOUND MAIL","SEALED","POST OFFICE","TRAVEL","STARRY","BOTANIC","音の便り","TODAY","ARCHIVE","DEAR YOU"][min(11, max(0, kind))])
                    .font(.system(size: 7, weight: .medium, design: .monospaced)).tracking(0.8)
                Text(Date.now, format: .dateTime.month(.twoDigits).day(.twoDigits)).font(.system(size: 11, design: .monospaced))
                if kind > 5 { Image(systemName: ["star","leaf","waveform","airplane"][kind % 4]).font(.system(size: 9)) }
            }
        }
        .frame(width: 65, height: 65)
        .rotationEffect(.degrees(Double(kind % 5) * 4 - 8))
        .accessibilityHidden(true)
    }
}
