if not Color3 then
    Color3 = {
        fromRGB = function()
            return {}
        end,
    }
end
local Config = require("../src/ReplicatedStorage/Shared/Config")
local Progression = require("../src/ReplicatedStorage/Shared/Progression")

local state = Progression.defaultState()
assert(Progression.levelForXp(0, Config) == 1, "new parks start at level 1")
assert(Progression.levelForXp(79, Config) == 1, "level 1 spans first threshold band")
assert(Progression.levelForXp(80, Config) == 2, "level 2 unlocks at 80 xp")
assert(Progression.levelForXp(200, Config) == 3, "level 3 unlocks at 200 xp")

assert(Progression.isBuildUnlocked(1, "Slide", Config), "slides are available immediately")
assert(not Progression.isBuildUnlocked(1, "Snack", Config), "snacks gate until level 2")
assert(Progression.isBuildUnlocked(2, "Snack", Config), "snacks unlock at level 2")
assert(Progression.isBuildUnlocked(3, "Palm", Config), "palms unlock at level 3")

assert(Progression.maxSlides(1, Config) == 1, "one slide slot at level 1")
assert(Progression.maxSlides(4, Config) == 2, "two slide slots at level 4")
assert(Progression.maxSlides(9, Config) == 4, "four slide slots at level 9")

state.upgrades.ticket = 0
assert(Progression.admissionPayout(state, Config) == Config.Progression.AdmissionBase, "base admission without ticket upgrade")
state.upgrades.ticket = 2
local bonus = 2 * Config.Progression.TicketBonusPerLevel
assert(Progression.ridePayout(state, Config, false) == Config.Progression.RideBase + bonus, "ticket upgrade adds ride payout")
assert(Progression.ridePayout(state, Config, true) == Config.Progression.RideBase + bonus + Config.Progression.SnackBonus,
    "snack bonus stacks with ticket upgrade")

Progression.recordEarnings(state, 50, Config)
assert(state.lifetimeCash == 50, "lifetime cash tracks earnings")
assert(state.xp == math.floor(50 / Config.Progression.XpPerCash), "cash grants xp")

local shopState = Progression.defaultState()
local ok, cost = Progression.canBuyUpgrade(shopState, 2, 500, "ticket", Config)
assert(ok == true and cost == Config.Progression.Upgrades.ticket.costs[1], "ticket upgrade validates cost at level 2")
local poorOk = Progression.canBuyUpgrade(shopState, 2, 10, "ticket", Config)
assert(poorOk == false, "insufficient cash blocks upgrade")

shopState.upgrades.ticket = 1
local cappedOk = Progression.canBuyUpgrade(shopState, 2, 5000, "ticket", Config)
assert(cappedOk == false, "park level caps upgrade tiers")

local snapshot = {
    progression = state,
    hasEntrance = true,
    slides = 1,
    snacks = 0,
    palms = 0,
    open = true,
    routeReady = true,
}
local offline, elapsed = Progression.offlineEarnings(snapshot, state.lastLogout + 600, Config)
assert(offline == 0 and elapsed == 0, "offline earnings need a last logout timestamp")
state.lastLogout = 1_700_000_000
local payout, seconds = Progression.offlineEarnings(snapshot, state.lastLogout + 3600, Config)
assert(payout > 0 and seconds == 3600, "one hour offline should grant idle cash")

local goal = Progression.nextGoal({
    progression = Progression.defaultState(),
    hasEntrance = false,
    slides = 0,
    open = false,
    routeReady = false,
}, Config)
assert(goal and goal.id == "entrance", "first goal should be the entrance")

local catalog = Progression.catalogEntries(1, Config)
assert(#catalog == 3, "catalog lists three future attractions")
assert(not catalog[1].unlocked, "wave pool stays locked at level 1")

print("progression economy and unlocks: OK")
