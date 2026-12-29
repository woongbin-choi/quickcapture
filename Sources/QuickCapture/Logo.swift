import AppKit

/// QuickCapture 그림: 바람을 가르며 빠르게 지나가는 카메라.
/// 메뉴바·설정 창·앱 아이콘이 모두 이 그림 하나를 쓴다. 작은 크기에서는 선을 굵게 하고 잔무늬를 뺀다.
enum Logo {
    /// 그림이 차지하는 자리 (아래 좌표의 단위, 위가 0)
    private static let frame = CGRect(x: 87, y: 269, width: 805, height: 486)

    /// rect 안에 비율을 지켜 가운데에 그린다. 위가 큰 y 인 보통 좌표계 기준.
    static func draw(in ctx: CGContext, rect: CGRect, color: CGColor, small: Bool = false) {
        let k = min(rect.width / frame.width, rect.height / frame.height)
        ctx.saveGState()
        ctx.translateBy(x: rect.midX - frame.midX * k, y: rect.midY + frame.midY * k)
        ctx.scaleBy(x: k, y: -k)
        ctx.setStrokeColor(color)
        ctx.setFillColor(color)
        ctx.setLineJoin(.round)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        let line: CGFloat = small ? 44 : 20
        let inset = (line - 20) / 2   // 굵어져도 바깥 테두리는 그대로

        // 물결이 지나가는 자리를 카메라에서 도려내야 해서 한 겹에 따로 그린다
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // 카메라 몸통(왼쪽 아래는 물결이 대신한다)
        ctx.setLineWidth(line)
        let l = 299 + inset, r = 882 - inset, t = 349 + inset, top = 279 + inset, b = 736 - inset
        ctx.move(to: p(l, 460))
        ctx.addLine(to: p(l, 411))
        ctx.addQuadArc(to: p(361, t), corner: p(l, t))
        ctx.addLine(to: p(465, t))
        ctx.addCurve(to: p(489, t - 14), control1: p(475, t), control2: p(484, t - 5))
        ctx.addLine(to: p(509, top + 21))
        ctx.addCurve(to: p(545, top), control1: p(516, top + 8), control2: p(530, top))
        ctx.addLine(to: p(671, top))
        ctx.addCurve(to: p(707, top + 21), control1: p(686, top), control2: p(700, top + 8))
        ctx.addLine(to: p(728, t - 14))
        ctx.addCurve(to: p(751, t), control1: p(733, t - 5), control2: p(741, t))
        ctx.addLine(to: p(820, t))
        ctx.addQuadArc(to: p(r, 411), corner: p(r, t))
        ctx.addLine(to: p(r, 674))
        ctx.addQuadArc(to: p(820, b), corner: p(r, b))
        ctx.addLine(to: p(680, b))
        ctx.strokePath()

        // 렌즈
        ctx.strokeEllipse(in: CGRect(x: 476.5 + inset, y: 412 + inset, width: 266 - inset * 2, height: 270 - inset * 2))
        if !small {
            // 셔터 버튼, 플래시, 렌즈에 비친 빛
            ctx.addPath(CGPath(roundedRect: CGRect(x: 364, y: 320, width: 77, height: 38), cornerWidth: 15, cornerHeight: 15, transform: nil))
            ctx.addEllipse(in: CGRect(x: 783, y: 399.5, width: 44, height: 44))
            ctx.fillPath()
            ctx.setLineWidth(17)
            ctx.setLineCap(.round)
            ctx.addArc(center: p(609, 545), radius: 84, startAngle: -1.5, endAngle: -0.05, clockwise: false)
            ctx.strokePath()
        }

        let waves = CGMutablePath()
        if !small {
            waves.move(to: p(187, 487))
            waves.addCurve(to: p(287, 454), control1: p(217, 466), control2: p(250, 454))
            waves.addCurve(to: p(433, 522), control1: p(345, 454), control2: p(395, 482))
            waves.addCurve(to: p(268, 473), control1: p(378, 492), control2: p(322, 473))
            waves.addCurve(to: p(187, 487), control1: p(238, 473), control2: p(210, 479))
            waves.closeSubpath()
        }
        waves.move(to: p(87, 579))
        waves.addCurve(to: p(248, 517), control1: p(130, 541), control2: p(188, 517))
        waves.addCurve(to: p(588, 628), control1: p(375, 517), control2: p(465, 628))
        waves.addCurve(to: p(653, 614), control1: p(612, 628), control2: p(634, 623))
        waves.addCurve(to: p(555, 648), control1: p(627, 636), control2: p(592, 648))
        waves.addCurve(to: p(222, 544), control1: p(425, 648), control2: p(350, 544))
        waves.addCurve(to: p(87, 579), control1: p(172, 544), control2: p(125, 557))
        waves.closeSubpath()
        waves.move(to: p(168, 611))
        waves.addCurve(to: p(245, 598), control1: p(192, 602), control2: p(218, 598))
        waves.addCurve(to: p(615, 732), control1: p(375, 598), control2: p(470, 732))
        waves.addCurve(to: p(763, 683), control1: p(668, 732), control2: p(718, 715))
        waves.addCurve(to: p(596, 755), control1: p(716, 731), control2: p(657, 755))
        waves.addCurve(to: p(207, 608), control1: p(430, 755), control2: p(365, 608))
        waves.addCurve(to: p(168, 611), control1: p(193, 608), control2: p(180, 609))
        waves.closeSubpath()

        // 물결 둘레를 비운 뒤 물결을 채운다
        ctx.setLineWidth(small ? 70 : 40)
        ctx.setBlendMode(.clear)
        ctx.addPath(waves)
        ctx.drawPath(using: .fillStroke)
        ctx.setBlendMode(.normal)
        ctx.addPath(waves)
        if small {
            ctx.setLineWidth(18)
            ctx.drawPath(using: .fillStroke)
        } else {
            ctx.fillPath()
        }
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    /// 글자색을 따라가는 그림. 메뉴바와 창 안에서 쓴다. size 는 높이이고, 그림이 옆으로 길어 폭은 더 넓다.
    static func image(size: CGFloat) -> NSImage {
        let img = NSImage(size: NSSize(width: (size * 1.4).rounded(), height: size), flipped: false) { r in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            draw(in: ctx, rect: r, color: .black, small: size <= 30)
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = AppInfo.name
        return img
    }

    /// Finder·권한 창에 보이는 앱 아이콘. macOS 아이콘 규격(1024 안에 824 둥근 네모)대로 여백을 둔다.
    static func appIcon(pixels n: Int) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let fill = CGGradient(colorSpace: space, colorComponents: [0.36, 0.45, 0.66, 1, 0.20, 0.27, 0.46, 1], locations: [0, 1], count: 2) else { return nil }
        ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        let box = CGRect(x: 100, y: 100, width: 824, height: 824)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: box, cornerWidth: 185, cornerHeight: 185, transform: nil))
        ctx.clip()
        ctx.drawLinearGradient(fill, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
        ctx.restoreGState()
        draw(in: ctx, rect: box.insetBy(dx: 84, dy: 84), color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1), small: n <= 64)
        return ctx.makeImage()
    }

    /// `--app-icon 폴더.iconset`: iconutil 이 읽는 크기별 PNG 를 만든다
    static func writeIconSet(to dir: URL) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for pt in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                guard let img = appIcon(pixels: pt * scale),
                      let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
                try png.write(to: dir.appendingPathComponent("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
            }
        }
    }
}

private extension CGContext {
    /// 둥근 모서리(4분의 1 원). corner 는 모서리가 각졌을 때의 꼭짓점이다.
    func addQuadArc(to end: CGPoint, corner c: CGPoint) {
        let s = currentPointOfPath, k: CGFloat = 0.5523
        addCurve(to: end, control1: CGPoint(x: s.x + (c.x - s.x) * k, y: s.y + (c.y - s.y) * k),
                 control2: CGPoint(x: end.x + (c.x - end.x) * k, y: end.y + (c.y - end.y) * k))
    }
}
