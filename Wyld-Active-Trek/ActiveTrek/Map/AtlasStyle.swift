import Foundation

/// MapLibre style for the vintage atlas map.
///
/// Map data: OpenStreetMap via OpenFreeMap (free, no key; OpenMapTiles schema).
/// Relief shading: AWS Terrain Tiles (public dataset, no key).
/// Contours and the app's own overlays (route, detours, closed areas) are added
/// at runtime by `VintageMapView`, so this file only describes the base map.
///
/// Labels are deliberately sparse, as in the references: village and town names
/// in spaced capitals, peak and water names in italics. No road names, no POIs.
enum AtlasStyle {
    static let attribution = "© OpenStreetMap contributors · OpenFreeMap · OpenMapTiles"
    static let attributionURL = URL(string: "https://www.openstreetmap.org/copyright")!

    /// Layer ids other code inserts relative to.
    enum Anchor {
        static let contoursBelow = "waterway"
        static let overlaysBelow = "label-water"
        static let relief = "relief"
    }

    /// The style is written once per launch to Caches and loaded by URL.
    static let url: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("wyld-atlas-style-v1.json")
        if let data = try? JSONSerialization.data(withJSONObject: document, options: [.sortedKeys]) {
            try? data.write(to: url, options: .atomic)
        }
        return url
    }()

    private typealias P = AtlasPalette

    private static var document: [String: Any] {
        [
            "version": 8,
            "name": "Wyld Atlas",
            "glyphs": "https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf",
            "sources": [
                "osm": ["type": "vector", "url": "https://tiles.openfreemap.org/planet"],
                "terrain": [
                    "type": "raster-dem",
                    "tiles": ["https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"],
                    "encoding": "terrarium", "tileSize": 256, "maxzoom": 15,
                ],
            ],
            "layers": layers,
        ]
    }

    private static func fill(_ id: String, _ layer: String, _ color: String, opacity: Double = 1,
                             filter: [Any]? = nil, minzoom: Double? = nil, outline: String? = nil) -> [String: Any] {
        var paint: [String: Any] = ["fill-color": color, "fill-opacity": opacity, "fill-antialias": true]
        if let outline { paint["fill-outline-color"] = outline }
        var l: [String: Any] = ["id": id, "type": "fill", "source": "osm", "source-layer": layer, "paint": paint]
        if let filter { l["filter"] = filter }
        if let minzoom { l["minzoom"] = minzoom }
        return l
    }

    private static func line(_ id: String, _ layer: String, _ color: String, width: Any,
                             filter: [Any]? = nil, dash: [Double]? = nil, opacity: Double = 1,
                             minzoom: Double? = nil) -> [String: Any] {
        var paint: [String: Any] = ["line-color": color, "line-width": width, "line-opacity": opacity]
        if let dash { paint["line-dasharray"] = dash }
        var l: [String: Any] = [
            "id": id, "type": "line", "source": "osm", "source-layer": layer, "paint": paint,
            "layout": ["line-cap": dash == nil ? "round" : "butt", "line-join": "round"],
        ]
        if let filter { l["filter"] = filter }
        if let minzoom { l["minzoom"] = minzoom }
        return l
    }

    /// Width that grows with zoom: [zoom, width, zoom, width, …].
    private static func zoomed(_ stops: Double...) -> [Any] {
        ["interpolate", ["exponential", 1.5], ["zoom"]] + stops.map { $0 as Any }
    }

    private static func classes(_ names: String...) -> [Any] {
        ["match", ["get", "class"], names, true, false]
    }

    private static var layers: [[String: Any]] {
        [
            ["id": "paper", "type": "background", "paint": ["background-color": P.paper]],

            // Ground and vegetation
            fill("landuse-residential", "landuse", P.residential, opacity: 0.8,
                 filter: classes("residential", "suburb", "neighbourhood", "commercial", "industrial", "retail")),
            fill("landcover-farmland", "landcover", P.farmland, opacity: 0.7, filter: classes("farmland")),
            fill("landcover-grass", "landcover", P.grass, opacity: 0.75, filter: classes("grass", "wetland")),
            fill("landcover-rock", "landcover", P.rock, opacity: 0.8, filter: classes("rock", "sand")),
            fill("park", "park", P.park, opacity: 0.8),
            fill("landcover-wood", "landcover", P.wood, opacity: 0.85, filter: classes("wood", "forest")),

            // Relief sits on the ground but under water and lines, like a printed tint.
            [
                "id": Anchor.relief, "type": "hillshade", "source": "terrain",
                "paint": [
                    "hillshade-shadow-color": "rgba(110, 92, 68, 0.55)",
                    "hillshade-highlight-color": "rgba(255, 253, 246, 0.35)",
                    "hillshade-accent-color": "rgba(120, 100, 74, 0.25)",
                    "hillshade-exaggeration": 0.35,
                    "hillshade-illumination-direction": 315,
                ],
            ],

            fill("water", "water", P.water, filter: ["!=", ["get", "brunnel"], "tunnel"]),
            line(Anchor.contoursBelow, "waterway", P.waterway, width: zoomed(10, 0.6, 14, 1.4, 17, 4),
                 filter: classes("river", "stream", "canal", "drain", "ditch")),

            // Buildings: flat grey blocks with a fine edge, as in the site-plan reference.
            fill("building", "building", P.building, opacity: 0.9, minzoom: 13.5, outline: P.buildingEdge),

            // Footpaths and tracks: the trekker's lines, dashed in sepia.
            line("path", "transportation", P.footpath, width: zoomed(12, 0.6, 15, 1.2, 18, 2.4),
                 filter: classes("path", "track"), dash: [2.5, 1.6], opacity: 0.9, minzoom: 11.5),
            line("rail", "transportation", P.rail, width: zoomed(10, 0.6, 16, 1.6),
                 filter: classes("rail", "transit"), dash: [3, 2]),

            // Roads: cream ribbons with a soft grey casing.
            line("road-casing", "transportation", P.roadCasing, width: zoomed(8, 0.8, 12, 2.5, 16, 12, 18, 26),
                 filter: classes("motorway", "trunk", "primary", "secondary", "tertiary", "minor", "service")),
            line("road", "transportation", P.road, width: zoomed(8, 0.4, 12, 1.6, 16, 9, 18, 22),
                 filter: classes("motorway", "trunk", "primary", "secondary", "tertiary", "minor", "service")),

            // Labels
            [
                "id": Anchor.overlaysBelow, "type": "symbol", "source": "osm", "source-layer": "water_name",
                "layout": [
                    "text-field": ["coalesce", ["get", "name:en"], ["get", "name:latin"], ["get", "name"]],
                    "text-font": ["Noto Sans Italic"], "text-size": 11, "text-letter-spacing": 0.08,
                    "symbol-placement": ["match", ["geometry-type"], "LineString", "line", "point"],
                ],
                "paint": ["text-color": P.waterLabel, "text-halo-color": P.labelHalo, "text-halo-width": 1.2],
            ],
            [
                "id": "label-peak", "type": "symbol", "source": "osm", "source-layer": "mountain_peak",
                "minzoom": 11,
                "layout": [
                    "text-field": ["coalesce", ["get", "name:en"], ["get", "name:latin"], ["get", "name"]],
                    "text-font": ["Noto Sans Italic"], "text-size": 11, "text-offset": [0, 0.6],
                    "text-anchor": "top",
                ],
                "paint": ["text-color": P.label, "text-halo-color": P.labelHalo, "text-halo-width": 1.4],
            ],
            [
                "id": "label-place", "type": "symbol", "source": "osm", "source-layer": "place",
                "filter": classes("city", "town", "village", "hamlet"),
                "layout": [
                    "text-field": ["upcase", ["coalesce", ["get", "name:en"], ["get", "name:latin"], ["get", "name"]]],
                    "text-font": ["Noto Sans Regular"],
                    "text-size": ["match", ["get", "class"], "city", 13, "town", 12, 10],
                    "text-letter-spacing": 0.22, "text-max-width": 8,
                ],
                "paint": ["text-color": P.label, "text-halo-color": P.labelHalo, "text-halo-width": 1.6,
                          "text-opacity": 0.9],
            ],
        ]
    }
}
