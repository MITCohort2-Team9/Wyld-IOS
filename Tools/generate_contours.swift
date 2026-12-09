// Generates contour lines for the sample trails from public elevation data.
//
// Source: AWS Terrain Tiles ("terrarium" encoding), public dataset, no key:
//   https://registry.opendata.aws/terrain-tiles/
// Output: GeoJSON FeatureCollections of LineStrings with `ele` (metres) and
// `index` (true every 100 m), written into the app bundle folder.
//
// Usage (from the repo root):
//   swift Tools/generate_contours.swift
//
// Re-run when a trail is added to TrekCatalog (bounds below are each route's extent).

import Foundation
import ImageIO
import CoreGraphics

struct Area { let id: String; let minLat, maxLat, minLon, maxLon: Double }

// Route bounding boxes (from TrekCatalog) plus ~2.5 km of margin.
let margin = 0.025
let areas = [
    Area(id: "visapur-fort", minLat: 18.7143, maxLat: 18.7212, minLon: 73.4813, maxLon: 73.4903),
    Area(id: "lohagad-fort", minLat: 18.7067, maxLat: 18.7143, minLon: 73.4694, maxLon: 73.4792),
    Area(id: "rajmachi-fort", minLat: 18.8257, maxLat: 18.8441, minLon: 73.3760, maxLon: 73.4000),
    Area(id: "sinhagad-fort", minLat: 18.3647, maxLat: 18.3770, minLon: 73.7550, maxLon: 73.7680),
    Area(id: "rajgad-fort", minLat: 18.2439, maxLat: 18.2536, minLon: 73.6826, maxLon: 73.7050),
    Area(id: "torna-fort", minLat: 18.2710, maxLat: 18.2894, minLon: 73.6179, maxLon: 73.6280),
    Area(id: "tikona-fort", minLat: 18.6313, maxLat: 18.6323, minLon: 73.5125, maxLon: 73.5182),
    Area(id: "harishchandragad", minLat: 19.3782, maxLat: 19.3962, minLon: 73.7797, maxLon: 73.8080),
    Area(id: "devkund-waterfall", minLat: 18.4543, maxLat: 18.4823, minLon: 73.3870, maxLon: 73.4069),
    Area(id: "plus-valley", minLat: 18.4753, maxLat: 18.4780, minLon: 73.4082, maxLon: 73.4173),
    Area(id: "andharban", minLat: 18.4565, maxLat: 18.5197, minLon: 73.3796, maxLon: 73.4251),
]
let zoom = 13
let interval = 20.0
let indexEvery = 100.0
let outputDir = URL(fileURLWithPath: "Wyld-Active-Trek/ActiveTrek/Map/Contours", isDirectory: true)

// MARK: Tile maths (Web Mercator)

func tileX(_ lon: Double, _ z: Int) -> Double { (lon + 180) / 360 * pow(2, Double(z)) }
func tileY(_ lat: Double, _ z: Int) -> Double {
    let r = lat * .pi / 180
    return (1 - log(tan(r) + 1 / cos(r)) / .pi) / 2 * pow(2, Double(z))
}
func lon(fromX x: Double, _ z: Int) -> Double { x / pow(2, Double(z)) * 360 - 180 }
func lat(fromY y: Double, _ z: Int) -> Double {
    let n = Double.pi - 2 * .pi * y / pow(2, Double(z))
    return 180 / .pi * atan(0.5 * (exp(n) - exp(-n)))
}

// MARK: Elevation download

func fetchTile(_ x: Int, _ y: Int, _ z: Int) throws -> [Double] {
    let url = URL(string: "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/\(z)/\(x)/\(y).png")!
    let data = try Data(contentsOf: url)
    guard let src = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        throw NSError(domain: "contours", code: 1, userInfo: [NSLocalizedDescriptionKey: "Bad tile \(url)"])
    }
    let w = image.width, h = image.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    var heights = [Double](repeating: 0, count: w * h)
    for i in 0..<(w * h) {
        let r = Double(pixels[i * 4]), g = Double(pixels[i * 4 + 1]), b = Double(pixels[i * 4 + 2])
        heights[i] = r * 256 + g + b / 256 - 32768
    }
    return heights
}

// MARK: Marching squares

struct P: Hashable { let x: Int; let y: Int }   // edge midpoint key, in half-cell units

func contours(grid: [Double], w: Int, h: Int, level: Double) -> [[(Double, Double)]] {
    // Each segment joins two crossing points on cell edges. Points are keyed by
    // edge so neighbouring cells share them, which lets us stitch polylines.
    var points: [P: (Double, Double)] = [:]
    var adjacency: [P: [P]] = [:]

    func crossing(_ ax: Int, _ ay: Int, _ bx: Int, _ by: Int) -> P {
        let key = P(x: ax + bx, y: ay + by)
        if points[key] == nil {
            let va = grid[ay * w + ax], vb = grid[by * w + bx]
            let t = vb == va ? 0.5 : (level - va) / (vb - va)
            points[key] = (Double(ax) + (Double(bx - ax)) * t, Double(ay) + (Double(by - ay)) * t)
        }
        return key
    }

    for y in 0..<(h - 1) {
        for x in 0..<(w - 1) {
            let tl = grid[y * w + x], tr = grid[y * w + x + 1]
            let br = grid[(y + 1) * w + x + 1], bl = grid[(y + 1) * w + x]
            var code = 0
            if tl >= level { code |= 8 }
            if tr >= level { code |= 4 }
            if br >= level { code |= 2 }
            if bl >= level { code |= 1 }
            if code == 0 || code == 15 { continue }
            let top = { crossing(x, y, x + 1, y) }
            let right = { crossing(x + 1, y, x + 1, y + 1) }
            let bottom = { crossing(x, y + 1, x + 1, y + 1) }
            let left = { crossing(x, y, x, y + 1) }
            var segs: [(P, P)] = []
            switch code {
            case 1, 14: segs = [(left(), bottom())]
            case 2, 13: segs = [(bottom(), right())]
            case 3, 12: segs = [(left(), right())]
            case 4, 11: segs = [(top(), right())]
            case 6, 9: segs = [(top(), bottom())]
            case 7, 8: segs = [(left(), top())]
            case 5: segs = [(left(), top()), (bottom(), right())]
            case 10: segs = [(top(), right()), (left(), bottom())]
            default: break
            }
            for (a, b) in segs {
                adjacency[a, default: []].append(b)
                adjacency[b, default: []].append(a)
            }
        }
    }

    // Stitch segments into polylines.
    var lines: [[(Double, Double)]] = []
    var remaining = adjacency
    func take(_ from: P) -> P? {
        guard var next = remaining[from], let to = next.popLast() else { return nil }
        remaining[from] = next.isEmpty ? nil : next
        if var back = remaining[to], let i = back.firstIndex(of: from) {
            back.remove(at: i)
            remaining[to] = back.isEmpty ? nil : back
        }
        return to
    }
    // Start from open ends first so lines aren't split in the middle.
    let starts = remaining.filter { $0.value.count == 1 }.map(\.key) + remaining.keys.map { $0 }
    for start in starts where remaining[start] != nil {
        var line = [start]
        var current = start
        while let next = take(current) { line.append(next); current = next }
        if line.count > 2 { lines.append(line.map { points[$0]! }) }
    }
    return lines
}

// MARK: Run

try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

for area in areas {
    let x0 = Int(tileX(area.minLon - margin, zoom)), x1 = Int(tileX(area.maxLon + margin, zoom))
    let y0 = Int(tileY(area.maxLat + margin, zoom)), y1 = Int(tileY(area.minLat - margin, zoom))
    let tileSize = 256
    let w = (x1 - x0 + 1) * tileSize, h = (y1 - y0 + 1) * tileSize
    var grid = [Double](repeating: 0, count: w * h)
    for ty in y0...y1 {
        for tx in x0...x1 {
            let tile = try fetchTile(tx, ty, zoom)
            for py in 0..<tileSize {
                for px in 0..<tileSize {
                    grid[((ty - y0) * tileSize + py) * w + (tx - x0) * tileSize + px] = tile[py * tileSize + px]
                }
            }
        }
    }
    // 5×5 box blur softens pixel stair-steps into flowing lines.
    var smooth = grid
    for _ in 0..<2 {
        let src = smooth
        for y in 2..<(h - 2) {
            for x in 2..<(w - 2) {
                var sum = 0.0
                for dy in -2...2 { for dx in -2...2 { sum += src[(y + dy) * w + x + dx] } }
                smooth[y * w + x] = sum / 25
            }
        }
    }

    let lo = (smooth.min()! / interval).rounded(.up) * interval
    let hi = smooth.max()!
    var features: [String] = []
    var level = lo
    while level <= hi {
        for line in contours(grid: smooth, w: w, h: h, level: level) {
            // Pixel (centre) → lat/lon; drop every other vertex on long lines to keep files small.
            let coords = line.enumerated().compactMap { i, p -> String? in
                if line.count > 40, i % 2 == 1, i != line.count - 1 { return nil }
                let lonV = lon(fromX: Double(x0) + (p.0 + 0.5) / Double(tileSize), zoom)
                let latV = lat(fromY: Double(y0) + (p.1 + 0.5) / Double(tileSize), zoom)
                return String(format: "[%.5f,%.5f]", lonV, latV)
            }
            let isIndex = level.truncatingRemainder(dividingBy: indexEvery) == 0
            features.append("{\"type\":\"Feature\",\"properties\":{\"ele\":\(Int(level)),\"index\":\(isIndex)},\"geometry\":{\"type\":\"LineString\",\"coordinates\":[\(coords.joined(separator: ","))]}}")
        }
        level += interval
    }
    let json = "{\"type\":\"FeatureCollection\",\"attribution\":\"Elevation: AWS Terrain Tiles (Mapzen, SRTM and others)\",\"features\":[\(features.joined(separator: ","))]}"
    let file = outputDir.appendingPathComponent("\(area.id).geojson")
    try json.write(to: file, atomically: true, encoding: .utf8)
    print("\(area.id): \(features.count) lines, \(Int(lo))–\(Int(hi)) m, \(json.utf8.count / 1024) KB")
}
