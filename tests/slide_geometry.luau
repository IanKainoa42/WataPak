if not Color3 then
    Color3 = {
        fromRGB = function()
            return {}
        end,
    }
end

local Config = require("../src/ReplicatedStorage/Shared/Config")
local SlideTrack = require("../src/ReplicatedStorage/Shared/SlideTrack")
local SlideGeometry = require("../src/ReplicatedStorage/Shared/SlideGeometry")

local points = {
    { x = 0, z = 6, height = 40 },
    { x = 0, z = 2, height = 32 },
    { x = 4, z = 0, height = 22 },
    { x = 7, z = 2, height = 12 },
    { x = 5, z = 4, height = 2 },
}
local samples = SlideTrack.sample(points, Config.CellSize, Config.SlideCurveSteps, Config, Config)
assert(#samples > 20, "dense sampling should subdivide curves")
local maxStep = SlideGeometry.maxSampleStep(samples, Config.CellSize)
assert(maxStep <= Config.Slide.MaxSampleStep + 0.01, "samples should stay close enough for seamless segments")

local overlap = Config.Slide.SegmentOverlap
local gap = SlideGeometry.maxJointGap(samples, Config.CellSize, overlap)
assert(gap <= Config.Slide.MaxSampleStep, "overlapped segments should not leave visible gaps")

local stats = SlideGeometry.thrillStats(samples, Config.CellSize, Config)
assert(stats.length > 0 and stats.thrill > 0, "thrill rating should be positive for a tall slide")
assert(stats.valid, "well-spaced dense samples should validate")

local multiplier = SlideGeometry.payoutMultiplier(stats, Config)
assert(multiplier > 1 and multiplier <= 1 + Config.Slide.ThrillPayoutCap + 0.001,
    "thrill should boost payout within cap")

print("slide geometry continuity and thrill: OK")
