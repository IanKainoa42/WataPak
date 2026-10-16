local Grid = {}

function Grid.key(x, z)
    return tostring(x) .. ":" .. tostring(z)
end

function Grid.inBounds(x, z, config)
    return x >= config.MinCell and x <= config.MaxCell and z >= config.MinCell and z <= config.MaxCell
end

function Grid.placementCell(kind, x, z, config)
    return x, kind == "Entrance" and config.MaxCell or z
end

function Grid.firstFreeEntranceX(cells, config)
    for offset = 0, math.max(-config.MinCell, config.MaxCell) do
        local candidates = offset == 0 and { 0 } or { -offset, offset }
        for _, x in candidates do
            if x >= config.MinCell and x <= config.MaxCell
                and cells[Grid.key(x, config.MaxCell)] == nil then
                return x
            end
        end
    end
    return nil
end

function Grid.isWalkable(kind)
    return kind == "Path" or kind == "Queue" or kind == "Entrance"
end

function Grid.adjacent(x, z)
    return {
        { x = x + 1, z = z },
        { x = x - 1, z = z },
        { x = x, z = z + 1 },
        { x = x, z = z - 1 },
    }
end

-- Connect two cursor samples with edge-sharing cells, even when input events skip tiles.
function Grid.lineCells(startX, startZ, endX, endZ)
    local cells = { { x = startX, z = startZ } }
    local dx, dz = endX - startX, endZ - startZ
    local countX, countZ = math.abs(dx), math.abs(dz)
    local stepX, stepZ = dx >= 0 and 1 or -1, dz >= 0 and 1 or -1
    local walkedX, walkedZ = 0, 0
    local x, z = startX, startZ
    while walkedX < countX or walkedZ < countZ do
        if walkedX < countX and (walkedZ == countZ
            or (walkedX + 0.5) / countX <= (walkedZ + 0.5) / countZ) then
            walkedX += 1
            x += stepX
        else
            walkedZ += 1
            z += stepZ
        end
        table.insert(cells, { x = x, z = z })
    end
    return cells
end

-- Guests can reach a slide only through walkable tiles, ending on a queue tile.
function Grid.routeToSlide(cells, entrance, slideStart, config)
    if not entrance then
        return nil
    end

    local startKey = Grid.key(entrance.x, entrance.z)
    if cells[startKey] ~= "Entrance" then
        return nil
    end

    local frontier = { { x = entrance.x, z = entrance.z } }
    local first = 1
    local previous = { [startKey] = false }

    while first <= #frontier do
        local current = frontier[first]
        first += 1
        local currentKey = Grid.key(current.x, current.z)

        if cells[currentKey] == "Queue"
            and math.abs(current.x - slideStart.x) + math.abs(current.z - slideStart.z) == 1 then
            local route = {}
            local stepKey = currentKey
            while stepKey do
                local colon = string.find(stepKey, ":", 1, true)
                table.insert(route, 1, {
                    x = tonumber(string.sub(stepKey, 1, colon - 1)),
                    z = tonumber(string.sub(stepKey, colon + 1)),
                })
                stepKey = previous[stepKey]
            end
            return route
        end

        for _, neighbor in Grid.adjacent(current.x, current.z) do
            local neighborKey = Grid.key(neighbor.x, neighbor.z)
            if Grid.inBounds(neighbor.x, neighbor.z, config)
                and previous[neighborKey] == nil
                and Grid.isWalkable(cells[neighborKey]) then
                previous[neighborKey] = currentKey
                table.insert(frontier, neighbor)
            end
        end
    end

    return nil
end

function Grid.hasSnackByRoute(cells, route)
    for _, step in route do
        for _, neighbor in Grid.adjacent(step.x, step.z) do
            if cells[Grid.key(neighbor.x, neighbor.z)] == "Snack" then
                return true
            end
        end
    end
    return false
end

return Grid
