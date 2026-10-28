-- A repeatable demo park. This data never replaces a player's saved park.
local Blueprint = {}

function Blueprint.create()
    local cells, used = {}, {}
    local function tile(x, z, kind)
        local key = x .. ":" .. z
        if used[key] then return end
        used[key] = true
        table.insert(cells, { x = x, z = z, kind = kind })
    end
    tile(0, 9, "Entrance")
    for z = -1, 8 do tile(0, z, "Path") end
    for x = -7, 7 do
        if x ~= 0 then tile(x, 5, "Path") end
    end
    for _, x in { -6, 6 } do
        for z = 2, 4 do tile(x, z, "Queue") end
    end
    tile(0, -2, "Queue")
    for z = -3, 0 do
        tile(-6, z, "Queue")
    end
    for z = -5, -2 do
        tile(-7, z, "Path")
    end
    tile(-6, -2, "Path")
    tile(1, 7, "Snack")
    for _, x in { -3, 3 } do
        tile(x, 6, "Snack")
        tile(x, 8, "Palm")
    end
    for _, x in { -9, 9 } do
        for _, z in { -8, -2, 5, 8 } do tile(x, z, "Palm") end
    end
    return {
        version = 3, cash = 5000, riders = 0, open = true, cells = cells,
        rivers = {
            {
                color = 1,
                points = {
                    { x = -7, z = -2 },
                    { x = -8, z = -5 },
                    { x = -6, z = -8 },
                    { x = -3, z = -7 },
                    { x = -4, z = -4 },
                    { x = -5, z = -1 },
                },
            },
        },
        slides = {
            { color = 1, profile = "tube", points = {
                { x = -6, z = 1, height = 52 }, { x = -8, z = -2, height = 44 },
                { x = -7, z = -5, height = 36 }, { x = -5, z = -7, height = 26 },
                { x = -2, z = -6, height = 16 }, { x = -4, z = -3, height = 8 },
                { x = -4, z = -1, height = 2 },
            } },
            { color = 2, profile = "open", points = {
                { x = 6, z = 1, height = 32 }, { x = 8, z = -4, height = 23 },
                { x = 5, z = -8, height = 15 }, { x = 2, z = -5, height = 8 },
                { x = 4, z = -1, height = 2 },
            } },
            { color = 4, profile = "glass", points = {
                { x = 0, z = -3, height = 58 }, { x = -2, z = -6, height = 46 },
                { x = 1, z = -8, height = 34 }, { x = 3, z = -7, height = 22 },
                { x = 2, z = -5, height = 12 }, { x = 0, z = -5, height = 2 },
            } },
        },
    }
end
return Blueprint
