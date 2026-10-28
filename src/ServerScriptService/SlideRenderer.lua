local SlideRenderer = {}

local function trackMaterial(profileId)
    if profileId == "glass" then
        return Enum.Material.Glass
    end
    return Enum.Material.SmoothPlastic
end

function SlideRenderer.render(context)
    local plot = context.plot
    local slide = context.slide
    local Config = context.Config
    local SlideTrack = context.SlideTrack
    local SlideRender = context.SlideRender
    local part = context.part
    local label = context.label
    local paletteColor = context.paletteColor
    local point = context.point

    if slide.model then
        slide.model:Destroy()
    end

    local model = Instance.new("Model")
    model.Name = "Custom slide " .. slide.id
    model:SetAttribute("SlideId", slide.id)
    model:SetAttribute("SlideProfile", slide.profile or "open")
    model.Parent = plot.builds
    slide.model = model

    local profileId = slide.profile or "open"
    local profile = SlideRender.profileDef(Config, profileId)
    local color = paletteColor(slide.color)
    local trim = Color3.fromRGB(236, 246, 250)
    local samples = SlideTrack.sample(slide.points, Config.CellSize, Config.SlideCurveSteps, Config, Config)
    local positions = {}
    for _, sample in samples do
        table.insert(positions, point(plot, sample.x, sample.z, sample.height))
    end
    slide.samples = samples
    slide.stats = context.SlideGeometry.thrillStats(samples, Config.CellSize, Config)

    local first = positions[1]
    local towerHeight = math.max(8, first.Y)
    local tower = part(model, "Tower shell", Vector3.new(7, towerHeight, 7),
        CFrame.new(first.X, towerHeight / 2, first.Z), Color3.fromRGB(248, 248, 240))
    tower:SetAttribute("SlideId", slide.id)
    local towerAccent = part(model, "Tower accent", Vector3.new(7.4, 0.6, 7.4),
        CFrame.new(first.X, towerHeight - 0.2, first.Z), Color3.fromRGB(28, 138, 159))
    towerAccent:SetAttribute("SlideId", slide.id)

    for step = 1, 5 do
        local stair = part(model, "Tower stair", Vector3.new(2.8, 0.45, 1.2),
            CFrame.new(first.X + 4.2, step * 0.9, first.Z - 3 + step * 0.55), Color3.fromRGB(210, 210, 198))
        stair:SetAttribute("SlideId", slide.id)
    end

    local platform = part(model, "Start platform", Vector3.new(9, 0.85, 9),
        CFrame.new(first), Color3.fromRGB(28, 138, 159))
    platform:SetAttribute("SlideId", slide.id)
    local pad = part(model, "Ride here", Vector3.new(6.5, 0.55, 6.5),
        CFrame.new(first.X, first.Y + 0.15, first.Z), Color3.fromRGB(255, 206, 92))
    pad:SetAttribute("SlideId", slide.id)
    label(pad, "RIDE SLIDE", 130, 34)

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Ride"
    prompt.ObjectText = profile.name or "Waterslide"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.MaxActivationDistance = 11
    prompt.RequiresLineOfSight = false
    prompt.Parent = pad
    prompt.Triggered:Connect(function(rider)
        context.onRide(rider)
    end)

    local overlap = Config.Slide.SegmentOverlap
    for index = 2, #positions do
        local a, b = positions[index - 1], positions[index]
        local bank = samples[index].bank or 0
        local segFrame, length = SlideRender.segmentCFrame(a, b, bank)
        local segLength = length + overlap

        if profileId == "open" then
            local floor = part(model, "Slide floor", Vector3.new(profile.width, profile.floorThickness, segLength),
                segFrame, color, Enum.Material.SmoothPlastic)
            floor:SetAttribute("SlideId", slide.id)
            for side = -1, 1, 2 do
                local wall = part(model, "Slide wall", Vector3.new(0.55, profile.wallHeight, segLength),
                    segFrame * CFrame.new(side * (profile.width / 2 - 0.15), profile.wallHeight / 2 - 0.1, 0), color)
                wall:SetAttribute("SlideId", slide.id)
            end
        else
            local tubeFrame = segFrame * CFrame.Angles(0, math.pi / 2, 0)
            local tube = part(model, "Tube shell", Vector3.new(segLength, profile.diameter, profile.diameter),
                tubeFrame, color, trackMaterial(profileId))
            tube.Shape = Enum.PartType.Cylinder
            tube.Transparency = profile.transparency or 0
            tube:SetAttribute("SlideId", slide.id)
            local ring = part(model, "Tube trim", Vector3.new(segLength, profile.diameter + 0.2, profile.diameter + 0.2),
                tubeFrame, trim, Enum.Material.Neon)
            ring.Shape = Enum.PartType.Cylinder
            ring.Transparency = profileId == "glass" and 0.25 or 0
            ring:SetAttribute("SlideId", slide.id)
        end
    end

    for index = 1, #positions - 1, math.max(3, math.floor(#positions / 8)) do
        local position = positions[index]
        if position.Y > 4 then
            local support = part(model, "Slide support", Vector3.new(1.35, position.Y, 1.35),
                CFrame.new(position.X, position.Y / 2, position.Z), Color3.fromRGB(236, 240, 228))
            support:SetAttribute("SlideId", slide.id)
        end
    end

    local finish = positions[#positions]
    local poolRim = part(model, "Splash rim", Vector3.new(13, 0.65, 13),
        CFrame.new(finish.X, 0.45, finish.Z), Color3.fromRGB(255, 255, 255))
    poolRim:SetAttribute("SlideId", slide.id)
    local pool = part(model, "Splash pool", Vector3.new(11, 0.5, 11),
        CFrame.new(finish.X, 0.22, finish.Z), Color3.fromRGB(42, 183, 226), Enum.Material.Glass)
    pool.Transparency = 0.12
    pool:SetAttribute("SlideId", slide.id)
    pool:SetAttribute("SplashAnchor", true)
end

function SlideRenderer.recolorSlide(slide, color, paletteColor)
    if not slide.model then
        return
    end
    local tint = paletteColor(slide.color)
    for _, item in slide.model:GetDescendants() do
        if item:IsA("BasePart") and (item.Name == "Slide floor" or item.Name == "Slide wall"
            or item.Name == "Tube shell") then
            item.Color = tint
        end
    end
end

return SlideRenderer
