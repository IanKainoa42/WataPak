local Grid = require("../src/ReplicatedStorage/Shared/Grid")

local config = { MinCell = -9, MaxCell = 9 }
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
