--[[
    Shared slide rendering helpers (Roblox types used; tests stub Color3/Enum if needed).
]]

local SlideRender = {}

function SlideRender.profileDef(config, profileId)
    return config.Slide.Profiles[profileId] or config.Slide.Profiles.open
end

function SlideRender.segmentCFrame(a, b, bankDegrees)
    local midpoint = (a + b) / 2
    local look = CFrame.lookAt(a, b)
    if math.abs(bankDegrees or 0) > 0.01 then
        look = look * CFrame.Angles(0, 0, math.rad(bankDegrees))
    end
    return look, (b - a).Magnitude
end

function SlideRender.isSlideSurface(partName)
    return partName == "Slide floor"
        or partName == "Slide wall"
        or partName == "Tube shell"
        or partName == "Tube trim"
end

return SlideRender
