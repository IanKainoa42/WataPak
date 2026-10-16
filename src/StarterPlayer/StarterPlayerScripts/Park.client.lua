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
local remotes = ReplicatedStorage:WaitForChild("WataPakRemotes")
local actions = remotes:WaitForChild("Actions")
local updates = remotes:WaitForChild("Updates")

local navy = Color3.fromRGB(15, 36, 52)
local panelColor = Color3.fromRGB(24, 57, 73)
local aqua = Color3.fromRGB(42, 214, 226)
local pale = Color3.fromRGB(222, 250, 249)
local gold = Color3.fromRGB(255, 207, 101)
local dim = Color3.fromRGB(151, 186, 194)

local buildMode = true
local currentTool = "Entrance"
local selectedColor = 1
local slideDraft = {}
local originX = nil
local parkOpen = false
local hasEntrance = false
local mobileLayout = false
local menuOpen = true
local catalogOpen = false
local helpOpen = true
local draggingMap = false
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
local saveLabel = makeLabel(top, "Save", "", UDim2.fromOffset(160, 18), UDim2.new(1, -503, 0, 46), 11, gold)
saveLabel.TextXAlignment = Enum.TextXAlignment.Right
local viewButton = makeButton(top, "Mode", "EXPLORE", UDim2.fromOffset(112, 45), UDim2.new(1, -134, 0, 16), aqua)
viewButton.TextColor3 = navy
local toolsToggle = makeButton(gui, "Tools toggle", "TOOLS", UDim2.fromOffset(98, 38), UDim2.fromOffset(10, 87), navy)
local catalogToggle = makeButton(gui, "Catalog toggle", "FUTURE", UDim2.fromOffset(98, 38), UDim2.new(1, -108, 0, 87), navy)
toolsToggle.Visible = false
catalogToggle.Visible = false

local left = makeFrame(gui, "Build menu", UDim2.fromOffset(222, 410), UDim2.fromOffset(12, 102), navy)
makeLabel(left, "Heading", "BUILD YOUR PARK", UDim2.fromOffset(196, 30), UDim2.fromOffset(14, 11), 15, aqua).Font = Enum.Font.GothamBold
local buildList = Instance.new("ScrollingFrame")
buildList.Name = "Tools"
buildList.Size = UDim2.new(1, -20, 1, -58)
buildList.Position = UDim2.fromOffset(10, 48)
buildList.BackgroundTransparency = 1
buildList.BorderSizePixel = 0
buildList.ScrollBarThickness = 4
buildList.CanvasSize = UDim2.fromOffset(0, 440)
buildList.Parent = left

local tools = {
    { "Entrance", "Entrance  ·  FREE" },
    { "Path", "Path  ·  $5" },
    { "Queue", "Queue  ·  $8" },
    { "Slide", "Custom slide  ·  $180+" },
    { "Snack", "Snack bar  ·  $80" },
    { "Palm", "Palm tree  ·  $20" },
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

local right = makeFrame(gui, "Slide Lab", UDim2.fromOffset(214, 282), UDim2.new(1, -226, 0, 102), navy)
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

local future = makeFrame(gui, "Future attractions", UDim2.fromOffset(214, 176), UDim2.new(1, -226, 0, 394), navy)
makeLabel(future, "Heading", "THE NEXT BIG THINGS", UDim2.fromOffset(190, 25), UDim2.fromOffset(14, 10), 13, gold).Font = Enum.Font.GothamBold
makeLabel(future, "Content", "🔒  Wave pool\n🔒  Lazy river\n🔒  Water show\n\nComing after the slide builder.",
    UDim2.new(1, -28, 1, -44), UDim2.fromOffset(14, 42), 14, dim)

local bottom = makeFrame(gui, "Status bar", UDim2.new(1, -24, 0, 76), UDim2.new(0, 12, 1, -88), navy)
local statusLabel = makeLabel(bottom, "Status", "Loading your park…", UDim2.new(1, -230, 0, 28),
    UDim2.fromOffset(16, 10), 15, pale)
local hintLabel = makeLabel(bottom, "Hint", "Build an entrance, shape a slide, and connect it with a path and queue.",
    UDim2.new(1, -230, 0, 24), UDim2.fromOffset(16, 42), 12, dim)
local openButton = makeButton(bottom, "Open gates", "OPEN GATES", UDim2.fromOffset(188, 48),
    UDim2.new(1, -204, 0, 14), gold)
openButton.TextColor3 = navy

local toast = makeLabel(gui, "Toast", "", UDim2.fromOffset(340, 32), UDim2.new(0.5, -170, 0, 98), 16, gold)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.Font = Enum.Font.GothamBold

local cameraBar = makeFrame(gui, "Camera controls", UDim2.fromOffset(354, 78), UDim2.new(0.5, -177, 0, 102), navy)
local zoomOutButton = makeButton(cameraBar, "Zoom out", "−", UDim2.fromOffset(40, 30), UDim2.fromOffset(10, 7), panelColor)
local zoomInButton = makeButton(cameraBar, "Zoom in", "+", UDim2.fromOffset(40, 30), UDim2.fromOffset(56, 7), panelColor)
local centerButton = makeButton(cameraBar, "Center view", "CENTER", UDim2.fromOffset(100, 30), UDim2.fromOffset(102, 7), panelColor)
local helpButton = makeButton(cameraBar, "Controls help", "HIDE HELP", UDim2.fromOffset(136, 30), UDim2.fromOffset(208, 7), aqua)
helpButton.TextColor3 = navy
makeLabel(cameraBar, "Pan label", "PAN", UDim2.fromOffset(60, 29), UDim2.fromOffset(12, 46), 12, dim)
local panLeftButton = makeButton(cameraBar, "Pan left", "◀", UDim2.fromOffset(40, 30), UDim2.fromOffset(80, 43), panelColor)
local panUpButton = makeButton(cameraBar, "Pan up", "▲", UDim2.fromOffset(40, 30), UDim2.fromOffset(126, 43), panelColor)
local panDownButton = makeButton(cameraBar, "Pan down", "▼", UDim2.fromOffset(40, 30), UDim2.fromOffset(172, 43), panelColor)
local panRightButton = makeButton(cameraBar, "Pan right", "▶", UDim2.fromOffset(40, 30), UDim2.fromOffset(218, 43), panelColor)

local helpPanel = makeFrame(gui, "How to move", UDim2.fromOffset(354, 126), UDim2.new(0.5, -177, 0, 188), navy)
makeLabel(helpPanel, "Controls", "BUILD  Right-drag or use arrows to move the view. Scroll or use + / − to zoom. Left-click sand to place.\n\nEXPLORE  Click EXPLORE, then use WASD to walk and the mouse to look. Click BUILD to return.",
    UDim2.new(1, -24, 1, -18), UDim2.fromOffset(12, 9), 12, pale)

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
    draftLabel.Text = #slideDraft == 0
        and "Select Custom slide, then tap 3–7 points on your plot."
        or tostring(#slideDraft) .. " point(s) placed. Add bends, then build the slide."
end

local function refreshHint()
    if not buildMode then
        hintLabel.Text = "Explore: WASD to walk, mouse to look. Click BUILD to return to your blueprint."
    elseif not hasEntrance then
        hintLabel.Text = currentTool == "Entrance"
            and "Click anywhere on the sand to choose where your entrance goes along the boardwalk."
            or "Click PLACE ENTRANCE to start, or select Entrance to choose its location."
    elseif currentTool == "Slide" then
        hintLabel.Text = "Tap 3–7 points to shape the slide. The first point is its tower."
    elseif currentTool == "Recolor" then
        hintLabel.Text = "Pick a color, then tap any part of an existing slide."
    elseif currentTool == "Erase" then
        hintLabel.Text = "Tap a tile or slide to remove it. Half its cost is refunded."
    elseif currentTool == "Entrance" then
        hintLabel.Text = "Entrance built. Use Erase if you want to move it."
    else
        hintLabel.Text = "Tap a space on your plot to place " .. string.lower(currentTool) .. "."
    end
end

local function refreshDraftVisuals()
    draftFolder:ClearAllChildren()
    for index, node in slideDraft do
        local marker = Instance.new("Part")
        marker.Name = "Slide point " .. index
        marker.Shape = Enum.PartType.Ball
        marker.Size = Vector3.new(2, 2, 2)
        marker.Position = Vector3.new(originX + node.x * Config.CellSize, 2, node.z * Config.CellSize)
        marker.Anchored = true
        marker.CanCollide = false
        marker.CanTouch = false
        marker.CanQuery = false
        marker.Color = Config.Palette[selectedColor].color
        marker.Material = Enum.Material.Neon
        marker.Parent = draftFolder
        if index > 1 then
            local previous = slideDraft[index - 1]
            local a = Vector3.new(originX + previous.x * Config.CellSize, 2, previous.z * Config.CellSize)
            local b = marker.Position
            local connector = Instance.new("Part")
            connector.Name = "Slide guide"
            connector.Size = Vector3.new(0.8, 0.3, (b - a).Magnitude)
            connector.CFrame = CFrame.lookAt((a + b) / 2, b)
            connector.Anchored = true
            connector.CanCollide = false
            connector.CanTouch = false
            connector.CanQuery = false
            connector.Color = Config.Palette[selectedColor].color
            connector.Material = Enum.Material.Neon
            connector.Parent = draftFolder
        end
    end
    refreshSelections()
end

local function refreshPanels()
    if not buildMode then
        left.Visible = false
        right.Visible = false
        future.Visible = false
        toolsToggle.Visible = false
        catalogToggle.Visible = false
        cameraBar.Visible = false
        helpPanel.Visible = false
        return
    end
    toolsToggle.Visible = true
    catalogToggle.Visible = true
    cameraBar.Visible = true
    helpPanel.Visible = helpOpen
    if mobileLayout then
        left.Visible = menuOpen and not helpOpen
        right.Visible = not helpOpen and not menuOpen and not catalogOpen
            and (currentTool == "Slide" or currentTool == "Recolor")
        future.Visible = catalogOpen and not helpOpen
    else
        left.Visible = menuOpen
        right.Visible = not catalogOpen and (currentTool == "Slide" or currentTool == "Recolor")
        future.Visible = catalogOpen
    end
end

local function setHelpOpen(value)
    helpOpen = value
    helpButton.Text = value and "HIDE HELP" or "HELP"
    refreshPanels()
end

local function applyLayout()
    local compact = camera.ViewportSize.X < 800
    mobileLayout = compact
    if compact then
        toolsToggle.Position = UDim2.fromOffset(10, 92)
        catalogToggle.Position = UDim2.new(1, -108, 0, 92)
        cameraBar.Size = UDim2.new(1, -20, 0, 78)
        cameraBar.Position = UDim2.fromOffset(10, 136)
        centerButton.Size = UDim2.fromOffset(90, 30)
        helpButton.Position = UDim2.fromOffset(198, 7)
        helpButton.Size = UDim2.fromOffset(102, 30)
        helpPanel.Size = UDim2.new(1, -20, 0, 126)
        helpPanel.Position = UDim2.fromOffset(10, 222)
        title.TextSize = 20
        subtitle.Visible = false
        cashLabel.Position = UDim2.fromOffset(142, 17)
        cashLabel.Size = UDim2.fromOffset(90, 29)
        cashLabel.TextSize = 17
        riderLabel.Visible = false
        saveLabel.Visible = false
        viewButton.Position = UDim2.new(1, -102, 0, 16)
        viewButton.Size = UDim2.fromOffset(90, 42)
        viewButton.TextSize = 12
        left.Size = UDim2.new(1, -20, 0, 210)
        left.Position = UDim2.fromOffset(10, 222)
        right.Size = UDim2.new(1, -20, 0, 112)
        right.Position = UDim2.new(0, 10, 1, -204)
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
        future.Size = UDim2.new(1, -20, 0, 176)
        future.Position = UDim2.new(0, 10, 1, -268)
        bottom.Size = UDim2.new(1, -20, 0, 82)
        bottom.Position = UDim2.new(0, 10, 1, -90)
        statusLabel.Size = UDim2.new(1, -148, 0, 38)
        statusLabel.TextSize = 12
        hintLabel.Size = UDim2.new(1, -148, 0, 25)
        hintLabel.Position = UDim2.fromOffset(16, 48)
        hintLabel.TextSize = 10
        openButton.Size = UDim2.fromOffset(126, 46)
        openButton.Position = UDim2.new(1, -138, 0, 18)
        openButton.TextSize = 12
        toast.Position = UDim2.new(0.5, -170, 0, 89)
    else
        toolsToggle.Position = UDim2.fromOffset(12, 102)
        catalogToggle.Position = UDim2.new(1, -110, 0, 102)
        cameraBar.Size = UDim2.fromOffset(354, 78)
        cameraBar.Position = UDim2.new(0.5, -177, 0, 102)
        centerButton.Size = UDim2.fromOffset(100, 30)
        helpButton.Position = UDim2.fromOffset(208, 7)
        helpButton.Size = UDim2.fromOffset(136, 30)
        helpPanel.Size = UDim2.fromOffset(354, 126)
        helpPanel.Position = UDim2.new(0.5, -177, 0, 188)
        title.TextSize = 25
        subtitle.Visible = true
        cashLabel.Position = UDim2.new(1, -333, 0, 14)
        cashLabel.Size = UDim2.fromOffset(130, 29)
        cashLabel.TextSize = 20
        riderLabel.Visible = true
        saveLabel.Visible = true
        viewButton.Position = UDim2.new(1, -134, 0, 16)
        viewButton.Size = UDim2.fromOffset(112, 45)
        viewButton.TextSize = 15
        left.Size = UDim2.fromOffset(222, 360)
        left.Position = UDim2.fromOffset(12, 148)
        right.Size = UDim2.fromOffset(214, 282)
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
        future.Size = UDim2.fromOffset(214, 176)
        future.Position = UDim2.new(1, -226, 0, 148)
        bottom.Size = UDim2.new(1, -24, 0, 76)
        bottom.Position = UDim2.new(0, 12, 1, -88)
        statusLabel.Size = UDim2.new(1, -230, 0, 28)
        statusLabel.TextSize = 15
        hintLabel.Size = UDim2.new(1, -230, 0, 24)
        hintLabel.Position = UDim2.fromOffset(16, 42)
        hintLabel.TextSize = 12
        openButton.Size = UDim2.fromOffset(188, 48)
        openButton.Position = UDim2.new(1, -204, 0, 14)
        openButton.TextSize = 15
        toast.Position = UDim2.new(0.5, -170, 0, 98)
    end
    refreshPanels()
end

local function setBuildMode(value)
    buildMode = value
    draggingMap = false
    refreshPanels()
    ghost.Transparency = value and 0.46 or 1
    draftFolder.Parent = value and workspace or nil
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
    menuOpen = false
    if mobileLayout then
        setHelpOpen(false)
    end
    refreshPanels()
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
    if #slideDraft < Config.MinSlidePoints then
        note("Add at least three slide points.")
        return
    end
    actions:FireServer({ type = "AddSlide", points = slideDraft, color = selectedColor })
end)

undoButton.MouseButton1Click:Connect(function()
    table.remove(slideDraft)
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

local function placeAt(screenPosition)
    if not buildMode or not originX then
        return
    end
    local x, z = cellAt(screenPosition)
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
    end
    if not x then
        note("Tap a tile inside your park.")
        return
    end
    x, z = Grid.placementCell(currentTool, x, z, Config)
    if currentTool == "Slide" then
        if #slideDraft >= Config.MaxSlidePoints then
            note("Seven points is the limit. Build or undo.")
            return
        end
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
    if not buildMode or processed then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        draggingMap = true
        return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end
    placeAt(Vector2.new(input.Position.X, input.Position.Y))
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        draggingMap = false
    end
end)

UserInputService.InputChanged:Connect(function(input, processed)
    if not buildMode then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseMovement and draggingMap then
        panView(input.Delta.X, input.Delta.Y)
    elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
        viewZoom = BuildCamera.zoom(viewZoom, input.Position.Z)
    end
end)

UserInputService.TouchTapInWorld:Connect(function(position, processed)
    if not processed then
        placeAt(position)
    end
end)

updates.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then
        return
    end
    cashLabel.Text = "$" .. tostring(state.cash or 0)
    riderLabel.Text = tostring(state.riders or 0) .. " riders"
    parkOpen = state.open == true
    hasEntrance = state.hasEntrance == true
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
        refreshDraftVisuals()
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
    saveLabel.Text = player:GetAttribute("SaveAvailable") == false and "SESSION ONLY · not saved" or ""
end
player:GetAttributeChangedSignal("SaveAvailable"):Connect(syncSaveAvailability)
syncSaveAvailability()
syncOrigin()
refreshSelections()
refreshHint()
setBuildMode(true)
applyLayout()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)

RunService.RenderStepped:Connect(function()
    if not buildMode or not originX then
        return
    end
    camera.CameraType = Enum.CameraType.Scriptable
    local focus = Vector3.new(originX + viewX, 0, viewZ)
    camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, BuildCamera.BaseHeight * viewZoom,
        BuildCamera.BaseDepth * viewZoom), focus)
    if currentTool == "Recolor" then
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
    ghost.Color = currentTool == "Slide" and Config.Palette[selectedColor].color
        or currentTool == "Entrance" and aqua
        or currentTool == "Erase" and Color3.fromRGB(255, 108, 108)
        or gold
    ghost.Transparency = 0.46
end)
