import SwiftUI
import MewtPhotosCore

struct BorealFolder: View {
    let symbol: String
    let tint: Color
    /// Newest first. The dates tell a confirmation made while this is on screen from one loaded from history.
    let recent: [BackupHistory.Confirmation]
    /// Matches the folder size in the Boreal mockup.
    private let scale: CGFloat = 1.3
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var openedAt = Date()
    @State private var queue: [Flight] = []
    @State private var flights = 0
    @State private var onScreen = true

    private struct Flight: Identifiable {
        let id: Int
        let assetID: String
    }

    private func printView(_ index: Int, style: Int) -> some View {
        printView(assetID: recent.indices.contains(index) ? recent[index].assetID : nil, style: style)
    }

    private func printView(assetID: String?, style: Int) -> some View {
        AssetThumbnail(assetID: assetID) {
            ScenicPrint(style: style)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8 * scale, style: .continuous))
        .padding(5 * scale)
        .background(.white, in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
        .shadow(color: Color(hex: 0x163151, alpha: 0.22), radius: 6 * scale, x: 0, y: 4 * scale)
    }

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color(hex: 0x315B83, alpha: 0.18))
                .frame(width: 166 * scale, height: 18 * scale)
                .blur(radius: 8 * scale)
                .offset(y: 69 * scale)

            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x94BFEB), Color(hex: 0x4C8ED1)], startPoint: .top, endPoint: .bottom))
                .frame(width: 174 * scale, height: 98 * scale)
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                        .stroke(Color.white.opacity(0.45), lineWidth: 1)
                        .frame(width: 174 * scale, height: 98 * scale)
                }
                .offset(y: 28 * scale)

            ZStack {
                printView(1, style: 0)
                    .frame(width: 102 * scale, height: 102 * scale)
                    .rotationEffect(.degrees(-15))
                    .offset(x: -44 * scale, y: 4 * scale)
                printView(0, style: 1)
                    .frame(width: 114 * scale, height: 114 * scale)
                    .rotationEffect(.degrees(3))
                    .offset(y: -16 * scale)
                    .zIndex(1)
                printView(2, style: 2)
                    .frame(width: 102 * scale, height: 102 * scale)
                    .rotationEffect(.degrees(15))
                    .offset(x: 44 * scale, y: 4 * scale)
            }

            // Between the prints and the front glass, so a new photo slides in behind the glass.
            if let flight = queue.first {
                printView(assetID: flight.assetID, style: 1)
                    .frame(width: 102 * scale, height: 102 * scale)
                    .modifier(PrintFlight(side: flight.id.isMultiple(of: 2) ? -1 : 1, scale: scale))
                    .id(flight.id)
            }

            RoundedRectangle(cornerRadius: 17 * scale, style: .continuous)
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
                .frame(width: 188 * scale, height: 75 * scale)
                .overlay {
                    RoundedRectangle(cornerRadius: 17 * scale, style: .continuous)
                        .stroke(Color.white.opacity(0.82), lineWidth: 1)
                        .overlay(alignment: .top) {
                            Capsule().fill(Color.white.opacity(0.65)).frame(width: 88 * scale, height: 2 * scale).padding(.top, 1)
                        }
                }
                .shadow(color: Color(hex: 0x315B83, alpha: 0.18), radius: 7 * scale, x: 0, y: 5 * scale)
                .offset(y: 39 * scale)

            Image(systemName: symbol)
                .font(.system(size: 17 * scale, weight: .bold))
                .foregroundStyle(Color(hex: 0x123D35))
                .frame(width: 40 * scale, height: 40 * scale)
                .background(LinearGradient(colors: [Color(hex: 0xE1FFF6), tint], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
                .shadow(color: tint.opacity(0.28), radius: 8 * scale, x: 0, y: 3 * scale)
                .offset(y: 39 * scale)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 160 * scale)
        .accessibilityHidden(true)
        .onAppear { openedAt = Date() }
        .onDisappear { queue.removeAll() }
        .onScrollVisibilityChange(threshold: 0.1) { visible in
            onScreen = visible
            if !visible { queue.removeAll() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { queue.removeAll() }
        }
        .onChange(of: recent) { old, new in enqueue(new, after: old) }
        // One print at a time. The task is cancelled with the view, so nothing runs off screen.
        .task(id: queue.first?.id) {
            guard !queue.isEmpty else { return }
            try? await Task.sleep(for: .seconds(PrintFlight.duration))
            guard !Task.isCancelled, !queue.isEmpty else { return }
            queue.removeFirst()
        }
    }

    private func enqueue(_ new: [BackupHistory.Confirmation], after old: [BackupHistory.Confirmation]) {
        guard !reduceMotion, scenePhase == .active, onScreen else { return }
        let fresh = new.filter { $0.date > openedAt && !old.contains($0) }
        for confirmation in fresh.reversed() {
            flights += 1
            queue.append(Flight(id: flights, assetID: confirmation.assetID))
        }
        // Several arriving together: finish the one in the air, then show only the two newest.
        if queue.count > 3 { queue.removeSubrange(1..<(queue.count - 2)) }
    }
}

/// The mock-up's path: in from one side, tilted, then down into the pocket.
private struct PrintFlight: ViewModifier {
    static let duration: Double = 1.1
    let side: CGFloat
    let scale: CGFloat
    @State private var progress: Double = 0

    func body(content: Content) -> some View {
        content
            .modifier(PrintPath(progress: progress, side: side, scale: scale))
            .onAppear {
                withAnimation(.linear(duration: Self.duration)) { progress = 1 }
            }
    }
}

private struct PrintPath: ViewModifier, Animatable {
    var progress: Double
    let side: CGFloat
    let scale: CGFloat

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// Time, opacity, x, y, tilt and size at each step.
    private static let frames: [[Double]] = [
        [0, 0, 54, -11, 19, 0.70],
        [0.14, 1, 33, -7, 13, 0.89],
        [0.39, 1, 3, 4, 4, 1],
        [0.95, 1, 0, 38, 0, 0.66],
        [1, 0, 0, 42, 0, 0.62]
    ]

    private func value(_ column: Int) -> Double {
        let frames = Self.frames
        let next = frames.firstIndex { $0[0] >= progress } ?? frames.count - 1
        guard next > 0 else { return frames[0][column] }
        let from = frames[next - 1]
        let to = frames[next]
        let part = min(1, (progress - from[0]) / (to[0] - from[0]))
        return from[column] + (to[column] - from[column]) * part
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(CGFloat(value(5)))
            .rotationEffect(.degrees(value(4) * Double(side)))
            .offset(x: CGFloat(value(2)) * side * scale, y: CGFloat(value(3)) * scale)
            .opacity(value(1))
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
