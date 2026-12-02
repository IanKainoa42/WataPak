local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonetizationConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MonetizationConfig"))

local passOwnership = {}

local function passEnabled(passId)
    return type(passId) == "number" and passId > 0
end

local function setFlag(player, name, value)
    player:SetAttribute("Pass_" .. name, value == true)
end

local function refreshPass(player, key, passId)
    if not passEnabled(passId) then
        setFlag(player, key, false)
        return false
    end
    local ok, owns = pcall(function()
        return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
    end)
    local owned = ok and owns == true
    setFlag(player, key, owned)
    return owned
end

local function refreshAll(player)
    passOwnership[player] = {
        DoubleCash = refreshPass(player, "DoubleCash", MonetizationConfig.GamePasses.DoubleCash),
        AutoCollect = refreshPass(player, "AutoCollect", MonetizationConfig.GamePasses.AutoCollect),
        VipTubeSlide = refreshPass(player, "VipTubeSlide", MonetizationConfig.GamePasses.VipTubeSlide),
        VipGlassSlide = refreshPass(player, "VipGlassSlide", MonetizationConfig.GamePasses.VipGlassSlide),
    }
end

local function onPlayerAdded(player)
    refreshAll(player)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
    if purchased then
        refreshAll(player)
    end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    passOwnership[player] = nil
end)