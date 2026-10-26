--[[
    Lazy river loop geometry and validation (pure logic, no Roblox services).
]]

local LazyRiver = {}

local function distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

function LazyRiver.inBounds(x, z, config)
    return x >= config.MinCell and x <= config.MaxCell and z >= config.MinCell and z <= config.MaxCell
end

function LazyRiver.validatePoints(points, config)
    local riverConfig = config.LazyRiver
    if type(points) ~= "table" then
        return false
    end
    local count = #points
    if count < riverConfig.MinPoints or count > riverConfig.MaxPoints then
        return false
    end
    local seen = {}
    for index = 1, count do
        local node = points[index]
        if type(node) ~= "table" or type(node.x) ~= "number" or type(node.z) ~= "number" then
            return false
        end
        if node.x % 1 ~= 0 or node.z % 1 ~= 0 then
            return false
        end
        if not LazyRiver.inBounds(node.x, node.z, config) then
            return false
        end
        local key = node.x .. ":" .. node.z
        if seen[key] then
            return false
        end
        seen[key] = true
    end
    for index = 1, count do
        local nextIndex = index % count + 1
        local spacing = distance(points[index], points[nextIndex])
        if spacing < riverConfig.MinSpacing or spacing > riverConfig.MaxSpacing then
            return false
        end
    end
    return true
end

function LazyRiver.segmentSamples(a, b, steps)
    local samples = {}
    for step = 0, steps do
        local t = step / steps
        table.insert(samples, {
            x = a.x + (b.x - a.x) * t,
            z = a.z + (b.z - a.z) * t,
        })
    end
    return samples
end

function LazyRiver.sampleLoop(points, cellSize, stepsPerSegment, config)
    if not LazyRiver.validatePoints(points, config) then
        return {}, 0
    end
    local steps = stepsPerSegment or config.LazyRiver.CurveSteps
    local samples = {}
    local length = 0
    for index = 1, #points do
        local nextIndex = index % #points + 1
        local segment = LazyRiver.segmentSamples(points[index], points[nextIndex], steps)
        for sIndex = 1, #segment do
            if index > 1 or sIndex > 1 then
                local previous = samples[#samples]
                local current = segment[sIndex]
                length += math.sqrt((current.x - previous.x) ^ 2 + (current.z - previous.z) ^ 2) * cellSize
                table.insert(samples, current)
            elseif sIndex == 1 then
                table.insert(samples, segment[1])
            end
        end
    end
    return samples, length * cellSize
end

function LazyRiver.canMove(points, index, newX, newZ, config)
    if not points[index] then
        return false
    end
    if not LazyRiver.inBounds(newX, newZ, config) then
        return false
    end
    for otherIndex, node in points do
        if otherIndex ~= index and node.x == newX and node.z == newZ then
            return false
        end
    end
    local draft = {}
    for i, node in points do
        draft[i] = { x = node.x, z = node.z }
    end
    draft[index] = { x = newX, z = newZ }
    return LazyRiver.validatePoints(draft, config)
end

function LazyRiver.loadCell(points)
    if #points == 0 then
        return nil
    end
    return { x = points[1].x, z = points[1].z }
end

function LazyRiver.price(pointCount, config)
    local riverConfig = config.LazyRiver
    return riverConfig.BasePrice
        + math.max(0, pointCount - riverConfig.MinPoints) * riverConfig.PointPrice
end

return LazyRiver
