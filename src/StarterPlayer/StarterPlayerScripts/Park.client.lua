local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
while not camera do
    workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
    camera = workspace.CurrentCamera
end
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Grid = require(ReplicatedStorage.Shared:WaitForChild("Grid"))
local BuildCamera = require(ReplicatedStorage.Shared:WaitForChild("BuildCamera"))
local SlideTrack = require(ReplicatedStorage.Shared:WaitForChild("SlideTrack"))
local LazyRiver = require(ReplicatedStorage.Shared:WaitForChild("LazyRiver"))
local SlideGeometry = require(ReplicatedStorage.Shared:WaitForChild("SlideGeometry"))
local remotes = ReplicatedStorage:WaitForChild("WataPakRemotes")
local actions = remotes:WaitForChild("Actions")
local updates = remotes:WaitForChild("Updates")
local rideCamera = remotes:WaitForChild("RideCamera")

local navy = Color3.fromRGB(15, 36, 52)
local panelColor = Color3.fromRGB(24, 57, 73)
local aqua = Color3.fromRGB(42, 214, 226)
local pale = Color3.fromRGB(222, 250, 249)
local gold = Color3.fromRGB(255, 207, 101)
local dim = Color3.fromRGB(151, 186, 194)

local showcaseMode = workspace:GetAttribute("ShowcaseMode") == true
local showcaseTour = showcaseMode
local tourAngle = 0
local buildMode = true
local currentTool = "Entrance"
local selectedColor = 1
local slideDraft = {}
local riverDraft = {}
local selectedProfile = "open"
local slideUndoStack = {}
local maxSlidePointsClient = Config.MaxSlidePoints
local profileUnlocksClient = { open = true, tube = false, glass = false }
local slideDetails = {}
local selectedSlideId = nil
local draggingSlidePoint = nil
local selectedDraftPoint = nil
local originX = nil
local parkOpen = false
local hasEntrance = false
local mobileLayout = false
local menuOpen = true
local catalogOpen = false
local upgradesOpen = false
local socialOpen = false
local helpOpen = false
local incomeMultiplierDisplay = 1
local rebirthCountDisplay = 0
local canRebirthDisplay = false
local visitRows = {}
local buildUnlocks = { Snack = false, Palm = false, LazyRiver = false }
local upgradeRows = {}
local catalogLines = {}
local currentGoal = nil
local parkLevelDisplay = 1
local appealDisplay = 0
local firstLayout = true
local draggingMap = false
local strokeCells = nil
local strokeKeys = nil
local rideActive = false
local rideDirection = Vector3.new(0, 0, -1)
local viewX, viewZ, viewZoom = BuildCamera.reset()
local placeButtons = {}
local colorButtons = {}

local gui = Instance.new("ScreenGui")
gui.Name = "WataPakHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function rounded(element, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 12)
    corner.Parent = element
end

local function makeFrame(parent, name, size, position, color)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.Size = size
    frame.Position = position
    frame.BackgroundColor3 = color
    frame.BorderSizePixel = 0
    frame.Parent = parent
    rounded(frame)
    return frame
end

local function makeLabel(parent, name, text, size, position, fontSize, color)
    local item = Instance.new("TextLabel")
    item.Name = name
    item.Size = size
    item.Position = position
    item.BackgroundTransparency = 1
    item.BorderSizePixel = 0
    item.Font = Enum.Font.Gotham
    item.TextSize = fontSize
    item.TextColor3 = color or pale
    item.Text = text
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.TextWrapped = true
    item.Parent = parent
    return item
end

local function makeButton(parent, name, text, size, position, background)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = background or panelColor
    button.BorderSizePixel = 0
    button.AutoButtonColor = true
    button.Font = Enum.Font.GothamBold
    button.TextSize = 15
    button.TextColor3 = pale
    button.Text = text
    button.TextWrapped = true
    button.Parent = parent
    rounded(button, 9)
    return button
end

local top = makeFrame(gui, "Top bar", UDim2.new(1, -24, 0, 78), UDim2.fromOffset(12, 12), navy)
local title = makeLabel(top, "Title", "WATAPAK", UDim2.fromOffset(175, 32), UDim2.fromOffset(18, 9), 25, aqua)
title.Font = Enum.Font.GothamBlack
local subtitle = makeLabel(top, "Subtitle", "Design a park worth visiting", UDim2.fromOffset(290, 20), UDim2.fromOffset(19, 42), 12, dim)
local cashLabel = makeLabel(top, "Cash", "$650", UDim2.fromOffset(130, 29), UDim2.new(1, -333, 0, 14), 20, gold)
cashLabel.TextXAlignment = Enum.TextXAlignment.Right
cashLabel.Font = Enum.Font.GothamBold
local riderLabel = makeLabel(top, "Riders", "0 riders", UDim2.fromOffset(130, 20), UDim2.new(1, -333, 0, 43), 13, pale)
riderLabel.TextXAlignment = Enum.TextXAlignment.Right
local levelLabel = makeLabel(top, "Park level", "Lv 1", UDim2.fromOffset(120, 18), UDim2.new(1, -470, 0, 14), 13, pale)
levelLabel.TextXAlignment = Enum.TextXAlignment.Right
local appealLabel = makeLabel(top, "Appeal", "Appeal 8", UDim2.fromOffset(120, 16), UDim2.new(1, -470, 0, 38), 11, dim)
appealLabel.TextXAlignment = Enum.TextXAlignment.Right
local saveLabel = makeLabel(top, "Save", "", UDim2.fromOffset(160, 18), UDim2.new(1, -503, 0, 46), 11, gold)
saveLabel.TextXAlignment = Enum.TextXAlignment.Right
local viewButton = makeButton(top, "Mode", "EXPLORE", UDim2.fromOffset(112, 45), UDim2.new(1, -134, 0, 16), aqua)
viewButton.TextColor3 = navy
local toolsToggle = makeButton(gui, "Tools toggle", "TOOLS", UDim2.fromOffset(98, 38), UDim2.fromOffset(10, 87), navy)
local catalogToggle = makeButton(gui, "Catalog toggle", "FUTURE", UDim2.fromOffset(98, 38), UDim2.new(1, -108, 0, 87), navy)
local upgradesToggle = makeButton(gui, "Upgrades toggle", "UPGRADES", UDim2.fromOffset(98, 38), UDim2.new(1, -214, 0, 87), navy)
local socialToggle = makeButton(gui, "Social toggle", "VISIT", UDim2.fromOffset(98, 38), UDim2.new(1, -320, 0, 87), navy)
local shopToggle = makeButton(gui, "Shop toggle", "SHOP", UDim2.fromOffset(98, 38), UDim2.new(1, -426, 0, 87), navy)
upgradesToggle.Visible = false
toolsToggle.Visible = false
catalogToggle.Visible = false
socialToggle.Visible = false
shopToggle.Visible = false

local left = makeFrame(gui, "Build menu", UDim2.fromOffset(222, 410), UDim2.fromOffset(12, 102), navy)
makeLabel(left, "Heading", "BUILD YOUR PARK", UDim2.fromOffset(196, 30), UDim2.fromOffset(14, 11), 15, aqua).Font = Enum.Font.GothamBold
local buildList = Instance.new("ScrollingFrame")
buildList.Name = "Tools"
buildList.Size = UDim2.new(1, -20, 1, -58)
buildList.Position = UDim2.fromOffset(10, 48)
buildList.BackgroundTransparency = 1
buildList.BorderSizePixel = 0
buildList.ScrollBarThickness = 4
buildList.CanvasSize = UDim2.fromOffset(0, 490)
buildList.Parent = left

local tools = {
    { "Entrance", "Entrance  ·  FREE" },
    { "Path", "Path  ·  $5" },
    { "Queue", "Queue  ·  $8" },
    { "Slide", "Custom slide  ·  $180+" },
    { "EditSlide", "Edit existing slide" },
    { "Snack", "Snack bar  ·  $80" },
    { "Palm", "Palm tree  ·  $20" },
    { "LazyRiver", "Lazy river  ·  $320+  ·  Lv 6" },
    { "Recolor", "Recolor slide" },
    { "Erase", "Erase / refund" },
}

for index, item in tools do
    local button = makeButton(buildList, item[1], item[2], UDim2.new(1, -8, 0, 42),
        UDim2.fromOffset(3, (index - 1) * 48), panelColor)
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.TextSize = 14
    placeButtons[item[1]] = button
end

local function refreshUpgradeList(entries)
    for _, row in upgradeRows do
        row:Destroy()
    end
    table.clear(upgradeRows)
    local y = 0
    for _, entry in entries or {} do
        local row = makeButton(upgradeList, entry.id, "", UDim2.new(1, -8, 0, 72), UDim2.fromOffset(4, y), navy)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextSize = 12
        local costText = entry.nextCost and (" · BUY $" .. entry.nextCost) or " · MAXED"
        if not entry.canBuy and entry.nextCost then
            costText = " · NEED HIGHER PARK LEVEL"
        end
        row.Text = entry.name .. "  Lv " .. entry.level .. "/" .. entry.maxLevel .. costText
            .. "\n" .. entry.description
        row.AutoButtonColor = entry.canBuy and entry.nextCost ~= nil
        row.BackgroundTransparency = entry.canBuy and entry.nextCost and 0 or 0.35
        if entry.canBuy and entry.nextCost then
            row.MouseButton1Click:Connect(function()
                actions:FireServer({ type = "BuyUpgrade", upgradeId = entry.id })
            end)
        end
        table.insert(upgradeRows, row)
        y += 78
    end
    upgradeList.CanvasSize = UDim2.fromOffset(0, math.max(y, 1))
end

local function refreshCatalog(entries)
    local lines = {}
    for _, entry in entries or {} do
        local icon = entry.unlocked and (entry.playable and "✓" or "◆") or "🔒"
        table.insert(lines, icon .. "  " .. entry.name .. "\n    " .. entry.blurb)
    end
    futureBody.Text = #lines > 0 and table.concat(lines, "\n\n") or "Keep leveling to reveal mega attractions."
end

local goalStrip = makeFrame(gui, "Goal strip", UDim2.new(1, -24, 0, 52), UDim2.fromOffset(12, 92), panelColor)
local goalTitle = makeLabel(goalStrip, "Goal title", "NEXT GOAL", UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 6), 13, gold)
goalTitle.Font = Enum.Font.GothamBold
local goalDetail = makeLabel(goalStrip, "Goal detail", "Build your entrance on the boardwalk.",
    UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 26), 11, pale)
local goalBarBack = Instance.new("Frame")
goalBarBack.Name = "Goal progress back"
goalBarBack.Size = UDim2.new(1, -24, 0, 6)
goalBarBack.Position = UDim2.new(0, 12, 1, -10)
goalBarBack.BackgroundColor3 = navy
goalBarBack.BorderSizePixel = 0
goalBarBack.Parent = goalStrip
rounded(goalBarBack, 3)
local goalBarFill = Instance.new("Frame")
goalBarFill.Name = "Goal progress fill"
goalBarFill.Size = UDim2.fromScale(0.35, 1)
goalBarFill.BackgroundColor3 = aqua
goalBarFill.BorderSizePixel = 0
goalBarFill.Parent = goalBarBack
rounded(goalBarFill, 3)

local function refreshGoal(goal, xpInto, xpForNext)
    if not goalTitle or not goalDetail or not goalBarFill then
        return
    end
    currentGoal = goal
    if not goal then
        goalTitle.Text = "NEXT GOAL"
        goalDetail.Text = "Expand your park."
        goalBarFill.Size = UDim2.fromScale(1, 1)
        return
    end
    goalTitle.Text = "NEXT · " .. goal.title
    goalDetail.Text = goal.detail or ""
    local target = goal.target and goal.target > 0 and goal.target or 1
    local progress = goal.progress or 0
    if goal.id == "parkLevel" and xpForNext and xpForNext > 0 then
        progress = xpInto or progress
        target = xpForNext
    end
    local ratio = math.clamp(progress / target, 0, 1)
    goalBarFill.Size = UDim2.fromScale(ratio, 1)
end

local function refreshBuildLocks()
    local snackButton = placeButtons.Snack
    local palmButton = placeButtons.Palm
    if snackButton then
        snackButton.Text = buildUnlocks.Snack and "Snack bar  ·  $80" or "Snack bar  ·  Lv 2"
        snackButton.BackgroundTransparency = buildUnlocks.Snack and 0 or 0.4
    end
    if palmButton then
        palmButton.Text = buildUnlocks.Palm and "Palm tree  ·  $20" or "Palm tree  ·  Lv 3"
        palmButton.BackgroundTransparency = buildUnlocks.Palm and 0 or 0.4
    end
    local riverButton = placeButtons.LazyRiver
    if riverButton then
        riverButton.Text = buildUnlocks.LazyRiver and "Lazy river  ·  $320+" or "Lazy river  ·  Lv 6"
        riverButton.BackgroundTransparency = buildUnlocks.LazyRiver and 0 or 0.4
    end
end

local right = makeFrame(gui, "Slide Lab", UDim2.fromOffset(214, 430), UDim2.new(1, -226, 0, 102), navy)
makeLabel(right, "Heading", "SLIDE LAB", UDim2.fromOffset(185, 27), UDim2.fromOffset(14, 10), 15, aqua).Font = Enum.Font.GothamBold
local draftLabel = makeLabel(right, "Draft", "Select Custom slide, then tap 3–7 points on your plot.",
    UDim2.new(1, -26, 0, 60), UDim2.fromOffset(14, 40), 13, pale)
makeLabel(right, "Color heading", "SLIDE COLOR", UDim2.fromOffset(185, 20), UDim2.fromOffset(14, 105), 12, dim)

for index, entry in Config.Palette do
    local swatch = makeButton(right, "Color " .. index, "", UDim2.fromOffset(30, 30),
        UDim2.fromOffset(14 + (index - 1) * 38, 130), entry.color)
    colorButtons[index] = swatch
end

local finishButton = makeButton(right, "Finish slide", "BUILD SLIDE", UDim2.new(1, -28, 0, 42),
    UDim2.fromOffset(14, 174), aqua)
finishButton.TextColor3 = navy
local undoButton = makeButton(right, "Undo point", "UNDO LAST POINT", UDim2.new(1, -28, 0, 40),
    UDim2.fromOffset(14, 226), panelColor)

local pointLabel = makeLabel(right, "Selected point", "Place a slide point first.",
    UDim2.new(1, -28, 0, 44), UDim2.fromOffset(14, 274), 12, pale)
local previousPointButton = makeButton(right, "Previous point", "◀ POINT", UDim2.new(0.5, -18, 0, 30),
    UDim2.fromOffset(14, 322), panelColor)
local nextPointButton = makeButton(right, "Next point", "POINT ▶", UDim2.new(0.5, -18, 0, 30),
    UDim2.new(0.5, 4, 0, 322), panelColor)
local raiseButton = makeButton(right, "Raise point", "RAISE +1 BLOCK", UDim2.new(1, -28, 0, 34),
    UDim2.fromOffset(14, 358), aqua)
local lowerButton = makeButton(right, "Lower point", "LOWER −1 STUD", UDim2.new(0.5, -18, 0, 30),
    UDim2.fromOffset(14, 398), panelColor)
local coarseRaiseButton = makeButton(right, "Coarse raise", "BLOCK +4", UDim2.new(0.5, -18, 0, 30),
    UDim2.new(0.5, 4, 0, 398), panelColor)
local coarseLowerButton = makeButton(right, "Coarse lower", "BLOCK −4", UDim2.new(0.5, -18, 0, 30),
    UDim2.fromOffset(14, 434), panelColor)
local bankLeftButton = makeButton(right, "Bank left", "BANK ◀", UDim2.new(0.5, -18, 0, 28),
    UDim2.new(0.5, 4, 0, 434), panelColor)
local bankRightButton = makeButton(right, "Bank right", "BANK ▶", UDim2.new(0.5, -18, 0, 28),
    UDim2.fromOffset(14, 468), panelColor)
local insertPointButton = makeButton(right, "Insert point", "INSERT", UDim2.new(0.5, -18, 0, 28),
    UDim2.new(0.5, 4, 0, 468), panelColor)
local deletePointButton = makeButton(right, "Delete point", "DELETE PT", UDim2.new(0.5, -18, 0, 28),
    UDim2.fromOffset(14, 502), panelColor)
local undoDraftButton = makeButton(right, "Undo draft", "UNDO", UDim2.new(0.5, -18, 0, 28),
    UDim2.new(0.5, 4, 0, 502), navy)
local profileOpenButton = makeButton(right, "Profile open", "FLUME", UDim2.fromOffset(14, 536), UDim2.new(0.32, -8, 0, 28), aqua)
profileOpenButton.TextColor3 = navy
local profileTubeButton = makeButton(right, "Profile tube", "TUBE", UDim2.new(0.34, 0, 0, 536), UDim2.new(0.32, -8, 0, 28), panelColor)
local profileGlassButton = makeButton(right, "Profile glass", "GLASS", UDim2.new(0.66, 0, 0, 536), UDim2.new(0.32, -8, 0, 28), panelColor)
raiseButton.Text = "RAISE +1 STUD"
lowerButton.Text = "LOWER −1 STUD"
raiseButton.TextColor3 = navy
previousPointButton.TextSize = 11
nextPointButton.TextSize = 11
raiseButton.TextSize = 12
lowerButton.TextSize = 12

local future = makeFrame(gui, "Future attractions", UDim2.fromOffset(214, 220), UDim2.new(1, -226, 0, 394), navy)
makeLabel(future, "Heading", "THE NEXT BIG THINGS", UDim2.fromOffset(190, 25), UDim2.fromOffset(14, 10), 13, gold).Font = Enum.Font.GothamBold
local futureBody = makeLabel(future, "Content", "Loading unlock roadmap…",
    UDim2.new(1, -28, 1, -44), UDim2.fromOffset(14, 42), 13, dim)

local upgradesPanel = makeFrame(gui, "Park upgrades", UDim2.fromOffset(214, 280), UDim2.new(1, -226, 0, 394), navy)
makeLabel(upgradesPanel, "Heading", "PARK UPGRADES", UDim2.fromOffset(190, 25), UDim2.fromOffset(14, 10), 13, gold).Font = Enum.Font.GothamBold
makeLabel(upgradesPanel, "Hint", "Cash upgrades · server validates every purchase.",
    UDim2.new(1, -28, 0, 22), UDim2.fromOffset(14, 34), 11, dim)
local upgradeList = Instance.new("ScrollingFrame")
upgradeList.Name = "Upgrade list"
upgradeList.Size = UDim2.new(1, -20, 1, -58)
upgradeList.Position = UDim2.fromOffset(10, 58)
upgradeList.BackgroundTransparency = 1
upgradeList.BorderSizePixel = 0
upgradeList.ScrollBarThickness = 4
upgradeList.CanvasSize = UDim2.fromOffset(0, 0)
upgradeList.Parent = upgradesPanel

local socialPanel = makeFrame(gui, "Visit parks", UDim2.fromOffset(214, 280), UDim2.new(1, -226, 0, 394), navy)
makeLabel(socialPanel, "Heading", "VISIT PARKS", UDim2.fromOffset(190, 25), UDim2.fromOffset(14, 10), 13, gold).Font = Enum.Font.GothamBold
makeLabel(socialPanel, "Hint", "Teleport to another builder on this server.",
    UDim2.new(1, -28, 0, 22), UDim2.fromOffset(14, 34), 11, dim)
local visitList = Instance.new("ScrollingFrame")
visitList.Name = "Visit list"
visitList.Size = UDim2.new(1, -20, 1, -98)
visitList.Position = UDim2.fromOffset(10, 58)
visitList.BackgroundTransparency = 1
visitList.BorderSizePixel = 0
visitList.ScrollBarThickness = 4
visitList.CanvasSize = UDim2.fromOffset(0, 0)
visitList.Parent = socialPanel
local returnHomeButton = makeButton(socialPanel, "Return home", "MY PARK", UDim2.new(1, -28, 0, 34), UDim2.new(0, 14, 1, -42), aqua)
returnHomeButton.TextColor3 = navy

local rebirthStrip = makeFrame(gui, "Rebirth strip", UDim2.fromOffset(214, 78), UDim2.new(1, -226, 0, 148), navy)
local rebirthTitle = makeLabel(rebirthStrip, "Title", "PRESTIGE", UDim2.new(1, -120, 0, 22), UDim2.fromOffset(12, 8), 13, gold)
rebirthTitle.Font = Enum.Font.GothamBold
local rebirthDetail = makeLabel(rebirthStrip, "Detail", "Reset park · keep income bonus",
    UDim2.new(1, -120, 0, 34), UDim2.fromOffset(12, 30), 11, pale)
local rebirthButton = makeButton(rebirthStrip, "Rebirth", "REBIRTH", UDim2.fromOffset(100, 38), UDim2.new(1, -112, 0, 20), panelColor)

local function refreshVisitList(entries)
    for _, row in visitRows do
        row:Destroy()
    end
    table.clear(visitRows)
    local y = 0
    for _, entry in entries or {} do
        local row = makeButton(visitList, "Visit " .. entry.userId, "", UDim2.new(1, -8, 0, 52), UDim2.fromOffset(4, y), navy)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextSize = 12
        row.Text = string.format("%s  · Lv %d  · Appeal %d\nRebirths %d  · Gates %s",
            entry.name, entry.level or 1, entry.appeal or 0, entry.rebirths or 0, entry.open and "open" or "closed")
        row.MouseButton1Click:Connect(function()
            actions:FireServer({ type = "VisitPark", userId = entry.userId })
        end)
        table.insert(visitRows, row)
        y += 58
    end
    visitList.CanvasSize = UDim2.fromOffset(0, math.max(y, 1))
end

local function refreshRebirthStrip()
    rebirthDetail.Text = string.format("Income ×%.2f  · %d rebirth(s)", incomeMultiplierDisplay, rebirthCountDisplay)
    rebirthButton.AutoButtonColor = canRebirthDisplay and not showcaseMode
    rebirthButton.BackgroundTransparency = canRebirthDisplay and not showcaseMode and 0 or 0.5
    rebirthStrip.Visible = not showcaseTour and buildMode and not showcaseMode
end

local bottom = makeFrame(gui, "Status bar", UDim2.new(1, -24, 0, 76), UDim2.new(0, 12, 1, -88), navy)
local statusLabel = makeLabel(bottom, "Status", "Loading your park…", UDim2.new(1, -230, 0, 28),
    UDim2.fromOffset(16, 10), 15, pale)
local hintLabel = makeLabel(bottom, "Hint", "Build an entrance, shape a slide, and connect it with a path and queue.",
    UDim2.new(1, -230, 0, 24), UDim2.fromOffset(16, 42), 12, dim)
local openButton = makeButton(bottom, "Open gates", "OPEN GATES", UDim2.fromOffset(188, 48),
    UDim2.new(1, -204, 0, 14), gold)
openButton.TextColor3 = navy
local testRideButton = makeButton(bottom, "Test ride", "TEST RIDE", UDim2.fromOffset(132, 48),
    UDim2.new(1, -346, 0, 14), aqua)
testRideButton.TextColor3 = navy
testRideButton.Visible = false

local toast = makeLabel(gui, "Toast", "", UDim2.fromOffset(340, 32), UDim2.new(0.5, -170, 0, 98), 16, gold)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.Font = Enum.Font.GothamBold

local cameraBar = makeFrame(gui, "Camera controls", UDim2.fromOffset(354, 78), UDim2.new(0.5, -177, 0, 102), navy)
local zoomOutButton = makeButton(cameraBar, "Zoom out", "−", UDim2.fromOffset(40, 30), UDim2.fromOffset(10, 7), panelColor)
local zoomInButton = makeButton(cameraBar, "Zoom in", "+", UDim2.fromOffset(40, 30), UDim2.fromOffset(56, 7), panelColor)
local centerButton = makeButton(cameraBar, "Center view", "CENTER", UDim2.fromOffset(100, 30), UDim2.fromOffset(102, 7), panelColor)
local helpButton = makeButton(cameraBar, "Controls help", "HELP", UDim2.fromOffset(136, 30), UDim2.fromOffset(208, 7), aqua)
helpButton.TextColor3 = navy
makeLabel(cameraBar, "Pan label", "PAN", UDim2.fromOffset(60, 29), UDim2.fromOffset(12, 46), 12, dim)
local panLeftButton = makeButton(cameraBar, "Pan left", "◀", UDim2.fromOffset(40, 30), UDim2.fromOffset(80, 43), panelColor)
local panUpButton = makeButton(cameraBar, "Pan up", "▲", UDim2.fromOffset(40, 30), UDim2.fromOffset(126, 43), panelColor)
local panDownButton = makeButton(cameraBar, "Pan down", "▼", UDim2.fromOffset(40, 30), UDim2.fromOffset(172, 43), panelColor)
local panRightButton = makeButton(cameraBar, "Pan right", "▶", UDim2.fromOffset(40, 30), UDim2.fromOffset(218, 43), panelColor)

local helpPanel = makeFrame(gui, "How to move", UDim2.fromOffset(354, 126), UDim2.new(0.5, -177, 0, 188), navy)
makeLabel(helpPanel, "Controls", "VIEW  Right-drag / arrows move the camera. Scroll / + / − zoom. CENTER resets.\n\nBUILD  Click sand to place. Drag to paint paths. X = left/right, Z = forward/back on the ground.\n\nSLIDES  Drag numbered ground points for X/Z. Select a point, then RAISE / LOWER for Y (height). One block = 4 studs. The last point stays at the pool.\n\nEXPLORE  WASD walks. TEST RIDE follows your slide.",
    UDim2.new(1, -24, 1, -18), UDim2.fromOffset(12, 9), 12, pale)

local tourTitle = makeFrame(gui, "Showcase title", UDim2.new(1, -40, 0, 74), UDim2.fromOffset(20, 62), navy)
makeLabel(tourTitle, "Name", "LAGOON COVE", UDim2.new(1, -28, 0, 32), UDim2.fromOffset(14, 8), 24, aqua).Font = Enum.Font.GothamBlack
local tourStats = makeLabel(tourTitle, "Live stats", "WATAPAK · 3 slides · gates open", UDim2.new(1, -28, 0, 22), UDim2.fromOffset(14, 43), 13, pale)
local tourControls = makeFrame(gui, "Showcase controls", UDim2.new(1, -40, 0, 86), UDim2.new(0, 20, 1, -106), navy)
makeLabel(tourControls, "Caption", "Ride the slides. Explore the park. Make it your own.", UDim2.new(1, -24, 0, 25), UDim2.fromOffset(12, 5), 12, dim)
local tourRideButton = makeButton(tourControls, "Ride showcase", "RIDE A SLIDE", UDim2.new(0.333, -16, 0, 40), UDim2.fromOffset(12, 35), aqua)
tourRideButton.TextColor3 = navy
local tourExploreButton = makeButton(tourControls, "Explore showcase", "WALK AROUND", UDim2.new(0.333, -16, 0, 40), UDim2.new(0.333, 6, 0, 35), panelColor)
local tourEditButton = makeButton(tourControls, "Edit showcase", "EDIT PARK", UDim2.new(0.333, -16, 0, 40), UDim2.new(0.666, 0, 0, 35), panelColor)
local returnTourButton = makeButton(gui, "Return to tour", "PARK TOUR", UDim2.fromOffset(130, 35), UDim2.new(0.5, -65, 1, -132), navy)
returnTourButton.Visible = false
tourTitle.Visible = showcaseTour
tourControls.Visible = showcaseTour

local ghost = Instance.new("Part")
ghost.Name = "Placement preview"
ghost.Size = Vector3.new(3.9, 0.3, 3.9)
ghost.Anchored = true
ghost.CanCollide = false
ghost.CanTouch = false
ghost.CanQuery = false
ghost.Transparency = 0.46
ghost.Material = Enum.Material.Neon
ghost.Parent = workspace

local draftFolder = Instance.new("Folder")
draftFolder.Name = "Local slide draft"
draftFolder.Parent = workspace

local strokeFolder = Instance.new("Folder")
strokeFolder.Name = "Local path drag"
strokeFolder.Parent = workspace

local function clearStroke()
    strokeCells = nil
    strokeKeys = nil
    strokeFolder:ClearAllChildren()
end

local function cloneDraft(points)
    local copy = {}
    for index, node in points do
        copy[index] = { x = node.x, z = node.z, height = node.height, bank = node.bank }
    end
    return copy
end

local function pushSlideUndo()
    table.insert(slideUndoStack, cloneDraft(slideDraft))
    if #slideUndoStack > 24 then
        table.remove(slideUndoStack, 1)
    end
end

local function refreshProfileButtons()
    profileOpenButton.BackgroundColor3 = selectedProfile == "open" and aqua or panelColor
    profileOpenButton.TextColor3 = selectedProfile == "open" and navy or pale
    profileTubeButton.BackgroundColor3 = selectedProfile == "tube" and aqua or panelColor
    profileTubeButton.TextColor3 = selectedProfile == "tube" and navy or pale
    profileGlassButton.BackgroundColor3 = selectedProfile == "glass" and aqua or panelColor
    profileGlassButton.TextColor3 = selectedProfile == "glass" and navy or pale
    profileTubeButton.BackgroundTransparency = profileUnlocksClient.tube and 0 or 0.45
    profileGlassButton.BackgroundTransparency = profileUnlocksClient.glass and 0 or 0.45
end

local function note(words)
    toast.Text = words or ""
    if words and words ~= "" then
        task.delay(3.2, function()
            if toast.Text == words then
                toast.Text = ""
            end
        end)
    end
end

local function refreshSelections()
    for tool, button in placeButtons do
        button.BackgroundColor3 = tool == currentTool and aqua or panelColor
        button.TextColor3 = tool == currentTool and navy or pale
    end
    for index, button in colorButtons do
        button.Text = index == selectedColor and "✓" or ""
        button.TextColor3 = navy
    end
    local node = selectedDraftPoint and slideDraft[selectedDraftPoint]
    local isFinish = node and #slideDraft > 1 and selectedDraftPoint == #slideDraft
    if node then
        local samples = SlideTrack.sample(slideDraft, Config.CellSize, Config.SlideCurveSteps, Config, Config)
        local height = samples[(selectedDraftPoint - 1) * Config.SlideCurveSteps + 1].height
        local bank = node.bank or 0
        pointLabel.Text = "Point " .. selectedDraftPoint .. " / " .. #slideDraft
            .. " · X " .. node.x .. " · Z " .. node.z .. "\n"
            .. (isFinish and "Finish pool · fixed at ground"
                or string.format("Y %.0f studs · bank %.0f°", height, bank))
        raiseButton.Active = not isFinish and height < Config.Slide.MaxHeight
        lowerButton.Active = not isFinish and height > 2
        coarseRaiseButton.Active = raiseButton.Active
        coarseLowerButton.Active = lowerButton.Active
    else
        pointLabel.Text = "Place a slide point first.\nX / Z = ground · Y = height"
        raiseButton.Active = false
        lowerButton.Active = false
    end
    for _, button in { raiseButton, lowerButton } do
        button.AutoButtonColor = button.Active
        button.BackgroundTransparency = button.Active and 0 or 0.65
        button.TextTransparency = button.Active and 0 or 0.5
    end
    if currentTool == "LazyRiver" then
        finishButton.Text = "BUILD RIVER"
        raiseButton.Visible = false
        lowerButton.Visible = false
        previousPointButton.Visible = false
        nextPointButton.Visible = false
        if #riverDraft == 0 then
            draftLabel.Text = "Tap 4–10 sand tiles to shape a closed loop.\nGold tile is the load station."
        else
            local _, length = LazyRiver.sampleLoop(riverDraft, Config.CellSize, Config.LazyRiver.CurveSteps, Config)
            draftLabel.Text = "Lazy river · " .. #riverDraft .. " points · "
                .. math.floor(length + 0.5) .. " studs · $"
                .. Config.LazyRiverPrice(#riverDraft)
        end
        return
    end
    raiseButton.Visible = true
    lowerButton.Visible = true
    previousPointButton.Visible = true
    nextPointButton.Visible = true
    finishButton.Text = selectedSlideId and "SAVE SLIDE" or "BUILD SLIDE"
    refreshProfileButtons()
    if #slideDraft == 0 then
        draftLabel.Text = "Place 3–" .. maxSlidePointsClient .. " points, or edit an existing slide."
    else
        local samples, length = SlideTrack.sample(slideDraft, Config.CellSize, Config.SlideCurveSteps, Config, Config)
        local stats = SlideGeometry.thrillStats(samples, Config.CellSize, Config)
        local heading = selectedSlideId and "Editing slide #" .. selectedSlideId or "New slide"
        local price = Config.SlidePrice(#slideDraft)
        local costText = "$" .. price
        if selectedSlideId then
            for _, slide in slideDetails do
                if slide.id == selectedSlideId then
                    local difference = price - Config.SlidePrice(#slide.points)
                    costText = difference > 0 and "+$" .. difference
                        or difference < 0 and "$" .. -difference .. " back"
                        or "no extra cost"
                    break
                end
            end
        end
        draftLabel.Text = heading .. " · " .. selectedProfile:upper() .. " · " .. #slideDraft .. " pts\n"
            .. math.floor(length + 0.5) .. " studs · drop " .. math.floor(stats.drop) .. " · thrill " .. stats.thrill
            .. "\n" .. costText .. (stats.valid and " · path OK" or " · fix spacing/heights")
    end
end

local function refreshHint()
    if not buildMode then
        hintLabel.Text = "Explore: WASD to walk, mouse to look. Click BUILD to return to your blueprint."
    elseif not hasEntrance then
        hintLabel.Text = currentTool == "Entrance"
            and "Click anywhere on the sand to choose where your entrance goes along the boardwalk."
            or "Click PLACE ENTRANCE to start, or select Entrance to choose its location."
    elseif currentTool == "Slide" then
        hintLabel.Text = selectedSlideId and "Select a point. Drag for X/Z; RAISE / LOWER for height. Then SAVE SLIDE."
            or "Place 3–7 points. Select a point, then RAISE / LOWER to change its height."
    elseif currentTool == "EditSlide" then
        hintLabel.Text = "Click a built slide to edit its route and color."
    elseif currentTool == "Recolor" then
        hintLabel.Text = "Pick a color, then tap any part of an existing slide."
    elseif currentTool == "Erase" then
        hintLabel.Text = "Tap a tile or slide to remove it. Half its cost is refunded."
    elseif currentTool == "Entrance" then
        hintLabel.Text = "Entrance built. Use Erase if you want to move it."
    elseif currentTool == "LazyRiver" then
        hintLabel.Text = "Place 4–10 points. The loop closes back to point 1. Connect a queue beside the gold load tile."
    elseif currentTool == "Path" or currentTool == "Queue" then
        hintLabel.Text = "Click or drag across tiles to paint " .. string.lower(currentTool) .. "."
    else
        hintLabel.Text = "Tap a space on your plot to place " .. string.lower(currentTool) .. "."
    end
end

local function refreshDraftVisuals()
    draftFolder:ClearAllChildren()
    if not originX then
        refreshSelections()
        return
    end
    if currentTool == "LazyRiver" then
        local samples = LazyRiver.sampleLoop(riverDraft, Config.CellSize, Config.LazyRiver.CurveSteps, Config)
        for index = 2, #samples do
            local before, after = samples[index - 1], samples[index]
            local a = Vector3.new(originX + before.x * Config.CellSize, 0.45, before.z * Config.CellSize)
            local b = Vector3.new(originX + after.x * Config.CellSize, 0.45, after.z * Config.CellSize)
            local connector = Instance.new("Part")
            connector.Size = Vector3.new(1.4, 0.35, (b - a).Magnitude + 0.08)
            connector.CFrame = CFrame.lookAt((a + b) / 2, b)
            connector.Anchored = true
            connector.CanCollide = false
            connector.Color = Config.Palette[selectedColor].color
            connector.Material = Enum.Material.Neon
            connector.Parent = draftFolder
        end
        for index, node in riverDraft do
            local marker = Instance.new("Part")
            marker.Shape = Enum.PartType.Ball
            marker.Size = Vector3.new(2.4, 2.4, 2.4)
            marker.Position = Vector3.new(originX + node.x * Config.CellSize, 1.4, node.z * Config.CellSize)
            marker.Anchored = true
            marker.CanCollide = false
            marker.Color = index == 1 and gold or Config.Palette[selectedColor].color
            marker.Material = Enum.Material.Neon
            marker.Parent = draftFolder
        end
        refreshSelections()
        return
    end
    local samples, _ = SlideTrack.sample(slideDraft, Config.CellSize, Config.SlideCurveSteps, Config, Config)
    local stats = SlideGeometry.thrillStats(samples, Config.CellSize, Config)
    local previewColor = stats.valid and Config.Palette[selectedColor].color or Color3.fromRGB(255, 90, 90)
    for index = 2, #samples do
        local before, after = samples[index - 1], samples[index]
        local a = Vector3.new(originX + before.x * Config.CellSize, before.height,
            before.z * Config.CellSize)
        local b = Vector3.new(originX + after.x * Config.CellSize, after.height,
            after.z * Config.CellSize)
        local connector = Instance.new("Part")
        connector.Name = "Curved slide preview"
        connector.Size = Vector3.new(1.1, 0.35, (b - a).Magnitude + 0.08)
        connector.CFrame = CFrame.lookAt((a + b) / 2, b)
        connector.Anchored = true
        connector.CanCollide = false
        connector.CanTouch = false
        connector.CanQuery = false
        connector.Transparency = 0.2
        connector.Color = previewColor
        connector.Material = Enum.Material.Neon
        connector.Parent = draftFolder
    end
    for index, node in slideDraft do
        local marker = Instance.new("Part")
        marker.Name = "Slide point " .. index
        marker.Shape = Enum.PartType.Ball
        marker.Size = Vector3.new(2.8, 2.8, 2.8)
        marker.Position = Vector3.new(originX + node.x * Config.CellSize, 1.6,
            node.z * Config.CellSize)
        marker.Anchored = true
        marker.CanCollide = false
        marker.CanTouch = false
        marker.CanQuery = false
        marker.Color = index == selectedDraftPoint and gold or previewColor
        marker.Material = Enum.Material.Neon
        marker.Parent = draftFolder
        if index == selectedDraftPoint then
            local height = samples[(index - 1) * Config.SlideCurveSteps + 1].height
            local elevated = marker:Clone()
            elevated.Name = "Selected point height"
            elevated.Position = Vector3.new(marker.Position.X, height, marker.Position.Z)
            elevated.Size = Vector3.new(1.6, 1.6, 1.6)
            elevated.Parent = draftFolder
            local guide = marker:Clone()
            guide.Name = "Height guide"
            guide.Shape = Enum.PartType.Block
            guide.Size = Vector3.new(0.18, math.max(0.1, height - 1.6), 0.18)
            guide.Position = Vector3.new(marker.Position.X, (height + 1.6) / 2, marker.Position.Z)
            guide.Transparency = 0.35
            guide.Parent = draftFolder
        end
        local tag = Instance.new("BillboardGui")
        tag.Name = "Point number"
        tag.Size = UDim2.fromOffset(26, 26)
        tag.AlwaysOnTop = true
        tag.Parent = marker
        local number = Instance.new("TextLabel")
        number.Size = UDim2.fromScale(1, 1)
        number.BackgroundTransparency = 1
        number.Font = Enum.Font.GothamBold
        number.TextSize = 20
        number.TextColor3 = navy
        number.Text = tostring(index)
        number.Parent = tag
    end
    refreshSelections()
end

local function selectDraftPoint(index)
    selectedDraftPoint = #slideDraft > 0 and ((index - 1) % #slideDraft + 1) or nil
    refreshDraftVisuals()
end

previousPointButton.MouseButton1Click:Connect(function()
    selectDraftPoint((selectedDraftPoint or 2) - 1)
end)
nextPointButton.MouseButton1Click:Connect(function()
    selectDraftPoint((selectedDraftPoint or 0) + 1)
end)
local function adjustSelectedHeight(direction, coarse)
    if selectedDraftPoint and SlideTrack.adjustHeight(slideDraft, selectedDraftPoint,
        direction, Config.CellSize, Config.SlideCurveSteps, Config, Config, coarse) then
        refreshDraftVisuals()
    end
end
raiseButton.MouseButton1Click:Connect(function() pushSlideUndo(); adjustSelectedHeight(1, false) end)
lowerButton.MouseButton1Click:Connect(function() pushSlideUndo(); adjustSelectedHeight(-1, false) end)
coarseRaiseButton.MouseButton1Click:Connect(function() pushSlideUndo(); adjustSelectedHeight(1, true) end)
coarseLowerButton.MouseButton1Click:Connect(function() pushSlideUndo(); adjustSelectedHeight(-1, true) end)
bankLeftButton.MouseButton1Click:Connect(function()
    if selectedDraftPoint and SlideTrack.adjustBank(slideDraft, selectedDraftPoint, -1) then
        pushSlideUndo()
        refreshDraftVisuals()
    end
end)
bankRightButton.MouseButton1Click:Connect(function()
    if selectedDraftPoint and SlideTrack.adjustBank(slideDraft, selectedDraftPoint, 1) then
        pushSlideUndo()
        refreshDraftVisuals()
    end
end)
insertPointButton.MouseButton1Click:Connect(function()
    if not selectedDraftPoint or #slideDraft >= maxSlidePointsClient then
        return
    end
    if selectedDraftPoint >= #slideDraft then
        return
    end
    pushSlideUndo()
    local a = slideDraft[selectedDraftPoint]
    local b = slideDraft[selectedDraftPoint + 1]
    table.insert(slideDraft, selectedDraftPoint + 1, {
        x = math.floor((a.x + b.x) / 2 + 0.5),
        z = math.floor((a.z + b.z) / 2 + 0.5),
        height = ((a.height or 24) + (b.height or 12)) / 2,
        bank = ((a.bank or 0) + (b.bank or 0)) / 2,
    })
    selectedDraftPoint += 1
    refreshDraftVisuals()
end)
deletePointButton.MouseButton1Click:Connect(function()
    if not selectedDraftPoint or #slideDraft <= Config.MinSlidePoints or selectedDraftPoint == #slideDraft then
        return
    end
    pushSlideUndo()
    table.remove(slideDraft, selectedDraftPoint)
    selectedDraftPoint = math.min(selectedDraftPoint, #slideDraft)
    refreshDraftVisuals()
end)
undoDraftButton.MouseButton1Click:Connect(function()
    local previous = slideUndoStack[#slideUndoStack]
    if not previous then
        return
    end
    slideUndoStack[#slideUndoStack] = nil
    slideDraft = cloneDraft(previous)
    refreshDraftVisuals()
end)
profileOpenButton.MouseButton1Click:Connect(function() selectedProfile = "open"; refreshSelections() end)
profileTubeButton.MouseButton1Click:Connect(function()
    if profileUnlocksClient.tube then selectedProfile = "tube"; refreshSelections() end
end)
profileGlassButton.MouseButton1Click:Connect(function()
    if profileUnlocksClient.glass then selectedProfile = "glass"; refreshSelections() end
end)

local function refreshPanels()
    game:GetService("ProximityPromptService").Enabled = not showcaseTour and not buildMode and not rideActive
    tourTitle.Visible = showcaseTour
    tourControls.Visible = showcaseTour
    returnTourButton.Visible = showcaseMode and not showcaseTour and not rideActive
    top.Visible = not showcaseTour
    bottom.Visible = not showcaseTour
    goalStrip.Visible = not showcaseTour and buildMode
    if showcaseTour or not buildMode then
        left.Visible = false
        right.Visible = false
        future.Visible = false
        upgradesPanel.Visible = false
        socialPanel.Visible = false
        rebirthStrip.Visible = false
        toolsToggle.Visible = false
        catalogToggle.Visible = false
        upgradesToggle.Visible = false
        socialToggle.Visible = false
        shopToggle.Visible = false
        cameraBar.Visible = false
        helpPanel.Visible = false
        return
    end
    toolsToggle.Visible = true
    catalogToggle.Visible = true
    upgradesToggle.Visible = true
    socialToggle.Visible = not showcaseMode
    shopToggle.Visible = not showcaseMode
    cameraBar.Visible = true
    helpPanel.Visible = helpOpen
    if mobileLayout then
        left.Visible = menuOpen and not helpOpen and not upgradesOpen
        right.Visible = not helpOpen and not menuOpen and not catalogOpen and not upgradesOpen
            and (currentTool == "Slide" or currentTool == "Recolor" or currentTool == "LazyRiver")
        future.Visible = catalogOpen and not helpOpen and not upgradesOpen
        upgradesPanel.Visible = upgradesOpen and not helpOpen
        socialPanel.Visible = socialOpen and not helpOpen and not upgradesOpen
    else
        left.Visible = menuOpen and not upgradesOpen and not socialOpen
        right.Visible = not catalogOpen and not upgradesOpen and not socialOpen
            and (currentTool == "Slide" or currentTool == "Recolor" or currentTool == "LazyRiver")
        future.Visible = catalogOpen and not upgradesOpen and not socialOpen
        upgradesPanel.Visible = upgradesOpen
        socialPanel.Visible = socialOpen
    end
    refreshRebirthStrip()
end

local function setHelpOpen(value)
    helpOpen = value
    helpButton.Text = value and "HIDE HELP" or "HELP"
    refreshPanels()
end

local function applyLayout()
    local compact = camera.ViewportSize.X < 800
    mobileLayout = compact
    if firstLayout then
        menuOpen = not compact
        firstLayout = false
    end
    if compact then
        toolsToggle.Position = UDim2.fromOffset(10, 92)
        catalogToggle.Position = UDim2.new(1, -108, 0, 92)
        cameraBar.Size = UDim2.new(1, -20, 0, 78)
        cameraBar.Position = UDim2.fromOffset(10, 136)
        centerButton.Size = UDim2.fromOffset(90, 30)
        helpButton.Position = UDim2.fromOffset(198, 7)
        helpButton.Size = UDim2.fromOffset(102, 30)
        helpPanel.Size = UDim2.new(1, -20, 0, 230)
        helpPanel.Position = UDim2.fromOffset(10, 222)
        title.TextSize = 20
        subtitle.Visible = false
        cashLabel.Position = UDim2.fromOffset(142, 17)
        cashLabel.Size = UDim2.fromOffset(90, 29)
        cashLabel.TextSize = 17
        riderLabel.Visible = false
        levelLabel.Visible = false
        appealLabel.Visible = false
        saveLabel.Visible = false
        viewButton.Position = UDim2.new(1, -102, 0, 16)
        viewButton.Size = UDim2.fromOffset(90, 42)
        viewButton.TextSize = 12
        left.Size = UDim2.new(1, -20, 0, 302)
        left.Position = UDim2.fromOffset(10, 222)
        right.Size = UDim2.new(1, -20, 0, 214)
        right.Position = UDim2.new(0, 10, 1, -348)
        draftLabel.Size = UDim2.new(1, -155, 0, 41)
        draftLabel.Position = UDim2.fromOffset(13, 27)
        draftLabel.TextSize = 11
        right:FindFirstChild("Color heading").Visible = false
        for index, button in colorButtons do
            button.Size = UDim2.fromOffset(26, 26)
            button.Position = UDim2.fromOffset(13 + (index - 1) * 31, 77)
        end
        finishButton.Size = UDim2.fromOffset(122, 40)
        finishButton.Position = UDim2.new(1, -134, 0, 58)
        finishButton.TextSize = 12
        undoButton.Size = UDim2.fromOffset(122, 34)
        undoButton.Position = UDim2.new(1, -134, 0, 17)
        undoButton.TextSize = 11
        pointLabel.Position = UDim2.fromOffset(13, 109)
        pointLabel.Size = UDim2.new(1, -26, 0, 40)
        pointLabel.TextSize = 11
        previousPointButton.Position = UDim2.fromOffset(13, 153)
        previousPointButton.Size = UDim2.new(0.5, -18, 0, 24)
        nextPointButton.Position = UDim2.new(0.5, 4, 0, 153)
        nextPointButton.Size = UDim2.new(0.5, -18, 0, 24)
        raiseButton.Position = UDim2.fromOffset(13, 181)
        raiseButton.Size = UDim2.new(0.5, -18, 0, 28)
        lowerButton.Position = UDim2.new(0.5, 4, 0, 181)
        lowerButton.Size = UDim2.new(0.5, -18, 0, 28)
        future.Size = UDim2.new(1, -20, 0, 176)
        future.Position = UDim2.new(0, 10, 1, -318)
        bottom.Size = UDim2.new(1, -20, 0, 116)
        bottom.Position = UDim2.new(0, 10, 1, -124)
        statusLabel.Size = UDim2.new(1, -32, 0, 34)
        statusLabel.TextSize = 12
        hintLabel.Size = UDim2.new(1, -32, 0, 24)
        hintLabel.Position = UDim2.fromOffset(16, 37)
        hintLabel.TextSize = 10
        openButton.Size = UDim2.new(0.5, -20, 0, 42)
        openButton.Position = UDim2.new(0.5, 4, 0, 67)
        openButton.TextSize = 12
        testRideButton.Size = UDim2.new(0.5, -20, 0, 42)
        testRideButton.Position = UDim2.fromOffset(12, 67)
        testRideButton.TextSize = 12
        toast.Position = UDim2.new(0.5, -170, 0, 89)
    else
        toolsToggle.Position = UDim2.fromOffset(12, 102)
        catalogToggle.Position = UDim2.new(1, -110, 0, 102)
        cameraBar.Size = UDim2.fromOffset(354, 78)
        cameraBar.Position = UDim2.new(0.5, -177, 0, 102)
        centerButton.Size = UDim2.fromOffset(100, 30)
        helpButton.Position = UDim2.fromOffset(208, 7)
        helpButton.Size = UDim2.fromOffset(136, 30)
        helpPanel.Size = UDim2.fromOffset(354, 240)
        helpPanel.Position = UDim2.new(0.5, -177, 0, 188)
        title.TextSize = 25
        subtitle.Visible = true
        cashLabel.Position = UDim2.new(1, -333, 0, 14)
        cashLabel.Size = UDim2.fromOffset(130, 29)
        cashLabel.TextSize = 20
        riderLabel.Visible = true
        levelLabel.Visible = true
        appealLabel.Visible = true
        saveLabel.Visible = true
        viewButton.Position = UDim2.new(1, -134, 0, 16)
        viewButton.Size = UDim2.fromOffset(112, 45)
        viewButton.TextSize = 15
        left.Size = UDim2.fromOffset(222, 360)
        left.Position = UDim2.fromOffset(12, 148)
        right.Size = UDim2.fromOffset(214, 442)
        right.Position = UDim2.new(1, -226, 0, 148)
        draftLabel.Size = UDim2.new(1, -26, 0, 60)
        draftLabel.Position = UDim2.fromOffset(14, 40)
        draftLabel.TextSize = 13
        right:FindFirstChild("Color heading").Visible = true
        for index, button in colorButtons do
            button.Size = UDim2.fromOffset(30, 30)
            button.Position = UDim2.fromOffset(14 + (index - 1) * 38, 130)
        end
        finishButton.Size = UDim2.new(1, -28, 0, 42)
        finishButton.Position = UDim2.fromOffset(14, 174)
        finishButton.TextSize = 15
        undoButton.Size = UDim2.new(1, -28, 0, 40)
        undoButton.Position = UDim2.fromOffset(14, 226)
        undoButton.TextSize = 15
        pointLabel.Position = UDim2.fromOffset(14, 274)
        pointLabel.Size = UDim2.new(1, -28, 0, 44)
        pointLabel.TextSize = 12
        previousPointButton.Position = UDim2.fromOffset(14, 322)
        previousPointButton.Size = UDim2.new(0.5, -18, 0, 30)
        nextPointButton.Position = UDim2.new(0.5, 4, 0, 322)
        nextPointButton.Size = UDim2.new(0.5, -18, 0, 30)
        raiseButton.Position = UDim2.fromOffset(14, 358)
        raiseButton.Size = UDim2.new(1, -28, 0, 34)
        lowerButton.Position = UDim2.fromOffset(14, 398)
        lowerButton.Size = UDim2.new(1, -28, 0, 34)
        future.Size = UDim2.fromOffset(214, 176)
        future.Position = UDim2.new(1, -226, 0, 148)
        bottom.Size = UDim2.new(1, -24, 0, 76)
        bottom.Position = UDim2.new(0, 12, 1, -88)
        statusLabel.Size = UDim2.new(1, -370, 0, 28)
        statusLabel.TextSize = 15
        hintLabel.Size = UDim2.new(1, -370, 0, 24)
        hintLabel.Position = UDim2.fromOffset(16, 42)
        hintLabel.TextSize = 12
        openButton.Size = UDim2.fromOffset(188, 48)
        openButton.Position = UDim2.new(1, -204, 0, 14)
        openButton.TextSize = 15
        testRideButton.Size = UDim2.fromOffset(132, 48)
        testRideButton.Position = UDim2.new(1, -346, 0, 14)
        testRideButton.TextSize = 15
        toast.Position = UDim2.new(0.5, -170, 0, 98)
    end
    refreshPanels()
    refreshSelections()
end

local function setBuildMode(value)
    if rideActive then
        return
    end
    buildMode = value
    draggingMap = false
    draggingSlidePoint = nil
    clearStroke()
    refreshPanels()
    ghost.Transparency = value and 0.46 or 1
    draftFolder.Parent = value and not showcaseTour and workspace or nil
    viewButton.Text = value and "EXPLORE" or "BUILD"
    if not value then
        hintLabel.Text = "Explore: WASD to walk, mouse to look. Click BUILD to return to your blueprint."
        camera.CameraType = Enum.CameraType.Custom
        if player.Character then
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                camera.CameraSubject = humanoid
            end
        end
    else
        refreshHint()
    end
end

tourEditButton.MouseButton1Click:Connect(function()
    showcaseTour = false
    currentTool = "EditSlide"
    menuOpen = false
    setBuildMode(true)
    refreshSelections()
end)
tourExploreButton.MouseButton1Click:Connect(function()
    showcaseTour = false
    setBuildMode(false)
end)
tourRideButton.MouseButton1Click:Connect(function()
    showcaseTour = false
    setBuildMode(false)
    actions:FireServer({ type = "TestRide" })
end)
returnTourButton.MouseButton1Click:Connect(function()
    if rideActive then return end
    showcaseTour = true
    setBuildMode(true)
end)

toolsToggle.MouseButton1Click:Connect(function()
    if mobileLayout and helpOpen then
        menuOpen = true
        setHelpOpen(false)
    else
        menuOpen = not menuOpen
    end
    catalogOpen = false
    refreshPanels()
end)

catalogToggle.MouseButton1Click:Connect(function()
    catalogOpen = not catalogOpen
    upgradesOpen = false
    menuOpen = false
    if mobileLayout then
        setHelpOpen(false)
    end
    refreshPanels()
end)

upgradesToggle.MouseButton1Click:Connect(function()
    upgradesOpen = not upgradesOpen
    catalogOpen = false
    socialOpen = false
    menuOpen = false
    if mobileLayout then
        setHelpOpen(false)
    end
    refreshPanels()
end)

socialToggle.MouseButton1Click:Connect(function()
    socialOpen = not socialOpen
    catalogOpen = false
    upgradesOpen = false
    menuOpen = false
    if mobileLayout then
        setHelpOpen(false)
    end
    refreshPanels()
end)

rebirthButton.MouseButton1Click:Connect(function()
    if canRebirthDisplay then
        actions:FireServer({ type = "Rebirth" })
    else
        note("Reach Park Level 10 to rebirth.")
    end
end)

returnHomeButton.MouseButton1Click:Connect(function()
    actions:FireServer({ type = "ReturnHome" })
end)

helpButton.MouseButton1Click:Connect(function()
    setHelpOpen(not helpOpen)
end)

zoomOutButton.MouseButton1Click:Connect(function()
    viewZoom = BuildCamera.zoom(viewZoom, -1)
end)
zoomInButton.MouseButton1Click:Connect(function()
    viewZoom = BuildCamera.zoom(viewZoom, 1)
end)
centerButton.MouseButton1Click:Connect(function()
    viewX, viewZ, viewZoom = BuildCamera.reset()
end)

local function panView(deltaX, deltaY)
    viewX, viewZ = BuildCamera.panPixels(viewX, viewZ, deltaX, deltaY, viewZoom,
        camera.ViewportSize.Y, camera.FieldOfView, Config.MaxCell * Config.CellSize)
end
panLeftButton.MouseButton1Click:Connect(function() panView(110, 0) end)
panUpButton.MouseButton1Click:Connect(function() panView(0, 110) end)
panDownButton.MouseButton1Click:Connect(function() panView(0, -110) end)
panRightButton.MouseButton1Click:Connect(function() panView(-110, 0) end)

for tool, button in placeButtons do
    button.MouseButton1Click:Connect(function()
        if tool == "Slide" or tool == "EditSlide" then
            selectedSlideId = nil
            selectedDraftPoint = nil
            table.clear(slideDraft)
            refreshDraftVisuals()
        end
        if tool == "LazyRiver" then
            table.clear(riverDraft)
            refreshDraftVisuals()
        end
        currentTool = tool
        refreshHint()
        if mobileLayout then
            menuOpen = false
            catalogOpen = false
        end
        refreshPanels()
        refreshSelections()
    end)
end

for index, button in colorButtons do
    button.MouseButton1Click:Connect(function()
        selectedColor = index
        refreshDraftVisuals()
    end)
end

finishButton.MouseButton1Click:Connect(function()
    if currentTool == "LazyRiver" then
        if #riverDraft < Config.LazyRiver.MinPoints then
            note("Add at least four river points.")
            return
        end
        actions:FireServer({ type = "AddRiver", points = riverDraft, color = selectedColor })
        return
    end
    if #slideDraft < Config.MinSlidePoints then
        note("Add at least three slide points.")
        return
    end
    if selectedSlideId then
        actions:FireServer({ type = "UpdateSlide", slideId = selectedSlideId,
            points = slideDraft, color = selectedColor, profile = selectedProfile })
    else
        actions:FireServer({ type = "AddSlide", points = slideDraft, color = selectedColor, profile = selectedProfile })
    end
end)

undoButton.MouseButton1Click:Connect(function()
    table.remove(slideDraft)
    if #slideDraft > 1 then
        slideDraft[#slideDraft].height = nil
    end
    selectedDraftPoint = #slideDraft > 0 and math.min(selectedDraftPoint or 1, #slideDraft) or nil
    refreshDraftVisuals()
end)

viewButton.MouseButton1Click:Connect(function()
    setBuildMode(not buildMode)
end)

openButton.MouseButton1Click:Connect(function()
    if hasEntrance then
        actions:FireServer({ type = "Open", value = not parkOpen })
    else
        actions:FireServer({ type = "QuickEntrance" })
    end
end)

testRideButton.MouseButton1Click:Connect(function()
    if rideActive then
        return
    end
    setBuildMode(false)
    actions:FireServer({ type = "TestRide" })
end)

local function cellAt(screenPosition)
    if not originX then
        return nil, nil
    end
    local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
    if math.abs(ray.Direction.Y) < 0.0001 then
        return nil, nil
    end
    local distance = (0.2 - ray.Origin.Y) / ray.Direction.Y
    if distance <= 0 then
        return nil, nil
    end
    local hit = ray.Origin + ray.Direction * distance
    local x = math.floor((hit.X - originX) / Config.CellSize + 0.5)
    local z = math.floor(hit.Z / Config.CellSize + 0.5)
    if x < Config.MinCell or x > Config.MaxCell or z < Config.MinCell or z > Config.MaxCell then
        return nil, nil
    end
    return x, z
end

local function addStrokeAt(screenPosition)
    if not strokeCells then
        return
    end
    local x, z = cellAt(screenPosition)
    if not x then
        return
    end
    local last = strokeCells[#strokeCells]
    local segment = last and Grid.lineCells(last.x, last.z, x, z) or { { x = x, z = z } }
    for index = last and 2 or 1, #segment do
        if #strokeCells >= 128 then
            return
        end
        local cell = segment[index]
        table.insert(strokeCells, cell)
        local key = Grid.key(cell.x, cell.z)
        if not strokeKeys[key] then
            strokeKeys[key] = true
            local marker = Instance.new("Part")
            marker.Name = "Drag preview"
            marker.Size = Vector3.new(Config.CellSize - 0.2, 0.28, Config.CellSize - 0.2)
            marker.Position = Vector3.new(originX + cell.x * Config.CellSize, 0.42,
                cell.z * Config.CellSize)
            marker.Anchored = true
            marker.CanCollide = false
            marker.CanTouch = false
            marker.CanQuery = false
            marker.Transparency = 0.42
            marker.Material = Enum.Material.Neon
            marker.Color = currentTool == "Path" and aqua or gold
            marker.Parent = strokeFolder
        end
    end
end

local function finishStroke()
    if not strokeCells then
        return
    end
    local cells = strokeCells
    clearStroke()
    if #cells > 0 then
        actions:FireServer({ type = "PlaceStroke", kind = currentTool, cells = cells })
    end
end

local function riverIdAt(screenPosition)
    local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
    local parameters = RaycastParams.new()
    parameters.FilterType = Enum.RaycastFilterType.Exclude
    parameters.FilterDescendantsInstances = { ghost, draftFolder }
    local result = workspace:Raycast(ray.Origin, ray.Direction * 500, parameters)
    local item = result and result.Instance
    while item and item ~= workspace do
        local id = item:GetAttribute("RiverId")
        if id then
            return id
        end
        item = item.Parent
    end
    return nil
end

local function slideIdAt(screenPosition)
    local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
    local parameters = RaycastParams.new()
    parameters.FilterType = Enum.RaycastFilterType.Exclude
    parameters.FilterDescendantsInstances = { ghost, draftFolder }
    local result = workspace:Raycast(ray.Origin, ray.Direction * 500, parameters)
    local item = result and result.Instance
    while item and item ~= workspace do
        local id = item:GetAttribute("SlideId")
        if id then
            return id
        end
        item = item.Parent
    end
    return nil
end

local function draftPointAt(screenPosition)
    if not originX or currentTool ~= "Slide" then
        return nil
    end
    local nearest, nearestDistance = nil, 24
    for index, node in slideDraft do
        local projected, visible = camera:WorldToViewportPoint(Vector3.new(
            originX + node.x * Config.CellSize, 1.6, node.z * Config.CellSize))
        if visible then
            local distance = (Vector2.new(projected.X, projected.Y) - screenPosition).Magnitude
            if distance < nearestDistance then
                nearest, nearestDistance = index, distance
            end
        end
    end
    return nearest
end

local function moveDraftPoint(screenPosition)
    if not draggingSlidePoint then
        return
    end
    local x, z = cellAt(screenPosition)
    if x and SlideTrack.canMove(slideDraft, draggingSlidePoint, x, z, Config, Config) then
        local node = slideDraft[draggingSlidePoint]
        if node.x ~= x or node.z ~= z then
            node.x, node.z = x, z
            refreshDraftVisuals()
        end
    end
end

local function selectSlide(id)
    for _, slide in slideDetails do
        if slide.id == id then
            selectedSlideId = id
            selectedColor = slide.color
            selectedProfile = slide.profile or "open"
            slideDraft = {}
            table.clear(slideUndoStack)
            for _, node in slide.points do
                table.insert(slideDraft, { x = node.x, z = node.z, height = node.height, bank = node.bank })
            end
            selectedDraftPoint = 1
            currentTool = "Slide"
            if mobileLayout then
                menuOpen = false
                catalogOpen = false
                setHelpOpen(false)
            end
            refreshPanels()
            refreshHint()
            refreshDraftVisuals()
            note("Slide selected. Drag its numbered points, then save.")
            return
        end
    end
    note("That slide is no longer available.")
end

local function placeAt(screenPosition)
    if showcaseTour or not buildMode or not originX then
        return
    end
    local x, z = cellAt(screenPosition)
    if currentTool == "EditSlide" then
        local id = slideIdAt(screenPosition)
        if id then
            selectSlide(id)
        else
            note("Click a built slide to edit it.")
        end
        return
    end
    if currentTool == "Recolor" or currentTool == "Erase" then
        local id = slideIdAt(screenPosition)
        if id then
            actions:FireServer({
                type = currentTool == "Recolor" and "Recolor" or "Erase",
                slideId = id,
                color = selectedColor,
            })
            return
        end
        local riverId = riverIdAt(screenPosition)
        if riverId and currentTool == "Erase" then
            actions:FireServer({ type = "Erase", riverId = riverId })
            return
        end
    end
    if not x then
        note("Tap a tile inside your park.")
        return
    end
    x, z = Grid.placementCell(currentTool, x, z, Config)
    if currentTool == "LazyRiver" then
        if #riverDraft >= Config.LazyRiver.MaxPoints then
            note("Ten points is the river limit.")
            return
        end
        if #riverDraft > 0 then
            local last = riverDraft[#riverDraft]
            local spacing = math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
            if spacing < Config.LazyRiver.MinSpacing or spacing > Config.LazyRiver.MaxSpacing then
                note("Place each point 2–8 tiles from the previous one.")
                return
            end
        end
        for _, node in riverDraft do
            if node.x == x and node.z == z then
                note("That tile is already in this river.")
                return
            end
        end
        table.insert(riverDraft, { x = x, z = z })
        refreshDraftVisuals()
    elseif currentTool == "Slide" then
        if #slideDraft >= maxSlidePointsClient then
            note("Point limit reached for your park level.")
            return
        end
        pushSlideUndo()
        if #slideDraft > 0 then
            local last = slideDraft[#slideDraft]
            local spacing = math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
            if spacing < 2 or spacing > 8 then
                note("Place each point 2–8 tiles from the previous one.")
                return
            end
        end
        for _, node in slideDraft do
            if node.x == x and node.z == z then
                note("That point is already in this slide.")
                return
            end
        end
        table.insert(slideDraft, { x = x, z = z })
        selectedDraftPoint = selectedDraftPoint or 1
        refreshDraftVisuals()
    elseif currentTool == "Erase" then
        actions:FireServer({ type = "Erase", x = x, z = z })
    elseif currentTool == "Recolor" then
        note("Tap an existing slide to recolor it.")
    else
        actions:FireServer({ type = "Place", kind = currentTool, x = x, z = z })
    end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if showcaseTour or not buildMode or processed then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        draggingMap = true
        return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end
    local position = UserInputService:GetMouseLocation()
    if currentTool == "Path" or currentTool == "Queue" then
        strokeCells = {}
        strokeKeys = {}
        addStrokeAt(position)
    elseif currentTool == "Slide" and draftPointAt(position) then
        draggingSlidePoint = draftPointAt(position)
        selectDraftPoint(draggingSlidePoint)
    else
        placeAt(position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        draggingMap = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and strokeCells then
        addStrokeAt(UserInputService:GetMouseLocation())
        finishStroke()
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and draggingSlidePoint then
        moveDraftPoint(UserInputService:GetMouseLocation())
        draggingSlidePoint = nil
    end
end)

UserInputService.InputChanged:Connect(function(input, processed)
    if not buildMode then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseMovement and draggingMap then
        panView(input.Delta.X, input.Delta.Y)
    elseif input.UserInputType == Enum.UserInputType.MouseMovement and draggingSlidePoint then
        moveDraftPoint(UserInputService:GetMouseLocation())
    elseif input.UserInputType == Enum.UserInputType.MouseMovement and strokeCells then
        addStrokeAt(UserInputService:GetMouseLocation())
    elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
        viewZoom = BuildCamera.zoom(viewZoom, input.Position.Z)
    end
end)

UserInputService.TouchTapInWorld:Connect(function(position, processed)
    if not processed and buildMode then
        local index = draftPointAt(position)
        if index then
            selectDraftPoint(index)
        else
            placeAt(position)
        end
    end
end)

updates.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then
        return
    end
    cashLabel.Text = "$" .. tostring(state.cash or 0)
    riderLabel.Text = tostring(state.riders or 0) .. " riders"
    parkLevelDisplay = state.parkLevel or 1
    appealDisplay = state.appeal or 0
    if (state.xpForNext or 0) > 0 then
        levelLabel.Text = string.format("Lv %d · %d/%d XP", parkLevelDisplay, state.xpIntoLevel or 0, state.xpForNext)
    else
        levelLabel.Text = "Lv " .. parkLevelDisplay .. " · MAX"
    end
    appealLabel.Text = "Appeal " .. tostring(appealDisplay)
    if type(state.buildUnlocks) == "table" then
        buildUnlocks.Snack = state.buildUnlocks.Snack == true
        buildUnlocks.Palm = state.buildUnlocks.Palm == true
        refreshBuildLocks()
    end
    if showcaseTour then
        refreshGoal(nil)
    else
        refreshGoal(state.goal, state.xpIntoLevel, state.xpForNext)
    end
    refreshUpgradeList(state.upgrades)
    refreshCatalog(state.catalog)
    refreshVisitList(state.parkDirectory)
    incomeMultiplierDisplay = state.incomeMultiplier or 1
    rebirthCountDisplay = state.rebirths or 0
    canRebirthDisplay = state.canRebirth == true
    refreshRebirthStrip()
    tourStats.Text = "WATAPAK · " .. tostring(state.slides or 0) .. " slides · " .. tostring(state.riders or 0) .. " rides completed · gates " .. (state.open and "open" or "closed")
    parkOpen = state.open == true
    hasEntrance = state.hasEntrance == true
    slideDetails = state.slideDetails or {}
    refreshSelections()
    testRideButton.Visible = (state.slides or 0) > 0
    if hasEntrance and currentTool == "Entrance" then
        currentTool = "Path"
        refreshSelections()
    end
    openButton.Text = not hasEntrance and "PLACE ENTRANCE" or parkOpen and "CLOSE GATES" or "OPEN GATES"
    openButton.BackgroundColor3 = (parkOpen or not hasEntrance) and aqua or gold
    refreshHint()
    statusLabel.Text = state.status or "Build your park."
    if state.message then
        note(state.message)
    end
    if state.clearDraft then
        table.clear(slideDraft)
        table.clear(riverDraft)
        selectedSlideId = nil
        selectedDraftPoint = nil
        refreshDraftVisuals()
    end
    if type(state.buildUnlocks) == "table" then
        buildUnlocks.LazyRiver = state.buildUnlocks.LazyRiver == true
        refreshBuildLocks()
    end
    if state.maxSlidePoints then
        maxSlidePointsClient = state.maxSlidePoints
    end
    if type(state.profileUnlocks) == "table" then
        profileUnlocksClient = state.profileUnlocks
        refreshProfileButtons()
    end
end)

rideCamera.OnClientEvent:Connect(function(action, direction)
    if action == "Start" then
        setBuildMode(false)
        rideActive = true
        refreshPanels()
        rideDirection = direction
        camera.CameraType = Enum.CameraType.Scriptable
        hintLabel.Text = "Test ride: the camera follows every turn. You can build again when it ends."
    elseif action == "Segment" and rideActive then
        rideDirection = direction
    elseif action == "Stop" then
        rideActive = false
        camera.CameraType = Enum.CameraType.Custom
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            camera.CameraSubject = humanoid
        end
        if showcaseMode then
            showcaseTour = true
            setBuildMode(true)
        end
        refreshPanels()
        refreshHint()
    end
end)

local function syncOrigin()
    if player:GetAttribute("ParkReady") then
        originX = player:GetAttribute("PlotOriginX")
        actions:FireServer({ type = "RequestState" })
    end
end
player:GetAttributeChangedSignal("ParkReady"):Connect(syncOrigin)
local function syncSaveAvailability()
    saveLabel.Text = showcaseMode and "SHOWCASE · session only" or player:GetAttribute("SaveAvailable") == false and "SESSION ONLY · not saved" or ""
end
player:GetAttributeChangedSignal("SaveAvailable"):Connect(syncSaveAvailability)
syncSaveAvailability()
syncOrigin()
refreshSelections()
refreshHint()
setBuildMode(true)
applyLayout()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)

RunService.RenderStepped:Connect(function(deltaTime)
    if rideActive then
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root then
            camera.CameraType = Enum.CameraType.Scriptable
            local flat = Vector3.new(rideDirection.X, 0, rideDirection.Z)
            if flat.Magnitude < 0.001 then
                flat = Vector3.new(0, 0, -1)
            end
            flat = flat.Unit
            local focus = root.Position + Vector3.new(0, 1.5, 0)
            local desired = CFrame.lookAt(focus - flat * 11 + Vector3.new(0, 5, 0),
                focus + flat * 5)
            camera.CFrame = camera.CFrame:Lerp(desired, math.min(1, deltaTime * 7))
        end
        return
    end
    if showcaseTour and originX then
        tourAngle += deltaTime * 0.035
        camera.CameraType = Enum.CameraType.Scriptable
        local focus = Vector3.new(originX, 5, -4)
        local framing = math.max(1, 1.2 * camera.ViewportSize.Y / math.max(1, camera.ViewportSize.X))
        camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.sin(tourAngle) * 185, 145, math.cos(tourAngle) * 185) * framing, focus)
        ghost.Transparency = 1
        return
    end
    if not buildMode or not originX then
        return
    end
    camera.CameraType = Enum.CameraType.Scriptable
    local focus = Vector3.new(originX + viewX, 0, viewZ)
    camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, BuildCamera.BaseHeight * viewZoom,
        BuildCamera.BaseDepth * viewZoom), focus)
    if currentTool == "Recolor" or currentTool == "EditSlide" then
        ghost.Transparency = 1
        return
    end
    local position = UserInputService:GetMouseLocation()
    local x, z = cellAt(position)
    if not x then
        ghost.Transparency = 1
        return
    end
    x, z = Grid.placementCell(currentTool, x, z, Config)
    ghost.Position = Vector3.new(originX + x * Config.CellSize, 0.35, z * Config.CellSize)
    ghost.Color = (currentTool == "Slide" or currentTool == "LazyRiver") and Config.Palette[selectedColor].color
        or currentTool == "Entrance" and aqua
        or currentTool == "Erase" and Color3.fromRGB(255, 108, 108)
        or gold
    ghost.Transparency = 0.46
end)
