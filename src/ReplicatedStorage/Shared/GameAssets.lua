--[[
    Central list of sound asset IDs and effect tuning. Swap IDs here for custom audio.
    All IDs below are Roblox marketplace sounds commonly used in free/placeholder content.
]]

local GameAssets = {}

GameAssets.Sounds = {
    CashCollect = "rbxassetid://12221967",
    WaterSplash = "rbxassetid://286797252",
    RideWhoosh = "rbxassetid://911393093",
    LevelUp = "rbxassetid://1847538614",
    Unlock = "rbxassetid://5852470918",
    AmbientWater = "rbxassetid://9125400855",
    CrowdLoop = "rbxassetid://9125633817",
}

GameAssets.Effects = {
    MaxParticleBurstsPerSecond = 4,
    MaxActiveCashPops = 12,
    SplashEmitCount = 14,
    SplashLifetime = 0.55,
    CashPopDuration = 1.1,
    LevelUpConfettiCount = 24,
    TestRideFovKick = 6,
    TestRideFovLerp = 0.22,
}

return GameAssets
