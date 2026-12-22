//
//  FluidGradient.swift
//  OurStory
//
//  Created by Nebo on 22.12.2026.
//

import SwiftUI

import SwiftUI

struct FluidGradient: View {
    let color: Color
    var intensity: Double = 0.75

    @State private var animate = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let isLight = colorScheme == .light
            let alpha = min(max(intensity, 0), 1)
            let moving = animate && !reduceMotion

            ZStack {
                Color.backgroundFill

                Ellipse()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: color.opacity(alpha), location: 0),
                                .init(color: color.opacity(alpha * (isLight ? 0.82 : 0.7)), location: 0.35),
                                .init(color: color.opacity(alpha * (isLight ? 0.35 : 0.25)), location: 0.7),
                                .init(color: color.opacity(0), location: 1)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: width * 0.85
                        )
                    )
                    .frame(width: width * 1.7, height: width * 1.7)
                    .saturation(isLight ? 1.55 : 1)
                    .brightness(isLight ? -0.07 : 0)
                    .scaleEffect(x: moving ? 1.12 : 1, y: moving ? 1.05 : 0.9)
                    .position(x: width * (moving ? 0.57 : 0.43),
                              y: height * (moving ? 0.38 : 0.31))
                    .opacity(moving ? 1 : 0.85)
            }
            .clipped()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}


//
//struct FluidGradient: View {
//    let color: Color
//    var intensity: Double = 0.75
//    
//    @State private var animate = false
//    @Environment(\.accessibilityReduceMotion) private var reduceMotion
//    
//    var body: some View {
//        GeometryReader { geometry in
//            let width = geometry.size.width
//            let height = geometry.size.height
//            
//            ZStack {
//                Color.backgroundFill
//                
//                Ellipse()
//                    .fill(
//                        RadialGradient(
//                            stops: [.init(color: color.opacity(intensity), location: 0),
//                                    .init(color: color.opacity(intensity * 0.7), location: 0.35),
//                                    .init(color: color.opacity(intensity * 0.25), location: 0.7),
//                                    .init(color: color.opacity(0), location: 1)],
//                            center: .center,
//                            startRadius: 0,
//                            endRadius: width * 0.85
//                        )
//                    )
//                    .frame(width: width * 1.7, height: width * 1.7)
//                    .scaleEffect(x: animate ? 1.12 : 1,
//                                 y: animate ? 1.05 : 0.9)
//                    .position(x: width * (animate ? 0.57 : 0.43),
//                              y: height * (animate ? 0.38 : 0.31))
//                    .opacity(animate ? 1 : 0.85)
//            }
//            .clipped()
//        }
//        .ignoresSafeArea()
//        .allowsHitTesting(false)
//        .onAppear {
//            guard !reduceMotion else { return }
//            
//            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
//                animate = true
//            }
//        }
//    }
//}
