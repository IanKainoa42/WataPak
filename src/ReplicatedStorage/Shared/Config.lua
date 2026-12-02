local Config = {}

Config.CellSize = 4
Config.MinCell = -9
Config.MaxCell = 9
Config.PlotSize = 80
Config.PlotSpacing = 110
Config.StartCash = 650
Config.MaxSlides = 4

-- Tycoon loop tunables (see README balance table).
Config.Progression = {
    LevelThresholds = {
        0, 80, 200, 380, 620, 900, 1250, 1700, 2250, 2900, 3650, 4500, 5500, 6650, 8000,
    },
    BuildUnlocks = {
        Entrance = 1,
        Path = 1,
        Queue = 1,
        Slide = 1,
        Snack = 2,
        Palm = 3,
        LazyRiver = 6,
    },
    SlideSlotsByLevel = {
        [1] = 1,
        [4] = 2,
        [6] = 3,
        [9] = 4,
    },
    XpPerCash = 5,
    XpPerRide = 8,
    AdmissionBase = 8,
    RideBase = 14,
    TicketBonusPerLevel = 4,
    SnackBonus = 8,
    BaseMaxGuests = 6,
    GuestsPerCapacityLevel = 2,
    BaseSpawnInterval = 2.5,
    MinSpawnInterval = 1.05,
    ClosedSpawnInterval = 9999,
    SpawnIntervalReductionPerLevel = 0.28,
    QueueSpeedReductionPerLevel = 0.15,
    BaseGuestMoveSpeed = 32,
    GuestSpeedPerQueueLevel = 4,
    BaseRideMoveSpeed = 32,
    RideSpeedPerQueueLevel = 5,
    BaseAppeal = 8,
    AppealPerSlide = 6,
    AppealPerSnack = 3,
    AppealPerPalm = 2,
    AppealPerLazyRiver = 14,
    AppealPerTicketLevel = 2,
    AppealPerParkLevel = 1,
    MaxAppeal = 100,
    AppealSpawnFactor = 0.012,
    OfflineCapHours = 8,
    OfflineMinSeconds = 120,
    OfflineGuestsPerMinute = 2.2,
    OfflineAppealFactor = 0.01,
    OfflineEfficiency = 0.38,
    Rebirth = {
        MinParkLevel = 10,
        IncomeBonusPerRebirth = 0.35,
        KeepRebirthMultiplierOnReset = true,
    },
    GoalUpgradeOrder = { "ticket", "spawnRate", "capacity", "queueSpeed" },
    Milestones = {
        entrance = { title = "Place your entrance", detail = "Snap a free gate to the boardwalk.", xp = 25 },
        firstSlide = { title = "Build your first slide", detail = "Shape a three-point curve.", xp = 60 },
        openPark = { title = "Open the gates", detail = "Let guests ride and earn cash.", xp = 50 },
        secondSlide = { title = "Build a second slide", detail = "Unlocks at Park Level 4.", xp = 80 },
        firstRiver = { title = "Open a lazy river", detail = "Loop path unlocks at Park Level 6.", xp = 120 },
    },
    Upgrades = {
        ticket = {
            name = "Ticket price",
            description = "Guests pay more per admission and ride.",
            levelGates = { 1, 3, 5, 7, 9 },
            costs = { 120, 260, 480, 780, 1200 },
        },
        spawnRate = {
            name = "Guest arrivals",
            description = "More guests arrive while the park is open.",
            levelGates = { 2, 4, 6, 8, 10 },
            costs = { 150, 320, 580, 920, 1400 },
        },
        capacity = {
            name = "Park capacity",
            description = "More guests can wander the park at once.",
            levelGates = { 3, 5, 7, 9, 11 },
            costs = { 180, 360, 620, 980, 1500 },
        },
        queueSpeed = {
            name = "Queue speed",
            description = "Lines move faster and rides feel snappier.",
            levelGates = { 4, 6, 8, 10 },
            costs = { 220, 450, 760, 1200 },
        },
    },
    Catalog = {
        {
            id = "wavePool",
            name = "Wave pool",
            level = 8,
            playable = false,
            blurbLocked = "Locked until Park Level %d",
            blurbUnlocked = "Coming soon — your level unlocks this preview.",
        },
        {
            id = "lazyRiver",
            name = "Lazy river",
            level = 6,
            playable = true,
            blurbLocked = "Unlocks at Park Level %d — build a looping float path.",
            blurbUnlocked = "Available in Tools · shape a closed loop and connect a queue.",
        },
        {
            id = "waterShow",
            name = "Water show",
            level = 13,
            playable = false,
            blurbLocked = "Locked until Park Level %d",
            blurbUnlocked = "Coming soon — fountain spectaculars.",
        },
    },
}
Config.MinSlidePoints = 3
Config.MaxSlidePoints = 24
Config.SlideCurveSteps = 10

Config.Slide = {
    MaxHeight = 96,
    HeightStepFine = 1,
    HeightStepCoarse = 4,
    MinPointSpacing = 1,
    MaxPointSpacing = 8,
    SegmentOverlap = 0.75,
    MaxSampleStep = 5.5,
    Gravity = 196,
    SpeedPrior = 18,
    AirtimeSlope = 0.35,
    MaxPointsByLevel = {
        [1] = 12,
        [5] = 18,
        [8] = 24,
    },
    ProfileUnlock = {
        open = 1,
        tube = 5,
        glass = 8,
    },
    Profiles = {
        open = {
            name = "Open flume",
            width = 6.8,
            wallHeight = 3.1,
            floorThickness = 0.55,
        },
        tube = {
            name = "Enclosed tube",
            diameter = 5.4,
            transparency = 0,
            material = "SmoothPlastic",
        },
        glass = {
            name = "Glass tube",
            diameter = 5.6,
            transparency = 0.42,
            material = "Glass",
        },
    },
    ThrillLengthWeight = 0.04,
    ThrillDropWeight = 0.35,
    ThrillSpeedWeight = 0.18,
    ThrillTurnWeight = 0.22,
    ThrillAirtimeWeight = 0.55,
    ThrillBankWeight = 0.08,
    ThrillPayoutFactor = 0.006,
    ThrillPayoutCap = 0.45,
    ThrillAppealFactor = 0.05,
    ThrillAppealCap = 12,
}

function Config.maxSlidePoints(parkLevel)
    local cap = Config.MinSlidePoints
    for level, points in Config.Slide.MaxPointsByLevel do
        if parkLevel >= level and points > cap then
            cap = points
        end
    end
    return math.min(cap, Config.MaxSlidePoints)
end

function Config.slideProfileUnlocked(profileId, parkLevel)
    local need = Config.Slide.ProfileUnlock[profileId] or 99
    return parkLevel >= need
end

Config.LazyRiver = {
    MinPoints = 4,
    MaxPoints = 10,
    MinSpacing = 2,
    MaxSpacing = 8,
    CurveSteps = 4,
    BasePrice = 320,
    PointPrice = 18,
    RideBase = 20,
    FloatSpeed = 14,
    MaxPerPlot = 1,
}

Config.Prices = {
    Entrance = 0,
    Path = 5,
    Queue = 8,
    Snack = 80,
    Palm = 20,
    SlideBase = 180,
    SlidePoint = 20,
}

Config.Palette = {
    { name = "Lagoon", color = Color3.fromRGB(42, 214, 226) },
    { name = "Sunset", color = Color3.fromRGB(255, 131, 89) },
    { name = "Lime", color = Color3.fromRGB(178, 235, 76) },
    { name = "Violet", color = Color3.fromRGB(166, 127, 255) },
    { name = "Coral", color = Color3.fromRGB(255, 104, 164) },
}

function Config.SlidePrice(pointCount)
    return Config.Prices.SlideBase + math.max(0, pointCount - Config.MinSlidePoints) * Config.Prices.SlidePoint
end

function Config.LazyRiverPrice(pointCount)
    return Config.LazyRiver.BasePrice
        + math.max(0, pointCount - Config.LazyRiver.MinPoints) * Config.LazyRiver.PointPrice
end

return Config
