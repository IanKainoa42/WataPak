local SlideTrack = {}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function curve(a, b, c, d, t)
    local t2, t3 = t * t, t * t * t
    return 0.5 * (2 * b + (-a + c) * t
        + (2 * a - 5 * b + 4 * c - d) * t2
        + (-a + 3 * b - 3 * c + d) * t3)
end

local function maxHeight(config)
    return config and config.Slide and config.Slide.MaxHeight or 48
end

local function heightStep(config, coarse)
    if not config or not config.Slide then
        return coarse and 4 or 4
    end
    return coarse and config.Slide.HeightStepCoarse or config.Slide.HeightStepFine
end

local function applyBanking(samples, points, steps, cellSize)
    for index = 2, #samples - 1 do
        local prev = samples[index - 1]
        local current = samples[index]
        local next = samples[index + 1]
        local v1x = (current.x - prev.x) * cellSize
        local v1z = (current.z - prev.z) * cellSize
        local v2x = (next.x - current.x) * cellSize
        local v2z = (next.z - current.z) * cellSize
        local m1 = math.sqrt(v1x * v1x + v1z * v1z)
        local m2 = math.sqrt(v2x * v2x + v2z * v2z)
        local bank = 0
        if m1 > 0.05 and m2 > 0.05 then
            local cross = v1x * v2z - v1z * v2x
            local dot = clamp((v1x * v2x + v1z * v2z) / (m1 * m2), -1, 1)
            local turn = math.acos(dot)
            bank = clamp(math.deg(turn) * (cross >= 0 and 1 or -1) * 0.55, -32, 32)
        end
        current.bank = bank
    end
    if #samples > 0 then
        samples[1].bank = samples[2] and samples[2].bank or 0
        samples[#samples].bank = samples[#samples - 1] and samples[#samples - 1].bank or 0
    end
    for pointIndex, node in points do
        if type(node.bank) == "number" and node.bank == node.bank then
            local sampleIndex = (pointIndex - 1) * steps + 1
            if samples[sampleIndex] then
                samples[sampleIndex].bank = clamp(node.bank, -40, 40)
            end
        end
    end
end

function SlideTrack.sample(points, cellSize, subdivisions, bounds, config)
    if #points == 0 then
        return {}, 0
    end
    if #points == 1 then
        local startHeight = points[1].height or 24
        return { { x = points[1].x, z = points[1].z, height = startHeight, bank = 0 } }, 0
    end
    local samples = {}
    local steps = subdivisions or 4
    for index = 1, #points - 1 do
        local before = points[math.max(1, index - 1)]
        local start = points[index]
        local finish = points[index + 1]
        local after = points[math.min(#points, index + 2)]
        for step = 0, steps - 1 do
            local t = step / steps
            local x = curve(before.x, start.x, finish.x, after.x, t)
            local z = curve(before.z, start.z, finish.z, after.z, t)
            if bounds then
                x = clamp(x, bounds.MinCell, bounds.MaxCell)
                z = clamp(z, bounds.MinCell, bounds.MaxCell)
            end
            table.insert(samples, { x = x, z = z })
        end
    end
    local last = points[#points]
    table.insert(samples, { x = last.x, z = last.z })

    local distance = 0
    samples[1].distance = 0
    for index = 2, #samples do
        local a, b = samples[index - 1], samples[index]
        distance += math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) * cellSize
        b.distance = distance
    end
    local defaultTower = config and config.Slide and math.min(36, maxHeight(config) * 0.45) or 24
    for _, sample in samples do
        sample.height = distance > 0 and defaultTower + (2 - defaultTower) * sample.distance / distance or defaultTower
    end
    samples[#samples].height = 2
    for index = 1, #points - 1 do
        local firstIndex = (index - 1) * steps + 1
        local lastIndex = index * steps + 1
        local startHeight = points[index].height or samples[firstIndex].height
        local endHeight = index + 1 == #points and 2
            or points[index + 1].height or samples[lastIndex].height
        local span = samples[lastIndex].distance - samples[firstIndex].distance
        for sampleIndex = firstIndex, lastIndex - 1 do
            local t = span > 0 and (samples[sampleIndex].distance - samples[firstIndex].distance) / span or 0
            samples[sampleIndex].height = startHeight + (endHeight - startHeight) * t
        end
    end
    applyBanking(samples, points, steps, cellSize)

    local length = 0
    for index = 2, #samples do
        local a, b = samples[index - 1], samples[index]
        length += math.sqrt(((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) * cellSize ^ 2
            + (b.height - a.height) ^ 2)
    end
    return samples, length
end

function SlideTrack.validHeight(height, isFinish, config)
    local ceiling = maxHeight(config)
    return height == nil or (type(height) == "number" and height == height
        and height >= 2 and height <= ceiling and (not isFinish or height == 2))
end

function SlideTrack.adjustHeight(points, index, direction, cellSize, subdivisions, bounds, config, coarse)
    if not points[index] or (#points > 1 and index == #points) then
        return false
    end
    local samples = SlideTrack.sample(points, cellSize, subdivisions, bounds, config)
    local steps = subdivisions or 4
    for pointIndex, node in points do
        node.height = samples[(pointIndex - 1) * steps + 1].height
    end
    local node = points[index]
    local delta = heightStep(config, coarse) * direction
    local height = clamp(node.height + delta, 2, maxHeight(config))
    local changed = height ~= node.height
    node.height = height
    return changed
end

function SlideTrack.adjustBank(points, index, direction)
    if not points[index] or index == #points then
        return false
    end
    local node = points[index]
    local bank = clamp((node.bank or 0) + direction * 4, -40, 40)
    local changed = bank ~= (node.bank or 0)
    node.bank = bank
    return changed
end

function SlideTrack.canMove(points, index, x, z, bounds, config)
    if not points[index] or type(x) ~= "number" or type(z) ~= "number"
        or x % 1 ~= 0 or z % 1 ~= 0 or x < bounds.MinCell or x > bounds.MaxCell
        or z < bounds.MinCell or z > bounds.MaxCell then
        return false
    end
    local minSpacing = config and config.Slide and config.Slide.MinPointSpacing or 2
    local maxSpacing = config and config.Slide and config.Slide.MaxPointSpacing or 8
    for otherIndex, node in points do
        if otherIndex ~= index and node.x == x and node.z == z then
            return false
        end
        if math.abs(otherIndex - index) == 1 then
            local spacing = math.sqrt((node.x - x) ^ 2 + (node.z - z) ^ 2)
            if spacing < minSpacing or spacing > maxSpacing then
                return false
            end
        end
    end
    return true
end

function SlideTrack.validatePoints(points, config, maxPoints)
    if type(points) ~= "table" or #points < config.MinSlidePoints then
        return false
    end
    if #points > (maxPoints or config.MaxSlidePoints) then
        return false
    end
    local bounds = config
    local seen = {}
    for index = 1, #points do
        local node = points[index]
        if type(node) ~= "table" or type(node.x) ~= "number" or type(node.z) ~= "number" then
            return false
        end
        if node.x % 1 ~= 0 or node.z % 1 ~= 0 then
            return false
        end
        if node.x < bounds.MinCell or node.x > bounds.MaxCell or node.z < bounds.MinCell or node.z > bounds.MaxCell then
            return false
        end
        if not SlideTrack.validHeight(node.height, index == #points, config) then
            return false
        end
        if node.bank and (type(node.bank) ~= "number" or node.bank ~= node.bank or node.bank < -40 or node.bank > 40) then
            return false
        end
        local key = node.x .. ":" .. node.z
        if seen[key] then
            return false
        end
        seen[key] = true
        if index > 1 then
            local previous = points[index - 1]
            local spacing = math.sqrt((node.x - previous.x) ^ 2 + (node.z - previous.z) ^ 2)
            local minSpacing = config.Slide.MinPointSpacing
            local maxSpacing = config.Slide.MaxPointSpacing
            if spacing < minSpacing or spacing > maxSpacing then
                return false
            end
        end
    end
    return true
end

return SlideTrack
