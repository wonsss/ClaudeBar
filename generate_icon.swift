// ClaudeBar 앱 아이콘 생성기. `swift generate_icon.swift` → ClaudeBar.iconset 생성.
// build.sh 가 이어서 `iconutil -c icns` 로 .icns 변환.
//
// 테마: 점자 스피너(앱 정체성) — 그라데이션 배경 위에 흰 점자 블록 "⣿".
import AppKit

let APP = "ClaudeBar"
let GLYPH = "⣿"   // 점자 전체 셀(U+28FF) — 도트 매트릭스 모티프
let GRAD1 = NSColor(srgbRed: 0.85, green: 0.47, blue: 0.34, alpha: 1)  // Claude 코랄
let GRAD2 = NSColor(srgbRed: 0.42, green: 0.18, blue: 0.15, alpha: 1)  // 딥 브라운

func drawGlyph(_ size: CGFloat) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size * 0.58, weight: .bold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: para,
    ]
    let str = NSAttributedString(string: GLYPH, attributes: attrs)
    let bounds = str.boundingRect(with: NSSize(width: size, height: size), options: [.usesLineFragmentOrigin])
    let y = (size - bounds.height) / 2
    str.draw(with: NSRect(x: 0, y: y, width: size, height: bounds.height), options: [.usesLineFragmentOrigin])
}

func makeIcon(_ px: Int) -> Data {
    let size = CGFloat(px)
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    let bg = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size),
                          xRadius: size * 0.22, yRadius: size * 0.22)
    NSGradient(colors: [GRAD1, GRAD2])!.draw(in: bg, angle: -90)
    drawGlyph(size)
    img.unlockFocus()
    return NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .png, properties: [:])!
}

let iconset = "\(APP).iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: iconset)
try! fm.createDirectory(atPath: iconset, withIntermediateDirectories: true)
let map: [(Int, String)] = [
    (16, "icon_16x16.png"), (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"), (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"), (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"), (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"), (1024, "icon_512x512@2x.png"),
]
for (px, name) in map { try! makeIcon(px).write(to: URL(fileURLWithPath: "\(iconset)/\(name)")) }
print("✓ \(iconset) written")
