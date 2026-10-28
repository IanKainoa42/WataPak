if not Color3 then
    Color3 = { fromRGB = function() return {} end }
end
local Blueprint = require("../src/ReplicatedStorage/Shared/ShowcaseBlueprint")
local Grid = require("../src/ReplicatedStorage/Shared/Grid")
local SlideTrack = require("../src/ReplicatedStorage/Shared/SlideTrack")
local Config = require("../src/ReplicatedStorage/Shared/Config")
local park = Blueprint.create()
local config = Config
local cells, entrance = {}, nil
for _, cell in park.cells do
    assert(Grid.inBounds(cell.x, cell.z, config))
    assert(not cells[Grid.key(cell.x, cell.z)], "demo tiles cannot overlap")
    cells[Grid.key(cell.x, cell.z)] = cell.kind
    if cell.kind == "Entrance" then entrance = cell end
end
assert(#park.slides == 3 and park.open)
for _, slide in park.slides do
    local route = Grid.routeToSlide(cells, entrance, slide.points[1], config)
    assert(route, "every demo slide must have a reachable queue")
    assert(Grid.hasSnackByRoute(cells, route), "each ride route should pass a snack stop")
    assert(SlideTrack.validatePoints(slide.points, config, Config.MaxSlidePoints), "demo slide path must validate")
    local samples, length = SlideTrack.sample(slide.points, Config.CellSize, Config.SlideCurveSteps, config, config)
    assert(length > 50 and samples[#samples].height == 2)
    for index = 2, #samples do
        assert(samples[index].height <= samples[index-1].height, "demo rides must descend")
    end
end
local another = Blueprint.create()
park.slides[1].points[1].height = 2
assert(another.slides[1].points[1].height == 52, "each demo session owns its data")
print("showcase: three connected, descending slides with food access; isolated sessions OK")
