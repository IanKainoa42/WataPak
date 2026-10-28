--[[
    Pure slide metrics: continuity checks and thrill rating for economy/appeal.
]]

local SlideGeometry = {}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function SlideGeometry.worldPoint(originX, sample, cellSize)
    return {
        x = originX + sample.x * cellSize,
        y = sample.height,
        z = sample.z * cellSize,
    }
end

function SlideGeometry.sampleDistance3D(a, b, cellSize)
    return math.sqrt(((b.x - a.x) * cellSize) ^ 2 + (b.height - a.height) ^ 2 + ((b.z - a.z) * cellSize) ^ 2)
end

function SlideGeometry.maxSampleStep(samples, cellSize)
    local maxStep = 0
    for index = 2, #samples do
        local step = SlideGeometry.sampleDistance3D(samples[index - 1], samples[index], cellSize)
        if step > maxStep then
            maxStep = step
        end
    end
    return maxStep
end

function SlideGeometry.maxJointGap(samples, cellSize, overlap)
    overlap = overlap or 0
    local maxGap = 0
    for index = 2, #samples do
        local dist = SlideGeometry.sampleDistance3D(samples[index - 1], samples[index], cellSize)
        local gap = dist - overlap
        if gap > maxGap then
            maxGap = gap
        end
    end
    return maxGap
end

function SlideGeometry.thrillStats(samples, cellSize, config)
    local slideConfig = config.Slide
    if #samples < 2 then
        return {
            length = 0,
            drop = 0,
            maxSpeed = 0,
            thrill = 0,
            valid = false,
        }
    end

    local length = 0
    local drop = math.max(0, samples[1].height - samples[#samples].height)
    local maxSpeed = 0
    local turnScore = 0
    local airtimeScore = 0

    for index = 2, #samples do
        local a, b = samples[index - 1], samples[index]
        local dist = SlideGeometry.sampleDistance3D(a, b, cellSize)
        length += dist
        local dh = a.height - b.height
        if dist > 0.001 then
            local slope = dh / dist
            local speed = math.sqrt(math.max(0, 2 * slideConfig.Gravity * dh + slope * slope * slideConfig.SpeedPrior ^ 2))
            if speed > maxSpeed then
                maxSpeed = speed
            end
            if slope > slideConfig.AirtimeSlope then
                airtimeScore += dist * slope
            end
        end
        if index >= 3 then
            local prev, current, next = samples[index - 2], a, b
            local v1x, v1z = (current.x - prev.x) * cellSize, (current.z - prev.z) * cellSize
            local v2x, v2z = (next.x - current.x) * cellSize, (next.z - current.z) * cellSize
            local m1 = math.sqrt(v1x * v1x + v1z * v1z)
            local m2 = math.sqrt(v2x * v2x + v2z * v2z)
            if m1 > 0.01 and m2 > 0.01 then
                local dot = clamp((v1x * v2x + v1z * v2z) / (m1 * m2), -1, 1)
                turnScore += math.acos(dot) * m2
            end
        end
    end

    local bankScore = 0
    for _, sample in samples do
        bankScore += math.abs(sample.bank or 0)
    end
    bankScore /= math.max(1, #samples)

    local thrill = length * slideConfig.ThrillLengthWeight
        + drop * slideConfig.ThrillDropWeight
        + maxSpeed * slideConfig.ThrillSpeedWeight
        + turnScore * slideConfig.ThrillTurnWeight
        + airtimeScore * slideConfig.ThrillAirtimeWeight
        + bankScore * slideConfig.ThrillBankWeight
    thrill = math.floor(thrill + 0.5)

    local maxStep = SlideGeometry.maxSampleStep(samples, cellSize)
    local valid = maxStep <= slideConfig.MaxSampleStep + 0.05

    return {
        length = length,
        drop = drop,
        maxSpeed = maxSpeed,
        thrill = thrill,
        valid = valid,
        maxStep = maxStep,
    }
end

function SlideGeometry.payoutMultiplier(stats, config)
    local factor = config.Slide.ThrillPayoutFactor
    return 1 + math.min(config.Slide.ThrillPayoutCap, (stats.thrill or 0) * factor)
end

function SlideGeometry.appealFromThrill(stats, config)
    return math.min(config.Slide.ThrillAppealCap, math.floor((stats.thrill or 0) * config.Slide.ThrillAppealFactor))
end

return SlideGeometry
