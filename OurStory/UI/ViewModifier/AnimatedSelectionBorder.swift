//
//  AnimatedSelectionBorder.swift
//  OurStory
//
//  Created by Nebo on 09.09.2026.
//

import SwiftUI

struct AnimatedSelectionBorder: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .overlay {
                if isSelected {
                    SelectionBorder()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: isSelected)
    }
}

private struct SelectionBorder: View {
    private let cornerRadius: CGFloat = 16
    private let segmentSize: CGFloat = 128
    private let speed: CGFloat = 500

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(.purple.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .overlay(alignment: .topLeading) {
                    TimelineView(.animation) { timeline in
                        let radius = min(cornerRadius, size.width / 2, size.height / 2)
                        let perimeter = 2 * (size.width + size.height - 4 * radius) + 2 * .pi * radius
                        let duration = max(Double(perimeter / speed), 0.001)
                        let progress = timeline.date.timeIntervalSinceReferenceDate
                            .truncatingRemainder(dividingBy: duration) / duration

                        ForEach(0..<2, id: \.self) { index in
                            let point = position(at: (progress + Double(index) / 2).truncatingRemainder(dividingBy: 1), in: size)

                            Canvas { context, _ in
                                let rect = CGRect(
                                    x: segmentSize / 2 - point.x,
                                    y: segmentSize / 2 - point.y,
                                    width: size.width,
                                    height: size.height
                                )
                                let path = Path(roundedRect: rect, cornerRadius: cornerRadius)
                                context.stroke(
                                    path,
                                    with: .radialGradient(
                                        Gradient(colors: [.pink, .purple, .blue, .clear]),
                                        center: CGPoint(x: segmentSize / 2, y: segmentSize / 2),
                                        startRadius: 0,
                                        endRadius: segmentSize / 2
                                    ),
                                    style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])
                                )
                            }
                            .frame(width: segmentSize, height: segmentSize)
                            .position(point)
                        }
                    }
                }
        }
    }

    private func position(at progress: Double, in size: CGSize) -> CGPoint {
        let radius = min(cornerRadius, size.width / 2, size.height / 2)
        let horizontal = max(0, size.width - 2 * radius)
        let vertical = max(0, size.height - 2 * radius)
        let arc = .pi * radius / 2
        let perimeter = 2 * horizontal + 2 * vertical + 4 * arc
        var distance = CGFloat(progress) * perimeter

        if distance < horizontal {
            return CGPoint(x: radius + distance, y: 0)
        }
        distance -= horizontal
        if distance < arc {
            return arcPoint(center: CGPoint(x: size.width - radius, y: radius), radius: radius, angle: -.pi / 2 + distance / radius)
        }
        distance -= arc
        if distance < vertical {
            return CGPoint(x: size.width, y: radius + distance)
        }
        distance -= vertical
        if distance < arc {
            return arcPoint(center: CGPoint(x: size.width - radius, y: size.height - radius), radius: radius, angle: distance / radius)
        }
        distance -= arc
        if distance < horizontal {
            return CGPoint(x: size.width - radius - distance, y: size.height)
        }
        distance -= horizontal
        if distance < arc {
            return arcPoint(center: CGPoint(x: radius, y: size.height - radius), radius: radius, angle: .pi / 2 + distance / radius)
        }
        distance -= arc
        if distance < vertical {
            return CGPoint(x: 0, y: size.height - radius - distance)
        }
        distance -= vertical
        guard radius > 0 else { return .zero }
        return arcPoint(center: CGPoint(x: radius, y: radius), radius: radius, angle: .pi + distance / radius)
    }

    private func arcPoint(center: CGPoint, radius: CGFloat, angle: CGFloat) -> CGPoint {
        CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
    }
}

extension View {
    func animatedSelectionBorder(isSelected: Bool) -> some View {
        modifier(AnimatedSelectionBorder(isSelected: isSelected))
    }
}
