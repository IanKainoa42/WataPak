if not Color3 then
    Color3 = {
        fromRGB = function()
            return {}
        end,
    }
end

local Config = require("../src/ReplicatedStorage/Shared/Config")
local LazyRiver = require("../src/ReplicatedStorage/Shared/LazyRiver")
local Progression = require("../src/ReplicatedStorage/Shared/Progression")

local loop = {
    { x = 0, z = 0 },
    { x = 3, z = 0 },
    { x = 3, z = -3 },
    { x = 0, z = -3 },
}
assert(LazyRiver.validatePoints(loop, Config), "square loop should validate")
assert(not LazyRiver.validatePoints({ loop[1], loop[2], loop[3] }, Config), "needs at least four points")

local broken = {
    { x = 0, z = 0 },
    { x = 9, z = 0 },
    { x = 9, z = -9 },
    { x = 0, z = -9 },
}
assert(not LazyRiver.validatePoints(broken, Config), "spacing beyond max should fail")

local samples, length = LazyRiver.sampleLoop(loop, Config.CellSize, Config.LazyRiver.CurveSteps, Config)
assert(#samples > #loop, "loop sampling should subdivide segments")
assert(length > 0, "loop length should be positive")

local price = Config.LazyRiverPrice(#loop)
assert(price == Config.LazyRiver.BasePrice, "minimum-size river uses base price")
assert(Config.LazyRiverPrice(#loop + 2) > price, "extra points add cost")

local state = Progression.defaultState()
local payout = Progression.riverRidePayout(state, Config, false)
assert(payout == Config.LazyRiver.RideBase, "river payout uses ride base before ticket upgrades")

assert(Config.Progression.BuildUnlocks.LazyRiver == 6, "lazy river unlocks mid progression")
assert(Config.Progression.Catalog[2].playable == true, "catalog marks lazy river playable")

print("lazy river validation and economy: OK")
