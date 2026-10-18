local Config = {}

Config.CellSize = 4
Config.MinCell = -9
Config.MaxCell = 9
Config.PlotSize = 80
Config.PlotSpacing = 110
Config.StartCash = 650
Config.MaxSlides = 4
Config.MinSlidePoints = 3
Config.MaxSlidePoints = 7
Config.SlideCurveSteps = 4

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

return Config
