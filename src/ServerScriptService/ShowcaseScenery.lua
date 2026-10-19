local RunService = game:GetService("RunService")
local Scenery = {}

function Scenery.build(plot)
    local root = Instance.new("Folder")
    root.Name = "Lagoon Cove scenery"
    root.Parent = plot.model
    local ivory = Color3.fromRGB(248, 236, 207)
    local teal = Color3.fromRGB(26, 146, 156)
    local blue = Color3.fromRGB(38, 188, 218)
    local green = Color3.fromRGB(61, 153, 83)
    local function block(name, x, y, z, sx, sy, sz, color, material)
        local p = Instance.new("Part")
        p.Name = name
        p.Anchored = true
        p.Size = Vector3.new(sx, sy, sz)
        p.Position = Vector3.new(plot.originX + x, y, z)
        p.Color = color
        p.Material = material or Enum.Material.SmoothPlastic
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Parent = root
        return p
    end
    local function sign(text, x, y, z, width)
        local p = block(text, x, y, z, width, 4, 0.6, teal)
        for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
            local gui = Instance.new("SurfaceGui")
            gui.Face = face
            gui.CanvasSize = Vector2.new(800, 150)
            gui.Parent = p
            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.Text = text
            label.Font = Enum.Font.GothamBlack
            label.TextScaled = true
            label.TextColor3 = ivory
            label.Parent = gui
        end
    end
    local function palm(x, z, height)
        local trunk = block("Palm trunk", x, height / 2, z, 1, height, 1, Color3.fromRGB(143, 106, 70), Enum.Material.Wood)
        trunk.CFrame *= CFrame.Angles(0, 0, math.rad(6))
        for i = 1, 7 do
            local leaf = block("Palm frond", x, height, z, 2.1, 0.45, 9, green)
            leaf.CFrame = CFrame.new(plot.originX + x, height, z)
                * CFrame.Angles(0, i * math.pi * 2 / 7, math.rad(12)) * CFrame.new(0, 0, -3.2)
            leaf.CanCollide = false
        end
    end
    local function parasol(x, z, color)
        block("Parasol pole", x, 3, z, 0.3, 6, 0.3, ivory)
        local canopy = block("Striped parasol", x, 6, z, 0.5, 8, 8, color)
        canopy.Shape = Enum.PartType.Cylinder
        canopy.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
        for side = -1, 1, 2 do
            block("Sun lounger", x + side * 2.7, 0.8, z + 1, 2, 0.5, 5, ivory)
            local back = block("Lounger back", x + side * 2.7, 1.5, z - 1.7, 2, 0.4, 2.5, color)
            back.CFrame *= CFrame.Angles(math.rad(-30), 0, 0)
        end
    end
    block("Island sand", 0, -1.4, 0, 208, 2, 148, Color3.fromRGB(242, 219, 168), Enum.Material.Sand)
    block("Surrounding lagoon", 0, -2.2, 0, 1600, 1, 1600, Color3.fromRGB(35, 132, 162))
    block("Promenade", 0, 0.05, 48, 184, 0.25, 12, ivory)
    block("Pool connection", 47, 0.05, 20, 20, 0.25, 8, ivory)
    block("River connection", -47, 0.05, 20, 20, 0.25, 8, ivory)
    -- Pool terraces and water are decorative in this showcase.
    block("Pool terrace", 65, 0, -4, 43, 0.3, 62, ivory)
    block("Lagoon pool", 65, 0.22, -4, 33, 0.35, 46, blue)
    for _, x in { 47, 83 } do
        block("Pool coping", x, 0.55, -4, 1, 0.6, 49, Color3.new(1, 1, 1))
    end
    local waves = {}
    for i = 1, 7 do
        local wave = block("Animated pool ripple", 65, 0.47, -24 + i * 5.5, 30, 0.08, 0.65, Color3.fromRGB(164, 239, 246))
        wave.CanCollide = false
        table.insert(waves, wave)
    end
    sign("LAGOON POOL", 65, 7, -31, 32)
    for _, z in { -20, -4, 12 } do
        parasol(91, z, Color3.fromRGB(255, 141, 110))
    end
    -- Closed oval river, with moving rafts around the planted island.
    block("River terrace", -66, 0, -5, 52, 0.3, 76, ivory)
    local riverX, riverZ = 19, 30
    for i = 1, 72 do
        local a, b = (i - 1) * math.pi * 2 / 72, i * math.pi * 2 / 72
        local p1 = Vector3.new(plot.originX - 66 + math.cos(a) * riverX, 0.3, -5 + math.sin(a) * riverZ)
        local p2 = Vector3.new(plot.originX - 66 + math.cos(b) * riverX, 0.3, -5 + math.sin(b) * riverZ)
        local segment = block("River water", 0, 0, 0, 7, 0.35, (p2 - p1).Magnitude + 0.4, blue)
        segment.CFrame = CFrame.lookAt((p1 + p2) / 2, p2)
    end
    local island = block("River island", -66, 0.15, -5, 26, 0.5, 45, green, Enum.Material.Grass)
    island.Shape = Enum.PartType.Block
    for _, z in { -18, 0, 12 } do palm(-66, z, 11) end
    sign("DRIFT RIVER", -66, 7, -43, 32)
    local rafts = {}
    for i = 1, 8 do
        local raft = Instance.new("Model")
        raft.Name = "River raft"
        raft.Parent = root
        for n = 1, 12 do
            local a = n * math.pi / 6
            local segment = block("Float ring", math.cos(a) * 1.3, 0.9, math.sin(a) * 1.3,
                0.9, 0.7, 0.9, i % 2 == 0 and Color3.fromRGB(255, 199, 68) or Color3.fromRGB(255, 124, 139))
            segment.CanCollide = false
            segment.Parent = raft
        end
        local head = block("Relaxing guest", 0, 1.5, 0, 1, 1, 1, Color3.fromRGB(213, 160, 113))
        head.Shape = Enum.PartType.Ball
        head.CanCollide = false
        head.Parent = raft
        raft.WorldPivot = CFrame.new(plot.originX, 0, 0)
        table.insert(rafts, raft)
    end
    for _, x in { -96, -40, 40, 99 } do
        for _, z in { -56, 37, 61 } do palm(x, z, 10 + (z % 5)) end
    end
    for _, x in { -25, -12, 12, 25 } do
        parasol(x, 59, x < 0 and teal or Color3.fromRGB(255, 137, 102))
    end
    for _, x in { -12, 12 } do
        block("Arrival arch post", x, 6, 42, 1.3, 12, 1.3, teal)
    end
    sign("WATAPAK  •  LAGOON COVE", 0, 12, 42, 28)
    -- Fountain plaza behind the slide towers.
    block("Fountain basin", 0, 0.15, -52, 58, 0.4, 14, ivory)
    block("Fountain water", 0, 0.4, -52, 55, 0.3, 11, blue)
    local jets = {}
    for i = 1, 9 do
        local jet = block("Fountain jet", -25 + i * 5, 4, -52, 0.45, 8, 0.45, Color3.fromRGB(165, 244, 255), Enum.Material.Neon)
        jet.CanCollide = false
        table.insert(jets, jet)
    end
    local lighting = game:GetService("Lighting")
    lighting.ClockTime = 14.5
    lighting.Brightness = 2.5
    lighting.Ambient = Color3.fromRGB(128, 147, 159)
    lighting.OutdoorAmbient = Color3.fromRGB(166, 181, 192)
    lighting.GlobalShadows = true
    local elapsed = 0
    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        if not root.Parent then connection:Disconnect(); return end
        elapsed += dt
        for i, raft in rafts do
            local angle = elapsed * 0.12 + i * math.pi / 4
            raft:PivotTo(CFrame.new(plot.originX - 66 + math.cos(angle) * riverX, 0, -5 + math.sin(angle) * riverZ)
                * CFrame.Angles(0, -angle, 0))
        end
        for i, wave in waves do
            wave.Position = Vector3.new(plot.originX + 65, 0.48, -26 + (i * 6 + elapsed * 2) % 44)
            wave.Transparency = 0.55 + 0.2 * math.sin(elapsed + i)
        end
        for i, jet in jets do
            local height = 4 + 7 * (0.5 + 0.5 * math.sin(elapsed * 1.5 + i * 0.7))
            jet.Size = Vector3.new(0.45, height, 0.45)
            jet.Position = Vector3.new(plot.originX - 25 + i * 5, height / 2 + 0.5, -52)
        end
    end)
end
return Scenery
