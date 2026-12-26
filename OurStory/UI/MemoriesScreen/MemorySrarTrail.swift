//
//  MemorySrarTrail.swift
//  OurStory
//
//  Created by Nebo on 22.12.2026.
//

import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// A decorative progress indicator. Indices start at zero.
/// Give it a height, e.g. .frame(maxWidth: .infinity).frame(height: 96).
/// Missing colors default to gold. Extra colors are ignored.
@available(iOS 15.0, macOS 12.0, *)
public struct MemoryStarTrail: View {
    private let count: Int
    private let colors: [Color]
    private let currentIndex: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var motion: TrailMotion

    public init(count: Int, colors: [Color], currentIndex: Int) {
        self.count = max(0, count)
        self.colors = colors
        let index = min(max(0, currentIndex), max(0, self.count - 1))
        self.currentIndex = index
        _motion = State(initialValue: TrailMotion(index: index))
    }

    public var body: some View {
        if count > 0 {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion)) { tick in
                StarTrailDrawing(
                    count: count, colors: colors,
                    frame: reduceMotion || motion.target >= count
                        ? TrailFrame(index: currentIndex)
                        : motion.sample(at: tick.date)
                )
            }
            .onChange(of: currentIndex) { index in
                let now = Date()
                motion = reduceMotion
                    ? TrailMotion(index: index)
                    : TrailMotion(index: index, previous: motion.sample(at: now), start: now)
            }
            .onChange(of: reduceMotion) { _ in
                motion = TrailMotion(index: currentIndex)
            }
            .task(id: motion.start) {
                guard !reduceMotion, let previous = motion.previous,
                      previous.index != motion.target, motion.target < count else { return }
                let arrival = motion.start.addingTimeInterval(TrailMotion.shrink + TrailMotion.trace)
                let delay = max(0, arrival.timeIntervalSinceNow)
                do {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    try Task.checkCancellation()
                    #if os(iOS)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    #endif
                } catch {
                    return
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Воспоминание")
            .accessibilityValue(Text("\(currentIndex + 1) из \(count)"))
        }
    }
}

// A frame contains only fixed node indices. The only moving edge is the white stroke.
private struct TrailFrame {
    var index: Int
    var emphasis: CGFloat = 1
    var pulse: CGFloat = 0
    var from: Int? = nil
    var to: Int? = nil
    var fill: CGFloat = 0
    var opacity: CGFloat = 1
}

private struct TrailMotion {
    static let shrink = 0.20
    static let trace = 0.40
    static let grow = 0.28
    static let period = 4.4

    let target: Int
    let previous: TrailFrame?
    let start: Date

    init(index: Int, previous: TrailFrame? = nil, start: Date = Date()) {
        self.target = index
        self.previous = previous
        self.start = start
    }

    func sample(at date: Date) -> TrailFrame {
        let t = max(0, date.timeIntervalSince(start))
        let end = Self.shrink + Self.trace + Self.grow
        func smooth(_ x: Double) -> CGFloat {
            let u = min(1, max(0, x))
            return CGFloat(u * u * (3 - 2 * u))
        }
        let elapsed = max(0, t - (previous == nil ? 0 : end))
        let pulse = CGFloat(0.5 - 0.5 * cos(2 * .pi * elapsed / Self.period))
        guard var old = previous else { return TrailFrame(index: target, pulse: pulse) }
        if t < Self.shrink {
            let remaining = 1 - smooth(t / Self.shrink)
            old.emphasis *= remaining
            old.opacity *= remaining
            return old
        }
        let traceTime = t - Self.shrink
        let growing = traceTime >= Self.trace
        return TrailFrame(index: growing ? target : old.index,
                          emphasis: smooth((traceTime - Self.trace) / Self.grow),
                          pulse: pulse, from: old.index, to: target,
                          fill: smooth(traceTime / Self.trace))
    }
}

@available(iOS 15.0, macOS 12.0, *)
private struct StarTrailDrawing: View {
    let count: Int
    let colors: [Color]
    let frame: TrailFrame

    private func tint(_ index: Int) -> Color {
        colors.indices.contains(index) ? colors[index] : Color(red: 1, green: 0.84, blue: 0.58)
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let layout = MemoryTrailGeometry(size: size, count: count)
            let radius = layout.radius
            let scale = radius / 24

            // Deterministic dust keeps the background still during animation.
            let dustScale = min(1.35, max(0.65, min(size.width / 330, size.height / 104)))

            for i in 0..<24 {
                let x = size.width * CGFloat((i * 43 + 7) % 97 + 2) / 101
                let y = size.height * CGFloat((i * i * 19 + 11 * i + 5) % 89 + 3) / 95

                let r = (0.65 + CGFloat(i % 3) * 0.35) * dustScale

                let dot = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)

                context.fill(Path(ellipseIn: dot), with: .color(.primary.opacity(0.47)))
            }
            if count > 1 {
                let dash = min(1.5, max(0.42, scale))
                let path = layout.path
                let style = StrokeStyle(lineWidth: dash, lineCap: .round, dash: [2 * dash, 5 * dash])
                context.stroke(path, with: .color(.gray.opacity(0.72)), style: style)
                if let from = frame.from, let to = frame.to,
                   layout.nodes.indices.contains(from), layout.nodes.indices.contains(to),
                   from != to, frame.fill > 0, frame.opacity > 0 {
                    let x = layout.nodes[from].x
                    let edge = x + (layout.nodes[to].x - x) * frame.fill
                    // Clip an identical stroke so the dash pattern never shifts, even in reverse.
                    var lit = context
                    lit.clip(to: Path(CGRect(x: min(x, edge), y: 0,
                                             width: abs(edge - x), height: size.height)))
                    lit.stroke(path, with: .color(.white.opacity(Double(frame.opacity))), style: style)
                }
            }

            for i in layout.nodes.indices {
                let point = layout.nodes[i]
                let color = tint(i)
                let amount = i == frame.index ? frame.emphasis : 0
                let starRadius = radius * (0.37 + 0.30 * amount)
                if amount > 0 {
                    let halo = radius * (0.82 + 0.18 * frame.pulse)
                    let strength = Double(amount * (0.42 + 0.45 * frame.pulse))
                    let gradient = Gradient(colors: [color.opacity(strength),
                                                     color.opacity(strength * 0.45),
                                                     color.opacity(0)])
                    let area = CGRect(x: point.x - halo, y: point.y - halo,
                                      width: 2 * halo, height: 2 * halo)
                    context.fill(Path(ellipseIn: area),
                                 with: .radialGradient(gradient, center: point,
                                                       startRadius: 0, endRadius: halo))
                }
                context.fill(Self.star(at: point, radius: starRadius),
                             with: .color(color.opacity(Double(0.65 + 0.35 * amount))))
            }
        }
        .frame(idealWidth: 330, idealHeight: 104)
    }

    private static func star(at center: CGPoint, radius r: CGFloat) -> Path {
        let w = r * 0.75
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: center.x + x * w, y: center.y + y * r)
        }
        var path = Path()
        path.move(to: p(0, -1))
        path.addQuadCurve(to: p(1, 0), control: p(0.09, -0.08))
        path.addQuadCurve(to: p(0, 1), control: p(0.09, 0.08))
        path.addQuadCurve(to: p(-1, 0), control: p(-0.09, 0.08))
        path.addQuadCurve(to: p(0, -1), control: p(-0.09, -0.08))
        path.closeSubpath()
        return path
    }
}

// Nodes stay fixed at the endpoints of the cubic Bézier segments.
@available(iOS 15.0, macOS 12.0, *)
private struct MemoryTrailGeometry {
    let radius: CGFloat
    let nodes: [CGPoint]
    let bends: [CGFloat]

    init(size: CGSize, count: Int) {
        let w = size.width
        let h = size.height
        let n = CGFloat(count)
        let r = min(h * 0.36, w / (2.1 + (n - 1) * 1.92))
        radius = r
        let dx = count > 1 ? (w - 2 * r) / (n - 1) : 0
        let room = min(h / 2 - r, dx * 0.55)
        var points = [CGPoint]()
        var offsets = [CGFloat]()
        for i in 0..<count {
            let t = CGFloat(i) / max(1, n - 1)
            let x = count == 1 ? w / 2 : r + dx * CGFloat(i)
            let y = h / 2 + room * (0.38 - 0.76 * t)
            points.append(CGPoint(x: x, y: y))
            if i + 1 < count {
                offsets.append(room * (i.isMultiple(of: 2) ? -0.62 : 0.62))
            }
        }
        nodes = points
        bends = offsets
    }

    var path: Path {
        var result = Path()
        result.move(to: nodes[0])
        for i in bends.indices {
            let a = nodes[i], b = nodes[i + 1]
            let third = (b.x - a.x) / 3
            result.addCurve(to: b,
                            control1: CGPoint(x: a.x + third, y: a.y + bends[i]),
                            control2: CGPoint(x: b.x - third, y: b.y + bends[i]))
        }
        return result
    }
}


#Preview {
    @Previewable var index1: Int = 0
    let palette: [Color] = [.orange, .pink, .mint,]
    VStack(spacing: 24) {
        MemoryStarTrail(count: palette.count, colors: palette, currentIndex: index1)
            .frame(height: 200)
    }
}

//#if DEBUG
//@available(iOS 15.0, macOS 12.0, *)
//private struct MemoryStarTrailPreview: PreviewProvider {
//    static var previews: some View { Demo() }
//
//    private struct Demo: View {
//        @State private var index = 0
//        private let palette: [Color] = [.orange, .pink, .mint, .purple, .yellow]
//
//        var body: some View {
//            VStack(spacing: 24) {
//                MemoryStarTrail(count: palette.count, colors: palette, currentIndex: index)
//                    .frame(height: 100)
//                MemoryStarTrail(count: palette.count, colors: palette, currentIndex: index)
//                    .frame(width: 180, height: 40)
//                HStack(spacing: 32) {
//                    Button("Назад") { index -= 1 }.disabled(index == 0)
//                    Button("Дальше") { index += 1 }.disabled(index == palette.count - 1)
//                }
//                .buttonStyle(.bordered)
//            }
//            .padding()
//            .preferredColorScheme(.dark)
//        }
//    }
//}
//#endif
