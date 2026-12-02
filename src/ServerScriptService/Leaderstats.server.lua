local Players = game:GetService("Players")

local function attachLeaderstats(player)
    local folder = Instance.new("Folder")
    folder.Name = "leaderstats"
    folder.Parent = player

    local parkValue = Instance.new("IntValue")
    parkValue.Name = "Park Value"
    parkValue.Value = 0
    parkValue.Parent = folder

    local rebirths = Instance.new("IntValue")
    rebirths.Name = "Rebirths"
    rebirths.Value = 0
    rebirths.Parent = folder
end

Players.PlayerAdded:Connect(attachLeaderstats)
for _, player in Players:GetPlayers() do
    attachLeaderstats(player)
end