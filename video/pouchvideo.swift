// Renderiza el vídeo explicativo de PouchKit: imagen (CoreGraphics), música y efectos sintetizados, y MP4 (H.264 + AAC).
// Uso: pouchvideo <dir_trabajo> <salida.mp4> <poster.jpg> [preview t1,t2,...]
// Lo llama video/generar.sh. Toda la música y los efectos se sintetizan aquí; no usa muestras externas.
import AVFoundation
import AppKit
import CoreText
import Foundation

let W = 1920
let H = 1080
let FPS = 30
let SC: CGFloat = 1.5  // 1280x720 lógico -> 1920x1080
let args = CommandLine.arguments
let workDir = URL(fileURLWithPath: args[1])
let finalURL = URL(fileURLWithPath: args[2])
let posterURL = URL(fileURLWithPath: args[3])

// MARK: - Utilidades

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(
    srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
    blue: CGFloat(hex & 0xff) / 255, alpha: a)
}
let ACC: UInt32 = 0x5EE6D0
let AMBER: UInt32 = 0xFFBF5A
let INK: UInt32 = 0xF2F5FA
let MUTE: UInt32 = 0x8B95A7
let RED: UInt32 = 0xFF5F57

func clamp(_ x: CGFloat, _ a: CGFloat = 0, _ b: CGFloat = 1) -> CGFloat { min(max(x, a), b) }
func prog(_ t: CGFloat, _ a: CGFloat, _ d: CGFloat) -> CGFloat { clamp((t - a) / d) }
func eo(_ x: CGFloat) -> CGFloat { 1 - pow(1 - x, 4) }
func eio(_ x: CGFloat) -> CGFloat { x < 0.5 ? 8 * x * x * x * x : 1 - pow(-2 * x + 2, 4) / 2 }
func back(_ x: CGFloat) -> CGFloat {
  let c1: CGFloat = 1.70158
  let c3: CGFloat = c1 + 1
  return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2)
}
func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
func lerpP(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
  CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))
}

var SA: CGFloat = 1  // alfa de la escena actual
func alpha(_ c: CGContext, _ a: CGFloat) { c.setAlpha(clamp(SA * a)) }

func ctFont(_ size: CGFloat, _ w: NSFont.Weight) -> CTFont { NSFont.systemFont(ofSize: size, weight: w) as CTFont }
func makeLine(_ s: String, _ size: CGFloat, _ w: NSFont.Weight, _ color: CGColor, _ tracking: CGFloat) -> CTLine {
  let attrs: [NSAttributedString.Key: Any] = [
    NSAttributedString.Key(kCTFontAttributeName as String): ctFont(size, w),
    NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
    NSAttributedString.Key(kCTKernAttributeName as String): tracking,
  ]
  return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
}
func textWidth(_ s: String, _ size: CGFloat, _ w: NSFont.Weight = .regular, tracking: CGFloat = 0) -> CGFloat {
  CGFloat(CTLineGetTypographicBounds(makeLine(s, size, w, rgb(0), tracking), nil, nil, nil))
}
@discardableResult
func text(
  _ c: CGContext, _ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight = .regular,
  _ color: CGColor, align: Int = -1, tracking: CGFloat = 0
) -> CGFloat {
  let l = makeLine(s, size, w, color, tracking)
  let width = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
  var ox = x
  if align == 0 { ox -= width / 2 } else if align == 1 { ox -= width }
  c.saveGState()
  c.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
  c.textPosition = CGPoint(x: ox, y: y)
  CTLineDraw(l, c)
  c.restoreGState()
  return width
}

func rr(_ r: CGRect, _ rad: CGFloat) -> CGPath {
  let k = min(rad, min(r.width, r.height) / 2)
  return CGPath(roundedRect: r, cornerWidth: k, cornerHeight: k, transform: nil)
}
func fill(_ c: CGContext, _ p: CGPath, _ col: CGColor) {
  c.addPath(p)
  c.setFillColor(col)
  c.fillPath()
}
func stroke(_ c: CGContext, _ p: CGPath, _ col: CGColor, _ w: CGFloat) {
  c.addPath(p)
  c.setStrokeColor(col)
  c.setLineWidth(w)
  c.strokePath()
}
func circle(_ p: CGPoint, _ r: CGFloat) -> CGPath {
  CGPath(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r), transform: nil)
}
func shadow(_ c: CGContext, _ dy: CGFloat, _ blur: CGFloat, _ a: CGFloat) {
  c.setShadow(offset: CGSize(width: 0, height: -dy * SC), blur: blur * SC, color: rgb(0, a))
}

// MARK: - Elementos

func background(_ c: CGContext, _ t: CGFloat) {
  c.setFillColor(rgb(0x06080D))
  c.fill(CGRect(x: 0, y: 0, width: 1280, height: 720))
  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  let g1 = CGGradient(colorsSpace: space, colors: [rgb(0x12303A, 0.85), rgb(0x0A121A, 0.35), rgb(0x06080D, 0)] as CFArray, locations: [0, 0.45, 1])!
  let drift = 40 * sin(t * 0.25)
  c.drawRadialGradient(g1, startCenter: CGPoint(x: 640 + drift, y: -80), startRadius: 0, endCenter: CGPoint(x: 640 + drift, y: -80), endRadius: 760, options: [])
  let g2 = CGGradient(colorsSpace: space, colors: [rgb(ACC, 0.07), rgb(ACC, 0)] as CFArray, locations: [0, 1])!
  c.drawRadialGradient(g2, startCenter: CGPoint(x: 1180, y: 760), startRadius: 0, endCenter: CGPoint(x: 1180, y: 760), endRadius: 520, options: [])
  // rejilla de puntos
  c.setFillColor(rgb(0xFFFFFF, 0.035))
  var y: CGFloat = 20
  while y < 720 {
    var x: CGFloat = 20
    while x < 1280 {
      c.fill(CGRect(x: x - 0.75, y: y - 0.75, width: 1.5, height: 1.5))
      x += 32
    }
    y += 32
  }
  // viñeta
  let g3 = CGGradient(colorsSpace: space, colors: [rgb(0, 0), rgb(0, 0.55)] as CFArray, locations: [0.55, 1])!
  c.drawRadialGradient(g3, startCenter: CGPoint(x: 640, y: 360), startRadius: 0, endCenter: CGPoint(x: 640, y: 360), endRadius: 820, options: [])
}

func rings(_ c: CGContext, _ center: CGPoint, _ t: CGFloat, _ a: CGFloat) {
  c.saveGState()
  for i in 0..<7 {
    let r = 110 + CGFloat(i) * 72 + 10 * sin(t * 0.8 + CGFloat(i))
    alpha(c, a * (0.11 - CGFloat(i) * 0.012))
    stroke(c, circle(center, r), rgb(ACC), 1.2)
  }
  // onda que se expande
  let w = (t * 0.35).truncatingRemainder(dividingBy: 1)
  alpha(c, a * 0.18 * (1 - w))
  stroke(c, circle(center, 90 + w * 520), rgb(ACC), 1.5)
  c.restoreGState()
}

func logo(_ c: CGContext, _ center: CGPoint, _ size: CGFloat, _ a: CGFloat, _ t: CGFloat) {
  guard a > 0.001 else { return }
  c.saveGState()
  alpha(c, a)
  let r = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
  shadow(c, 14, 40, 0.6)
  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  c.addPath(rr(r, size * 0.24))
  c.clip()
  let g = CGGradient(colorsSpace: space, colors: [rgb(0x18403F), rgb(0x0B1A20)] as CFArray, locations: [0, 1])!
  c.drawLinearGradient(g, start: CGPoint(x: r.minX, y: r.minY), end: CGPoint(x: r.maxX, y: r.maxY), options: [])
  c.resetClip()
  c.setShadow(offset: .zero, blur: 0, color: nil)
  stroke(c, rr(r.insetBy(dx: 0.75, dy: 0.75), size * 0.24), rgb(ACC, 0.55), 1.5)
  // anillo menta alrededor del botón rojo
  let rc = size * 0.2
  c.addArc(center: center, radius: size * 0.33, startAngle: -.pi / 2 + t * 0.6, endAngle: .pi * 1.1 + t * 0.6, clockwise: false)
  c.setStrokeColor(rgb(ACC))
  c.setLineWidth(size * 0.045)
  c.setLineCap(.round)
  c.strokePath()
  fill(c, circle(center, rc), rgb(RED))
  c.setStrokeColor(rgb(0x5A1210))
  c.setLineWidth(size * 0.045)
  let k = rc * 0.42
  c.move(to: CGPoint(x: center.x - k, y: center.y - k))
  c.addLine(to: CGPoint(x: center.x + k, y: center.y + k))
  c.move(to: CGPoint(x: center.x + k, y: center.y - k))
  c.addLine(to: CGPoint(x: center.x - k, y: center.y + k))
  c.strokePath()
  c.restoreGState()
}

struct Win {
  var rect: CGRect
  var title: String
  var dirty = false
  var red: CGPoint { CGPoint(x: rect.minX + 20, y: rect.minY + 16) }
}

func window(
  _ c: CGContext, _ w: Win, a: CGFloat, scale: CGFloat = 1, dy: CGFloat = 0, hover: CGFloat = 0,
  glow: CGFloat = 0, glowColor: UInt32 = ACC, lines: [CGFloat] = [0.62, 0.86, 0.74, 0.9, 0.48, 0.8, 0.66]
) {
  guard a > 0.001 else { return }
  let r = w.rect
  c.saveGState()
  alpha(c, a)
  c.translateBy(x: r.midX, y: r.midY + dy)
  c.scaleBy(x: scale, y: scale)
  c.translateBy(x: -r.midX, y: -r.midY)
  c.saveGState()
  shadow(c, 24, 60, 0.55)
  fill(c, rr(r, 12), rgb(0x161A22))
  c.restoreGState()
  // barra de título
  c.saveGState()
  c.addPath(rr(r, 12))
  c.clip()
  c.setFillColor(rgb(0x1F242E))
  c.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: 32))
  c.setFillColor(rgb(0x2B313C))
  c.fill(CGRect(x: r.minX, y: r.minY + 32, width: r.width, height: 1))
  c.restoreGState()
  stroke(c, rr(r.insetBy(dx: 0.5, dy: 0.5), 12), rgb(0xFFFFFF, 0.08), 1)
  let cols: [UInt32] = [RED, 0xFEBC2E, 0x28C840]
  for (i, col) in cols.enumerated() {
    fill(c, circle(CGPoint(x: r.minX + 20 + CGFloat(i) * 20, y: r.minY + 16), 6.5), rgb(col))
  }
  let rp = w.red
  if hover > 0 {
    c.saveGState()
    alpha(c, a * hover)
    c.setStrokeColor(rgb(0x4D0A08))
    c.setLineWidth(1.6)
    c.setLineCap(.round)
    c.move(to: CGPoint(x: rp.x - 2.8, y: rp.y - 2.8))
    c.addLine(to: CGPoint(x: rp.x + 2.8, y: rp.y + 2.8))
    c.move(to: CGPoint(x: rp.x + 2.8, y: rp.y - 2.8))
    c.addLine(to: CGPoint(x: rp.x - 2.8, y: rp.y + 2.8))
    c.strokePath()
    c.restoreGState()
  } else if w.dirty {
    fill(c, circle(rp, 2.4), rgb(0x4D0A08))
  }
  text(c, w.title, r.midX, r.minY + 21, 13, .medium, rgb(0xAEB6C2), align: 0)
  // líneas de texto simuladas
  for (i, f) in lines.enumerated() {
    let y = r.minY + 58 + CGFloat(i) * 24
    if y > r.maxY - 24 { break }
    fill(c, rr(CGRect(x: r.minX + 28, y: y, width: (r.width - 56) * f, height: 9), 4.5), rgb(0x2A303B))
  }
  if glow > 0 {
    alpha(c, a * glow)
    stroke(c, rr(r.insetBy(dx: -4, dy: -4), 15), rgb(glowColor, 0.9), 2)
    alpha(c, a * glow * 0.35)
    stroke(c, rr(r.insetBy(dx: -9, dy: -9), 19), rgb(glowColor, 0.6), 2)
  }
  c.restoreGState()
}

func cursor(_ c: CGContext, _ p: CGPoint, press: CGFloat = 0, a: CGFloat = 1) {
  guard a > 0.001 else { return }
  c.saveGState()
  alpha(c, a)
  c.translateBy(x: p.x, y: p.y)
  let k = 1.35 * (1 - 0.14 * press)
  c.scaleBy(x: k, y: k)
  let pts: [CGPoint] = [
    CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 17), CGPoint(x: 4.2, y: 13), CGPoint(x: 7, y: 19.6),
    CGPoint(x: 9.6, y: 18.5), CGPoint(x: 6.8, y: 12.2), CGPoint(x: 12.2, y: 12.2),
  ]
  let path = CGMutablePath()
  path.addLines(between: pts)
  path.closeSubpath()
  c.setShadow(offset: CGSize(width: 0, height: -2 * SC), blur: 5 * SC, color: rgb(0, 0.5))
  fill(c, path, rgb(0xFFFFFF))
  c.setShadow(offset: .zero, blur: 0, color: nil)
  c.setLineJoin(.round)
  stroke(c, path, rgb(0x000000), 1.1)
  c.restoreGState()
}

struct Move {
  var to: CGPoint
  var t0: CGFloat
  var t1: CGFloat
  var bend: CGFloat
}
func cursorPos(_ start: CGPoint, _ moves: [Move], _ t: CGFloat) -> CGPoint {
  var p = start
  for m in moves {
    if t <= m.t0 { return p }
    let u = eio(prog(t, m.t0, m.t1 - m.t0))
    let mid = lerpP(p, m.to, 0.5)
    let dx = m.to.x - p.x
    let dy = m.to.y - p.y
    let ctrl = CGPoint(x: mid.x - dy * m.bend, y: mid.y + dx * m.bend)
    let a = lerpP(p, ctrl, u)
    let b = lerpP(ctrl, m.to, u)
    let q = lerpP(a, b, u)
    if t < m.t1 { return q }
    p = m.to
  }
  return p
}
func trail(_ c: CGContext, _ start: CGPoint, _ moves: [Move], _ t: CGFloat) {
  let n = 26
  var prev = cursorPos(start, moves, t - 0.42)
  c.saveGState()
  c.setLineCap(.round)
  for i in 1...n {
    let tt = t - 0.42 + 0.42 * CGFloat(i) / CGFloat(n)
    let p = cursorPos(start, moves, tt)
    if hypot(p.x - prev.x, p.y - prev.y) > 0.3 {
      alpha(c, 0.85 * CGFloat(i) / CGFloat(n))
      c.setStrokeColor(rgb(ACC))
      c.setLineWidth(1 + 2.6 * CGFloat(i) / CGFloat(n))
      c.move(to: prev)
      c.addLine(to: p)
      c.strokePath()
    }
    prev = p
  }
  c.restoreGState()
}

func ping(_ c: CGContext, _ p: CGPoint, _ u: CGFloat, _ col: UInt32 = ACC) {
  guard u > 0 && u < 1 else { return }
  c.saveGState()
  for k in 0..<2 {
    let v = clamp(u * 1.25 - CGFloat(k) * 0.25)
    if v <= 0 || v >= 1 { continue }
    alpha(c, (1 - v) * 0.9)
    stroke(c, circle(p, 8 + eo(v) * 46), rgb(col), 2.2 - CGFloat(k) * 0.6)
  }
  c.restoreGState()
}

enum Icon { case none, dot, check, pause, warn }
func iconDraw(_ c: CGContext, _ icon: Icon, _ p: CGPoint, _ r: CGFloat, _ col: UInt32, _ t: CGFloat) {
  switch icon {
  case .none: break
  case .dot:
    let pulse = 0.5 + 0.5 * sin(t * 6)
    fill(c, circle(p, r * (0.9 + 0.5 * pulse)), rgb(col, 0.25))
    fill(c, circle(p, r * 0.55), rgb(col))
  case .check:
    fill(c, circle(p, r), rgb(col))
    c.setStrokeColor(rgb(0x05201C))
    c.setLineWidth(r * 0.24)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.move(to: CGPoint(x: p.x - r * 0.42, y: p.y + r * 0.02))
    c.addLine(to: CGPoint(x: p.x - r * 0.1, y: p.y + r * 0.34))
    c.addLine(to: CGPoint(x: p.x + r * 0.45, y: p.y - r * 0.3))
    c.strokePath()
  case .pause:
    fill(c, circle(p, r), rgb(col))
    c.setFillColor(rgb(0x05201C))
    c.fill(CGRect(x: p.x - r * 0.36, y: p.y - r * 0.4, width: r * 0.24, height: r * 0.8))
    c.fill(CGRect(x: p.x + r * 0.12, y: p.y - r * 0.4, width: r * 0.24, height: r * 0.8))
  case .warn:
    fill(c, circle(p, r), rgb(col))
    text(c, "!", p.x, p.y + r * 0.42, r * 1.2, .heavy, rgb(0x2A1A00), align: 0)
  }
}

// Píldora de paso numerado (abajo, como guía de la escena)
func stepPill(_ c: CGContext, _ num: Int, _ s: String, _ t: CGFloat, _ appear: CGFloat) {
  guard appear > 0.001 else { return }
  let size: CGFloat = 18
  let tw = textWidth(s, size, .semibold)
  let h: CGFloat = 46
  let w = tw + 24 + 30 + 22
  let y: CGFloat = 640 + (1 - eo(appear)) * 16
  let r = CGRect(x: 640 - w / 2, y: y - h / 2, width: w, height: h)
  c.saveGState()
  alpha(c, eo(appear))
  shadow(c, 10, 30, 0.5)
  fill(c, rr(r, h / 2), rgb(0x0E131B, 0.92))
  c.setShadow(offset: .zero, blur: 0, color: nil)
  stroke(c, rr(r.insetBy(dx: 0.5, dy: 0.5), h / 2), rgb(0xFFFFFF, 0.12), 1)
  let cp = CGPoint(x: r.minX + 12 + 15, y: r.midY)
  fill(c, circle(cp, 14), rgb(ACC))
  text(c, "\(num)", cp.x, cp.y + 5.5, 15, .bold, rgb(0x05201C), align: 0)
  text(c, s, cp.x + 15 + 12, r.midY + 6.3, size, .semibold, rgb(INK))
  c.restoreGState()
}

// Etiqueta pequeña con icono
func chip(_ c: CGContext, _ s: String, _ x: CGFloat, _ y: CGFloat, _ icon: Icon, _ col: UInt32, _ appear: CGFloat, _ t: CGFloat, size: CGFloat = 15) {
  guard appear > 0.001 else { return }
  let tw = textWidth(s, size, .medium)
  let h: CGFloat = size * 2.25
  let iconW: CGFloat = icon == .none ? 0 : size * 1.5
  let w = tw + iconW + 30
  let k = back(clamp(appear))
  c.saveGState()
  alpha(c, clamp(appear * 1.4))
  c.translateBy(x: x, y: y)
  c.scaleBy(x: 0.85 + 0.15 * k, y: 0.85 + 0.15 * k)
  let r = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
  shadow(c, 8, 24, 0.45)
  fill(c, rr(r, h / 2), rgb(0x111720, 0.95))
  c.setShadow(offset: .zero, blur: 0, color: nil)
  stroke(c, rr(r.insetBy(dx: 0.5, dy: 0.5), h / 2), rgb(col, 0.45), 1)
  if icon != .none { iconDraw(c, icon, CGPoint(x: r.minX + 15 + size * 0.5, y: 0), size * 0.55, col, t) }
  text(c, s, r.minX + 15 + iconW, size * 0.36, size, .medium, rgb(INK))
  c.restoreGState()
}

func keycap(_ c: CGContext, _ center: CGPoint, _ label: String, _ press: CGFloat, _ appear: CGFloat) {
  guard appear > 0.001 else { return }
  let w: CGFloat = 150
  let h: CGFloat = 62
  let dy = press * 4
  c.saveGState()
  alpha(c, eo(appear))
  c.translateBy(x: 0, y: (1 - eo(appear)) * 14)
  let base = CGRect(x: center.x - w / 2, y: center.y - h / 2 + 5, width: w, height: h)
  shadow(c, 12, 30, 0.5)
  fill(c, rr(base, 12), rgb(0x0B0E13))
  c.setShadow(offset: .zero, blur: 0, color: nil)
  let top = CGRect(x: center.x - w / 2, y: center.y - h / 2 + dy, width: w, height: h)
  fill(c, rr(top, 12), rgb(0x1E242E))
  stroke(c, rr(top.insetBy(dx: 0.75, dy: 0.75), 12), press > 0.01 ? rgb(ACC, 0.4 + 0.6 * press) : rgb(0xFFFFFF, 0.12), 1.5)
  if press > 0.01 {
    alpha(c, eo(appear) * press * 0.25)
    fill(c, rr(top, 12), rgb(ACC))
    alpha(c, eo(appear))
  }
  text(c, label, center.x, center.y + 8 + dy, 22, .semibold, rgb(INK), align: 0)
  c.restoreGState()
}

// Barra de menús simulada. Devuelve el centro del elemento de estado.
let statusCenter = CGPoint(x: 1160, y: 14)
func menuBar(_ c: CGContext, _ a: CGFloat, app: String, appAlpha: CGFloat, status: String, statusColor: UInt32, highlight: CGFloat, flash: CGFloat) {
  guard a > 0.001 else { return }
  c.saveGState()
  alpha(c, a)
  c.setFillColor(rgb(0x0C0F15, 0.94))
  c.fill(CGRect(x: -1200, y: -200, width: 3680, height: 228))
  c.setFillColor(rgb(0xFFFFFF, 0.07))
  c.fill(CGRect(x: -1200, y: 28, width: 3680, height: 1))
  fill(c, rr(CGRect(x: 16, y: 7, width: 14, height: 14), 4), rgb(0x9AA3AD))
  alpha(c, a * appAlpha)
  var x: CGFloat = 44
  x += text(c, app, x, 19, 13.5, .bold, rgb(INK)) + 22
  for item in ["Archivo", "Edición", "Formato", "Ventana"] {
    x += text(c, item, x, 19, 13.5, .regular, rgb(0xC9CFD8)) + 20
  }
  alpha(c, a)
  text(c, "10:41", 1262, 19, 13.5, .medium, rgb(0xC9CFD8), align: 1)
  // batería
  stroke(c, rr(CGRect(x: 1196, y: 9, width: 20, height: 10), 3), rgb(0xC9CFD8), 1)
  fill(c, rr(CGRect(x: 1198, y: 11, width: 13, height: 6), 1.5), rgb(0xC9CFD8))
  let sw = textWidth(status, 13.5, .bold) + 18
  let sr = CGRect(x: statusCenter.x - sw / 2, y: 4, width: sw, height: 20)
  if highlight > 0 {
    alpha(c, a * highlight)
    fill(c, rr(sr, 6), rgb(0xFFFFFF, 0.18))
    alpha(c, a)
  }
  if flash > 0 {
    alpha(c, a * flash)
    fill(c, rr(sr.insetBy(dx: -3, dy: -2), 8), rgb(ACC, 0.35))
    alpha(c, a)
  }
  text(c, status, statusCenter.x, 19, 13.5, .bold, rgb(statusColor), align: 0)
  c.restoreGState()
}

func toggle(_ c: CGContext, _ center: CGPoint, _ on: CGFloat) {
  let r = CGRect(x: center.x - 21, y: center.y - 12.5, width: 42, height: 25)
  fill(c, rr(r, 12.5), rgb(0x3A404C))
  if on > 0 {
    c.saveGState()
    alpha(c, on)
    fill(c, rr(r, 12.5), rgb(ACC))
    c.restoreGState()
  }
  let kx = lerp(r.minX + 12.5, r.maxX - 12.5, eio(on))
  c.saveGState()
  c.setShadow(offset: CGSize(width: 0, height: -1 * SC), blur: 3 * SC, color: rgb(0, 0.4))
  fill(c, circle(CGPoint(x: kx, y: center.y), 10.5), rgb(0xFFFFFF))
  c.restoreGState()
}

// MARK: - Escenas

enum Sfx { case click, whoosh, softWhoosh, pop, chime, key, keyUp, riser }

struct Scene {
  var dur: CGFloat
  var sfx: [(CGFloat, Sfx)]
  var content: (CGContext, CGFloat) -> Void
  var overlay: (CGContext, CGFloat) -> Void
}

let winA = Win(rect: CGRect(x: 330, y: 150, width: 520, height: 330), title: "Notas.txt")
let winB = Win(rect: CGRect(x: 440, y: 222, width: 520, height: 330), title: "Lista.txt")

func winAppear(_ t: CGFloat, _ d: CGFloat) -> (CGFloat, CGFloat) {
  let u = eo(prog(t, d, 0.55))
  return (u, (1 - u) * 24)
}
func press(_ t: CGFloat, _ at: CGFloat) -> CGFloat {
  if t < at || t > at + 0.22 { return 0 }
  return sin(.pi * (t - at) / 0.22)
}
func hoverNear(_ p: CGPoint, _ q: CGPoint) -> CGFloat { clamp(1 - (hypot(p.x - q.x, p.y - q.y) - 10) / 30) }

var scenes: [Scene] = []

// 1. Intro
scenes.append(
  Scene(
    dur: 5.0, sfx: [(0.0, .riser), (0.3, .pop), (0.75, .softWhoosh), (1.15, .softWhoosh)],
    content: { c, t in
      rings(c, CGPoint(x: 640, y: 330), t, eo(prog(t, 0, 1.2)))
      let la = back(prog(t, 0.25, 0.7))
      logo(c, CGPoint(x: 548, y: 190), 74 * (0.6 + 0.4 * la), clamp(prog(t, 0.25, 0.3)), t)
      c.saveGState()
      alpha(c, eo(prog(t, 0.4, 0.5)))
      text(c, "PouchKit", 600, 205, 44, .bold, rgb(INK), tracking: -1.2)
      c.restoreGState()
      let a1 = eo(prog(t, 0.75, 0.7))
      c.saveGState()
      alpha(c, a1)
      text(c, "Un clic.", 640, 362 + (1 - a1) * 30, 104, .bold, rgb(INK), align: 0, tracking: -4.5)
      c.restoreGState()
      let a2 = eo(prog(t, 1.15, 0.7))
      c.saveGState()
      alpha(c, a2)
      text(c, "Toda la app.", 640, 470 + (1 - a2) * 30, 104, .bold, rgb(ACC), align: 0, tracking: -4.5)
      c.restoreGState()
      let a3 = eo(prog(t, 1.7, 0.6))
      c.saveGState()
      alpha(c, a3)
      text(c, "Sal de una aplicación con el botón rojo de cualquiera de sus ventanas.", 640, 540, 21, .regular, rgb(0xB4BDC9), align: 0)
      c.restoreGState()
    }, overlay: { _, _ in }))

// 2. El problema
let m2: [Move] = [Move(to: winB.red, t0: 0.9, t1: 2.2, bend: 0.22), Move(to: CGPoint(x: 760, y: 600), t0: 3.0, t1: 4.1, bend: -0.2)]
let s2start = CGPoint(x: 980, y: 610)
scenes.append(
  Scene(
    dur: 8.3, sfx: [(0.45, .pop), (2.4, .click), (2.5, .softWhoosh), (3.7, .pop)],
    content: { c, t in
      let (aa, da) = winAppear(t, 0)
      let (ab, db) = winAppear(t, 0.15)
      let glow = eo(prog(t, 3.7, 0.5)) * (0.75 + 0.25 * sin(t * 4))
      window(c, winA, a: aa, dy: da, glow: glow, glowColor: AMBER)
      let p = cursorPos(s2start, m2, t)
      let close = eo(prog(t, 2.5, 0.35))
      window(c, winB, a: ab * (1 - close), scale: 1 - 0.08 * close, dy: db, hover: t < 2.5 ? hoverNear(p, winB.red) : 0)
      chip(c, "Notas.txt sigue abierta", 590, 128, .dot, AMBER, prog(t, 3.7, 0.45), t)
      chip(c, "La app sigue en marcha", 128, 64, .dot, AMBER, prog(t, 4.6, 0.45), t)
      cursor(c, p, press: press(t, 2.4), a: eo(prog(t, 0.6, 0.3)))
    },
    overlay: { c, t in stepPill(c, 1, "Cerrar una ventana no cierra la app", t, prog(t, 0.45, 0.5)) }))

// 3. Clic con PouchKit
let m3: [Move] = [Move(to: winB.red, t0: 0.7, t1: 2.1, bend: -0.28), Move(to: CGPoint(x: 900, y: 590), t0: 3.0, t1: 4.0, bend: 0.2)]
let s3start = CGPoint(x: 1060, y: 640)
scenes.append(
  Scene(
    dur: 6.8, sfx: [(0.4, .pop), (2.3, .click), (2.5, .whoosh), (3.35, .chime)],
    content: { c, t in
      let (aa, da) = winAppear(t, 0)
      let (ab, db) = winAppear(t, 0.12)
      let cb = eo(prog(t, 2.45, 0.4))
      let ca = eo(prog(t, 2.58, 0.4))
      window(c, winA, a: aa * (1 - ca), scale: 1 - 0.1 * ca, dy: da)
      let p = cursorPos(s3start, m3, t)
      window(c, winB, a: ab * (1 - cb), scale: 1 - 0.1 * cb, dy: db, hover: t < 2.45 ? hoverNear(p, winB.red) : 0)
      ping(c, winB.red, prog(t, 2.3, 0.8))
      // tarjeta de resultado
      let k = prog(t, 3.3, 0.55)
      if k > 0 {
        let s = back(k)
        c.saveGState()
        alpha(c, clamp(k * 1.6))
        c.translateBy(x: 640, y: 330)
        c.scaleBy(x: 0.8 + 0.2 * s, y: 0.8 + 0.2 * s)
        let r = CGRect(x: -230, y: -62, width: 460, height: 124)
        shadow(c, 20, 50, 0.55)
        fill(c, rr(r, 20), rgb(0x111720, 0.96))
        c.setShadow(offset: .zero, blur: 0, color: nil)
        stroke(c, rr(r.insetBy(dx: 0.5, dy: 0.5), 20), rgb(ACC, 0.35), 1)
        iconDraw(c, .check, CGPoint(x: r.minX + 58, y: 0), 24, ACC, t)
        text(c, "El editor ha salido", r.minX + 100, -6, 27, .bold, rgb(INK), tracking: -0.6)
        text(c, "con todas sus ventanas", r.minX + 100, 24, 17, .regular, rgb(0xA4AEBB))
        c.restoreGState()
      }
      cursor(c, p, press: press(t, 2.3), a: eo(prog(t, 0.4, 0.3)))
      trail(c, s3start, m3, t)
    },
    overlay: { c, t in stepPill(c, 2, "Clic en el rojo: sale de toda la app", t, prog(t, 0.4, 0.5)) }))

// 4. Mayús + clic
let m4: [Move] = [Move(to: winB.red, t0: 1.1, t1: 2.5, bend: 0.25), Move(to: CGPoint(x: 1000, y: 600), t0: 3.4, t1: 4.4, bend: -0.2)]
let s4start = CGPoint(x: 1090, y: 630)
scenes.append(
  Scene(
    dur: 6.7, sfx: [(0.4, .pop), (0.6, .softWhoosh), (1.5, .key), (2.8, .click), (2.9, .softWhoosh), (3.4, .keyUp), (3.6, .pop)],
    content: { c, t in
      let (aa, da) = winAppear(t, 0)
      let (ab, db) = winAppear(t, 0.12)
      let glow = eo(prog(t, 3.6, 0.5))
      window(c, winA, a: aa, dy: da, glow: glow)
      let p = cursorPos(s4start, m4, t)
      let cb = eo(prog(t, 2.9, 0.35))
      window(c, winB, a: ab * (1 - cb), scale: 1 - 0.08 * cb, dy: db, hover: t < 2.9 ? hoverNear(p, winB.red) : 0)
      let kp: CGFloat = clamp(prog(t, 1.5, 0.08) - prog(t, 3.4, 0.1))
      keycap(c, CGPoint(x: 180, y: 380), "⇧  Mayús", kp, prog(t, 0.6, 0.5))
      if kp > 0.5 {
        c.saveGState()
        alpha(c, kp)
        text(c, "pulsada", 180, 440, 15, .medium, rgb(ACC), align: 0)
        c.restoreGState()
      }
      chip(c, "Solo se cierra esa ventana", 590, 128, .check, ACC, prog(t, 3.6, 0.45), t)
      cursor(c, p, press: press(t, 2.8), a: eo(prog(t, 0.8, 0.3)))
      trail(c, s4start, m4, t)
    },
    overlay: { c, t in stepPill(c, 3, "Mayús + clic: solo esa ventana", t, prog(t, 0.4, 0.5)) }))

// 5. Nunca fuerza
let winD = Win(rect: CGRect(x: 380, y: 160, width: 520, height: 340), title: "Borrador.txt — Editado", dirty: true)
let m5: [Move] = [Move(to: winD.red, t0: 0.6, t1: 1.8, bend: 0.25), Move(to: CGPoint(x: 735, y: 340), t0: 2.7, t1: 3.5, bend: 0.15)]
let s5start = CGPoint(x: 1000, y: 620)
scenes.append(
  Scene(
    dur: 6.5, sfx: [(0.4, .pop), (2.0, .click), (2.2, .softWhoosh), (3.4, .pop)],
    content: { c, t in
      let (a, d) = winAppear(t, 0)
      let p = cursorPos(s5start, m5, t)
      window(c, winD, a: a, dy: d, hover: t < 2.2 ? hoverNear(p, winD.red) : 0)
      ping(c, winD.red, prog(t, 2.0, 0.8))
      // hoja de guardar
      let k = eo(prog(t, 2.2, 0.45))
      if k > 0 {
        c.saveGState()
        alpha(c, k)
        let r = CGRect(x: 640 - 190, y: 193 - 12 * (1 - k), width: 380, height: 168)
        c.addRect(CGRect(x: winD.rect.minX, y: winD.rect.minY + 33, width: winD.rect.width, height: 300))
        c.clip()
        shadow(c, 14, 36, 0.6)
        fill(c, rr(r, 12), rgb(0x232934))
        c.setShadow(offset: .zero, blur: 0, color: nil)
        stroke(c, rr(r.insetBy(dx: 0.5, dy: 0.5), 12), rgb(0xFFFFFF, 0.1), 1)
        text(c, "¿Guardar los cambios de «Borrador.txt»?", r.midX, r.minY + 42, 16, .bold, rgb(INK), align: 0)
        text(c, "Si no los guardas, se perderán.", r.midX, r.minY + 68, 13.5, .regular, rgb(0xA4AEBB), align: 0)
        let labels = ["No guardar", "Cancelar", "Guardar"]
        let bw: CGFloat = 104
        for (i, l) in labels.enumerated() {
          let br = CGRect(x: r.minX + 22 + CGFloat(i) * (bw + 12), y: r.minY + 104, width: bw, height: 34)
          fill(c, rr(br, 8), i == 2 ? rgb(ACC) : rgb(0x343B48))
          text(c, l, br.midX, br.midY + 5, 14, .semibold, i == 2 ? rgb(0x05201C) : rgb(INK), align: 0)
        }
        c.restoreGState()
      }
      chip(c, "Salida normal: nunca forzada", 640, 556, .check, ACC, prog(t, 3.4, 0.45), t)
      cursor(c, p, press: press(t, 2.0), a: eo(prog(t, 0.4, 0.3)))
    },
    overlay: { c, t in stepPill(c, 4, "Nunca fuerza el cierre", t, prog(t, 0.4, 0.5)) }))

// 6. Menú PK
let menuRect = CGRect(x: 972, y: 32, width: 300, height: 117)
let pauseRow = CGPoint(x: 1010, y: 96)
let m6: [Move] = [Move(to: CGPoint(x: statusCenter.x - 4, y: statusCenter.y + 2), t0: 0.5, t1: 1.4, bend: 0.2), Move(to: pauseRow, t0: 2.0, t1: 2.7, bend: -0.1), Move(to: CGPoint(x: 1060, y: 260), t0: 3.7, t1: 4.5, bend: 0.1)]
let s6start = CGPoint(x: 1010, y: 300)
func cam6(_ t: CGFloat) -> CGAffineTransform {
  let z = eio(prog(t, 0.0, 0.9)) * (1 - eio(prog(t, 4.6, 0.8)))
  let k = 1 + 0.7 * z
  let f = CGPoint(x: 1120, y: 70)
  let g = lerpP(f, CGPoint(x: 1008, y: 230), z)
  return CGAffineTransform(translationX: g.x, y: g.y).scaledBy(x: k, y: k).translatedBy(x: -f.x, y: -f.y)
}
scenes.append(
  Scene(
    dur: 5.4, sfx: [(0.35, .pop), (1.5, .click), (1.55, .softWhoosh), (3.0, .click), (3.45, .pop)],
    content: { c, t in
      window(c, winA, a: 0.35, lines: [0.6, 0.8, 0.7, 0.9, 0.5, 0.8, 0.6])
      let open = eo(prog(t, 1.55, 0.25)) * (1 - eo(prog(t, 3.1, 0.2)))
      if open > 0.001 {
        c.saveGState()
        alpha(c, open)
        c.translateBy(x: 0, y: -8 * (1 - open))
        shadow(c, 12, 30, 0.6)
        fill(c, rr(menuRect, 10), rgb(0x1F242D, 0.98))
        c.setShadow(offset: .zero, blur: 0, color: nil)
        stroke(c, rr(menuRect.insetBy(dx: 0.5, dy: 0.5), 10), rgb(0xFFFFFF, 0.12), 1)
        let x0 = menuRect.minX + 16
        text(c, "PouchKit · Activo", x0, 54, 13.5, .regular, rgb(MUTE))
        text(c, "Mayús + clic para cerrar solo la ventana", x0, 78, 13.5, .regular, rgb(MUTE))
        let hov = prog(t, 2.6, 0.12)
        if hov > 0 {
          alpha(c, open * hov)
          fill(c, rr(CGRect(x: menuRect.minX + 6, y: 85, width: menuRect.width - 12, height: 23), 5), rgb(ACC))
          alpha(c, open)
        }
        text(c, "Pausar", x0, 102, 13.5, .regular, hov > 0.5 ? rgb(0x05201C) : rgb(INK))
        c.setFillColor(rgb(0xFFFFFF, 0.1))
        c.fill(CGRect(x: menuRect.minX + 12, y: 115, width: menuRect.width - 24, height: 1))
        text(c, "Salir de PouchKit", x0, 138, 13.5, .regular, rgb(INK))
        c.restoreGState()
      }
      chip(c, "En pausa", statusCenter.x - 30, 60, .pause, ACC, prog(t, 3.45, 0.4), t, size: 13)
      cursor(c, cursorPos(s6start, m6, t), press: max(press(t, 1.5), press(t, 3.0)), a: eo(prog(t, 0.3, 0.3)))
    },
    overlay: { c, t in stepPill(c, 5, "Pausa o sal desde PK, en la barra de menús", t, prog(t, 0.35, 0.5)) }))

// 7. Accesibilidad
let setW = Win(rect: CGRect(x: 240, y: 92, width: 800, height: 445), title: "")
let togglePos = CGPoint(x: 975, y: 255)
let m7: [Move] = [Move(to: CGPoint(x: togglePos.x + 4, y: togglePos.y + 4), t0: 0.8, t1: 2.0, bend: 0.22), Move(to: CGPoint(x: 1120, y: 470), t0: 3.0, t1: 4.0, bend: -0.2)]
let s7start = CGPoint(x: 1120, y: 620)
scenes.append(
  Scene(
    dur: 6.5, sfx: [(0.35, .pop), (2.2, .click), (2.3, .chime), (2.85, .pop), (3.3, .pop)],
    content: { c, t in
      let (a, d) = winAppear(t, 0)
      window(c, setW, a: a, dy: d, lines: [])
      c.saveGState()
      alpha(c, a)
      c.translateBy(x: 0, y: d)
      let r = setW.rect
      c.saveGState()
      c.addPath(rr(r, 12))
      c.clip()
      c.setFillColor(rgb(0x1A1E26))
      c.fill(CGRect(x: r.minX, y: r.minY + 33, width: 220, height: r.height - 33))
      c.restoreGState()
      let side = ["General", "Apariencia", "Notificaciones", "Privacidad y seguridad", "Pantalla"]
      for (i, s) in side.enumerated() {
        let y = r.minY + 70 + CGFloat(i) * 34
        if i == 3 { fill(c, rr(CGRect(x: r.minX + 10, y: y - 21, width: 200, height: 30), 7), rgb(ACC, 0.2)) }
        fill(c, rr(CGRect(x: r.minX + 22, y: y - 15, width: 18, height: 18), 5), i == 3 ? rgb(ACC) : rgb(0x3A404C))
        text(c, s, r.minX + 50, y, 14, i == 3 ? .semibold : .regular, i == 3 ? rgb(INK) : rgb(0xB4BDC9))
      }
      let mx = r.minX + 252
      text(c, "‹   Accesibilidad", mx, r.minY + 78, 22, .bold, rgb(INK), tracking: -0.4)
      text(c, "Estas apps pueden controlar el ordenador.", mx, r.minY + 108, 14, .regular, rgb(MUTE))
      let box = CGRect(x: mx, y: r.minY + 130, width: 518, height: 116)
      fill(c, rr(box, 12), rgb(0x1D222B))
      stroke(c, rr(box.insetBy(dx: 0.5, dy: 0.5), 12), rgb(0xFFFFFF, 0.07), 1)
      c.setFillColor(rgb(0xFFFFFF, 0.07))
      c.fill(CGRect(x: box.minX + 14, y: box.midY, width: box.width - 28, height: 1))
      logo(c, CGPoint(x: box.minX + 34, y: togglePos.y), 30, 1, 0)
      text(c, "PouchKit", box.minX + 62, togglePos.y + 5.5, 15.5, .semibold, rgb(INK))
      let on = eio(prog(t, 2.25, 0.3))
      toggle(c, togglePos, on)
      fill(c, rr(CGRect(x: box.minX + 20, y: togglePos.y + 58 - 14, width: 28, height: 28), 7), rgb(0x3A404C))
      text(c, "Otra utilidad", box.minX + 62, togglePos.y + 58 + 5.5, 15.5, .regular, rgb(MUTE))
      toggle(c, CGPoint(x: togglePos.x, y: togglePos.y + 58), 0)
      text(c, "+     −", mx + 8, box.maxY + 32, 18, .regular, rgb(MUTE))
      c.restoreGState()
      ping(c, togglePos, prog(t, 2.2, 0.8))
      let p = cursorPos(s7start, m7, t)
      // pasos
      let steps = ["Mover a Aplicaciones", "Activar en Accesibilidad", "Listo"]
      let lit: [CGFloat] = [0.8, 2.3, 3.3]
      var total: CGFloat = 0
      var widths: [CGFloat] = []
      for s in steps {
        let w = textWidth(s, 14, .medium) + 50
        widths.append(w)
        total += w
      }
      total += 2 * 28
      var x = 640 - total / 2
      for (i, s) in steps.enumerated() {
        let on2 = prog(t, lit[i], 0.35)
        chip(c, s, x + widths[i] / 2, 578, on2 > 0 ? .check : .dot, on2 > 0 ? ACC : MUTE, max(prog(t, 0.5 + CGFloat(i) * 0.12, 0.4), 0.001), t, size: 14)
        x += widths[i]
        if i < 2 {
          c.saveGState()
          alpha(c, prog(t, 0.6, 0.4) * 0.6)
          text(c, "›", x + 14, 584, 18, .bold, rgb(MUTE), align: 0)
          c.restoreGState()
          x += 28
        }
      }
      cursor(c, p, press: press(t, 2.2), a: eo(prog(t, 0.6, 0.3)))
      trail(c, s7start, m7, t)
    },
    overlay: { c, t in stepPill(c, 6, "Actívala en Privacidad y seguridad → Accesibilidad", t, prog(t, 0.35, 0.5)) }))

// 8. Cierre
scenes.append(
  Scene(
    dur: 6.6, sfx: [(0.1, .softWhoosh), (0.45, .pop), (1.2, .chime)],
    content: { c, t in
      rings(c, CGPoint(x: 640, y: 300), t + 3, eo(prog(t, 0, 1.0)))
      let la = back(prog(t, 0.3, 0.7))
      logo(c, CGPoint(x: 640, y: 210), 96 * (0.6 + 0.4 * la), clamp(prog(t, 0.3, 0.3)), t)
      let a1 = eo(prog(t, 0.55, 0.6))
      c.saveGState()
      alpha(c, a1)
      text(c, "PouchKit", 640, 352 + (1 - a1) * 24, 84, .bold, rgb(INK), align: 0, tracking: -3.2)
      c.restoreGState()
      let a2 = eo(prog(t, 0.85, 0.6))
      c.saveGState()
      alpha(c, a2)
      let w1 = textWidth("Un clic. ", 34, .semibold, tracking: -0.8)
      let w2 = textWidth("Toda la app.", 34, .semibold, tracking: -0.8)
      let x0 = 640 - (w1 + w2) / 2
      text(c, "Un clic. ", x0, 418, 34, .semibold, rgb(0xC9CFD8), tracking: -0.8)
      text(c, "Toda la app.", x0 + w1, 418, 34, .semibold, rgb(ACC), tracking: -0.8)
      c.restoreGState()
      let info = ["Beta 0.2.0", "Apple Silicon", "macOS 13 o posterior", "Código abierto · MIT"]
      var widths: [CGFloat] = []
      var total: CGFloat = 0
      for s in info {
        let w = textWidth(s, 14, .medium) + 30
        widths.append(w)
        total += w + 12
      }
      total -= 12
      var x = 640 - total / 2
      for (i, s) in info.enumerated() {
        chip(c, s, x + widths[i] / 2, 486, .none, ACC, prog(t, 1.2 + CGFloat(i) * 0.12, 0.4), t, size: 14)
        x += widths[i] + 12
      }
    }, overlay: { _, _ in }))

var starts: [CGFloat] = []
var acc: CGFloat = 0
for s in scenes {
  starts.append(acc)
  acc += s.dur
}
let totalDur = acc
let frameCount = Int((totalDur * CGFloat(FPS)).rounded())

// MARK: - Fotograma

func renderFrame(_ c: CGContext, _ T: CGFloat) {
  c.saveGState()
  c.translateBy(x: 0, y: CGFloat(H))
  c.scaleBy(x: 1, y: -1)
  c.scaleBy(x: SC, y: SC)
  SA = 1
  c.setAlpha(1)
  background(c, T)
  var idx = scenes.count - 1
  for i in 0..<scenes.count where T < starts[i] + scenes[i].dur {
    idx = i
    break
  }
  let s = scenes[idx]
  let t = T - starts[idx]
  let fadeOut: CGFloat = idx == scenes.count - 1 ? 1.0 : 0.25
  SA = eo(prog(t, 0, 0.3)) * (1 - prog(t, s.dur - fadeOut, fadeOut))
  // Barra de menús (escenas 2 a 7), con su propio fundido
  var mbA: CGFloat = 0
  if idx >= 1 && idx <= 6 { mbA = 1 }
  if idx == 1 { mbA = eo(prog(t, 0, 0.4)) }
  if idx == 7 { mbA = 1 - prog(t, 0, 0.35) }
  c.saveGState()
  if idx == 5 { c.concatenate(cam6(t)) }
  let savedSA = SA
  SA = 1
  var app = "Editor"
  var appAlpha: CGFloat = 1
  var status = "PK"
  var statusColor = INK
  var highlight: CGFloat = 0
  var flash: CGFloat = 0
  switch idx {
  case 2: appAlpha = 1 - prog(t, 2.9, 0.4)
  case 5:
    highlight = prog(t, 1.5, 0.1) * (1 - prog(t, 3.1, 0.15))
    if t > 3.2 { status = "PK Ⅱ" }
    flash = prog(t, 3.2, 0.1) * (1 - prog(t, 3.5, 0.5))
  case 6:
    app = "Ajustes"
    if t < 2.85 {
      status = "PK !"
      statusColor = AMBER
    }
    flash = prog(t, 2.85, 0.1) * (1 - prog(t, 3.3, 0.6))
  case 7: app = "Editor"
  default: break
  }
  if idx >= 1 && idx <= 7 && mbA > 0 {
    menuBar(c, mbA, app: app, appAlpha: appAlpha, status: status, statusColor: statusColor, highlight: highlight, flash: flash)
  }
  SA = savedSA
  c.setAlpha(SA)
  s.content(c, t)
  c.restoreGState()
  c.setAlpha(SA)
  s.overlay(c, t)
  c.restoreGState()
}

func makeContext(_ data: UnsafeMutableRawPointer?, _ bpr: Int) -> CGContext {
  CGContext(
    data: data, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bpr,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
}

func saveJPEG(_ T: CGFloat, _ url: URL, quality: CGFloat = 0.85) {
  let c = makeContext(nil, 0)
  c.interpolationQuality = .high
  renderFrame(c, T)
  let img = c.makeImage()!
  let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
  CGImageDestinationFinalize(dest)
}

if args.count > 5 && args[4] == "preview" {
  for (i, s) in args[5].split(separator: ",").enumerated() {
    let T = CGFloat(Double(s)!)
    saveJPEG(T, workDir.appendingPathComponent(String(format: "preview_%02d_%@.jpg", i, String(s))))
  }
  print("total \(totalDur)s, escenas en \(starts)")
  exit(0)
}

// MARK: - Audio

let SR = 48000
let nSamples = frameCount * SR / FPS
var L = [Float](repeating: 0, count: nSamples)
var R = [Float](repeating: 0, count: nSamples)

func midi(_ n: Double) -> Double { 440 * pow(2, (n - 69) / 12) }
var rng: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Float {
  rng ^= rng << 13
  rng ^= rng >> 7
  rng ^= rng << 17
  return Float(Double(rng % 2_000_001) / 1_000_000 - 1)
}

func add(_ buf: [Float], at t: Double, gain: Float, pan: Float = 0, into l: inout [Float], _ r: inout [Float]) {
  let start = Int(t * Double(SR))
  let gl = gain * sqrt(0.5 * (1 - pan))
  let gr = gain * sqrt(0.5 * (1 + pan))
  for i in 0..<buf.count {
    let j = start + i
    if j < 0 || j >= l.count { continue }
    l[j] += buf[i] * gl
    r[j] += buf[i] * gr
  }
}

// Música: pad + arpegio + bajo + pulso suave, Do mayor, 96 BPM
var ML = [Float](repeating: 0, count: nSamples)
var MR = [Float](repeating: 0, count: nSamples)
do {
  let beat = 60.0 / 96.0
  let bar = beat * 4
  let chords: [[Double]] = [[53, 57, 60, 64], [55, 59, 62, 64], [52, 55, 59, 62], [57, 60, 64, 67]]
  let roots: [Double] = [41, 43, 40, 45]
  let total = Double(nSamples) / Double(SR)
  let bars = Int(ceil(total / bar))
  let introEnd = Double(starts[1])
  let outroStart = Double(starts[7])
  for b in 0..<bars {
    let t0 = Double(b) * bar
    let ch = chords[b % 4]
    // pad
    let padLen = bar + 1.2
    let n = Int(padLen * Double(SR))
    for (vi, note) in ch.enumerated() {
      for (side, det) in [(-1.0, -0.0035), (1.0, 0.0035)] {
        let f = midi(note) * (1 + det)
        var buf = [Float](repeating: 0, count: n)
        var lp: Float = 0
        for i in 0..<n {
          let tt = Double(i) / Double(SR)
          let env = min(1, tt / 0.7) * (tt > bar ? max(0, 1 - (tt - bar) / 1.2) : 1)
          let ph = 2 * Double.pi * f * tt
          let s = sin(ph) + 0.3 * sin(2 * ph + 0.3) + 0.12 * sin(3 * ph)
          lp += 0.12 * (Float(s * env) - lp)
          buf[i] = lp
        }
        add(buf, at: t0, gain: 0.055, pan: Float(side) * (0.25 + 0.1 * Float(vi)), into: &ML, &MR)
      }
    }
    if t0 + 0.01 < introEnd - 1.0 { continue }
    // bajo
    do {
      let n2 = Int(bar * Double(SR))
      var buf = [Float](repeating: 0, count: n2)
      let f = midi(roots[b % 4])
      for i in 0..<n2 {
        let tt = Double(i) / Double(SR)
        let env = min(1, tt / 0.01) * exp(-tt / 1.1)
        buf[i] = Float(env * (sin(2 * .pi * f * tt) + 0.25 * sin(4 * .pi * f * tt)))
      }
      add(buf, at: t0, gain: 0.16, into: &ML, &MR)
    }
    // arpegio en corcheas (se detiene antes del final)
    let pattern = [0, 1, 2, 3, 2, 1, 2, 3]
    for k in 0..<8 {
      let ts = t0 + Double(k) * beat / 2
      if ts > total - 2.2 { break }
      let f = midi(ch[pattern[k]] + 12)
      let n3 = Int(0.6 * Double(SR))
      var buf = [Float](repeating: 0, count: n3)
      for i in 0..<n3 {
        let tt = Double(i) / Double(SR)
        let env = min(1, tt / 0.004) * exp(-tt / 0.16)
        let ph = 2 * Double.pi * f * tt
        buf[i] = Float(env * (sin(ph) + 0.35 * sin(2 * ph) + 0.1 * sin(3 * ph)))
      }
      add(buf, at: ts, gain: ts > outroStart ? 0.045 : 0.06, pan: k % 2 == 0 ? -0.35 : 0.35, into: &ML, &MR)
    }
    // pulso: bombo suave en 1 y 3, tic en contratiempos
    if t0 < outroStart + bar {
      for k in [0, 2] {
        let ts = t0 + Double(k) * beat
        let n4 = Int(0.25 * Double(SR))
        var buf = [Float](repeating: 0, count: n4)
        var ph = 0.0
        for i in 0..<n4 {
          let tt = Double(i) / Double(SR)
          let f = 48 + 90 * exp(-tt / 0.035)
          ph += 2 * .pi * f / Double(SR)
          buf[i] = Float(sin(ph) * exp(-tt / 0.09))
        }
        add(buf, at: ts, gain: 0.2, into: &ML, &MR)
      }
      for k in 0..<4 {
        let ts = t0 + Double(k) * beat + beat / 2
        let n5 = Int(0.05 * Double(SR))
        var buf = [Float](repeating: 0, count: n5)
        var prev: Float = 0
        for i in 0..<n5 {
          let x = noise()
          let tt = Double(i) / Double(SR)
          buf[i] = (x - prev) * Float(exp(-tt / 0.012))
          prev = x
        }
        add(buf, at: ts, gain: 0.025, pan: 0.2, into: &ML, &MR)
      }
    }
  }
  // fundido final de la música
  let fadeLen = Int(2.5 * Double(SR))
  for i in 0..<fadeLen {
    let j = nSamples - fadeLen + i
    let g = Float(1 - Double(i) / Double(fadeLen))
    ML[j] *= g * g
    MR[j] *= g * g
  }
  // entrada suave
  let fin = Int(1.5 * Double(SR))
  for i in 0..<fin {
    let g = Float(Double(i) / Double(fin))
    ML[i] *= g
    MR[i] *= g
  }
}

// Sin narración: el vídeo se explica con los textos en pantalla, la música y los efectos.
let VO = [Float](repeating: 0, count: nSamples)
let voWindows: [(Double, Double)] = []

// Efectos
func sfxBuffer(_ kind: Sfx) -> [Float] {
  func make(_ dur: Double, _ f: (Double, Int) -> Float) -> [Float] {
    let n = Int(dur * Double(SR))
    return (0..<n).map { f(Double($0) / Double(SR), $0) }
  }
  switch kind {
  case .click:
    var prev: Float = 0
    let a = make(0.05) { t, _ in
      let x = noise()
      let hp = x - prev
      prev = x
      return Float(exp(-t / 0.004)) * hp * 0.7 + Float(sin(2 * .pi * 2300 * t) * exp(-t / 0.01)) * 0.5
    }
    var out = a
    let gap = Int(0.075 * Double(SR))
    out += [Float](repeating: 0, count: gap)
    for i in 0..<a.count { out[gap + i - 0] += a[i] * 0.6 }
    return out
  case .whoosh, .softWhoosh:
    let dur = kind == .whoosh ? 0.55 : 0.4
    var low: Float = 0
    var band: Float = 0
    return make(dur) { t, _ in
      let u = t / dur
      let fc = 300 + 2600 * sin(.pi * u)
      let fq = Float(2 * sin(.pi * fc / Double(SR)))
      let x = noise()
      low += fq * band
      let high = x - low - 0.6 * band
      band += fq * high
      let env = Float(pow(sin(.pi * u), 1.6))
      return band * env * 0.9
    }
  case .pop:
    var ph = 0.0
    return make(0.12) { t, _ in
      let f = 520 + 560 * exp(-t / 0.02)
      ph += 2 * .pi * f / Double(SR)
      return Float(sin(ph) * exp(-t / 0.035) * min(1, t / 0.002))
    }
  case .chime:
    return make(1.4) { t, _ in
      let e = min(1, t / 0.003)
      let a = sin(2 * .pi * 1318.5 * t) * exp(-t / 0.5)
      let b = sin(2 * .pi * 1975.5 * t) * exp(-t / 0.35) * (t > 0.09 ? 1 : 0)
      let c = sin(2 * .pi * 2637 * t) * exp(-t / 0.2) * 0.3
      return Float(e * (0.5 * a + 0.4 * b + c * 0.5))
    }
  case .key, .keyUp:
    var lp: Float = 0
    let g: Float = kind == .key ? 1 : 0.55
    return make(0.09) { t, _ in
      lp += 0.25 * (noise() - lp)
      return g * (lp * Float(exp(-t / 0.012)) * 1.4 + Float(sin(2 * .pi * 190 * t) * exp(-t / 0.025)) * 0.6)
    }
  case .riser:
    var low: Float = 0
    var band: Float = 0
    return make(1.3) { t, _ in
      let u = t / 1.3
      let fc = 200 + 3800 * u * u
      let fq = Float(2 * sin(.pi * fc / Double(SR)))
      low += fq * band
      let high = noise() - low - 0.5 * band
      band += fq * high
      return band * Float(u * u * (1 - pow(u, 8))) * 0.6
    }
  }
}
var FL = [Float](repeating: 0, count: nSamples)
var FR = [Float](repeating: 0, count: nSamples)
let sfxGain: [Sfx: Float] = [.click: 0.5, .whoosh: 0.32, .softWhoosh: 0.18, .pop: 0.22, .chime: 0.2, .key: 0.4, .keyUp: 0.35, .riser: 0.3]
var cache: [Sfx: [Float]] = [:]
for (i, s) in scenes.enumerated() {
  for (t, kind) in s.sfx {
    if cache[kind] == nil { cache[kind] = sfxBuffer(kind) }
    add(cache[kind]!, at: Double(starts[i] + t), gain: sfxGain[kind]!, pan: kind == .click ? 0.15 : 0, into: &FL, &FR)
  }
}

// Mezcla con ducking de la música bajo la voz
var duck = [Float](repeating: 0, count: nSamples)
for (a, b) in voWindows {
  let i0 = max(0, Int((a - 0.15) * Double(SR)))
  let i1 = min(nSamples, Int((b + 0.2) * Double(SR)))
  for i in i0..<i1 { duck[i] = 1 }
}
var dg: Float = 0
let coef: Float = 1 - exp(-1 / (0.12 * Float(SR)))
var peak: Float = 0
var mixL = [Float](repeating: 0, count: nSamples)
var mixR = [Float](repeating: 0, count: nSamples)
for i in 0..<nSamples {
  dg += coef * (duck[i] - dg)
  let mg: Float = 0.9 * (1 - 0.5 * dg)
  let l = ML[i] * mg + VO[i] + FL[i]
  let r = MR[i] * mg + VO[i] + FR[i]
  mixL[i] = tanh(1.1 * l) / tanh(1.1)
  mixR[i] = tanh(1.1 * r) / tanh(1.1)
  peak = max(peak, abs(mixL[i]), abs(mixR[i]))
}
let norm: Float = 0.89 / max(peak, 0.01)
let audioURL = workDir.appendingPathComponent("mix.m4a")
try? FileManager.default.removeItem(at: audioURL)
func writeAudio(_ url: URL, _ settings: [String: Any]) {
  let f = try! AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
  let chunk = 48000
  var pos = 0
  let fmt = f.processingFormat
  while pos < nSamples {
    let n = min(chunk, nSamples - pos)
    let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(n))!
    buf.frameLength = AVAudioFrameCount(n)
    for k in 0..<n {
      buf.floatChannelData![0][k] = mixL[pos + k] * norm
      buf.floatChannelData![1][k] = mixR[pos + k] * norm
    }
    try! f.write(from: buf)
    pos += n
  }
}
writeAudio(audioURL, [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: SR, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192_000])
print("audio listo: \(Double(nSamples) / Double(SR)) s, pico previo \(peak)")

// MARK: - Vídeo

let videoURL = workDir.appendingPathComponent("video_only.mp4")
try? FileManager.default.removeItem(at: videoURL)
let writer = try! AVAssetWriter(outputURL: videoURL, fileType: .mp4)
let vsettings: [String: Any] = [
  AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
  AVVideoCompressionPropertiesKey: [
    AVVideoAverageBitRateKey: 3_200_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
    AVVideoMaxKeyFrameIntervalKey: 60, AVVideoExpectedSourceFrameRateKey: FPS,
  ],
  AVVideoColorPropertiesKey: [
    AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
    AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
    AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
  ],
]
let input = AVAssetWriterInput(mediaType: .video, outputSettings: vsettings)
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(
  assetWriterInput: input,
  sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H,
  ])
writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)
for i in 0..<frameCount {
  while !input.isReadyForMoreMediaData { usleep(2000) }
  var pb: CVPixelBuffer?
  CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
  let buf = pb!
  CVPixelBufferLockBaseAddress(buf, [])
  let c = makeContext(CVPixelBufferGetBaseAddress(buf), CVPixelBufferGetBytesPerRow(buf))
  renderFrame(c, CGFloat(i) / CGFloat(FPS))
  CVPixelBufferUnlockBaseAddress(buf, [])
  if !adaptor.append(buf, withPresentationTime: CMTime(value: Int64(i), timescale: CMTimeScale(FPS))) {
    fatalError("fallo al añadir fotograma \(i): \(String(describing: writer.error))")
  }
  if i % 300 == 0 { print("fotograma \(i)/\(frameCount)") }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0)
writer.finishWriting { sem.signal() }
sem.wait()
precondition(writer.status == .completed, "escritura de vídeo: \(String(describing: writer.error))")

// MARK: - Mezcla final (passthrough)

let comp = AVMutableComposition()
let va = AVURLAsset(url: videoURL)
let aa = AVURLAsset(url: audioURL)
let vt = va.tracks(withMediaType: .video)[0]
let at = aa.tracks(withMediaType: .audio)[0]
let vdur = va.duration
let cv = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
try! cv.insertTimeRange(CMTimeRange(start: .zero, duration: vdur), of: vt, at: .zero)
let ca = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
try! ca.insertTimeRange(CMTimeRange(start: .zero, duration: CMTimeMinimum(vdur, aa.duration)), of: at, at: .zero)
try? FileManager.default.removeItem(at: finalURL)
let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetPassthrough)!
ex.outputURL = finalURL
ex.outputFileType = .mp4
ex.shouldOptimizeForNetworkUse = true
let sem2 = DispatchSemaphore(value: 0)
ex.exportAsynchronously { sem2.signal() }
sem2.wait()
precondition(ex.status == .completed, "exportación: \(String(describing: ex.error))")
saveJPEG(CGFloat(starts[0]) + 3.2, posterURL, quality: 0.8)
print("listo: \(finalURL.path) (\(totalDur) s)")
