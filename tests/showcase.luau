local Blueprint = require("../src/ReplicatedStorage/Shared/ShowcaseBlueprint")
local Grid = require("../src/ReplicatedStorage/Shared/Grid")
local SlideTrack = require("../src/ReplicatedStorage/Shared/SlideTrack")
local park = Blueprint.create()
local config = { MinCell = -9, MaxCell = 9 }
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
    for index, point in slide.points do
        assert(SlideTrack.validHeight(point.height, index == #slide.points))
        assert(SlideTrack.canMove(slide.points, index, point.x, point.z, config))
    end
    local samples, length = SlideTrack.sample(slide.points, 4, 4, config)
    assert(length > 50 and samples[#samples].height == 2)
    for index = 2, #samples do
        assert(samples[index].height <= samples[index-1].height, "demo rides must descend")
    end
end
local another = Blueprint.create()
park.slides[1].points[1].height = 2
assert(another.slides[1].points[1].height == 36, "each demo session owns its data")
print("showcase: three connected, descending slides with food access; isolated sessions OK")
