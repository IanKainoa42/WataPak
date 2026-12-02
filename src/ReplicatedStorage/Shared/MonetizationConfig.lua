--[[
    Replace every 0 with the Game Pass id from Creator Dashboard → Monetization → Passes.
    Suggested Robux prices are in comments (tune for your audience).
]]

local MonetizationConfig = {}

MonetizationConfig.GamePasses = {
    -- Suggested price: 149–199 Robux
    DoubleCash = 0,
    -- Suggested price: 79–99 Robux
    AutoCollect = 0,
    -- Suggested price: 249 Robux (bundle feel if you sell both VIP passes)
    VipTubeSlide = 0,
    -- Suggested price: 349 Robux
    VipGlassSlide = 0,
}

-- Optional: developer products (not wired to UI yet)
MonetizationConfig.DeveloperProducts = {
  CashSmall = 0,
  CashLarge = 0,
}

MonetizationConfig.AutoCollectIntervalSeconds = 38

return MonetizationConfig