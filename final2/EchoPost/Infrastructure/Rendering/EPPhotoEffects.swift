import SwiftUI

extension EPPhotoFilter {
    var saturation: Double {
        switch self { case .monochrome, .noir, .silver: 0; case .faded: 0.6; case .sepia: 0.35; case .moss: 0.7; case .cinema: 0.75; default: 1 }
    }
    var contrast: Double {
        switch self { case .noir: 1.3; case .faded: 0.8; case .cinema: 1.15; case .silver: 1.1; case .blush: 0.9; default: 1 }
    }
    var brightness: Double {
        switch self { case .faded: 0.06; case .silver: 0.04; case .noir: -0.04; case .cinema: -0.04; default: 0 }
    }
    var tint: Color {
        switch self {
        case .warm: .orange.opacity(0.15)
        case .cool: .blue.opacity(0.13)
        case .sepia: Color(epHex: "967344").opacity(0.22)
        case .blush: Color(epHex: "E4B1C1").opacity(0.2)
        case .moss: Color(epHex: "65806A").opacity(0.16)
        case .amber: Color(epHex: "C98B32").opacity(0.23)
        case .cinema: Color(epHex: "274B54").opacity(0.13)
        default: .clear
        }
    }
}
