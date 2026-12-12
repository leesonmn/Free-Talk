// SPDX-License-Identifier: GPL-3.0-only
// Free Talk • original remote diagrams. Run with swift DrawRemotes.swift [output directory].
// Geometry is measured in points on a 1024 × 1536 artboard. No image inputs or fonts.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

private let space = CGColorSpace(name: CGColorSpace.sRGB)!
private func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    let values = [16, 8, 0].map { CGFloat((hex >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: values + [alpha])!
}
private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
private func capsule(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
    CGPath(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h),
           cornerWidth: r, cornerHeight: r, transform: nil)
}
private func disc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2), transform:nil)
}
private struct Remote {
    let c = CGContext(data:nil, width:1024, height:1536, bitsPerComponent:8, bytesPerRow:0,
                      space:space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let pro: Bool

    // RemoteMappingCanvas uses aspect-fill in a 251 × 510 point box.
    func x(_ u: CGFloat) -> CGFloat { 512 + (u - 0.5) * 251 * 1536 / 510 }
    func y(_ v: CGFloat) -> CGFloat { v * 1536 }

    func fill(_ shape: CGPath, _ tint: CGColor) {
        c.addPath(shape); c.setFillColor(tint); c.fillPath()
    }
    func stroke(_ shape: CGPath, _ tint: CGColor, _ width: CGFloat) {
        c.addPath(shape); c.setStrokeColor(tint); c.setLineWidth(width); c.strokePath()
    }
    func line(_ points: [CGPoint], _ tint: CGColor, _ width: CGFloat = 8) {
        let path = CGMutablePath()
        path.addLines(between: points)
        stroke(path, tint, width)
    }
    func gradient(_ shape: CGPath, _ from: CGPoint, _ to: CGPoint,
                  _ palette: [CGColor], _ stops: [CGFloat]? = nil) {
        c.saveGState()
        c.addPath(shape); c.clip()
        let gradient = CGGradient(colorsSpace: space, colors: palette as CFArray, locations: stops)!
        c.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }
    func casework() {
        let rim = capsule(512, 768, 364, 1436, 66)
        let metal = capsule(512, 766, 357, 1427, 63)
        gradient(rim, p(330, 0), p(694, 0), [color(0x687181),color(0xeef2fa),color(0x9fa8b9),color(0x687284)],
                 [0,0.06,0.9,1])
        let colors = pro
            ? [0x9f988c, 0xeeeae4, 0xf6f3ee, 0xe3dfd8, 0xefebe6, 0xfffcf7, 0xa19b92]
            : [0x748293, 0xdfe8f5, 0xf3f8fe, 0xd7e0ed, 0xe2e9f4, 0xf4f8ff, 0x8191a5]
        gradient(metal, p(333, 0), p(691, 0), colors.map { color($0) },
                 [0,0.045,0.13,0.62,0.86,0.955,1])
        gradient(metal, p(512, 52), p(512, 1481),
                 [color(0xffffff,0.65),color(0xffffff,0),color(0x405574,0.04),color(0x21344d,0.14),color(0x293853,0.24)],
                 [0,0.035,0.59,0.968,1])
        stroke(metal, color(0xffffff,0.64),2.8)
        stroke(rim, color(0x48556a,0.5),2.5)
        let inset = capsule(512,766,333,1400,50)
        stroke(inset,color(0xffffff,0.35),1.6)
        // A shallow grip groove on the empty handle, with no branding.
        for offset in [-15,0,15] {
            let cx = CGFloat(512 + offset)
            fill(disc(cx,1402,3.6),color(0xffffff,0.65))
            fill(disc(cx,1400,3.6),color(0x697893,0.65))
        }
    }
    func button(_ cx: CGFloat, _ cy: CGFloat, radius: CGFloat, extensionY: CGFloat = 0,
                pearl: Bool = false, inset: Bool = false) {
        let r = radius
        func path(_ extra: CGFloat, _ dy: CGFloat = 0) -> CGPath {
            let a = r + extra
            return capsule(cx,cy+dy,2*a,2*a + extensionY,a)
        }
        if !inset {
            c.saveGState()
            c.setShadow(offset:.init(width:0,height:-5),blur:9,color:color(0x10233b,0.24))
            fill(path(1,1), color(0x152337))
            c.restoreGState()
            stroke(path(2.5,1.5),color(0xffffff,0.68),2.5)
        }
        let top = cy-r-extensionY/2
        let bottom = cy+r+extensionY/2
        gradient(path(1),p(cx,top),p(cx,bottom),[color(0x738097),color(0x1b2637),color(0x0d1522)],[0,0.32,1])
        let surface = path(-3.5,-2)
        let palette = pearl ? [0xffffff,0xf8f7f4,0xd6d4d0] : [0x475164,0x2a3547,0x1b2231]
        gradient(surface,p(cx-r*0.32,top),p(cx+r*0.45,bottom),palette.map{color($0)},[0,0.45,1])
        stroke(surface,color(0xffffff,pearl ? 0.80 : 0.16),2.1)
    }
    func topKeys() {
        let a = x(0.386), b = x(0.630), h = y(0.099)
        let radius: CGFloat = pro ? 43 : 47
        button(a,h,radius:radius,pearl:pro)
        button(b,h,radius:radius,pearl:pro)
        let power = pro ? color(0x283143) : color(0xff9963)
        let ring = CGMutablePath()
        ring.addArc(center:p(a,h+1),radius:17.5,startAngle:-0.82,endAngle:.pi+0.82,clockwise:false)
        stroke(ring,power,7)
        line([p(a,h-21),p(a,h-1)],power,7)
        let mic = pro ? color(0x27303d) : color(0xafeeff)
        if pro {
            stroke(disc(b,h-6,11.5),mic,5.8)
        } else {
            stroke(capsule(b,h-7,17.5,26.5,8.75),mic,5.5)
        }
        let cradle = CGMutablePath()
        cradle.addArc(center:p(b,h-3),radius:17.5,startAngle:0,endAngle:.pi,clockwise:false)
        stroke(cradle,mic,5.5)
        line([p(b,h+15),p(b,h+21)],mic,5.5)
        if !pro { line([p(b-7,h+21),p(b+7,h+21)],mic,5) }
    }
    func pad() {
        let cx = x(0.502), cy = y(0.246)
        button(cx,cy,radius:146)
        fill(disc(cx,cy,77),color(0x111a26))
        button(cx,cy,radius:73,inset:true)
        let edge = color(0xe2ebf6,0.72)
        for (u,v,rotation) in [(0.502,0.179,0.0),(0.638,0.246,0.5),(0.502,0.317,1.0),(0.362,0.246,1.5)] {
            c.saveGState()
            c.translateBy(x:x(u), y:y(v))
            c.rotate(by:rotation * .pi)
            line([p(-10,4),p(0,-5),p(10,4)],edge,5.6)
            c.restoreGState()
        }
    }
    func lower() {
        let left = x(0.406), right = x(0.604), back = y(0.389), home = y(0.479), menu = y(0.569)
        let plus = y(0.390), minus = y(0.480)
        for cy in [back,home,menu] { button(left,cy,radius:57.5) }
        button(right,menu,radius:57.5)
        button(right,(plus+minus)/2,radius:57.5,extensionY:minus-plus)
        let ink = color(0xf3f7ff)
        line([p(left+8,back-18),p(left-12,back),p(left+8,back+18)],ink)
        line([p(left-16,home-3),p(left,home-19),p(left+16,home-3),
              p(left+16,home+15),p(left-16,home+15),p(left-16,home-3)],ink,6.3)
        for dy: CGFloat in [-13,0,13] { line([p(left-16,menu+dy),p(left+16,menu+dy)],ink,7.1) }
        for cy in [plus,minus] { line([p(right-17,cy),p(right+17,cy)],ink) }
        line([p(right,plus-17),p(right,plus+17)],ink)
        let center = (plus+minus)/2
        line([p(right-35,center),p(right+35,center)],color(0x121b2a,0.7),2)
        line([p(right-35,center+2),p(right+35,center+2)],color(0xffffff,0.12),1)
        stroke(capsule(right,menu,47,37,8),ink,4.8)
        line([p(right-15,menu-8),p(right-3,menu-8)],ink,3.9)
        line([p(right-9,menu-8),p(right-9,menu+8)],ink,3.9)
        line([p(right+1,menu-8),p(right+8,menu+8),p(right+15,menu-8)],ink,3.9)
    }
    func write(to destination: URL) {
        c.translateBy(x:0,y:1536)
        c.scaleBy(x:1,y:-1)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        casework()
        topKeys()
        pad()
        lower()
        let file = CGImageDestinationCreateWithURL(destination as CFURL,UTType.png.identifier as CFString,1,nil)!
        CGImageDestinationAddImage(file,c.makeImage()!,nil)
        precondition(CGImageDestinationFinalize(file))
    }
}
let folder = URL(fileURLWithPath:CommandLine.arguments.dropFirst().first ?? ".",isDirectory:true)
for model in ["RC001","RC003"] {
    Remote(pro:model=="RC003").write(to:folder.appendingPathComponent(model+"-remote-photo.png"))
}
