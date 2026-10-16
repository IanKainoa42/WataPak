local Grid = require("../src/ReplicatedStorage/Shared/Grid")

local config = { MinCell = -9, MaxCell = 9 }
local entryX, entryZ = Grid.placementCell("Entrance", 4, 0, config)
assert(entryX == 4 and entryZ == 9, "entrance clicks should choose a column and snap to the front row")
local pathX, pathZ = Grid.placementCell("Path", 4, 0, config)
assert(pathX == 4 and pathZ == 0, "other tools should keep the clicked cell")
assert(Grid.firstFreeEntranceX({}, config) == 0, "quick entrance should use the center when it is free")
local crowdedEdge = { [Grid.key(0, 9)] = "Path" }
assert(Grid.firstFreeEntranceX(crowdedEdge, config) == -1, "quick entrance should find a free nearby column")
for x = config.MinCell, config.MaxCell do
    crowdedEdge[Grid.key(x, config.MaxCell)] = "Path"
end
assert(Grid.firstFreeEntranceX(crowdedEdge, config) == nil, "quick entrance should report a full edge")

local stroke = Grid.lineCells(0, 0, 4, 2)
assert(#stroke == 7, "a drag should include every orthogonal step")
assert(stroke[1].x == 0 and stroke[1].z == 0, "a drag should start under the cursor")
assert(stroke[#stroke].x == 4 and stroke[#stroke].z == 2, "a drag should end under the cursor")
for index = 2, #stroke do
    local previous, current = stroke[index - 1], stroke[index]
    assert(math.abs(current.x - previous.x) + math.abs(current.z - previous.z) == 1,
        "a drag should never leave diagonal gaps")
end
assert(#Grid.lineCells(2, -1, 2, -1) == 1, "a click should place one tile")

local cells = {
    [Grid.key(0, 9)] = "Entrance",
    [Grid.key(0, 8)] = "Path",
    [Grid.key(0, 7)] = "Queue",
    [Grid.key(1, 7)] = "Snack",
}
local entrance = { x = 0, z = 9 }
local slide = { x = 0, z = 6 }

local route = Grid.routeToSlide(cells, entrance, slide, config)
assert(route ~= nil, "connected entrance and queue should reach slide")
assert(#route == 3, "route should contain entrance, path, and queue")
assert(route[1].z == 9 and route[3].z == 7, "route should follow build order")
assert(Grid.hasSnackByRoute(cells, route), "snack next to path should serve guests")

cells[Grid.key(0, 8)] = nil
assert(Grid.routeToSlide(cells, entrance, slide, config) == nil, "broken path should block guests")

cells[Grid.key(0, 8)] = "Path"
cells[Grid.key(0, 7)] = "Path"
assert(Grid.routeToSlide(cells, entrance, slide, config) == nil, "slide must have a queue")

print("grid routes and guest reactions: OK")
