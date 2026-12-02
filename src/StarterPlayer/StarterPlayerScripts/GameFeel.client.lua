local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GameAssets = require(ReplicatedStorage.Shared:WaitForChild("GameAssets"))
local remotes = ReplicatedStorage:WaitForChild("WataPakRemotes")
local updates = remotes:WaitForChild("Updates")
local rideCamera = remotes:WaitForChild("RideCamera")

local originX = nil
local rideActive = false
local baseFov = 70
local rideShake = 0
local burstBudget = 0
local cashPopCount = 0
local feelFolder = Instance.new("Folder")
feelFolder.Name = "Client feel"
feelFolder.Parent = workspace

local function playSound(name, volume)
    local id = GameAssets.Sounds[name]
    if not id then
        return
    end
    local sound = Instance.new("Sound")
    sound.SoundId = id
    sound.Volume = volume or 0.45
    sound.Looped = name == "AmbientWater" or name == "CrowdLoop"
    sound.Parent = SoundService
    sound:Play()
    sound.Ended:Connect(function()
        sound:Destroy()
    end)
end

local function gridToWorld(gx, gz)
    if not originX then
        return Vector3.new(0, 1, 0)
    end
    return Vector3.new(originX + gx * Config.CellSize, 1.2, gz * Config.CellSize)
end

local function makeEmitter(parent, color)
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Color = ColorSequence.new(color)
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.35),
        NumberSequenceKeypoint.new(1, 0),
    })
    emitter.Lifetime = NumberRange.new(0.25, GameAssets.Effects.SplashLifetime)
    emitter.Speed = NumberRange.new(4, 9)
    emitter.SpreadAngle = Vector2.new(35, 35)
    emitter.Rate = 0
    emitter.Parent = parent
    return emitter
end

local function toastBanner(title, subtitle, color)
    local gui = player:WaitForChild("PlayerGui"):FindFirstChild("WataPakHUD")
    if not gui then
        return
    end
    local banner = Instance.new("TextLabel")
    banner.Size = UDim2.new(0, 340, 0, subtitle and 64 or 52)
    banner.Position = UDim2.new(0.5, -170, 0, 148)
    banner.BackgroundColor3 = Color3.fromRGB(24, 57, 73)
    banner.TextColor3 = color or Color3.fromRGB(42, 214, 226)
    banner.Font = Enum.Font.GothamBlack
    banner.TextSize = 22
    banner.Text = subtitle and (title .. "\n" .. subtitle) or title
    banner.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = banner
    TweenService:Create(banner, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = banner.Position + UDim2.fromOffset(0, -28),
        BackgroundTransparency = 1,
        TextTransparency = 1,
    }):Play()
    task.delay(1.15, function()
        banner:Destroy()
    end)
end

local function splashAt(position, count)
    if burstBudget <= 0 then
        return
    end
    burstBudget -= 1
    local anchor = Instance.new("Part")
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
    anchor.Position = position
    anchor.Parent = feelFolder
    local emitter = makeEmitter(anchor, Color3.fromRGB(120, 220, 255))
    emitter:Emit(count or GameAssets.Effects.SplashEmitCount)
    playSound("WaterSplash", 0.35)
    task.delay(1, function()
        anchor:Destroy()
    end)
end

local function cashPop(amount, gx, gz)
    if cashPopCount >= GameAssets.Effects.MaxActiveCashPops then
        return
    end
    cashPopCount += 1
    local anchor = Instance.new("Part")
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
    anchor.Position = gridToWorld(gx, gz) + Vector3.new(0, 2.5, 0)
    anchor.Parent = feelFolder
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(90, 36)
    gui.AlwaysOnTop = true
    gui.Parent = anchor
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBlack
    label.TextScaled = true
    label.TextColor3 = Color3.fromRGB(255, 214, 102)
    label.Text = "+$" .. tostring(amount)
    label.Parent = gui
    playSound("CashCollect", 0.42)
    TweenService:Create(anchor, TweenInfo.new(GameAssets.Effects.CashPopDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = anchor.Position + Vector3.new(0, 3, 0),
    }):Play()
    task.delay(GameAssets.Effects.CashPopDuration, function()
        cashPopCount = math.max(0, cashPopCount - 1)
        anchor:Destroy()
    end)
end

local function levelUpBurst(level)
    playSound("LevelUp", 0.55)
    toastBanner("PARK LEVEL " .. tostring(level) .. "!", "New unlocks may be waiting in Tools.")
    splashAt(gridToWorld(0, 0) + Vector3.new(0, 6, 0), GameAssets.Effects.LevelUpConfettiCount)
end

local function processFeel(list)
    if type(list) ~= "table" then
        return
    end
    for _, effect in list do
        if effect.kind == "CashPop" then
            cashPop(effect.amount or 0, effect.x or 0, effect.z or 0)
        elseif effect.kind == "Splash" or effect.kind == "RiverSplash" then
            splashAt(gridToWorld(effect.x or 0, effect.z or 0), GameAssets.Effects.SplashEmitCount)
        elseif effect.kind == "LevelUp" then
            levelUpBurst(effect.level or 1)
        elseif effect.kind == "Purchase" then
            playSound("Unlock", 0.4)
            toastBanner("Upgrade purchased!", nil, Color3.fromRGB(255, 207, 101))
        elseif effect.kind == "Unlock" then
            playSound("Unlock", 0.48)
            toastBanner("Unlocked: " .. tostring(effect.name or "new ride"), nil, Color3.fromRGB(178, 235, 76))
        elseif effect.kind == "AutoCollect" then
            playSound("CashCollect", 0.38)
            toastBanner("Auto-collect", "+$" .. tostring(effect.amount or 0), Color3.fromRGB(255, 207, 101))
        elseif effect.kind == "Rebirth" then
            playSound("RebirthFanfare", 0.6)
            toastBanner("REBIRTH " .. tostring(effect.count or 1), "Income bonus is permanent this run.")
        elseif effect.kind == "Milestone" then
            playSound("Unlock", 0.45)
            toastBanner(effect.title or "Milestone!", effect.detail)
        end
    end
end

local function attachPoolSplashes()
    local world = workspace:FindFirstChild("WataPakWorld")
    if not world then
        return
    end
    for _, part in world:GetDescendants() do
        if part:IsA("BasePart") and part:GetAttribute("SplashAnchor") and not part:FindFirstChild("Idle splash") then
            local emitter = makeEmitter(part, Color3.fromRGB(130, 230, 255))
            emitter.Rate = 3
            emitter.Lifetime = NumberRange.new(0.35, 0.6)
            emitter.Name = "Idle splash"
            emitter.Parent = part
        end
    end
end

player:GetAttributeChangedSignal("PlotOriginX"):Connect(function()
    originX = player:GetAttribute("PlotOriginX")
end)
if player:GetAttribute("PlotOriginX") then
    originX = player:GetAttribute("PlotOriginX")
end

updates.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then
        return
    end
    processFeel(state.feel)
end)

rideCamera.OnClientEvent:Connect(function(action)
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end
    if action == "Start" then
        rideActive = true
        baseFov = camera.FieldOfView
        camera.FieldOfView = baseFov + GameAssets.Effects.TestRideFovKick
        rideShake = GameAssets.Effects.RideCameraShake
        playSound("RideWhoosh", 0.35)
    elseif action == "Segment" then
        if rideActive then
            rideShake = math.min(1, rideShake + 0.08)
            playSound("RideWhoosh", 0.22)
        end
    elseif action == "Stop" then
        rideActive = false
        rideShake = 0
        camera.FieldOfView = baseFov
    end
end)

RunService.RenderStepped:Connect(function()
    burstBudget = GameAssets.Effects.MaxParticleBurstsPerSecond
    if rideActive and rideShake > 0 then
        local camera = workspace.CurrentCamera
        if camera and camera.CameraType == Enum.CameraType.Scriptable then
            local jitter = math.sin(os.clock() * 42) * rideShake * 0.35
            camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, jitter)
            rideShake = math.max(0, rideShake - 0.02)
        end
    end
end)

task.spawn(function()
    playSound("AmbientWater", 0.12)
end)

task.spawn(function()
    while true do
        attachPoolSplashes()
        task.wait(2)
    end
end)