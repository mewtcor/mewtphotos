import SwiftUI

struct BorealFolder: View {
    let symbol: String
    let tint: Color
    let recentIDs: [String]

    private func printView(_ index: Int, style: Int) -> some View {
        AssetThumbnail(assetID: recentIDs.indices.contains(index) ? recentIDs[index] : nil) {
            ScenicPrint(style: style)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(5)
        .background(.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: Color(hex: 0x163151, alpha: 0.22), radius: 6, x: 0, y: 4)
    }

    public var body: some View {
        ZStack {
            Ellipse()
                .fill(Color(hex: 0x315B83, alpha: 0.18))
                .frame(width: 166, height: 18)
                .blur(radius: 8)
                .offset(y: 69)

            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x94BFEB), Color(hex: 0x4C8ED1)], startPoint: .top, endPoint: .bottom))
                .frame(width: 174, height: 98)
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .stroke(Color.white.opacity(0.45), lineWidth: 1)
                        .frame(width: 174, height: 98)
                }
                .offset(y: 28)

            ZStack {
                printView(1, style: 0)
                    .frame(width: 102, height: 102)
                    .rotationEffect(.degrees(-15))
                    .offset(x: -44, y: 4)
                printView(0, style: 1)
                    .frame(width: 114, height: 114)
                    .rotationEffect(.degrees(3))
                    .offset(y: -16)
                    .zIndex(1)
                printView(2, style: 2)
                    .frame(width: 102, height: 102)
                    .rotationEffect(.degrees(15))
                    .offset(x: 44, y: 4)
            }

            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(hex: 0xD9F0FF, alpha: 0.91), location: 0),
                            .init(color: Color(hex: 0xA9D3F7, alpha: 0.88), location: 0.72),
                            .init(color: Color(hex: 0x86B8E8, alpha: 0.94), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 188, height: 75)
                .overlay {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(Color.white.opacity(0.82), lineWidth: 1)
                        .overlay(alignment: .top) {
                            Capsule().fill(Color.white.opacity(0.65)).frame(width: 88, height: 2).padding(.top, 1)
                        }
                }
                .shadow(color: Color(hex: 0x315B83, alpha: 0.18), radius: 7, x: 0, y: 5)
                .offset(y: 39)

            Image(systemName: symbol)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color(hex: 0x123D35))
                .frame(width: 40, height: 40)
                .background(LinearGradient(colors: [Color(hex: 0xE1FFF6), tint], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
                .shadow(color: tint.opacity(0.28), radius: 8, x: 0, y: 3)
                .offset(y: 39)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 160)
        .accessibilityHidden(true)
    }
}

private struct ScenicPrint: View {
    let style: Int

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: style == 1 ? [Color(hex: 0x92D9E7), Color(hex: 0xE6F3D5)] : [Color(hex: 0x8FC7E7), Color(hex: 0xF2D8B5)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Circle()
                    .fill(Color(hex: style == 2 ? 0xFFE5A0 : 0xFFF1BF))
                    .frame(width: geometry.size.width * 0.24)
                    .offset(x: geometry.size.width * 0.22, y: -geometry.size.height * 0.23)
                Path { path in
                    let w = geometry.size.width
                    let h = geometry.size.height
                    path.move(to: CGPoint(x: 0, y: h * 0.72))
                    path.addLine(to: CGPoint(x: w * 0.35, y: h * (style == 0 ? 0.28 : 0.42)))
                    path.addLine(to: CGPoint(x: w * 0.72, y: h * 0.72))
                    path.addLine(to: CGPoint(x: w, y: h * 0.44))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(hex: style == 1 ? 0x749FB0 : 0x7896A4), Color(hex: 0x426C78)], startPoint: .top, endPoint: .bottom))
                Path { path in
                    let w = geometry.size.width
                    let h = geometry.size.height
                    path.move(to: CGPoint(x: 0, y: h * 0.82))
                    path.addCurve(to: CGPoint(x: w, y: h * 0.70), control1: CGPoint(x: w * 0.35, y: h * 0.58), control2: CGPoint(x: w * 0.65, y: h * 0.95))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                }
                .fill(Color(hex: style == 1 ? 0x6BAF9B : 0x4D9A87))
            }
        }
    }
}
