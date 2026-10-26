if not Color3 then
    Color3 = {
        fromRGB = function()
            return {}
        end,
    }
end

local Config = require("../src/ReplicatedStorage/Shared/Config")
local LazyRiver = require("../src/ReplicatedStorage/Shared/LazyRiver")
local Blueprint = require("../src/ReplicatedStorage/Shared/ShowcaseBlueprint")

local data = Blueprint.create()
assert(data.version == 3, "showcase blueprint should save as version 3")
assert(type(data.rivers) == "table" and #data.rivers == 1, "showcase includes one lazy river")
assert(LazyRiver.validatePoints(data.rivers[1].points, Config), "showcase river loop validates")

print("showcase lazy river: OK")
