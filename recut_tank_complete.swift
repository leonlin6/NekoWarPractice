import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let sourceURL = URL(fileURLWithPath: CommandLine.arguments[1])
let assetsURL = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)

guard
    let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
    let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil)
else { fatalError("Unable to load Tank sheet") }

let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    | CGBitmapInfo.byteOrder32Big.rawValue
let outputSize = 256
let rows = [(name: "tank_walk", row: 1), (name: "tank_attack", row: 2)]

func readPixels(_ image: CGImage) -> (pixels: [UInt8], width: Int, height: Int) {
    var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
    guard let context = CGContext(
        data: &pixels,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: bitmapInfo
    ) else { fatalError("Unable to create bitmap context") }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return (pixels, image.width, image.height)
}

func clearPixel(_ pixels: inout [UInt8], _ pixel: Int) {
    let index = pixel * 4
    pixels[index] = 0
    pixels[index + 1] = 0
    pixels[index + 2] = 0
    pixels[index + 3] = 0
}

func removeGreen(_ pixels: inout [UInt8], width: Int, height: Int) {
    for pixel in 0..<(width * height) {
        let index = pixel * 4
        let r = Int(pixels[index])
        let g = Int(pixels[index + 1])
        let b = Int(pixels[index + 2])
        if g >= 145, g - max(r, b) >= 42 {
            clearPixel(&pixels, pixel)
        }
    }

    let snapshot = pixels
    for y in 0..<height {
        for x in 0..<width {
            let pixel = y * width + x
            let index = pixel * 4
            let r = Int(pixels[index])
            let g = Int(pixels[index + 1])
            let b = Int(pixels[index + 2])
            guard g >= 65, g - max(r, b) >= 8 else { continue }

            var touchesTransparency = false
            for ny in max(0, y - 2)...min(height - 1, y + 2) {
                for nx in max(0, x - 2)...min(width - 1, x + 2) {
                    if snapshot[(ny * width + nx) * 4 + 3] == 0 {
                        touchesTransparency = true
                    }
                }
            }
            if touchesTransparency {
                clearPixel(&pixels, pixel)
            }
        }
    }
}

func removeOutsideFragments(
    _ pixels: inout [UInt8],
    width: Int,
    height: Int,
    debugName: String
) {
    var visited = [Bool](repeating: false, count: width * height)
    var components: [(pixels: [Int], touchesSide: Bool, minY: Int, maxY: Int)] = []
    for start in 0..<(width * height) {
        guard !visited[start], pixels[start * 4 + 3] > 8 else { continue }
        var component = [start]
        var cursor = 0
        var touchesSide = false
        var minY = height
        var maxY = -1
        visited[start] = true

        while cursor < component.count {
            let pixel = component[cursor]
            cursor += 1
            let x = pixel % width
            let y = pixel / width
            touchesSide = touchesSide || x <= 1 || x >= width - 2
            minY = min(minY, y)
            maxY = max(maxY, y)
            for (nx, ny) in [
                (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1),
                (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)
            ] {
                guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                let next = ny * width + nx
                guard !visited[next], pixels[next * 4 + 3] > 8 else { continue }
                visited[next] = true
                component.append(next)
            }
        }

        components.append((component, touchesSide, minY, maxY))
    }

    let largestCount = components.map(\.pixels.count).max() ?? 0
    for component in components {
        let isMainSubject = component.pixels.count == largestCount
        let shouldRemove = component.pixels.count < 45
            || component.maxY < 8
            || (!isMainSubject && component.touchesSide)
        if shouldRemove {
            for pixel in component.pixels {
                clearPixel(&pixels, pixel)
            }
        }
    }
}

func contentBounds(_ pixels: [UInt8], width: Int, height: Int) -> CGRect {
    var minX = width
    var minY = height
    var maxX = -1
    var maxY = -1
    for y in 0..<height {
        for x in 0..<width where pixels[(y * width + x) * 4 + 3] > 8 {
            minX = min(minX, x)
            minY = min(minY, y)
            maxX = max(maxX, x)
            maxY = max(maxY, y)
        }
    }
    guard maxX >= minX, maxY >= minY else { return .zero }
    return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
}

func makeImage(_ pixels: inout [UInt8], width: Int, height: Int) -> CGImage {
    guard
        let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo
        ),
        let image = context.makeImage()
    else { fatalError("Unable to create image") }
    return image
}

func save(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(
        url as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else { fatalError("Unable to create PNG destination") }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Unable to save PNG") }
}

for row in rows {
    for column in 0..<5 {
        let x0 = Int(round(Double(column * sheet.width) / 5.0))
        let x1 = Int(round(Double((column + 1) * sheet.width) / 5.0))
        let rowShift = 28
        let y0 = Int(round(Double(row.row * sheet.height) / 5.0)) + rowShift
        let y1 = min(
            sheet.height,
            Int(round(Double((row.row + 1) * sheet.height) / 5.0)) + rowShift
        )
        guard let cell = sheet.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)) else {
            fatalError("Unable to crop \(row.name)_\(column + 1)")
        }

        var (pixels, width, height) = readPixels(cell)
        removeGreen(&pixels, width: width, height: height)
        removeOutsideFragments(
            &pixels,
            width: width,
            height: height,
            debugName: "\(row.name)_\(column + 1)"
        )
        let bounds = contentBounds(pixels, width: width, height: height)
        let transparentCell = makeImage(&pixels, width: width, height: height)
        guard let subject = transparentCell.cropping(to: bounds) else {
            fatalError("Unable to crop subject \(row.name)_\(column + 1)")
        }

        var output = [UInt8](repeating: 0, count: outputSize * outputSize * 4)
        guard let context = CGContext(
            data: &output,
            width: outputSize,
            height: outputSize,
            bitsPerComponent: 8,
            bytesPerRow: outputSize * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo
        ) else { fatalError("Unable to create output context") }

        let targetMax: CGFloat = 220
        let scale = min(targetMax / bounds.width, targetMax / bounds.height)
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        context.interpolationQuality = .high
        context.draw(subject, in: CGRect(
            x: (CGFloat(outputSize) - size.width) / 2,
            y: (CGFloat(outputSize) - size.height) / 2,
            width: size.width,
            height: size.height
        ))
        guard let outputImage = context.makeImage() else { fatalError("Unable to create output") }

        let assetName = "\(row.name)_\(column + 1)"
        let imageset = assetsURL.appendingPathComponent("\(assetName).imageset", isDirectory: true)
        save(outputImage, to: imageset.appendingPathComponent("\(assetName).png"))
    }
}
