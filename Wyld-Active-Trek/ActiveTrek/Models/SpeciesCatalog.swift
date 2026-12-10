import Foundation

/// Species (and a few genera) people often meet on the northern Western Ghats treks
/// around Pune: offered first when naming a find, and available offline. Anything
/// else can be searched by name in the public records (GBIF) when online.
/// Scientific names follow the GBIF backbone so the records check matches them.
enum SpeciesCatalog {
    static let all: [SpeciesInfo] = birds + mammals + reptiles + amphibians + butterflies + insects
        + flowers + trees + fungi

    static func species(in category: NatureCategory) -> [SpeciesInfo] {
        all.filter { $0.category == category }
    }

    static func species(scientificName: String) -> SpeciesInfo? {
        all.first { $0.scientificName.caseInsensitiveCompare(scientificName) == .orderedSame }
    }

    /// By common name, as written on community finds ("Karvi shrubs" → Karvi).
    static func species(commonName: String) -> SpeciesInfo? {
        let name = commonName.lowercased()
        return all.first { $0.commonName.lowercased() == name }
            ?? aliases[name].flatMap { species(scientificName: $0) }
    }

    /// Matches a search across common and scientific names.
    static func search(_ query: String, in category: NatureCategory?) -> [SpeciesInfo] {
        let pool = category.map(species(in:)) ?? all
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return pool }
        return pool.filter { $0.commonName.lowercased().contains(q) || $0.scientificName.lowercased().contains(q) }
    }

    private static let aliases: [String: String] = [
        "karvi shrubs": "Strobilanthes callosa",
        "asian paradise flycatcher": "Terpsiphone paradisi",
        "indian bison": "Bos gaurus",
        "kurdu (celosia)": "Celosia argentea",
        "ground orchid (habenaria)": "Habenaria",
    ]

    // MARK: Lists

    private static let birds: [SpeciesInfo] = [
        .init(commonName: "Indian Pitta", scientificName: "Pitta brachyura", category: .bird),
        .init(commonName: "Crested serpent eagle", scientificName: "Spilornis cheela", category: .bird),
        .init(commonName: "White-throated kingfisher", scientificName: "Halcyon smyrnensis", category: .bird),
        .init(commonName: "Shikra", scientificName: "Accipiter badius", category: .bird),
        .init(commonName: "White-cheeked barbet", scientificName: "Psilopogon viridis", category: .bird),
        .init(commonName: "Red-whiskered bulbul", scientificName: "Pycnonotus jocosus", category: .bird),
        .init(commonName: "Grey junglefowl", scientificName: "Gallus sonneratii", category: .bird),
        .init(commonName: "Malabar lark", scientificName: "Galerida malabarica", category: .bird),
        .init(commonName: "Little cormorant", scientificName: "Microcarbo niger", category: .bird),
        .init(commonName: "Malabar whistling thrush", scientificName: "Myophonus horsfieldii", category: .bird),
        .init(commonName: "Indian paradise flycatcher", scientificName: "Terpsiphone paradisi", category: .bird),
        .init(commonName: "Malabar grey hornbill", scientificName: "Ocyceros griseus", category: .bird),
        .init(commonName: "Indian peafowl", scientificName: "Pavo cristatus", category: .bird),
        .init(commonName: "Oriental magpie-robin", scientificName: "Copsychus saularis", category: .bird),
        .init(commonName: "Greater coucal", scientificName: "Centropus sinensis", category: .bird),
        .init(commonName: "Purple sunbird", scientificName: "Cinnyris asiaticus", category: .bird),
        .init(commonName: "Black kite", scientificName: "Milvus migrans", category: .bird),
        .init(commonName: "Peregrine falcon", scientificName: "Falco peregrinus", category: .bird, isSensitive: true),
        .init(commonName: "Indian vulture", scientificName: "Gyps indicus", category: .bird, isSensitive: true),
    ]

    private static let mammals: [SpeciesInfo] = [
        .init(commonName: "Gaur (Indian bison)", scientificName: "Bos gaurus", category: .mammal, isSensitive: true),
        .init(commonName: "Wild water buffalo", scientificName: "Bubalus arnee", category: .mammal, isSensitive: true),
        .init(commonName: "Indian leopard", scientificName: "Panthera pardus", category: .mammal, isSensitive: true),
        .init(commonName: "Sambar deer", scientificName: "Rusa unicolor", category: .mammal, isSensitive: true),
        .init(commonName: "Barking deer", scientificName: "Muntiacus muntjak", category: .mammal),
        .init(commonName: "Indian giant squirrel", scientificName: "Ratufa indica", category: .mammal),
        .init(commonName: "Grey langur", scientificName: "Semnopithecus entellus", category: .mammal),
        .init(commonName: "Bonnet macaque", scientificName: "Macaca radiata", category: .mammal),
        .init(commonName: "Indian crested porcupine", scientificName: "Hystrix indica", category: .mammal),
        .init(commonName: "Wild boar", scientificName: "Sus scrofa", category: .mammal),
        .init(commonName: "Indian pangolin", scientificName: "Manis crassicaudata", category: .mammal, isSensitive: true),
        .init(commonName: "Striped hyena", scientificName: "Hyaena hyaena", category: .mammal, isSensitive: true),
        .init(commonName: "Golden jackal", scientificName: "Canis aureus", category: .mammal),
        .init(commonName: "Bengal fox", scientificName: "Vulpes bengalensis", category: .mammal),
        .init(commonName: "Indian flying fox", scientificName: "Pteropus medius", category: .mammal),
    ]

    private static let reptiles: [SpeciesInfo] = [
        .init(commonName: "Indian rock python", scientificName: "Python molurus", category: .reptile, isSensitive: true),
        .init(commonName: "Spectacled cobra", scientificName: "Naja naja", category: .reptile),
        .init(commonName: "Russell's viper", scientificName: "Daboia russelii", category: .reptile),
        .init(commonName: "Bamboo pit viper", scientificName: "Craspedocephalus gramineus", category: .reptile),
        .init(commonName: "Indian chameleon", scientificName: "Chamaeleo zeylanicus", category: .reptile, isSensitive: true),
        .init(commonName: "Bengal monitor", scientificName: "Varanus bengalensis", category: .reptile, isSensitive: true),
        .init(commonName: "Fan-throated lizard", scientificName: "Sitana ponticeriana", category: .reptile),
    ]

    private static let amphibians: [SpeciesInfo] = [
        .init(commonName: "Malabar gliding frog", scientificName: "Rhacophorus malabaricus", category: .amphibian),
        .init(commonName: "Bicoloured frog", scientificName: "Clinotarsus curtipes", category: .amphibian),
        .init(commonName: "Indian bullfrog", scientificName: "Hoplobatrachus tigerinus", category: .amphibian),
        .init(commonName: "Skittering frog", scientificName: "Euphlyctis cyanophlyctis", category: .amphibian),
        .init(commonName: "Fungoid frog", scientificName: "Hydrophylax malabaricus", category: .amphibian),
        .init(commonName: "Common Indian toad", scientificName: "Duttaphrynus melanostictus", category: .amphibian),
    ]

    private static let butterflies: [SpeciesInfo] = [
        .init(commonName: "Common Rose", scientificName: "Pachliopta aristolochiae", category: .butterfly),
        .init(commonName: "Crimson Rose", scientificName: "Pachliopta hector", category: .butterfly),
        .init(commonName: "Southern Birdwing", scientificName: "Troides minos", category: .butterfly),
        .init(commonName: "Blue Mormon", scientificName: "Papilio polymnestor", category: .butterfly),
        .init(commonName: "Common Mormon", scientificName: "Papilio polytes", category: .butterfly),
        .init(commonName: "Lime butterfly", scientificName: "Papilio demoleus", category: .butterfly),
        .init(commonName: "Plain Tiger", scientificName: "Danaus chrysippus", category: .butterfly),
        .init(commonName: "Blue Tiger", scientificName: "Tirumala limniace", category: .butterfly),
        .init(commonName: "Common Crow", scientificName: "Euploea core", category: .butterfly),
        .init(commonName: "Common Jezebel", scientificName: "Delias eucharis", category: .butterfly),
        .init(commonName: "Tawny Coster", scientificName: "Acraea terpsicore", category: .butterfly),
        .init(commonName: "Atlas moth", scientificName: "Attacus atlas", category: .butterfly),
    ]

    private static let insects: [SpeciesInfo] = [
        .init(commonName: "Giant wood spider", scientificName: "Nephila pilipes", category: .insect),
        .init(commonName: "Signature spider", scientificName: "Argiope anasuja", category: .insect),
    ]

    private static let flowers: [SpeciesInfo] = [
        .init(commonName: "Law's balsam", scientificName: "Impatiens lawii", category: .flower),
        .init(commonName: "Wild balsam", scientificName: "Impatiens balsamina", category: .flower),
        .init(commonName: "Smithia", scientificName: "Smithia", category: .flower),
        .init(commonName: "Bladderwort", scientificName: "Utricularia", category: .flower),
        .init(commonName: "Kurdu", scientificName: "Celosia argentea", category: .flower),
        .init(commonName: "Ground orchid", scientificName: "Habenaria", category: .flower, isSensitive: true),
        .init(commonName: "Murdannia", scientificName: "Murdannia", category: .flower),
        .init(commonName: "Glory lily", scientificName: "Gloriosa superba", category: .flower, isSensitive: true),
        .init(commonName: "Ceropegia", scientificName: "Ceropegia", category: .flower, isSensitive: true),
        .init(commonName: "Indian sundew", scientificName: "Drosera indica", category: .flower),
    ]

    private static let trees: [SpeciesInfo] = [
        .init(commonName: "Karvi", scientificName: "Strobilanthes callosa", category: .tree),
        .init(commonName: "Jamun", scientificName: "Syzygium cumini", category: .tree),
        .init(commonName: "Banyan", scientificName: "Ficus benghalensis", category: .tree),
        .init(commonName: "Ain (crocodile bark)", scientificName: "Terminalia elliptica", category: .tree),
        .init(commonName: "Hirda", scientificName: "Terminalia chebula", category: .tree),
        .init(commonName: "Flame of the forest", scientificName: "Butea monosperma", category: .tree),
        .init(commonName: "Indian coral tree", scientificName: "Erythrina variegata", category: .tree),
    ]

    private static let fungi: [SpeciesInfo] = [
        .init(commonName: "Bracket fungus", scientificName: "Ganoderma", category: .fungus),
        .init(commonName: "Termite mushroom", scientificName: "Termitomyces", category: .fungus),
    ]
}
