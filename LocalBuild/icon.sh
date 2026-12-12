#!/bin/bash
# Build a multi-resolution .icns file from the Free Talk PNG. Preserve the
# source aspect ratio and any transparency when placing it on a square canvas.
set -euo pipefail
if [[ $# != 2 ]]; then echo "Usage: $0 input.png output.icns" >&2; exit 2; fi
test -f "$1" || { echo "Missing app icon: $1" >&2; exit 1; }
stage="$(mktemp -d "${TMPDIR:-/tmp}/FreeTalkIcon.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/FreeTalk.iconset"
swift - "$1" "$stage/FreeTalk.iconset" <<'SWIFT'
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let file = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
guard let src = CGImageSourceCreateWithURL(file as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(src, 0, nil)
else { fatalError("Cannot decode the app icon") }
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let filename = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        let url = output.appendingPathComponent(filename)
        let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                            bytesPerRow: 0, space: colorSpace,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .high
        let side = CGFloat(pixels)
        let factor = side / CGFloat(max(image.width, image.height))
        let width = CGFloat(image.width) * factor, height = CGFloat(image.height) * factor
        ctx.draw(image, in: CGRect(x: (side - width)/2, y: (side - height)/2, width: width, height: height))
        let dst = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dst, ctx.makeImage()!, nil)
        guard CGImageDestinationFinalize(dst) else { fatalError("Could not write \(filename)") }
    }
}
SWIFT
iconutil -c icns -o "$2" "$stage/FreeTalk.iconset"
