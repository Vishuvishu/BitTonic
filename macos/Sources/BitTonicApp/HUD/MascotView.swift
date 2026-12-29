import SwiftUI
import BitTonicCore

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

struct MascotView: View {
    let mascot: MascotID
    let state: MascotVisualState
    var size: CGFloat = 44

    private var accent: Color {
        Color(hex: MascotRegistry.profile(for: mascot).accentColorHex)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: state == .idle)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let bounce = bounceOffset(for: t)
            let tilt = tiltAngle(for: t)
            let eyeShift = eyeLookShift(for: t)

            ZStack {
                if state == .celebrate {
                    celebrationSparkles(time: t)
                }

                mascotCanvas(eyeShift: eyeShift, blink: isBlinking(time: t))
                    .offset(y: bounce)
                    .rotationEffect(.degrees(tilt))
            }
            .frame(width: size, height: size)
        }
        .accessibilityLabel(Text(MascotRegistry.profile(for: mascot).displayName))
    }

    private func bounceOffset(for t: TimeInterval) -> CGFloat {
        switch state {
        case .idle:
            return 0
        case .prompt:
            return CGFloat(sin(t * 4.2)) * size * 0.045
        case .active:
            return CGFloat(sin(t * 2.6)) * size * 0.06
        case .celebrate:
            return CGFloat(-abs(sin(t * 8.0))) * size * 0.14
        }
    }

    private func tiltAngle(for t: TimeInterval) -> Double {
        switch state {
        case .idle: return 0
        case .prompt: return sin(t * 3.0) * 5.0
        case .active: return sin(t * 1.8) * 6.0
        case .celebrate: return sin(t * 10.0) * 10.0
        }
    }

    private func eyeLookShift(for t: TimeInterval) -> CGFloat {
        switch state {
        case .active:
            return CGFloat(sin(t * 1.4)) * size * 0.065
        case .prompt:
            return CGFloat(sin(t * 2.0)) * size * 0.025
        case .idle, .celebrate:
            return 0
        }
    }

    private func isBlinking(time t: TimeInterval) -> Bool {
        let cycle = t.truncatingRemainder(dividingBy: 3.8)
        return cycle > 3.65
    }

    @ViewBuilder
    private func celebrationSparkles(time t: TimeInterval) -> some View {
        let phase = (t * 2.5).truncatingRemainder(dividingBy: 1.0)
        Canvas { context, canvasSize in
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let count = 6
            for i in 0..<count {
                let angle = Double(i) * (2.0 * .pi / Double(count)) + phase * 0.4
                let radius = canvasSize.width * (0.34 + 0.16 * phase)
                let p = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * radius,
                    y: center.y + CGFloat(sin(angle)) * radius
                )
                let dot = canvasSize.width * (0.09 * (1.0 - phase * 0.4))
                let rect = CGRect(x: p.x - dot / 2, y: p.y - dot / 2, width: dot, height: dot)
                context.fill(Path(ellipseIn: rect), with: .color(accent.opacity(0.9 - phase * 0.4)))
            }
        }
    }

    private func mascotCanvas(eyeShift: CGFloat, blink: Bool) -> some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height

            switch mascot {
            case .pip:
                drawPip(context: &context, w: w, h: h, eyeShift: eyeShift, blink: blink)
            case .nori:
                drawNori(context: &context, w: w, h: h, eyeShift: eyeShift, blink: blink)
            case .kibo:
                drawKibo(context: &context, w: w, h: h, eyeShift: eyeShift, blink: blink)
            case .pebble:
                drawPebble(context: &context, w: w, h: h, eyeShift: eyeShift, blink: blink)
            case .sprite:
                drawSprite(context: &context, w: w, h: h, eyeShift: eyeShift, blink: blink)
            }
        }
    }

    private func drawPip(context: inout GraphicsContext, w: CGFloat, h: CGFloat, eyeShift: CGFloat, blink: Bool) {
        // Sprout leaves
        var stem = Path()
        stem.move(to: CGPoint(x: w * 0.5, y: h * 0.24))
        stem.addLine(to: CGPoint(x: w * 0.5, y: h * 0.12))
        context.stroke(stem, with: .color(Color(hex: "#248A3D")), lineWidth: max(1.8, w * 0.05))

        let leftLeaf = Path(ellipseIn: CGRect(x: w * 0.34, y: h * 0.07, width: w * 0.18, height: h * 0.11))
        let rightLeaf = Path(ellipseIn: CGRect(x: w * 0.48, y: h * 0.08, width: w * 0.18, height: h * 0.10))
        context.fill(leftLeaf, with: .color(Color(hex: "#30D158")))
        context.fill(rightLeaf, with: .color(Color(hex: "#34C759")))

        // Round sprout-bird body
        let body = Path(ellipseIn: CGRect(x: w * 0.14, y: h * 0.22, width: w * 0.72, height: h * 0.66))
        context.fill(body, with: .color(accent))

        // Belly highlight
        let belly = Path(ellipseIn: CGRect(x: w * 0.28, y: h * 0.50, width: w * 0.44, height: h * 0.30))
        context.fill(belly, with: .color(.white.opacity(0.45)))

        drawEyes(context: &context, w: w, h: h, eyeY: 0.46, spacing: 0.14, eyeShift: eyeShift, blink: blink, happy: state == .celebrate)

        // Tiny beak
        var beak = Path()
        beak.move(to: CGPoint(x: w * 0.44, y: h * 0.53))
        beak.addLine(to: CGPoint(x: w * 0.56, y: h * 0.53))
        beak.addLine(to: CGPoint(x: w * 0.50, y: h * 0.61))
        beak.closeSubpath()
        context.fill(beak, with: .color(Color(hex: "#FFCC00")))
    }

    private func drawNori(context: inout GraphicsContext, w: CGFloat, h: CGFloat, eyeShift: CGFloat, blink: Bool) {
        // Fluffy cloud lobes
        let l1 = Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.36, width: w * 0.42, height: h * 0.44))
        let l2 = Path(ellipseIn: CGRect(x: w * 0.46, y: h * 0.36, width: w * 0.42, height: h * 0.44))
        let top = Path(ellipseIn: CGRect(x: w * 0.26, y: h * 0.20, width: w * 0.48, height: h * 0.48))
        let base = Path(roundedRect: CGRect(x: w * 0.20, y: h * 0.52, width: w * 0.60, height: h * 0.28), cornerRadius: w * 0.14)
        let color = accent.opacity(0.92)
        context.fill(l1, with: .color(color))
        context.fill(l2, with: .color(color))
        context.fill(top, with: .color(color))
        context.fill(base, with: .color(color))

        drawEyes(context: &context, w: w, h: h, eyeY: 0.48, spacing: 0.14, eyeShift: eyeShift, blink: blink, happy: state == .celebrate)

        // Rosy cheeks
        let leftCheek = Path(ellipseIn: CGRect(x: w * 0.24, y: h * 0.54, width: w * 0.12, height: h * 0.08))
        let rightCheek = Path(ellipseIn: CGRect(x: w * 0.64, y: h * 0.54, width: w * 0.12, height: h * 0.08))
        context.fill(leftCheek, with: .color(Color(hex: "#FF6B8A").opacity(0.45)))
        context.fill(rightCheek, with: .color(Color(hex: "#FF6B8A").opacity(0.45)))
    }

    private func drawKibo(context: inout GraphicsContext, w: CGFloat, h: CGFloat, eyeShift: CGFloat, blink: Bool) {
        // Antenna
        var antenna = Path()
        antenna.move(to: CGPoint(x: w * 0.5, y: h * 0.24))
        antenna.addLine(to: CGPoint(x: w * 0.5, y: h * 0.11))
        context.stroke(antenna, with: .color(Color(hex: "#CC7A00")), lineWidth: max(1.8, w * 0.055))
        let bulb = Path(ellipseIn: CGRect(x: w * 0.43, y: h * 0.05, width: w * 0.14, height: h * 0.14))
        context.fill(bulb, with: .color(Color(hex: "#FFD60A")))

        // Bot head
        let head = Path(roundedRect: CGRect(x: w * 0.14, y: h * 0.24, width: w * 0.72, height: h * 0.60), cornerRadius: w * 0.18)
        context.fill(head, with: .color(accent))

        // Visor screen
        let visor = Path(roundedRect: CGRect(x: w * 0.22, y: h * 0.34, width: w * 0.56, height: h * 0.34), cornerRadius: w * 0.10)
        context.fill(visor, with: .color(Color(hex: "#1C1C1E")))

        // Glowing eyes
        let eyeColor = Color(hex: "#64D2FF")
        if blink || state == .celebrate {
            let lineH = max(2.0, h * 0.05)
            let left = Path(roundedRect: CGRect(x: w * 0.31 + eyeShift, y: h * 0.49, width: w * 0.13, height: lineH), cornerRadius: lineH / 2)
            let right = Path(roundedRect: CGRect(x: w * 0.56 + eyeShift, y: h * 0.49, width: w * 0.13, height: lineH), cornerRadius: lineH / 2)
            context.fill(left, with: .color(eyeColor))
            context.fill(right, with: .color(eyeColor))
        } else {
            let left = Path(ellipseIn: CGRect(x: w * 0.32 + eyeShift, y: h * 0.44, width: w * 0.11, height: h * 0.14))
            let right = Path(ellipseIn: CGRect(x: w * 0.57 + eyeShift, y: h * 0.44, width: w * 0.11, height: h * 0.14))
            context.fill(left, with: .color(eyeColor))
            context.fill(right, with: .color(eyeColor))
        }
    }

    private func drawPebble(context: inout GraphicsContext, w: CGFloat, h: CGFloat, eyeShift: CGFloat, blink: Bool) {
        // Smooth stacked zen stones
        let bottomStone = Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.52, width: w * 0.76, height: h * 0.36))
        context.fill(bottomStone, with: .color(Color(hex: "#636366")))

        let topStone = Path(ellipseIn: CGRect(x: w * 0.22, y: h * 0.22, width: w * 0.56, height: h * 0.40))
        context.fill(topStone, with: .color(Color(hex: "#AEAEB2")))

        drawEyes(context: &context, w: w, h: h, eyeY: 0.40, spacing: 0.11, eyeShift: eyeShift, blink: blink, happy: state == .celebrate)
    }

    private func drawSprite(context: inout GraphicsContext, w: CGFloat, h: CGFloat, eyeShift: CGFloat, blink: Bool) {
        // 4-point star body
        let cx = w * 0.5
        let cy = h * 0.5
        var star = Path()
        let outer = w * 0.44
        let inner = w * 0.20
        for i in 0..<8 {
            let angle = (Double(i) * .pi / 4.0) - .pi / 2.0
            let r = (i % 2 == 0) ? outer : inner
            let p = CGPoint(x: cx + CGFloat(cos(angle)) * r, y: cy + CGFloat(sin(angle)) * r)
            if i == 0 { star.move(to: p) } else { star.addLine(to: p) }
        }
        star.closeSubpath()
        context.fill(star, with: .color(accent))

        let core = Path(ellipseIn: CGRect(x: w * 0.29, y: h * 0.29, width: w * 0.42, height: h * 0.42))
        context.fill(core, with: .color(.white.opacity(0.22)))

        drawEyes(context: &context, w: w, h: h, eyeY: 0.49, spacing: 0.09, eyeShift: eyeShift, blink: blink, happy: state == .celebrate)
    }

    private func drawEyes(
        context: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        eyeY: CGFloat,
        spacing: CGFloat,
        eyeShift: CGFloat,
        blink: Bool,
        happy: Bool
    ) {
        let ink = Color(hex: "#1C1C1E")
        let leftX = w * (0.5 - spacing) + eyeShift
        let rightX = w * (0.5 + spacing) + eyeShift
        let cy = h * eyeY

        if happy {
            for x in [leftX, rightX] {
                var arc = Path()
                arc.move(to: CGPoint(x: x - w * 0.055, y: cy + h * 0.02))
                arc.addQuadCurve(
                    to: CGPoint(x: x + w * 0.055, y: cy + h * 0.02),
                    control: CGPoint(x: x, y: cy - h * 0.06)
                )
                context.stroke(arc, with: .color(ink), lineWidth: max(1.8, w * 0.045))
            }
        } else if blink {
            for x in [leftX, rightX] {
                let rect = CGRect(x: x - w * 0.05, y: cy - h * 0.015, width: w * 0.10, height: max(1.8, h * 0.03))
                context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(ink))
            }
        } else {
            let ew = max(3.5, w * 0.085)
            let eh = max(4.2, h * 0.105)
            for x in [leftX, rightX] {
                let eye = Path(ellipseIn: CGRect(x: x - ew / 2, y: cy - eh / 2, width: ew, height: eh))
                context.fill(eye, with: .color(ink))
                let glint = Path(ellipseIn: CGRect(x: x - ew * 0.22, y: cy - eh * 0.34, width: ew * 0.36, height: eh * 0.36))
                context.fill(glint, with: .color(.white.opacity(0.9)))
            }
        }
    }
}
