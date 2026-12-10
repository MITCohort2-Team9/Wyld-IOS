import SwiftUI

// Sample Community content. People are fictional; species are ones recorded in the northern
// Western Ghats (and match the trek's `Finds/` photos where a photo is used). Dates are relative to
// today so the treks, expeditions and challenges always read as upcoming.
enum CommunitySamples {

    // MARK: People

    static let trekkers: [Trekker] = [
        Trekker(id: "tanvi", name: "Tanvi Deshmukh", role: .trailLeader, homeBase: "Pune",
                bio: "Forts every weekend since 2014. I lead small, slow groups and stop for every bird.",
                followers: 12_400, following: 210, treksDone: 146, kmWalked: 1_620, recordsLogged: 388, idsConfirmed: 0,
                tint: Color(hex: 0x8C3A2E)),
        Trekker(id: "meera", name: "Dr. Meera Joshi", role: .expert("Herpetologist"), homeBase: "Pune",
                bio: "Frogs and lizards of the northern Ghats. I confirm amphibian IDs and run the monsoon count.",
                followers: 8_150, following: 96, treksDone: 61, kmWalked: 540, recordsLogged: 1_204, idsConfirmed: 2_310,
                tint: Color(hex: 0x3F5A2A)),
        Trekker(id: "ira", name: "Dr. Ira Deshpande", role: .expert("Ornithologist"), homeBase: "Lonavala",
                bio: "Raptors and winter migrants. Ask me about anything with feathers.",
                followers: 5_930, following: 140, treksDone: 88, kmWalked: 760, recordsLogged: 2_045, idsConfirmed: 1_870,
                tint: Color(hex: 0x5B7FA6)),
        Trekker(id: "kabir", name: "Kabir Shaikh", role: .expert("Geologist"), homeBase: "Mumbai",
                bio: "Basalt, springs and landslides. Your photos of slopes after the rains help us map where the ghats are moving.",
                followers: 3_210, following: 75, treksDone: 54, kmWalked: 610, recordsLogged: 412, idsConfirmed: 380,
                tint: Color(hex: 0x6B4A2A)),
        Trekker(id: "aarav", name: "Aarav Kulkarni", role: .explorer, homeBase: "Pune",
                bio: "Waterfalls, fog and long lenses.",
                followers: 4_870, following: 320, treksDone: 72, kmWalked: 690, recordsLogged: 154, idsConfirmed: 0,
                tint: Color(hex: 0xA06D24)),
        Trekker(id: "ayush", name: "Ayush Patil", role: .trailLeader, homeBase: "Pimpri-Chinchwad",
                bio: "Beginner-friendly weekend groups. First trek? Come with us.",
                followers: 6_020, following: 188, treksDone: 103, kmWalked: 980, recordsLogged: 97, idsConfirmed: 0,
                tint: Color(hex: 0x56692F)),
        Trekker(id: "neha", name: "Neha Rao", role: .explorer, homeBase: "Pune",
                bio: "Wildflowers and the tiny things by the path.",
                followers: 1_340, following: 260, treksDone: 38, kmWalked: 310, recordsLogged: 266, idsConfirmed: 0,
                tint: Color(hex: 0x7A2E5E)),
    ]

    static func trekker(_ id: String) -> Trekker { trekkers.first { $0.id == id } ?? trekkers[0] }

    // MARK: Stories

    static let stories: [TrekStory] = [
        TrekStory(id: "s1", authorID: "tanvi", trekID: "harishchandragad", title: "Harishchandragad via Nalichi Vaat",
                  caption: "Fog sat on Konkan Kada all morning and lifted for exactly four minutes. Whistling thrush calling by the temple the whole way up.",
                  photo: "Photos/harishchandragad-2", postedAgo: "2 days ago", distance: "6 km", duration: "5–6 h", climb: "+610 m",
                  finds: [StoryFind(name: "Malabar whistling thrush", kind: .bird, verified: true),
                          StoryFind(name: "Blue Tiger", kind: .insect, verified: true),
                          StoryFind(name: "Ceropegia (lantern flower)", kind: .flower, sensitive: true)],
                  cheers: 412, comments: 38),
        TrekStory(id: "s2", authorID: "aarav", trekID: "devkund-waterfall", title: "Last flow at Devkund",
                  caption: "The plunge pool is still full in December. Kingfisher on the same rock as in August.",
                  photo: "Photos/devkund-waterfall-1", postedAgo: "5 days ago", distance: "8.6 km", duration: "~3 h", climb: "+180 m",
                  finds: [StoryFind(name: "White-throated kingfisher", kind: .bird, verified: true),
                          StoryFind(name: "Stream still flowing", kind: .water)],
                  cheers: 286, comments: 19),
        TrekStory(id: "s3", authorID: "meera", trekID: "andharban", title: "Andharban, counting what's left of the wet season",
                  caption: "Fewer frogs now, but the forest floor is full of leaf-litter skinks. Logged 31 records for the amphibian baseline.",
                  photo: "Photos/andharban-2", postedAgo: "1 week ago", distance: "13 km", duration: "6 h", climb: "−540 m",
                  finds: [StoryFind(name: "Fungoid frog", kind: .amphibian, verified: true),
                          StoryFind(name: "Asian paradise flycatcher", kind: .bird, verified: true),
                          StoryFind(name: "Indian pangolin burrow", kind: .mammal, verified: true, sensitive: true)],
                  cheers: 655, comments: 64),
        TrekStory(id: "s4", authorID: "ayush", trekID: "lohagad-fort", title: "Eleven first-timers on Lohagad",
                  caption: "Everyone made it through all four gates. Shikra watched us from the wall above Ganesh Darwaja.",
                  photo: "Photos/lohagad-fort-1", postedAgo: "1 week ago", distance: "6.4 km", duration: "~3 h", climb: "+330 m",
                  finds: [StoryFind(name: "Shikra", kind: .bird, verified: true),
                          StoryFind(name: "Plain Tiger", kind: .insect)],
                  cheers: 198, comments: 22),
    ]

    // The Impact story the person sees for their own find.
    static let impact = ImpactStory(
        id: "i1",
        headline: "Your Blue Mormon on Andharban was the first record on that stretch since 2011.",
        detail: "Dr. Ira Deshpande confirmed it, and it's now in the Western Ghats butterfly survey.",
        photo: "Finds/find-andharban-2",
        usedBy: "Used in 1 study")

    // MARK: Group treks

    static let openTreks: [OpenTrek] = [
        OpenTrek(id: "o1", trekID: "rajmachi-fort", title: "Rajmachi by the Kondivade climb", hostID: "tanvi",
                 daysAhead: daysToSaturday(), startTime: "5:30 AM", meetPoint: "Kondivade village",
                 pace: "Steady, with stops", spotsTotal: 12, spotsTaken: 8,
                 access: .onRequest("Done at least two moderate treks"),
                 note: "Steep in the last hour. Carry 2 L of water — the tanks on top are low this month.",
                 goingIDs: ["aarav", "neha", "ayush"]),
        OpenTrek(id: "o2", trekID: "visapur-fort", title: "Visapur for first-timers", hostID: "ayush",
                 daysAhead: daysToSaturday(sunday: true), startTime: "7:00 AM", meetPoint: "Bhaje caves parking",
                 pace: "Easy, lots of breaks", spotsTotal: 15, spotsTaken: 9, access: .open,
                 note: "Good shoes and a raincoat in your bag. We walk at the pace of the slowest person.",
                 goingIDs: ["neha", "aarav"]),
        OpenTrek(id: "o3", trekID: "sinhagad-fort", title: "Sinhagad sunrise and raptor watch", hostID: "ira",
                 daysAhead: daysToSaturday(plusWeeks: 1), startTime: "5:00 AM", meetPoint: "Atkarwadi trailhead",
                 pace: "Moderate", spotsTotal: 10, spotsTaken: 7, access: .open,
                 note: "Bring binoculars if you have them. We count every raptor that passes the ridge.",
                 goingIDs: ["tanvi", "neha"], forCause: "Winter raptor count"),
        OpenTrek(id: "o4", trekID: "harishchandragad", title: "Harishchandragad overnight", hostID: "tanvi",
                 daysAhead: daysToSaturday(plusWeeks: 2), startTime: "6:00 AM", meetPoint: "Khireshwar village",
                 pace: "Strong, long day", spotsTotal: 8, spotsTaken: 6,
                 access: .onRequest("Overnight camping experience"),
                 note: "We camp near the caves and walk to Konkan Kada for sunrise.",
                 goingIDs: ["meera", "aarav"]),
    ]

    // MARK: Expeditions

    static let expeditions: [Expedition] = [
        Expedition(id: "e1", title: "Winter bird transect", trekID: "andharban", leadID: "ira",
                   daysAhead: daysToSaturday(plusWeeks: 1, sunday: true), startTime: "6:00 AM",
                   purpose: "Winter migrants pass through Andharban for only a few weeks. A count every year tells us whether they still do.",
                   whatYouDo: ["Walk the trail in two groups of six, 200 m apart.",
                               "Every 500 m, stop for five minutes and note every bird you see or hear.",
                               "Photos help, but sound recordings count too."],
                   lookFor: [StoryFind(name: "Asian paradise flycatcher", kind: .bird),
                             StoryFind(name: "Blue-capped rock thrush", kind: .bird),
                             StoryFind(name: "Indian pitta", kind: .bird)],
                   volunteersNeeded: 12, volunteersSignedUp: 8, skillLevel: "No experience needed"),
        Expedition(id: "e2", title: "Fort wall flora survey", trekID: "lohagad-fort", leadID: "neha",
                   daysAhead: daysToSaturday(plusWeeks: 2), startTime: "7:00 AM",
                   purpose: "Roots crack the old walls. Heritage volunteers use these photos to decide which sections need repair first.",
                   whatYouDo: ["Photograph each wall section from the same marked spots.",
                               "Log every plant growing out of the stones.",
                               "Mark cracks and fallen stones on the map."],
                   lookFor: [StoryFind(name: "Banyan & peepal saplings", kind: .plant),
                             StoryFind(name: "Wall ferns", kind: .plant),
                             StoryFind(name: "Brook's gecko", kind: .reptile)],
                   volunteersNeeded: 10, volunteersSignedUp: 4, skillLevel: "Easy walking"),
        Expedition(id: "e3", title: "Springs and tanks check", trekID: "rajmachi-fort", leadID: "kabir",
                   daysAhead: daysToSaturday(plusWeeks: 3), startTime: "6:30 AM",
                   purpose: "Which springs still flow in the dry months? Villages and trekkers both depend on the answer.",
                   whatYouDo: ["Visit the six marked springs and rock-cut tanks.",
                               "Photograph the water level against the marker.",
                               "Note whether it's flowing, standing or dry."],
                   lookFor: [StoryFind(name: "Spring flow", kind: .water),
                             StoryFind(name: "Rock-cut tank level", kind: .water),
                             StoryFind(name: "Fresh rockfall", kind: .rock)],
                   volunteersNeeded: 8, volunteersSignedUp: 5, skillLevel: "Moderate fitness"),
    ]

    static let projects: [SurveyProject] = [
        SurveyProject(id: "p1", title: "Monsoon amphibian count", season: "Western Ghats · Jun–Sep · next count 2027", leadID: "meera",
                      summary: "One count, many trails. Log every frog you see between June and September so we can compare the same streams year after year. Join now and you'll be reminded when the 2027 count opens.",
                      photo: "Finds/find-plus-valley-2", records: 1_840, goal: 2_500, contributors: 312,
                      trails: ["plus-valley", "andharban", "devkund-waterfall", "rajmachi-fort"], kind: .amphibian,
                      monthly: [("Jun", 310), ("Jul", 620), ("Aug", 560), ("Sep", 350)]),
        SurveyProject(id: "p2", title: "Post-monsoon landslide map", season: "Tamhini & Malshej · Oct–Jan", leadID: "kabir",
                      summary: "Photograph fresh landslide scars and cracked slopes. Each record helps predict where the ghats will slip next monsoon.",
                      photo: "Photos/plus-valley-1", records: 426, goal: 800, contributors: 88,
                      trails: ["plus-valley", "andharban"], kind: .rock,
                      monthly: [("Oct", 120), ("Nov", 168), ("Dec", 138)]),
        SurveyProject(id: "p3", title: "Winter raptor count", season: "Sahyadri ridges · Oct–Feb", leadID: "ira",
                      summary: "Count the raptors that pass the ridges each winter. Numbers have dropped on some ridges; we need more eyes to know why.",
                      photo: "Finds/find-visapur-fort-2", records: 960, goal: 1_500, contributors: 141,
                      trails: ["sinhagad-fort", "visapur-fort", "torna-fort"], kind: .bird,
                      monthly: [("Oct", 180), ("Nov", 330), ("Dec", 450)]),
    ]

    static let requests: [FieldRequest] = [
        FieldRequest(id: "r1", what: "Photograph landslide scars after the monsoon", trekID: "plus-valley", window: "Now – Jan",
                     why: "Fresh scars show where the slope is still moving.", requesterID: "kabir", kind: .rock, reports: 23),
        FieldRequest(id: "r2", what: "Count blue-capped rock thrushes on the fort walls", trekID: "rajgad-fort", window: "Dec – Feb",
                     why: "A winter visitor we have very few counts for on Rajgad.", requesterID: "ira", kind: .bird, reports: 9),
        FieldRequest(id: "r3", what: "Is the spring by the temple still flowing?", trekID: "harishchandragad", window: "Dec – Apr",
                     why: "We're tracking how long the springs last into the dry season.", requesterID: "kabir", kind: .water, reports: 14),
        FieldRequest(id: "r4", what: "Report any Malabar gliding frogs on this route", trekID: "andharban", window: "From June",
                     why: "Part of the monsoon amphibian count. Note the stream and the height above water.", requesterID: "meera", kind: .amphibian, reports: 0),
    ]

    static let needsID: [UnidentifiedFind] = [
        UnidentifiedFind(id: "n1", photo: "Finds/find-devkund-waterfall-2", loggedByID: "aarav", trekID: "devkund-waterfall",
                         loggedAgo: "3 h ago", note: "On the wet rocks by the second crossing, about 4 cm.", kind: .amphibian,
                         suggestions: [.init(name: "Bicoloured frog", votes: 6),
                                       .init(name: "Fungoid frog", votes: 2)],
                         expertQuestion: ("meera", "Lovely find. Did you see the side of its body? A photo of the flank would settle it.")),
        UnidentifiedFind(id: "n2", photo: "Finds/find-sinhagad-fort-3", loggedByID: "neha", trekID: "sinhagad-fort",
                         loggedAgo: "Yesterday", note: "White flowers in the grass near the top. Didn't touch them.", kind: .flower,
                         suggestions: [.init(name: "Ground orchid (Habenaria)", votes: 9, confirmedByID: "meera")],
                         sensitive: true),
        UnidentifiedFind(id: "n3", photo: "Finds/find-rajgad-fort-2", loggedByID: "tanvi", trekID: "rajgad-fort",
                         loggedAgo: "2 days ago", note: "Slow orange butterfly along the machi.", kind: .insect,
                         suggestions: [.init(name: "Tawny Coster", votes: 4),
                                       .init(name: "Plain Tiger", votes: 3)]),
        UnidentifiedFind(id: "n4", photo: "Finds/find-torna-fort-3", loggedByID: "ayush", trekID: "torna-fort",
                         loggedAgo: "4 days ago", note: "Tiny blue-purple flowers in the grass on the ridge.", kind: .flower,
                         suggestions: []),
    ]

    // MARK: Challenges

    static let challenges: [TrekChallenge] = [
        TrekChallenge(
            id: "c1", title: "The Sahyadri Crest", durationLabel: "3 months · 12 weeks",
            tagline: "Walk the crest fort by fort, and map it as you go.",
            motive: "Many crest trails still have no public map. Every route you record goes into WYLD's open trail map, so the next trekker doesn't get lost.",
            inspiration: "Inspired by the trekkers who walked the whole crest decades ago and drew the routes by hand, one weekend at a time.",
            startsInDays: daysToSaturday(plusWeeks: 3),
            weeks: [
                .init(trekID: "sinhagad-fort", task: "Record the Kalyan Darwaja route"),
                .init(trekID: "lohagad-fort", task: "Map the four gates"),
                .init(trekID: "visapur-fort", task: "Record the stairway route"),
                .init(trekID: "tikona-fort", task: "Log the Pawna-side path"),
                .init(trekID: "rajmachi-fort", task: "Map the climb from Kondivade"),
                .init(trekID: "torna-fort", task: "Record the ridge to Budhla machi"),
                .init(trekID: "rajgad-fort", task: "Map Suvela and Sanjivani machis"),
                .init(trekID: "andharban", task: "Record the full forest traverse"),
                .init(trekID: "plus-valley", task: "Map the descent and climb back"),
                .init(trekID: "devkund-waterfall", task: "Record the Bhira dam route"),
                .init(trekID: "kaas-plateau", task: "Map the plateau walks"),
                .init(trekID: "harishchandragad", task: "Finish at Konkan Kada"),
            ],
            participants: 1_284, stampTitle: "Crest Walker", stampColor: WyldPalette.burgundy,
            photo: "Photos/rajgad-fort-2", cause: "Open trail map"),
        TrekChallenge(
            id: "c2", title: "Fort Wall Watch", durationLabel: "1 month · 4 weeks",
            tagline: "Four forts, one question: which walls need help first?",
            motive: "Plants growing in the stones crack the walls a little more every monsoon. Your photos help heritage volunteers decide where to repair first.",
            inspiration: "Started by trail leaders who kept seeing the same bastions fall a little more each year.",
            startsInDays: daysToSaturday(plusWeeks: 1),
            weeks: [
                .init(trekID: "lohagad-fort", task: "Photograph the gate walls"),
                .init(trekID: "visapur-fort", task: "Log plants in the long wall"),
                .init(trekID: "tikona-fort", task: "Mark cracks on the top bastion"),
                .init(trekID: "rajgad-fort", task: "Survey the Balekilla walls"),
            ],
            participants: 412, stampTitle: "Wall Keeper", stampColor: WyldPalette.olive,
            photo: "Photos/lohagad-fort-2", cause: "Fort conservation"),
        TrekChallenge(
            id: "c3", title: "Springs of the Sahyadri", durationLabel: "1 month · 4 weeks",
            tagline: "Find out which springs still flow in the dry season.",
            motive: "Villages and trekkers depend on springs that are drying earlier each year. A photo of each one, every week, shows when they stop.",
            inspiration: "Asked for by geologists and villagers along the Rajmachi and Harishchandragad routes.",
            startsInDays: daysToSaturday(plusWeeks: 2),
            weeks: [
                .init(trekID: "rajmachi-fort", task: "Check the six marked springs"),
                .init(trekID: "harishchandragad", task: "Log the temple spring"),
                .init(trekID: "andharban", task: "Note every stream crossing"),
                .init(trekID: "devkund-waterfall", task: "Photograph the pool level"),
            ],
            participants: 236, stampTitle: "Spring Finder", stampColor: Color(hex: 0x3D5A73),
            photo: "Photos/devkund-waterfall-2", cause: "Water monitoring"),
        TrekChallenge(
            id: "c4", title: "First Fifty", durationLabel: "1 month · 4 weeks",
            tagline: "Your first 50 km, one easy trek a week.",
            motive: "Build the fitness for the big forts. Easy trails, a group every weekend, and a stamp when you finish.",
            inspiration: "Made with the beginner groups who asked how to get trek-fit without getting hurt.",
            startsInDays: daysToSaturday(),
            weeks: [
                .init(trekID: "visapur-fort", task: "Easy start"),
                .init(trekID: "lohagad-fort", task: "First proper climb"),
                .init(trekID: "kaas-plateau", task: "Long, flat and lovely"),
                .init(trekID: "sinhagad-fort", task: "Finish on Pune's home fort"),
            ],
            participants: 2_031, stampTitle: "First Fifty", stampColor: WyldPalette.gold,
            photo: "Photos/visapur-fort-2", cause: "Fitness"),
    ]
}
