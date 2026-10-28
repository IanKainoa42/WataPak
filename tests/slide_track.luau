local SlideTrack = require("../src/ReplicatedStorage/Shared/SlideTrack")

local bounds = { MinCell = -9, MaxCell = 9 }
local controls = {
    { x = 0, z = 6 },
    { x = 0, z = 2 },
    { x = 4, z = 0 },
    { x = 7, z = 2 },
}
local samples, length = SlideTrack.sample(controls, 4, 4, bounds, nil)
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

assert(SlideTrack.canMove(controls, 2, 1, 3, bounds, nil), "a valid point drag should be accepted")
assert(not SlideTrack.canMove(controls, 2, 0, 6, bounds, nil), "a point cannot overlap the tower")
assert(not SlideTrack.canMove(controls, 2, 9, 9, bounds, nil), "a point cannot break adjacent spacing")
assert(not SlideTrack.canMove(controls, 2, 10, 2, bounds, nil), "a point cannot leave the plot")

print("curved slide sampling and editing: OK")

-- Adjusting Y changes precisely one control and preserves the other heights.
local original = SlideTrack.sample(controls, 4, 4, bounds)
assert(SlideTrack.adjustHeight(controls, 2, 1, 4, 4, bounds))
local raised, raisedLength = SlideTrack.sample(controls, 4, 4, bounds)
assert(math.abs(raised[5].height - original[5].height - 4) < 0.00001)
assert(raised[1].height == original[1].height and raised[9].height == original[9].height)
assert(SlideTrack.adjustHeight(controls, 2, -1, 4, 4, bounds))
local lowered = SlideTrack.sample(controls, 4, 4, bounds)
assert(math.abs(lowered[5].height - original[5].height) < 0.00001)
assert(not SlideTrack.adjustHeight(controls, 4, 1, 4, 4, bounds), "finish pool must stay grounded")
for _ = 1, 30 do SlideTrack.adjustHeight(controls, 1, 1, 4, 4, bounds) end
assert(controls[1].height == 48, "height must stop at the ceiling")
assert(not SlideTrack.adjustHeight(controls, 1, 1, 4, 4, bounds))
for _ = 1, 30 do SlideTrack.adjustHeight(controls, 2, -1, 4, 4, bounds) end
assert(controls[2].height == 2, "height must stop above ground")
local single = { { x = 0, z = 0 } }
assert(SlideTrack.adjustHeight(single, 1, 1, 4, 4, bounds) and single[1].height == 28)
assert(SlideTrack.validHeight(nil, true, nil), "legacy saves must remain valid")
assert(SlideTrack.validHeight(2, true, nil) and SlideTrack.validHeight(48, false, nil))
for _, invalid in { 0/0, math.huge, -math.huge, 49, 1, "24", false } do
    assert(not SlideTrack.validHeight(invalid, false, nil), "reject invalid height payloads")
end
assert(not SlideTrack.validHeight(6, true, nil))
assert(SlideTrack.validatePoints(controls, { MinSlidePoints = 3, MaxSlidePoints = 24, MinCell = -9, MaxCell = 9,
    Slide = { MinPointSpacing = 2, MaxPointSpacing = 8, MaxHeight = 96 } }, 24), "validatePoints accepts a legal path")
local measured = 0
for index = 2, #raised do
    local a, b = raised[index - 1], raised[index]
    measured += math.sqrt(((b.x-a.x)^2 + (b.z-a.z)^2)*16 + (b.height-a.height)^2)
end
assert(math.abs(measured - raisedLength) < 0.00001, "length must follow the 3D route")
print("slide height editing, limits, and legacy compatibility: OK")
