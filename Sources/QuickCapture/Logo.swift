import AppKit

/// QuickCapture 그림: Q 와 카메라 렌즈가 고리처럼 엮인 모양.
/// 앱 아이콘은 assets/logo.png 를 그대로 쓰고, 메뉴바와 창 안에서는 같은 모양을 단색 선으로 그린다. 작은 크기에서는 렌즈 선을 굵게 하고 눈금을 뺀다.
enum Logo {
    /// 그림이 차지하는 자리 (아래 좌표의 단위, 위가 0)
    private static let frame = CGRect(x: 207, y: 327, width: 610, height: 374)

    struct Ink {
        var q: CGColor, lens: CGColor, dot: CGColor
        /// 단색이면 겹친 곳에 틈을 둬야 엮인 모양이 보인다
        var gaps = false
        static func one(_ c: CGColor) -> Ink { Ink(q: c, lens: c, dot: c, gaps: true) }
        /// 앱 아이콘 그림의 색
        static let icon = Ink(q: CGColor(srgbRed: 0.20, green: 0.22, blue: 0.26, alpha: 1), lens: CGColor(srgbRed: 0.72, green: 0.65, blue: 0.60, alpha: 1),
                              dot: CGColor(srgbRed: 0.89, green: 0.54, blue: 0.32, alpha: 1))
    }

    /// rect 안에 비율을 지켜 가운데에 그린다. 위가 큰 y 인 보통 좌표계 기준.
    static func draw(in ctx: CGContext, rect: CGRect, ink: Ink, small: Bool = false) {
        let k = min(rect.width / frame.width, rect.height / frame.height)
        ctx.saveGState()
        ctx.translateBy(x: rect.midX - frame.midX * k, y: rect.midY + frame.midY * k)
        ctx.scaleBy(x: k, y: -k)
        ctx.setLineCap(.round)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func line(_ a: CGPoint, _ b: CGPoint) -> CGPath { let l = CGMutablePath(); l.move(to: a); l.addLine(to: b); return l }
        func stroke(_ path: CGPath, _ width: CGFloat, _ color: CGColor) {
            ctx.setStrokeColor(color); ctx.setLineWidth(width); ctx.addPath(path); ctx.strokePath()
        }
        /// 위로 지나가는 선의 둘레를 비워 엮인 곳이 단색으로도 보이게 한다
        func cut(_ path: CGPath, _ width: CGFloat) {
            ctx.setBlendMode(.clear); stroke(path, width, ink.q); ctx.setBlendMode(.normal)
        }
        let qw: CGFloat = 62, lw: CGFloat = small ? 36 : 27, gap: CGFloat = !ink.gaps ? 0 : small ? 17 : 12
        let q = CGPath(ellipseIn: CGRect(x: 207 + qw / 2, y: 334 + qw / 2, width: 336 - qw, height: 356 - qw), transform: nil)
        let tail = line(p(408, 565), p(522, 678))
        let lens = CGPath(ellipseIn: CGRect(x: 452 + lw / 2, y: 328 + lw / 2, width: 364 - lw, height: 364 - lw), transform: nil)

        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        stroke(q, qw, ink.q)
        // 위쪽에서는 렌즈가 Q 위로 지나간다
        cut(lens, lw + gap * 2)
        stroke(lens, lw, ink.lens)
        if !small {
            // 왼쪽 눈금은 Q 와 겹쳐 단색으로는 알아볼 수 없어 뺀다
            for tick in [line(p(634, 350), p(634, 394)), line(p(634, 630), p(634, 672)), line(p(751, 512), p(796, 512))] { stroke(tick, 18, ink.lens) }
        }
        // 셔터 버튼
        var turn = CGAffineTransform(translationX: 749, y: 358).rotated(by: 0.62)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -27, y: -19, width: 54, height: 38), cornerWidth: 10, cornerHeight: 10, transform: &turn))
        ctx.setFillColor(ink.lens)
        ctx.fillPath()
        // 아래쪽에서는 Q 가 렌즈 위로 지나간다
        ctx.saveGState()
        ctx.clip(to: CGRect(x: 380, y: small ? 560 : 548, width: 200, height: 160))
        cut(q, qw + gap * 2)
        cut(tail, 45 + gap * 2)
        ctx.restoreGState()
        ctx.saveGState()
        ctx.clip(to: CGRect(x: 200, y: small ? 560 : 548, width: 400, height: 160))
        stroke(q, qw, ink.q)
        ctx.restoreGState()
        stroke(tail, 45, ink.q)
        ctx.setFillColor(ink.dot)
        ctx.fillEllipse(in: CGRect(x: 586, y: 463, width: 98, height: 98))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    /// 글자색을 따라가는 그림. 메뉴바와 창 안에서 쓴다. size 는 높이이고, 그림이 옆으로 길어 폭은 더 넓다.
    static func image(size: CGFloat) -> NSImage {
        let img = NSImage(size: NSSize(width: (size * 1.4).rounded(), height: size), flipped: false) { r in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            draw(in: ctx, rect: r, ink: .one(.black), small: size <= 30)
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = AppInfo.name
        return img
    }

    /// Finder·권한 창에 보이는 앱 아이콘. macOS 아이콘 규격(1024 안에 824 둥근 네모)대로 여백을 둔다.
    /// 아주 작을 때는 그림이 뭉개져서 같은 색의 선으로 그린다.
    static func appIcon(pixels n: Int, art: CGImage) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        ctx.interpolationQuality = .high
        let box = CGRect(x: 100, y: 100, width: 824, height: 824)
        ctx.addPath(CGPath(roundedRect: box, cornerWidth: 185, cornerHeight: 185, transform: nil))
        ctx.clip()
        if n > 32 {
            ctx.draw(art, in: box)
        } else {
            ctx.setFillColor(CGColor(srgbRed: 0.97, green: 0.96, blue: 0.93, alpha: 1))
            ctx.fill(box)
            draw(in: ctx, rect: box.insetBy(dx: 60, dy: 60), ink: .icon, small: true)
        }
        return ctx.makeImage()
    }

    /// `--app-icon 폴더.iconset 그림.png`: iconutil 이 읽는 크기별 PNG 를 만든다
    static func writeIconSet(to dir: URL, art file: URL) throws {
        guard let art = NSBitmapImageRep(data: try Data(contentsOf: file))?.cgImage else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for pt in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                guard let img = appIcon(pixels: pt * scale, art: art),
                      let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
                try png.write(to: dir.appendingPathComponent("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
            }
        }
    }
}
