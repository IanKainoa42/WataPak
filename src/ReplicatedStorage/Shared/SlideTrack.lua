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

-- The same sampled centerline drives the draft preview, geometry, and riders.
function SlideTrack.sample(points, cellSize, subdivisions, bounds)
    if #points == 0 then
        return {}, 0
    end
    if #points == 1 then
        return { { x = points[1].x, z = points[1].z, height = 24 } }, 0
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
    for _, sample in samples do
        sample.height = distance > 0 and 24 - 22 * sample.distance / distance or 24
    end
    samples[#samples].height = 2
    return samples, math.sqrt(distance * distance + 22 * 22)
end

function SlideTrack.canMove(points, index, x, z, bounds)
    if not points[index] or type(x) ~= "number" or type(z) ~= "number"
        or x % 1 ~= 0 or z % 1 ~= 0 or x < bounds.MinCell or x > bounds.MaxCell
        or z < bounds.MinCell or z > bounds.MaxCell then
        return false
    end
    for otherIndex, node in points do
        if otherIndex ~= index and node.x == x and node.z == z then
            return false
        end
        if math.abs(otherIndex - index) == 1 then
            local spacing = math.sqrt((node.x - x) ^ 2 + (node.z - z) ^ 2)
            if spacing < 2 or spacing > 8 then
                return false
            end
        end
    end
    return true
end

return SlideTrack
