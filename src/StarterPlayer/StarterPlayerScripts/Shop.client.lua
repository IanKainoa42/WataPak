local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local MonetizationConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MonetizationConfig"))
local remotes = ReplicatedStorage:WaitForChild("WataPakRemotes")
local actions = remotes:WaitForChild("Actions")
local updates = remotes:WaitForChild("Updates")

local showcaseMode = workspace:GetAttribute("ShowcaseMode") == true

local navy = Color3.fromRGB(15, 36, 52)
local panelColor = Color3.fromRGB(24, 57, 73)
local pale = Color3.fromRGB(222, 250, 249)
local gold = Color3.fromRGB(255, 207, 101)
local dim = Color3.fromRGB(151, 186, 194)

local gui = player:WaitForChild("PlayerGui"):WaitForChild("WataPakHUD")
local shopOpen = false

local shopPanel = Instance.new("Frame")
shopPanel.Name = "Shop panel"
shopPanel.Size = UDim2.fromOffset(260, 300)
shopPanel.Position = UDim2.new(1, -272, 0, 148)
shopPanel.BackgroundColor3 = navy
shopPanel.BorderSizePixel = 0
shopPanel.Visible = false
shopPanel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = shopPanel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0, 28)
title.Position = UDim2.fromOffset(12, 10)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = gold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "PARK SHOP"
title.Parent = shopPanel

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -24, 0, 32)
hint.Position = UDim2.fromOffset(12, 36)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.Gotham
hint.TextSize = 11
hint.TextColor3 = dim
hint.TextWrapped = true
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Text = "Passes are checked on the server. Set ids in MonetizationConfig.lua."
hint.Parent = shopPanel

local list = Instance.new("Frame")
list.Name = "Offers"
list.Size = UDim2.new(1, -20, 1, -88)
list.Position = UDim2.fromOffset(10, 72)
list.BackgroundTransparency = 1
list.Parent = shopPanel

local offers = {
    { stateKey = "doubleCash", passKey = "DoubleCash", label = "2× park cash", detail = "All guest payouts doubled." },
    { stateKey = "autoCollect", passKey = "AutoCollect", label = "Auto-collect", detail = "Bonus payouts while gates are open." },
    { stateKey = "vipTube", passKey = "VipTubeSlide", label = "VIP tube slides", detail = "Use tube profile before Lv5." },
    { stateKey = "vipGlass", passKey = "VipGlassSlide", label = "VIP glass slides", detail = "Use glass profile before Lv8." },
}

local owned = {}
local rowByPass = {}

local function rounded(element)
    local item = Instance.new("UICorner")
    item.CornerRadius = UDim.new(0, 9)
    item.Parent = element
end

for index, offer in offers do
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 52)
    row.Position = UDim2.fromOffset(0, (index - 1) * 56)
    row.BackgroundColor3 = panelColor
    row.BorderSizePixel = 0
    row.Font = Enum.Font.GothamBold
    row.TextSize = 12
    row.TextColor3 = pale
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.Text = offer.label .. "\n" .. offer.detail
    row.Parent = list
    rounded(row)
    row.MouseButton1Click:Connect(function()
        local passId = MonetizationConfig.GamePasses[offer.passKey]
        if type(passId) ~= "number" or passId <= 0 then
            return
        end
        MarketplaceService:PromptGamePassPurchase(player, passId)
    end)
    rowByPass[offer.passKey] = row
    owned[offer.stateKey] = false
end

local function refreshRows()
    for _, offer in offers do
        local row = rowByPass[offer.passKey]
        if row then
            local mark = owned[offer.stateKey] and " · OWNED" or ""
            row.Text = offer.label .. mark .. "\n" .. offer.detail
            row.AutoButtonColor = not owned[offer.stateKey]
            row.BackgroundTransparency = owned[offer.stateKey] and 0.45 or 0
        end
    end
end

local shopToggle = gui:WaitForChild("Shop toggle", 30)
if shopToggle then
    shopToggle.MouseButton1Click:Connect(function()
        if showcaseMode then
            return
        end
        shopOpen = not shopOpen
        shopPanel.Visible = shopOpen
    end)
end

updates.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" or type(state.monetization) ~= "table" then
        return
    end
    for _, offer in offers do
        owned[offer.stateKey] = state.monetization[offer.stateKey] == true
    end
    refreshRows()
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function()
    actions:FireServer({ type = "RequestState" })
end)

refreshRows()