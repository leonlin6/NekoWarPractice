import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let sourcePath = CommandLine.arguments.dropFirst().first
    ?? "/Users/leonlin/Desktop/b5d914bc-f761-441b-a6ce-963bceb93aeb.png"
let outputRoot = CommandLine.arguments.dropFirst(2).first
    ?? "Nekowar Shared/Assets.xcassets"

guard
    let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: sourcePath) as CFURL, nil),
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
else {
    fatalError("Unable to load \(sourcePath)")
}

let width = image.width
let height = image.height
let bytesPerPixel = 4
let bytesPerRow = width * bytesPerPixel
var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

guard let scanContext = CGContext(
    data: &pixels,
    width: width,
    height: height,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Unable to create scan context")
}
scanContext.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

func darkPixel(x: Int, y: Int) -> Bool {
    let offset = y * bytesPerRow + x * bytesPerPixel
    return Int(pixels[offset]) + Int(pixels[offset + 1]) + Int(pixels[offset + 2]) < 60
}

func darkRuns(limit: Int, crossLimit: Int, isVertical: Bool) -> [ClosedRange<Int>] {
    var candidates: [Int] = []
    for primary in 0..<limit {
        var darkCount = 0
        for cross in 0..<crossLimit {
            if isVertical
                ? darkPixel(x: primary, y: cross)
                : darkPixel(x: cross, y: primary) {
                darkCount += 1
            }
        }
        if Double(darkCount) / Double(crossLimit) > 0.82 {
            candidates.append(primary)
        }
    }

    var runs: [ClosedRange<Int>] = []
    for value in candidates {
        if let last = runs.last, value <= last.upperBound + 1 {
            runs[runs.count - 1] = last.lowerBound...value
        } else {
            runs.append(value...value)
        }
    }
    return runs
}

func gridBoundaries(limit: Int, runs: [ClosedRange<Int>]) -> [ClosedRange<Int>] {
    let expected = (0...5).map { Int((Double($0) * Double(limit) / 5.0).rounded()) }
    return expected.map { position in
        runs.min { lhs, rhs in
            abs((lhs.lowerBound + lhs.upperBound) / 2 - position)
                < abs((rhs.lowerBound + rhs.upperBound) / 2 - position)
        } ?? max(0, position - 2)...min(limit - 1, position + 2)
    }
}

let verticalBoundaries = gridBoundaries(
    limit: width,
    runs: darkRuns(limit: width, crossLimit: height, isVertical: true)
)
let horizontalBoundaries = gridBoundaries(
    limit: height,
    runs: darkRuns(limit: height, crossLimit: width, isVertical: false)
)

let rowNames = ["wait", "walk", "attack", "attack_effect", "hit"]
let fileManager = FileManager.default
let rootURL = URL(fileURLWithPath: outputRoot)

func resizedImage(_ source: CGImage, width: Int, height: Int) -> CGImage {
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Unable to create resize context")
    }
    context.interpolationQuality = .high
    context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
    guard let output = context.makeImage() else {
        fatalError("Unable to resize image")
    }
    return output
}

func removingConnectedGrayBackground(from source: CGImage) -> CGImage {
    let width = source.width
    let height = source.height
    let bytesPerRow = width * 4
    var rgba = [UInt8](repeating: 0, count: height * bytesPerRow)

    guard let context = CGContext(
        data: &rgba,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Unable to create background-removal context")
    }
    context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))

    func isBackgroundCandidate(_ index: Int) -> Bool {
        let r = Int(rgba[index])
        let g = Int(rgba[index + 1])
        let b = Int(rgba[index + 2])
        let maximum = max(r, max(g, b))
        let minimum = min(r, min(g, b))
        let chroma = maximum - minimum
        let luminance = (r * 299 + g * 587 + b * 114) / 1000
        return chroma <= 24 && luminance >= 24 && luminance <= 135
    }

    var background = [Bool](repeating: false, count: width * height)
    var queue: [Int] = []
    queue.reserveCapacity(width * height)

    func enqueue(x: Int, y: Int) {
        guard x >= 0, x < width, y >= 0, y < height else { return }
        let pixelIndex = y * width + x
        guard !background[pixelIndex] else { return }
        let byteIndex = y * bytesPerRow + x * 4
        guard isBackgroundCandidate(byteIndex) else { return }
        background[pixelIndex] = true
        queue.append(pixelIndex)
    }

    for x in 0..<width {
        enqueue(x: x, y: 0)
        enqueue(x: x, y: height - 1)
    }
    for y in 0..<height {
        enqueue(x: 0, y: y)
        enqueue(x: width - 1, y: y)
    }

    var cursor = 0
    while cursor < queue.count {
        let pixelIndex = queue[cursor]
        cursor += 1
        let x = pixelIndex % width
        let y = pixelIndex / width
        enqueue(x: x - 1, y: y)
        enqueue(x: x + 1, y: y)
        enqueue(x: x, y: y - 1)
        enqueue(x: x, y: y + 1)
    }

    for pixelIndex in 0..<background.count where background[pixelIndex] {
        rgba[pixelIndex * 4 + 3] = 0
    }

    // Feather one pixel along the cut edge to reduce the original gray halo.
    var featheredAlpha = rgba
    for y in 1..<(height - 1) {
        for x in 1..<(width - 1) {
            let pixelIndex = y * width + x
            guard !background[pixelIndex] else { continue }
            let touchesBackground =
                background[pixelIndex - 1]
                || background[pixelIndex + 1]
                || background[pixelIndex - width]
                || background[pixelIndex + width]
            guard touchesBackground else { continue }

            let byteIndex = pixelIndex * 4
            let r = Int(rgba[byteIndex])
            let g = Int(rgba[byteIndex + 1])
            let b = Int(rgba[byteIndex + 2])
            let chroma = max(r, max(g, b)) - min(r, min(g, b))
            if chroma < 38 {
                featheredAlpha[byteIndex + 3] = UInt8(min(190, 70 + chroma * 3))
            }
        }
    }
    rgba = featheredAlpha

    guard let outputContext = CGContext(
        data: &rgba,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ), let output = outputContext.makeImage() else {
        fatalError("Unable to create transparent image")
    }
    return output
}

func writePNG(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(
        url as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        fatalError("Unable to create PNG destination")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        fatalError("Unable to write \(url.path)")
    }
}

for row in 0..<5 {
    for column in 0..<3 {
        let left = verticalBoundaries[column].upperBound + 1
        let right = verticalBoundaries[column + 1].lowerBound - 1
        let top = horizontalBoundaries[row].upperBound + 1
        let bottom = horizontalBoundaries[row + 1].lowerBound - 1
        let cropRect = CGRect(
            x: left,
            y: top,
            width: right - left + 1,
            height: bottom - top + 1
        )
        guard let cropped = image.cropping(to: cropRect) else {
            fatalError("Unable to crop row \(row), column \(column)")
        }

        let assetName = "giant_\(rowNames[row])_\(column + 1)"
        let imagesetURL = rootURL.appendingPathComponent("\(assetName).imageset")
        try fileManager.createDirectory(at: imagesetURL, withIntermediateDirectories: true)
        let transparentFrame = removingConnectedGrayBackground(from: cropped)
        writePNG(
            resizedImage(transparentFrame, width: 132, height: 132),
            to: imagesetURL.appendingPathComponent("\(assetName).png")
        )

        let contents = """
        {
          "images" : [
            {
              "filename" : "\(assetName).png",
              "idiom" : "universal",
              "scale" : "1x"
            },
            {
              "idiom" : "universal",
              "scale" : "2x"
            },
            {
              "idiom" : "universal",
              "scale" : "3x"
            }
          ],
          "info" : {
            "author" : "xcode",
            "version" : 1
          }
        }
        """
        try contents.write(
            to: imagesetURL.appendingPathComponent("Contents.json"),
            atomically: true,
            encoding: .utf8
        )
    }
}

print("Created 15 Giant frames at 132x132 in \(rootURL.path)")
