local SlideTrack = require("../src/ReplicatedStorage/Shared/SlideTrack")

local bounds = { MinCell = -9, MaxCell = 9 }
local controls = {
    { x = 0, z = 6 },
    { x = 0, z = 2 },
    { x = 4, z = 0 },
    { x = 7, z = 2 },
}
local samples, length = SlideTrack.sample(controls, 4, 4, bounds)
assert(#samples == 13, "each control segment should be subdivided")
assert(samples[1].x == 0 and samples[1].z == 6 and samples[1].height == 24,
    "the tower should stay at the first control point")
assert(samples[#samples].x == 7 and samples[#samples].z == 2 and samples[#samples].height == 2,
    "the pool should stay at the final control point")
assert(length > 0, "a slide should have a positive ride length")
assert(math.abs(samples[6].x - 1) > 0.05,
    "a turn should curve between control points instead of joining straight pieces")
for index = 2, #samples do
    assert(samples[index].height <= samples[index - 1].height,
        "the ride should continuously descend")
    assert(samples[index].x >= -9 and samples[index].x <= 9,
        "curve samples should stay inside the buildable plot")
    assert(samples[index].z >= -9 and samples[index].z <= 9,
        "curve samples should stay inside the buildable plot")
end

assert(SlideTrack.canMove(controls, 2, 1, 3, bounds), "a valid point drag should be accepted")
assert(not SlideTrack.canMove(controls, 2, 0, 6, bounds), "a point cannot overlap the tower")
assert(not SlideTrack.canMove(controls, 2, 9, 9, bounds), "a point cannot break adjacent spacing")
assert(not SlideTrack.canMove(controls, 2, 10, 2, bounds), "a point cannot leave the plot")

print("curved slide sampling and editing: OK")
