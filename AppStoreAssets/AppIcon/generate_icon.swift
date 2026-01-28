#!/usr/bin/env swift

import Cocoa

// アイコンサイズ
let iconSize: CGFloat = 1024

// 画像を作成
let image = NSImage(size: NSSize(width: iconSize, height: iconSize))

image.lockFocus()

// グラデーション背景（オレンジ → 赤）
let gradient = NSGradient(colors: [
    NSColor(red: 1.0, green: 0.427, blue: 0.118, alpha: 1.0),  // #FF6D1E
    NSColor(red: 0.902, green: 0.224, blue: 0.275, alpha: 1.0)  // #E63946
])!

let rect = NSRect(x: 0, y: 0, width: iconSize, height: iconSize)
gradient.draw(in: rect, angle: -45)

// 白い三角形（勾配のシンボル）を描画
let trianglePath = NSBezierPath()
let triangleSize: CGFloat = 400
let triangleX: CGFloat = 312
let triangleY: CGFloat = 280

// 直角三角形
trianglePath.move(to: NSPoint(x: triangleX, y: triangleY))  // 左下
trianglePath.line(to: NSPoint(x: triangleX + triangleSize, y: triangleY))  // 右下
trianglePath.line(to: NSPoint(x: triangleX + triangleSize, y: triangleY + triangleSize * 0.7))  // 右上
trianglePath.close()

NSColor.white.setFill()
trianglePath.fill()

// 角度の円弧を描画
let arcPath = NSBezierPath()
let arcRadius: CGFloat = 80
let arcCenter = NSPoint(x: triangleX, y: triangleY)

arcPath.appendArc(
    withCenter: arcCenter,
    radius: arcRadius,
    startAngle: 0,
    endAngle: 35,
    clockwise: false
)

NSColor.white.withAlphaComponent(0.6).setStroke()
arcPath.lineWidth = 8
arcPath.stroke()

// "fx" テキストを描画（計算のシンボル）
let textAttributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 180, weight: .bold),
    .foregroundColor: NSColor.white
]

let text = "∠"
let textSize = text.size(withAttributes: textAttributes)
let textX = (iconSize - textSize.width) / 2 - 50
let textY = iconSize - 350

text.draw(at: NSPoint(x: textX, y: textY), withAttributes: textAttributes)

// 定規の目盛りを描画（上部）
let rulerPath = NSBezierPath()
let rulerY: CGFloat = 800
let rulerStartX: CGFloat = 200
let rulerEndX: CGFloat = 824

rulerPath.move(to: NSPoint(x: rulerStartX, y: rulerY))
rulerPath.line(to: NSPoint(x: rulerEndX, y: rulerY))

// 目盛り
for i in 0...6 {
    let x = rulerStartX + CGFloat(i) * ((rulerEndX - rulerStartX) / 6)
    let tickHeight: CGFloat = i % 2 == 0 ? 40 : 25
    rulerPath.move(to: NSPoint(x: x, y: rulerY))
    rulerPath.line(to: NSPoint(x: x, y: rulerY - tickHeight))
}

NSColor.white.withAlphaComponent(0.8).setStroke()
rulerPath.lineWidth = 6
rulerPath.stroke()

image.unlockFocus()

// PNGとして保存
if let tiffData = image.tiffRepresentation,
   let bitmapRep = NSBitmapImageRep(data: tiffData),
   let pngData = bitmapRep.representation(using: .png, properties: [:]) {

    let outputPath = "./AppIcon_1024x1024.png"
    let url = URL(fileURLWithPath: outputPath)

    do {
        try pngData.write(to: url)
        print("✅ アイコンを保存しました: \(outputPath)")
    } catch {
        print("❌ 保存に失敗しました: \(error)")
    }
}
