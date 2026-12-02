local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TweenService = game:GetService("TweenService")

local showcase = workspace:GetAttribute("ShowcaseMode") == true
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local MonetizationConfig = require(shared:WaitForChild("MonetizationConfig"))
local Grid = require(shared:WaitForChild("Grid"))
local SlideTrack = require(shared:WaitForChild("SlideTrack"))
local Progression = require(shared:WaitForChild("Progression"))
local LazyRiver = require(shared:WaitForChild("LazyRiver"))
local SlideGeometry = require(shared:WaitForChild("SlideGeometry"))
local SlideRender = require(shared:WaitForChild("SlideRender"))
local SlideRenderer = require(script.Parent:WaitForChild("SlideRenderer"))

local remotes = Instance.new("Folder")
remotes.Name = "WataPakRemotes"
remotes.Parent = ReplicatedStorage

local actions = Instance.new("RemoteEvent")
actions.Name = "Actions"
actions.Parent = remotes

local updates = Instance.new("RemoteEvent")
updates.Name = "Updates"
updates.Parent = remotes

local rideCamera = Instance.new("RemoteEvent")
rideCamera.Name = "RideCamera"
rideCamera.Parent = remotes

local world = Instance.new("Folder")
world.Name = "WataPakWorld"
world.Parent = workspace

local store
local storeReady, storeResult = pcall(function()
    return DataStoreService:GetDataStore("WataPak_Prototype_v1")
end)
if storeReady then
    store = storeResult
end
local plots = {}
local occupiedSlots = {}
local activeRides = {}
local lastAction = {}
local startingPlayers = {}

local function isGridNumber(value)
    return type(value) == "number" and value == value and value % 1 == 0
end

local function validCell(x, z)
    return isGridNumber(x) and isGridNumber(z) and Grid.inBounds(x, z, Config)
end

local function paletteColor(index)
    if not isGridNumber(index) or not Config.Palette[index] then
        return Config.Palette[1].color
    end
    return Config.Palette[index].color
end

local function part(parent, name, size, cframe, color, material)
    local item = Instance.new("Part")
    item.Name = name
    item.Size = size
    item.CFrame = cframe
    item.Anchored = true
    item.Color = color
    item.Material = material or Enum.Material.SmoothPlastic
    item.TopSurface = Enum.SurfaceType.Smooth
    item.BottomSurface = Enum.SurfaceType.Smooth
    item.Parent = parent
    return item
end

local function label(parent, text, width, height)
    local gui = Instance.new("BillboardGui")
    gui.Name = "Label"
    gui.Size = UDim2.fromOffset(width or 180, height or 44)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 110
    gui.Parent = parent

    local textLabel = Instance.new("TextLabel")
    textLabel.BackgroundColor3 = Color3.fromRGB(15, 35, 50)
    textLabel.BackgroundTransparency = 0.12
    textLabel.BorderSizePixel = 0
    textLabel.Size = UDim2.fromScale(1, 1)
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextScaled = true
    textLabel.TextColor3 = Color3.new(1, 1, 1)
    textLabel.Text = text
    textLabel.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = textLabel
    return gui, textLabel
end

local function point(plot, gx, gz, height)
    return Vector3.new(plot.originX + gx * Config.CellSize, height, gz * Config.CellSize)
end

local function slidePositions(plot, slide)
    local positions = {}
    local samples = SlideTrack.sample(slide.points, Config.CellSize, Config.SlideCurveSteps, Config, Config)
    for _, sample in samples do
        table.insert(positions, point(plot, sample.x, sample.z, sample.height))
    end
    return positions
end

local function trackDirection(positions, index)
    local before = positions[math.max(1, index - 1)]
    local after = positions[math.min(#positions, index + 1)]
    local delta = after - before
    return delta.Magnitude > 0.001 and delta.Unit or Vector3.new(0, 0, -1)
end

local function renderTile(plot, gx, gz, kind)
    local key = Grid.key(gx, gz)
    local model = Instance.new("Model")
    model.Name = kind .. "_" .. key
    model.Parent = plot.builds
    plot.tileModels[key] = model
    local center = point(plot, gx, gz, 0)

    if kind == "Path" or kind == "Queue" or kind == "Entrance" then
        local color = kind == "Queue" and Color3.fromRGB(255, 203, 111)
            or Color3.fromRGB(236, 230, 204)
        local tile = part(model, kind, Vector3.new(3.92, 0.24, 3.92), CFrame.new(center + Vector3.new(0, 0.1, 0)), color)
        if kind == "Queue" then
            for side = -1, 1, 2 do
                local rail = part(model, "Queue rail", Vector3.new(0.2, 1.3, 3.8),
                    CFrame.new(center + Vector3.new(side * 1.8, 0.75, 0)), Color3.fromRGB(30, 98, 118))
                rail.CanCollide = false
            end
        elseif kind == "Entrance" then
            for side = -1, 1, 2 do
                part(model, "Gate post", Vector3.new(0.65, 6, 0.65),
                    CFrame.new(center + Vector3.new(side * 1.65, 3, 0)), Color3.fromRGB(24, 152, 169))
            end
            local crossbar = part(model, "WataPak gate", Vector3.new(4, 0.8, 0.8),
                CFrame.new(center + Vector3.new(0, 6, 0)), Color3.fromRGB(24, 152, 169))
            label(crossbar, "WATAPAK", 110, 25)
        end
        return tile
    end

    if kind == "Snack" then
        part(model, "Counter", Vector3.new(3.7, 2.4, 3.7),
            CFrame.new(center + Vector3.new(0, 1.2, 0)), Color3.fromRGB(255, 231, 167))
        local roof = part(model, "Awning", Vector3.new(4.6, 0.45, 4.6),
            CFrame.new(center + Vector3.new(0, 2.9, 0)), Color3.fromRGB(255, 123, 112))
        label(roof, "SNACKS", 110, 32)
    elseif kind == "Palm" then
        part(model, "Trunk", Vector3.new(0.7, 6, 0.7),
            CFrame.new(center + Vector3.new(0, 3, 0)), Color3.fromRGB(135, 92, 65), Enum.Material.Wood)
        for angle = 0, 300, 60 do
            local direction = CFrame.Angles(0, math.rad(angle), math.rad(28))
            part(model, "Palm leaf", Vector3.new(0.6, 0.3, 5),
                CFrame.new(center + Vector3.new(0, 6.2, 0)) * direction * CFrame.new(0, 0, -2),
                Color3.fromRGB(57, 177, 99), Enum.Material.Grass)
        end
    end
    return nil
end

local function ridePlayer(plot, slide, player)
    if activeRides[player] or not slide.model or not slide.model.Parent then
        return false
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then
        return false
    end
    local positions = slidePositions(plot, slide)
    activeRides[player] = true
    slide.riders = (slide.riders or 0) + 1
    task.spawn(function()
        root.Anchored = true
        humanoid.PlatformStand = true
        local firstDirection = trackDirection(positions, 1)
        root.CFrame = CFrame.lookAt(positions[1] + Vector3.new(0, 3, 0),
            positions[1] + Vector3.new(0, 3, 0) + firstDirection)
        rideCamera:FireClient(player, "Start", firstDirection)
        for index = 2, #positions do
            if not root.Parent or not slide.model.Parent or humanoid.Health <= 0 then
                break
            end
            local direction = trackDirection(positions, index)
            rideCamera:FireClient(player, "Segment", direction)
            local destination = positions[index] + Vector3.new(0, 3, 0)
            local thrill = slide.stats and slide.stats.thrill or 12
            local speed = 28 + math.min(22, thrill * 0.35)
            local duration = math.max(0.07, (positions[index] - positions[index - 1]).Magnitude / speed)
            local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
                CFrame = CFrame.lookAt(destination, destination + direction),
            })
            tween:Play()
            tween.Completed:Wait()
        end
        if root.Parent then
            root.Anchored = false
        end
        if humanoid.Parent then
            humanoid.PlatformStand = false
        end
        if player.Parent then
            rideCamera:FireClient(player, "Stop")
        end
        activeRides[player] = nil
        slide.riders = math.max(0, (slide.riders or 1) - 1)
    end)
    return true
end

local function renderSlide(plot, slide)
    SlideRenderer.render({
        plot = plot,
        slide = slide,
        Config = Config,
        SlideTrack = SlideTrack,
        SlideRender = SlideRender,
        SlideGeometry = SlideGeometry,
        part = part,
        label = label,
        paletteColor = paletteColor,
        point = point,
        onRide = function(rider)
            ridePlayer(plot, slide, rider)
        end,
    })
end

local function slideRideMultiplier(slide)
    if slide.stats then
        return SlideGeometry.payoutMultiplier(slide.stats, Config)
    end
    local samples = SlideTrack.sample(slide.points, Config.CellSize, Config.SlideCurveSteps, Config, Config)
    local stats = SlideGeometry.thrillStats(samples, Config.CellSize, Config)
    return SlideGeometry.payoutMultiplier(stats, Config)
end

local function renderRiver(plot, river)
    local model = Instance.new("Model")
    model.Name = "Lazy river " .. river.id
    model:SetAttribute("RiverId", river.id)
    model.Parent = plot.builds
    river.model = model

    local color = paletteColor(river.color)
    local waterColor = Color3.fromRGB(38, 188, 218)
    local samples = LazyRiver.sampleLoop(river.points, Config.CellSize, Config.LazyRiver.CurveSteps, Config)
    for index = 2, #samples do
        local a = samples[index - 1]
        local b = samples[index]
        local worldA = point(plot, a.x, a.z, 0.35)
        local worldB = point(plot, b.x, b.z, 0.35)
        local length = (worldB - worldA).Magnitude
        local segment = part(model, "River water", Vector3.new(6.4, 0.42, length + 0.35),
            CFrame.lookAt((worldA + worldB) / 2, worldB), waterColor, Enum.Material.Glass)
        segment.Transparency = 0.22
        segment:SetAttribute("RiverId", river.id)
    end

    local load = river.points[1]
    local loadCenter = point(plot, load.x, load.z, 0.55)
    local pad = part(model, "River load", Vector3.new(7, 0.55, 7), CFrame.new(loadCenter), color)
    pad:SetAttribute("RiverId", river.id)
    label(pad, "LAZY RIVER", 130, 34)

    for pointIndex, node in river.points do
        local marker = part(model, "River marker", Vector3.new(1.2, 0.35, 1.2),
            CFrame.new(point(plot, node.x, node.z, 0.45)), Color3.fromRGB(255, 230, 170))
        marker.CanCollide = false
        marker:SetAttribute("RiverId", river.id)
        if pointIndex == 1 then
            marker.Color = Color3.fromRGB(255, 207, 101)
        end
    end
end

local parkLevel

local function validateSlidePoints(points, plot)
    local maxPoints = plot and Config.maxSlidePoints(parkLevel(plot)) or Config.MaxSlidePoints
    return SlideTrack.validatePoints(points, Config, maxPoints)
end

local function normalizeProfile(profileId, plot)
    local profile = type(profileId) == "string" and profileId or "open"
    if not Config.Slide.Profiles[profile] then
        profile = "open"
    end
    if plot and not showcase then
        local levelOk = Config.slideProfileUnlocked(profile, parkLevel(plot))
        local passOk = profile == "tube" and playerOwnsPass(plot.player, "VipTubeSlide")
            or profile == "glass" and playerOwnsPass(plot.player, "VipGlassSlide")
        if not levelOk and not passOk then
            profile = "open"
        end
    end
    return profile
end

local function copySlidePoints(points)
    local clean = {}
    for index = 1, #points do
        clean[index] = {
            x = points[index].x,
            z = points[index].z,
            height = points[index].height,
            bank = points[index].bank,
        }
    end
    return clean
end

local function copyRiverPoints(points)
    local clean = {}
    for index = 1, #points do
        clean[index] = { x = points[index].x, z = points[index].z }
    end
    return clean
end

local function validateRiverPoints(points)
    return LazyRiver.validatePoints(points, Config)
end

local function riverWorldPositions(plot, river)
    local positions = {}
    local samples = LazyRiver.sampleLoop(river.points, Config.CellSize, Config.LazyRiver.CurveSteps, Config)
    for _, sample in samples do
        table.insert(positions, point(plot, sample.x, sample.z, 1.15))
    end
    return positions
end

local function queueFeel(plot, effect)
    if type(effect) ~= "table" then
        return
    end
    plot.pendingFeel = plot.pendingFeel or {}
    table.insert(plot.pendingFeel, effect)
end

local function reachableSlide(plot, startIndex)
    for offset = 0, #plot.slides - 1 do
        local slide = plot.slides[((startIndex or 1) - 1 + offset) % #plot.slides + 1]
        local route = Grid.routeToSlide(plot.cells, plot.entrance, slide.points[1], Config)
        if route then
            return slide, route
        end
    end
    return nil, nil
end

local function reachableRiver(plot, startIndex)
    for offset = 0, #plot.rivers - 1 do
        local river = plot.rivers[((startIndex or 1) - 1 + offset) % #plot.rivers + 1]
        local load = LazyRiver.loadCell(river.points)
        local route = load and Grid.routeToSlide(plot.cells, plot.entrance, load, Config) or nil
        if route then
            return river, route
        end
    end
    return nil, nil
end

local function parkHasReadyAttraction(plot)
    return reachableSlide(plot) ~= nil or reachableRiver(plot) ~= nil
end

local function pickReachableAttraction(plot)
    local options = {}
    for offset = 0, #plot.slides - 1 do
        local slide, route = reachableSlide(plot, offset + 1)
        if slide and route then
            table.insert(options, { kind = "slide", slide = slide, route = route })
        end
    end
    for offset = 0, #plot.rivers - 1 do
        local river, route = reachableRiver(plot, offset + 1)
        if river and route then
            table.insert(options, { kind = "river", river = river, route = route })
        end
    end
    if #options == 0 then
        return nil
    end
    return options[math.random(1, #options)]
end

function parkLevel(plot)
    return Progression.levelForXp(plot.progression.xp, Config)
end

local function playerOwnsPass(player, flagName)
    return not showcase and player:GetAttribute("Pass_" .. flagName) == true
end

local function incomeMultiplier(plot)
    local mult = Progression.rebirthIncomeMultiplier(plot.progression, Config)
    if plot.player and playerOwnsPass(plot.player, "DoubleCash") then
        mult *= 2
    end
    return mult
end

local function applyCash(plot, amount, gx, gz, feelKind)
    if amount <= 0 then
        return 0
    end
    local scaled = math.floor(amount * incomeMultiplier(plot))
    plot.cash += scaled
    Progression.recordEarnings(plot.progression, scaled, Config)
    if feelKind then
        queueFeel(plot, { kind = feelKind, amount = scaled, x = gx, z = gz })
    else
        queueFeel(plot, { kind = "CashPop", amount = scaled, x = gx, z = gz })
    end
    plot.dirty = true
    return scaled
end

local function updateLeaderstats(plot)
    local folder = plot.player:FindFirstChild("leaderstats")
    if not folder then
        return
    end
    local valueStat = folder:FindFirstChild("Park Value")
    local rebirthStat = folder:FindFirstChild("Rebirths")
    if valueStat then
        valueStat.Value = Progression.parkValue(plot, Config)
    end
    if rebirthStat then
        rebirthStat.Value = plot.progression.rebirths or 0
    end
end

local function parkDirectory(viewer)
    local list = {}
    for player, plot in plots do
        if plot.ready and player ~= viewer then
            table.insert(list, {
                userId = player.UserId,
                name = player.DisplayName,
                originX = plot.originX,
                level = parkLevel(plot),
                appeal = Progression.appeal(plotSnapshot(plot), Config),
                rebirths = plot.progression.rebirths or 0,
                open = plot.open == true,
            })
        end
    end
    table.sort(list, function(a, b)
        return a.appeal > b.appeal
    end)
    return list
end

local function teleportToPlot(visitor, targetUserId)
    local target = Players:GetPlayerByUserId(targetUserId)
    if not target then
        return "That player left the server."
    end
    local plot = plots[target]
    if not plot or not plot.ready then
        return "Their park is still loading."
    end
    local character = visitor.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return "Could not teleport."
    end
    character:PivotTo(CFrame.new(plot.originX + 8, 5, 46))
    return "Visiting " .. target.DisplayName .. "'s park!"
end

local function clearPlotLayout(plot)
    for key, model in plot.tileModels do
        if model then
            model:Destroy()
        end
        plot.tileModels[key] = nil
    end
    table.clear(plot.cells)
    table.clear(plot.cellCoords)
    plot.entrance = nil
    for _, slide in plot.slides do
        if slide.model then
            slide.model:Destroy()
        end
    end
    table.clear(plot.slides)
    for _, river in plot.rivers do
        if river.model then
            river.model:Destroy()
        end
    end
    table.clear(plot.rivers)
    plot.nextSlideId = 1
    plot.nextRiverId = 1
    plot.open = false
    plot.cash = Config.StartCash
    plot.riders = 0
    plot.guestCount = 0
    plot.queueCount = 0
    plot.progression.xp = 0
    plot.progression.upgrades = {
        ticket = 0,
        capacity = 0,
        queueSpeed = 0,
        spawnRate = 0,
    }
    table.clear(plot.progression.milestones)
    plot.lastSentLevel = nil
    plot.dirty = true
end

local function performRebirth(plot)
    if showcase then
        return "Rebirth is disabled in showcase mode.", false
    end
    local ok, info = Progression.canRebirth(plot, Config)
    if not ok then
        return info, false
    end
    plot.progression.rebirths = (plot.progression.rebirths or 0) + 1
    clearPlotLayout(plot)
    queueFeel(plot, { kind = "Rebirth", count = plot.progression.rebirths })
    return string.format(
        "Rebirth #%d! Income ×%.2f. Rebuild your park.",
        plot.progression.rebirths,
        Progression.rebirthIncomeMultiplier(plot.progression, Config)
    ), true
end

local function progressionUnlocked(plot, kind)
    if showcase then
        return true
    end
    return Progression.isBuildUnlocked(parkLevel(plot), kind, Config)
end

local function plotSnapshot(plot)
    return Progression.snapshotFromPlot(plot, parkHasReadyAttraction(plot))
end

local function refreshMilestones(plot)
    Progression.evaluateMilestones(plotSnapshot(plot), plot.progression, Config)
end

local function statusFor(plot)
    if not plot.entrance then
        return "Click PLACE ENTRANCE to add your free gate."
    end
    if #plot.slides == 0 and #plot.rivers == 0 then
        return "Build a slide or lazy river, then connect a queue."
    end
    if not parkHasReadyAttraction(plot) then
        return "Guests need a path and queue to a slide tower or river load."
    end
    if plot.open then
        local appeal = Progression.appeal(plotSnapshot(plot), Config)
        return string.format("Park open! Level %d · appeal %d · guests arriving.", parkLevel(plot), appeal)
    end
    return "Ready to open! Guests will arrive right away."
end

local function sendState(plot, message, clearDraft)
    if not plot.player.Parent then
        return
    end
    refreshMilestones(plot)
    local slideDetails = {}
    for _, slide in plot.slides do
        table.insert(slideDetails, {
            id = slide.id,
            points = slide.points,
            color = slide.color,
            profile = slide.profile or "open",
            thrill = slide.stats and slide.stats.thrill or 0,
        })
    end
    local riverDetails = {}
    for _, river in plot.rivers do
        table.insert(riverDetails, {
            id = river.id,
            points = river.points,
            color = river.color,
        })
    end
    local snapshot = plotSnapshot(plot)
    if #plot.slides > 0 then
        local thrillSum = 0
        for _, built in plot.slides do
            thrillSum += built.stats and built.stats.thrill or 0
        end
        snapshot.avgSlideThrill = thrillSum / #plot.slides
    else
        snapshot.avgSlideThrill = 0
    end
    local levelInfo = Progression.levelInfo(plot.progression.xp, Config)
    local appeal = Progression.appeal(snapshot, Config)
    if plot.lastSentLevel and levelInfo.level > plot.lastSentLevel then
        queueFeel(plot, { kind = "LevelUp", level = levelInfo.level })
    end
    plot.lastSentLevel = levelInfo.level
    local feel = plot.pendingFeel or {}
    plot.pendingFeel = {}
    updateLeaderstats(plot)
    updates:FireClient(plot.player, {
        cash = plot.cash,
        riders = plot.riders,
        open = plot.open,
        slides = #plot.slides,
        rivers = #plot.rivers,
        slideDetails = slideDetails,
        riverDetails = riverDetails,
        hasEntrance = plot.entrance ~= nil,
        status = statusFor(plot),
        message = message,
        clearDraft = clearDraft == true,
        parkLevel = levelInfo.level,
        parkXp = plot.progression.xp,
        xpIntoLevel = levelInfo.xpIntoLevel,
        xpForNext = levelInfo.xpForNext,
        appeal = appeal,
        maxSlides = showcase and Config.MaxSlides or Progression.maxSlides(levelInfo.level, Config),
        buildUnlocks = {
            Snack = progressionUnlocked(plot, "Snack"),
            Palm = progressionUnlocked(plot, "Palm"),
            LazyRiver = progressionUnlocked(plot, "LazyRiver"),
        },
        feel = feel,
        goal = Progression.nextGoal(snapshot, Config),
        upgrades = Progression.upgradeSnapshot(plot.progression, levelInfo.level, Config),
        catalog = Progression.catalogEntries(levelInfo.level, Config),
        ticketBonus = Progression.ticketBonus(plot.progression, Config),
        maxSlidePoints = Config.maxSlidePoints(levelInfo.level),
        profileUnlocks = {
            open = true,
            tube = Config.slideProfileUnlocked("tube", levelInfo.level)
                or playerOwnsPass(plot.player, "VipTubeSlide"),
            glass = Config.slideProfileUnlocked("glass", levelInfo.level)
                or playerOwnsPass(plot.player, "VipGlassSlide"),
        },
        rebirths = plot.progression.rebirths or 0,
        incomeMultiplier = incomeMultiplier(plot),
        canRebirth = Progression.canRebirth(plot, Config) == true,
        parkValue = Progression.parkValue(plot, Config),
        parkDirectory = parkDirectory(plot.player),
        monetization = {
            doubleCash = playerOwnsPass(plot.player, "DoubleCash"),
            autoCollect = playerOwnsPass(plot.player, "AutoCollect"),
            vipTube = playerOwnsPass(plot.player, "VipTubeSlide"),
            vipGlass = playerOwnsPass(plot.player, "VipGlassSlide"),
        },
    })
end

local function serialize(plot)
    local cells = {}
    for key, kind in plot.cells do
        local location = plot.cellCoords[key]
        table.insert(cells, { x = location.x, z = location.z, kind = kind })
    end
    local slides = {}
    for _, slide in plot.slides do
        table.insert(slides, {
            points = slide.points,
            color = slide.color,
            profile = slide.profile or "open",
        })
    end
    local rivers = {}
    for _, river in plot.rivers do
        table.insert(rivers, { points = river.points, color = river.color })
    end
    plot.progression.lastLogout = os.time()
    return {
        version = 3,
        cash = plot.cash,
        riders = plot.riders,
        open = plot.open,
        cells = cells,
        slides = slides,
        rivers = rivers,
        progression = (function()
            local milestoneList = {}
            for id in plot.progression.milestones do
                table.insert(milestoneList, id)
            end
            return {
                xp = plot.progression.xp,
                lifetimeCash = plot.progression.lifetimeCash,
                upgrades = plot.progression.upgrades,
                milestones = milestoneList,
                lastLogout = plot.progression.lastLogout,
                rebirths = plot.progression.rebirths or 0,
            }
        end)(),
    }
end

local function save(plot)
    if not plot.dirty or not plot.saveEnabled then
        return
    end
    if not store then
        plot.player:SetAttribute("SaveAvailable", false)
        return
    end
    local snapshot = serialize(plot)
    local success, err = pcall(function()
        store:SetAsync("player_" .. plot.player.UserId, snapshot)
    end)
    if success then
        plot.dirty = false
        plot.player:SetAttribute("SaveAvailable", true)
    else
        plot.player:SetAttribute("SaveAvailable", false)
        warn("WataPak save failed: " .. tostring(err))
    end
end

local function restoreProgression(plot, data)
    if type(data) ~= "table" then
        plot.progression = Progression.defaultState()
        return
    end
    if type(data.progression) == "table" then
        plot.progression = Progression.normalizeState(data.progression)
    elseif data.version == 1 then
        plot.progression = Progression.migrateFromLegacy(data)
    else
        plot.progression = Progression.defaultState()
    end
end

local function applyOfflineEarnings(plot)
    if showcase or not store then
        return
    end
    local payout, elapsed = Progression.offlineEarnings(plotSnapshot(plot), os.time(), Config)
    if payout <= 0 then
        return
    end
    plot.cash += payout
    Progression.recordEarnings(plot.progression, payout, Config)
    plot.dirty = true
    local minutes = math.floor(elapsed / 60)
    plot.offlineMessage = string.format("Welcome back! +$%d from %d min offline.", payout, minutes)
end

local function restore(plot, data)
    if type(data) ~= "table" or (data.version ~= 1 and data.version ~= 2 and data.version ~= 3) then
        return
    end
    restoreProgression(plot, data)
    if type(data.cash) == "number" and data.cash == data.cash then
        plot.cash = math.clamp(math.floor(data.cash), 0, 100000000)
    end
    if type(data.riders) == "number" and data.riders == data.riders then
        plot.riders = math.clamp(math.floor(data.riders), 0, 100000000)
    end
    if type(data.cells) == "table" then
        for _, entry in data.cells do
            if type(entry) == "table" and validCell(entry.x, entry.z)
                and (entry.kind == "Entrance" or entry.kind == "Path" or entry.kind == "Queue"
                    or entry.kind == "Snack" or entry.kind == "Palm") then
                local key = Grid.key(entry.x, entry.z)
                if not plot.cells[key] and (entry.kind ~= "Entrance" or not plot.entrance) then
                    plot.cells[key] = entry.kind
                    plot.cellCoords[key] = { x = entry.x, z = entry.z }
                    if entry.kind == "Entrance" then
                        plot.entrance = { x = entry.x, z = entry.z }
                    end
                    renderTile(plot, entry.x, entry.z, entry.kind)
                end
            end
        end
    end
    if type(data.slides) == "table" then
        for _, entry in data.slides do
            if type(entry) == "table" and validateSlidePoints(entry.points, plot)
                and #plot.slides < Config.MaxSlides then
                local slide = {
                    id = plot.nextSlideId,
                    points = copySlidePoints(entry.points),
                    color = Config.Palette[entry.color] and entry.color or 1,
                    profile = normalizeProfile(entry.profile, plot),
                }
                plot.nextSlideId += 1
                table.insert(plot.slides, slide)
                renderSlide(plot, slide)
            end
        end
    end
    if type(data.rivers) == "table" then
        for _, entry in data.rivers do
            if type(entry) == "table" and validateRiverPoints(entry.points)
                and #plot.rivers < Config.LazyRiver.MaxPerPlot then
                local river = {
                    id = plot.nextRiverId,
                    points = copyRiverPoints(entry.points),
                    color = Config.Palette[entry.color] and entry.color or 1,
                }
                plot.nextRiverId += 1
                table.insert(plot.rivers, river)
                renderRiver(plot, river)
            end
        end
    end
    plot.open = data.open == true and parkHasReadyAttraction(plot)
end

local function allocateSlot()
    for slot = 1, 6 do
        if not occupiedSlots[slot] then
            occupiedSlots[slot] = true
            return slot
        end
    end
    return nil
end

local function createPlot(player, slot)
    local originX = (slot - 1) * (showcase and 240 or Config.PlotSpacing)
    local model = Instance.new("Model")
    model.Name = "Park_" .. player.UserId
    model:SetAttribute("OwnerUserId", player.UserId)
    model.Parent = world
    local builds = Instance.new("Folder")
    builds.Name = "Builds"
    builds.Parent = model
    local guests = Instance.new("Folder")
    guests.Name = "Guests"
    guests.Parent = model
    part(model, "Sand plot", Vector3.new(Config.PlotSize, 2, Config.PlotSize),
        CFrame.new(originX, -1, 0), Color3.fromRGB(244, 220, 158), Enum.Material.Sand)
    part(model, "Boardwalk", Vector3.new(20, 0.4, 10),
        CFrame.new(originX, 0.25, 45), Color3.fromRGB(171, 117, 81), Enum.Material.WoodPlanks)

    local plot = {
        player = player,
        slot = slot,
        originX = originX,
        model = model,
        builds = builds,
        guests = guests,
        tileModels = {},
        cells = {},
        cellCoords = {},
        entrance = nil,
        slides = {},
        rivers = {},
        nextSlideId = 1,
        nextRiverId = 1,
        cash = Config.StartCash,
        riders = 0,
        open = false,
        active = true,
        ready = false,
        dirty = false,
        saveEnabled = false,
        guestCount = 0,
        queueCount = 0,
        progression = Progression.defaultState(),
        offlineMessage = nil,
        pendingFeel = {},
        lastSentLevel = nil,
    }
    plots[player] = plot
    player:SetAttribute("PlotOriginX", originX)
    player:SetAttribute("SaveAvailable", store ~= nil)

    local function positionCharacter(character)
        local root = character:WaitForChild("HumanoidRootPart", 10)
        if root then
            character:PivotTo(CFrame.new(originX, 5, 46))
        end
    end
    player.CharacterAdded:Connect(positionCharacter)
    if player.Character then
        task.spawn(positionCharacter, player.Character)
    end

    if showcase then
        restore(plot, require(shared.ShowcaseBlueprint).create())
        require(script.Parent.ShowcaseScenery).build(plot)
        player:SetAttribute("SaveAvailable", false)
    elseif store then
        local success, data = pcall(function()
            return store:GetAsync("player_" .. player.UserId)
        end)
        if success then
            restore(plot, data)
            plot.saveEnabled = true
        else
            player:SetAttribute("SaveAvailable", false)
            warn("WataPak load failed; using a temporary park: " .. tostring(data))
        end
    else
        player:SetAttribute("SaveAvailable", false)
    end

    applyOfflineEarnings(plot)
    plot.ready = true
    player:SetAttribute("ParkReady", true)
    sendState(plot, plot.offlineMessage)
    plot.offlineMessage = nil
    return plot
end

local function bubble(guest, words)
    local gui, textLabel = label(guest, words, 185, 43)
    task.delay(2.3, function()
        if gui.Parent then
            gui:Destroy()
        end
    end)
    return textLabel
end

local function moveGuest(guest, destination, duration)
    if not guest.Parent then
        return
    end
    local tween = TweenService:Create(guest, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Position = destination,
    })
    tween:Play()
    tween.Completed:Wait()
end

local function spawnGuest(plot)
    local maxGuests = Progression.maxGuests(plot.progression, Config)
    if not plot.active or not plot.entrance or plot.guestCount >= maxGuests then
        return
    end
    plot.guestCount += 1
    task.spawn(function()
        local entrance = plot.entrance
        local guest = part(plot.guests, "Guest", Vector3.new(1.9, 2.5, 1.9),
            CFrame.new(point(plot, entrance.x, entrance.z, 2.2)),
            Color3.fromHSV(math.random(), 0.55, 0.97))
        guest.Shape = Enum.PartType.Ball
        guest.CanCollide = false
        local choice = pickReachableAttraction(plot)
        if not choice then
            bubble(guest, "Where's the queue?")
            task.wait(2.3)
        else
            local route = choice.route
            applyCash(plot, Progression.admissionPayout(plot.progression, Config), entrance.x, entrance.z)
            sendState(plot)
            local walkSpeed = Progression.guestMoveSpeed(plot.progression, Config)
            for _, step in route do
                if not plot.active or not guest.Parent then
                    break
                end
                moveGuest(guest, point(plot, step.x, step.z, 2.2), math.max(0.12, 10 / walkSpeed))
            end
            if plot.active and guest.Parent then
            plot.queueCount += 1
            if plot.queueCount >= 3 then
                bubble(guest, "This line is long!")
            end
            local queueScale = Progression.queueWaitMultiplier(plot.progression, Config)
            task.wait((1.3 + plot.queueCount * 0.35) * queueScale)
            plot.queueCount = math.max(0, plot.queueCount - 1)

            if choice.kind == "slide" then
                local slide = choice.slide
                if slide.model and slide.model.Parent then
                    slide.guestRiders = (slide.guestRiders or 0) + 1
                    local positions = slidePositions(plot, slide)
                    local rideSpeed = Progression.rideMoveSpeed(plot.progression, Config)
                    moveGuest(guest, positions[1] + Vector3.new(0, 2, 0), math.max(0.12, 10 / rideSpeed))
                    for index = 2, #positions do
                        if not plot.active or not guest.Parent or not slide.model.Parent then
                            break
                        end
                        local duration = math.max(0.08, (positions[index] - positions[index - 1]).Magnitude / rideSpeed)
                        moveGuest(guest, positions[index] + Vector3.new(0, 2, 0), duration)
                    end
                    slide.guestRiders = math.max(0, (slide.guestRiders or 1) - 1)
                    if plot.active and guest.Parent and slide.model.Parent then
                        local hadSnack = Grid.hasSnackByRoute(plot.cells, route)
                        local ridePay = math.floor(Progression.ridePayout(plot.progression, Config, hadSnack)
                            * slideRideMultiplier(slide))
                        plot.riders += 1
                        Progression.recordRide(plot.progression, Config)
                        refreshMilestones(plot)
                        local finish = slide.points[#slide.points]
                        queueFeel(plot, { kind = "Splash", x = finish.x, z = finish.z })
                        applyCash(plot, ridePay, finish.x, finish.z, "CashPop")
                        bubble(guest, hadSnack and "Snack break!" or "Woohoo!")
                        plot.dirty = true
                        sendState(plot)
                        task.wait(2)
                    end
                end
            elseif choice.kind == "river" then
                local river = choice.river
                if river.model and river.model.Parent then
                    river.guestRiders = (river.guestRiders or 0) + 1
                    local positions = riverWorldPositions(plot, river)
                    local floatSpeed = Progression.riverFloatSpeed(plot.progression, Config)
                    local tube = part(plot.guests, "River tube", Vector3.new(2.6, 0.55, 2.6),
                        CFrame.new(positions[1] + Vector3.new(0, 0.6, 0)), Color3.fromRGB(255, 199, 68))
                    tube.Shape = Enum.PartType.Cylinder
                    tube.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
                    tube.CanCollide = false
                    for index = 2, #positions do
                        if not plot.active or not guest.Parent or not river.model.Parent then
                            break
                        end
                        local destination = positions[index] + Vector3.new(0, 0.6, 0)
                        local duration = math.max(0.12, (positions[index] - positions[index - 1]).Magnitude / floatSpeed)
                        moveGuest(tube, destination, duration)
                        guest.Position = tube.Position + Vector3.new(0, 1.35, 0)
                    end
                    river.guestRiders = math.max(0, (river.guestRiders or 1) - 1)
                    if tube.Parent then
                        tube:Destroy()
                    end
                    if plot.active and guest.Parent and river.model.Parent then
                        local hadSnack = Grid.hasSnackByRoute(plot.cells, route)
                        local ridePay = Progression.riverRidePayout(plot.progression, Config, hadSnack)
                        plot.riders += 1
                        Progression.recordRide(plot.progression, Config)
                        refreshMilestones(plot)
                        local load = river.points[1]
                        queueFeel(plot, { kind = "RiverSplash", x = load.x, z = load.z })
                        applyCash(plot, ridePay, load.x, load.z, "CashPop")
                        bubble(guest, "So relaxing!")
                        plot.dirty = true
                        sendState(plot)
                        task.wait(2)
                    end
                end
            end
            end
        end
        guest:Destroy()
        plot.guestCount = math.max(0, plot.guestCount - 1)
    end)
end

local function guestLoop(plot)
    while plot.active do
        local snapshot = plotSnapshot(plot)
        local appeal = Progression.appeal(snapshot, Config)
        local waitTime = showcase and 1.1
            or Progression.spawnInterval(plot.progression, Config, plot.open, appeal)
        task.wait(waitTime)
        if plot.open then
            spawnGuest(plot)
        end
    end
end

local function placeTile(plot, payload)
    local kind = payload.kind
    local x, z = payload.x, payload.z
    if not validCell(x, z) or (kind ~= "Entrance" and kind ~= "Path" and kind ~= "Queue"
        and kind ~= "Snack" and kind ~= "Palm") then
        return "Invalid placement."
    end
    x, z = Grid.placementCell(kind, x, z, Config)
    if kind == "Entrance" and plot.entrance then
        return "Your entrance is already built. Use Erase to move it."
    end
    local key = Grid.key(x, z)
    if plot.cells[key] then
        return "That space is occupied. Use Erase to change it."
    end
    if not progressionUnlocked(plot, kind) then
        local need = Config.Progression.BuildUnlocks[kind] or 1
        return string.format("Unlocks at Park Level %d. Earn XP from rides and cash.", need)
    end
    local price = Config.Prices[kind]
    if plot.cash < price then
        return "Not enough park cash yet."
    end
    plot.cash -= price
    plot.cells[key] = kind
    plot.cellCoords[key] = { x = x, z = z }
    if kind == "Entrance" then
        plot.entrance = { x = x, z = z }
    end
    renderTile(plot, x, z, kind)
    plot.dirty = true
    return kind .. " placed."
end

local function placeStroke(plot, payload)
    if (payload.kind ~= "Path" and payload.kind ~= "Queue")
        or type(payload.cells) ~= "table" or #payload.cells == 0 or #payload.cells > 128 then
        return "Invalid path drag."
    end
    local previous
    for _, cell in payload.cells do
        if type(cell) ~= "table" or not validCell(cell.x, cell.z) then
            return "Invalid path drag."
        end
        if previous and math.abs(cell.x - previous.x) + math.abs(cell.z - previous.z) ~= 1 then
            return "Drag across neighboring tiles."
        end
        previous = cell
    end
    local placed = 0
    for _, cell in payload.cells do
        if not plot.cells[Grid.key(cell.x, cell.z)] then
            if plot.cash < Config.Prices[payload.kind] then
                break
            end
            placeTile(plot, { kind = payload.kind, x = cell.x, z = cell.z })
            placed += 1
        end
    end
    if placed == 0 then
        return plot.cash < Config.Prices[payload.kind] and "Not enough park cash yet."
            or "Those tiles are already occupied."
    end
    return placed .. " " .. string.lower(payload.kind) .. " tile(s) placed."
end

local function removeTile(plot, payload)
    if not validCell(payload.x, payload.z) then
        return "Invalid location."
    end
    local key = Grid.key(payload.x, payload.z)
    local kind = plot.cells[key]
    if not kind then
        return "Nothing to erase here."
    end
    if kind == "Entrance" then
        plot.entrance = nil
    end
    plot.cells[key] = nil
    plot.cellCoords[key] = nil
    plot.cash += math.floor(Config.Prices[kind] / 2)
    if plot.tileModels[key] then
        plot.tileModels[key]:Destroy()
        plot.tileModels[key] = nil
    end
    plot.dirty = true
    return kind .. " removed."
end

local function addSlide(plot, payload)
    local slideCap = showcase and Config.MaxSlides or Progression.maxSlides(parkLevel(plot), Config)
    if #plot.slides >= slideCap then
        if slideCap < Config.MaxSlides then
            return string.format(
                "Reach Park Level %d for another slide slot.",
                Progression.nextSlideSlotLevel(slideCap, Config)
            ), false
        end
        return "This prototype supports up to four slides.", false
    end
    if not validateSlidePoints(payload.points, plot) then
        return "Invalid slide path. Check spacing, heights, and point count.", false
    end
    local profile = normalizeProfile(payload.profile, plot)
    local first = payload.points[1]
    if plot.cells[Grid.key(first.x, first.z)] then
        return "The slide tower needs an empty tile.", false
    end
    for _, existing in plot.slides do
        local tower = existing.points[1]
        if tower.x == first.x and tower.z == first.z then
            return "A slide tower already occupies that tile.", false
        end
    end
    local price = Config.SlidePrice(#payload.points)
    if plot.cash < price then
        return "Not enough park cash for this slide.", false
    end
    plot.cash -= price
    local color = isGridNumber(payload.color) and Config.Palette[payload.color] and payload.color or 1
    local slide = {
        id = plot.nextSlideId,
        points = copySlidePoints(payload.points),
        color = color,
        profile = profile,
    }
    plot.nextSlideId += 1
    table.insert(plot.slides, slide)
    renderSlide(plot, slide)
    plot.lastEditedSlideId = slide.id
    plot.dirty = true
    return "Custom slide built! Connect a queue to its tower.", true
end

local function findSlide(plot, id)
    for index, slide in plot.slides do
        if slide.id == id then
            return slide, index
        end
    end
    return nil, nil
end

local function updateSlide(plot, payload)
    local slide = isGridNumber(payload.slideId) and findSlide(plot, payload.slideId) or nil
    if not slide then
        return "That slide no longer exists.", false
    end
    if (slide.riders or 0) + (slide.guestRiders or 0) > 0 then
        return "Wait until riders finish before editing this slide.", false
    end
    if not validateSlidePoints(payload.points, plot) then
        return "Invalid slide path. Check spacing, heights, and point count.", false
    end
    local first = payload.points[1]
    if plot.cells[Grid.key(first.x, first.z)] then
        return "The slide tower needs an empty tile.", false
    end
    for _, other in plot.slides do
        if other ~= slide and other.points[1].x == first.x and other.points[1].z == first.z then
            return "Another slide tower already occupies that tile.", false
        end
    end
    local difference = Config.SlidePrice(#payload.points) - Config.SlidePrice(#slide.points)
    if plot.cash < difference then
        return "Not enough park cash for the extra slide point.", false
    end
    if not isGridNumber(payload.color) or not Config.Palette[payload.color] then
        return "Choose a slide color first.", false
    end
    plot.cash -= difference
    slide.model:Destroy()
    slide.points = copySlidePoints(payload.points)
    slide.color = payload.color
    slide.profile = normalizeProfile(payload.profile or slide.profile, plot)
    renderSlide(plot, slide)
    plot.lastEditedSlideId = slide.id
    plot.open = plot.open and parkHasReadyAttraction(plot)
    plot.dirty = true
    return "Slide updated. Test ride your new route!", true
end

local function findRiver(plot, id)
    for index, river in plot.rivers do
        if river.id == id then
            return river, index
        end
    end
    return nil, nil
end

local function addRiver(plot, payload)
    if #plot.rivers >= Config.LazyRiver.MaxPerPlot then
        return "This plot supports one lazy river for now.", false
    end
    if not progressionUnlocked(plot, "LazyRiver") then
        local need = Config.Progression.BuildUnlocks.LazyRiver or 6
        return string.format("Lazy river unlocks at Park Level %d.", need), false
    end
    if not validateRiverPoints(payload.points) then
        return "Use 4–10 points in a loop, each 2–8 tiles apart.", false
    end
    for _, node in payload.points do
        if plot.cells[Grid.key(node.x, node.z)] then
            return "River points need empty sand tiles.", false
        end
    end
    local price = Config.LazyRiverPrice(#payload.points)
    if plot.cash < price then
        return "Not enough park cash for this lazy river.", false
    end
    plot.cash -= price
    local color = isGridNumber(payload.color) and Config.Palette[payload.color] and payload.color or 1
    local river = {
        id = plot.nextRiverId,
        points = copyRiverPoints(payload.points),
        color = color,
    }
    plot.nextRiverId += 1
    table.insert(plot.rivers, river)
    renderRiver(plot, river)
    plot.dirty = true
    queueFeel(plot, { kind = "Unlock", name = "Lazy river" })
    return "Lazy river built! Connect a queue beside the gold load tile.", true
end

actions.OnServerEvent:Connect(function(player, payload)
    local plot = plots[player]
    if not plot or not plot.ready or type(payload) ~= "table" then
        return
    end
    if payload.type == "RequestState" then
        sendState(plot)
        return
    end
    local now = os.clock()
    if now - (lastAction[player] or 0) < 0.08 then
        return
    end
    lastAction[player] = now

    local message
    local clearDraft = false
    if payload.type == "QuickEntrance" then
        if plot.entrance then
            message = "Your entrance is already built."
        else
            local x = Grid.firstFreeEntranceX(plot.cells, Config)
            message = x and placeTile(plot, { kind = "Entrance", x = x, z = Config.MaxCell })
                or "Clear a space along the boardwalk to place an entrance."
        end
    elseif payload.type == "Place" then
        message = placeTile(plot, payload)
    elseif payload.type == "PlaceStroke" then
        message = placeStroke(plot, payload)
    elseif payload.type == "TestRide" then
        local slide = plot.lastEditedSlideId and findSlide(plot, plot.lastEditedSlideId)
            or plot.slides[#plot.slides]
        message = not slide and "Build a slide first."
            or ridePlayer(plot, slide, player) and "Test riding slide #" .. slide.id .. "!"
            or "Wait until your current ride ends."
    elseif payload.type == "Erase" then
        if isGridNumber(payload.riverId) then
            local river, index = findRiver(plot, payload.riverId)
            if river then
                if (river.guestRiders or 0) > 0 then
                    message = "Wait until floaters finish before removing this river."
                else
                    plot.cash += math.floor(Config.LazyRiverPrice(#river.points) / 2)
                    river.model:Destroy()
                    table.remove(plot.rivers, index)
                    plot.open = plot.open and parkHasReadyAttraction(plot)
                    plot.dirty = true
                    message = "Lazy river removed."
                end
            else
                message = "River not found."
            end
        elseif isGridNumber(payload.slideId) then
            local slide, index = findSlide(plot, payload.slideId)
            if slide then
                if (slide.riders or 0) + (slide.guestRiders or 0) > 0 then
                    message = "Wait until riders finish before removing this slide."
                else
                    plot.cash += math.floor(Config.SlidePrice(#slide.points) / 2)
                    slide.model:Destroy()
                    table.remove(plot.slides, index)
                    plot.open = plot.open and parkHasReadyAttraction(plot)
                    plot.dirty = true
                    message = "Slide removed."
                end
            else
                message = "Slide not found."
            end
        else
            message = removeTile(plot, payload)
        end
    elseif payload.type == "AddRiver" then
        message, clearDraft = addRiver(plot, payload)
    elseif payload.type == "AddSlide" then
        message, clearDraft = addSlide(plot, payload)
    elseif payload.type == "UpdateSlide" then
        message, clearDraft = updateSlide(plot, payload)
    elseif payload.type == "Recolor" then
        local slide = isGridNumber(payload.slideId) and findSlide(plot, payload.slideId) or nil
        if slide and isGridNumber(payload.color) and Config.Palette[payload.color] then
            slide.color = payload.color
            SlideRenderer.recolorSlide(slide, slide.color, paletteColor)
            plot.dirty = true
            message = "Slide color updated."
        else
            message = "Select a slide and a color first."
        end
    elseif payload.type == "Open" then
        if payload.value ~= true then
            plot.open = false
            plot.dirty = true
            message = "Park closed."
        elseif not plot.entrance or not parkHasReadyAttraction(plot) then
            message = "Connect the entrance, path, queue, and a ride first."
        else
            plot.open = true
            plot.dirty = true
            refreshMilestones(plot)
            message = "Gates open!"
        end
    elseif payload.type == "Rebirth" then
        message = select(1, performRebirth(plot))
    elseif payload.type == "VisitPark" then
        if showcase then
            message = "Visiting other parks is disabled in showcase mode."
        elseif isGridNumber(payload.userId) then
            message = teleportToPlot(player, payload.userId)
        else
            message = "Could not find that park."
        end
    elseif payload.type == "ReturnHome" then
        local character = player.Character
        if character and plot.originX then
            character:PivotTo(CFrame.new(plot.originX + 8, 5, 46))
            message = "Returned to your park."
        end
    elseif payload.type == "BuyUpgrade" then
        if showcase then
            message = "Upgrades are disabled in the showcase tour."
        elseif type(payload.upgradeId) ~= "string" then
            message = "Unknown upgrade."
        else
            local level = parkLevel(plot)
            local ok, info = Progression.canBuyUpgrade(plot.progression, level, plot.cash, payload.upgradeId, Config)
            if not ok then
                message = info
            else
                plot.cash -= info
                Progression.applyUpgrade(plot.progression, payload.upgradeId)
                plot.dirty = true
                queueFeel(plot, { kind = "Purchase" })
                local def = Progression.upgradeDef(Config, payload.upgradeId)
                message = def and (def.name .. " upgraded!") or "Upgrade purchased."
            end
        end
    else
        return
    end
    sendState(plot, message, clearDraft)
end)

local function onPlayerAdded(player)
    if plots[player] or startingPlayers[player] then
        return
    end
    startingPlayers[player] = true
    local slot = allocateSlot()
    if not slot then
        startingPlayers[player] = nil
        player:Kick("This prototype server is full. Please join another server.")
        return
    end
    local plot = createPlot(player, slot)
    startingPlayers[player] = nil
    task.spawn(guestLoop, plot)
    task.spawn(function()
        while plot.active do
            task.wait(45)
            if plot.active then
                save(plot)
            end
        end
    end)
    if not showcase then
        task.spawn(function()
            local interval = MonetizationConfig.AutoCollectIntervalSeconds or 38
            while plot.active do
                task.wait(interval)
                if plot.active and plot.open and parkHasReadyAttraction(plot)
                    and playerOwnsPass(plot.player, "AutoCollect") then
                    local base = Progression.admissionPayout(plot.progression, Config)
                        + Progression.ridePayout(plot.progression, Config, false)
                    local payout = math.floor(base * 0.7)
                    if payout > 0 then
                        local gate = plot.entrance or { x = 0, z = 0 }
                        applyCash(plot, payout, gate.x, gate.z, "CashPop")
                        queueFeel(plot, { kind = "AutoCollect", amount = payout })
                        sendState(plot)
                    end
                end
            end
        end)
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    local plot = plots[player]
    if not plot then
        return
    end
    plot.active = false
    save(plot)
    occupiedSlots[plot.slot] = nil
    plots[player] = nil
    lastAction[player] = nil
    activeRides[player] = nil
    plot.model:Destroy()
end)

game:BindToClose(function()
    for _, plot in plots do
        save(plot)
    end
end)
