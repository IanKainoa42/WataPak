--[[
    Server-authoritative tycoon progression: park level, unlocks, upgrades, and economy math.
    Pure logic only — no Roblox services. Tunables live in Config.Progression.
]]

local Progression = {}

local function clampInt(value, minValue, maxValue)
    if type(value) ~= "number" or value ~= value then
        return minValue
    end
    return math.clamp(math.floor(value + 0.5), minValue, maxValue)
end

function Progression.defaultState()
    return {
        xp = 0,
        lifetimeCash = 0,
        rebirths = 0,
        upgrades = {
            ticket = 0,
            capacity = 0,
            queueSpeed = 0,
            spawnRate = 0,
        },
        milestones = {},
        lastLogout = 0,
    }
end

function Progression.normalizeState(raw)
    local state = Progression.defaultState()
    if type(raw) ~= "table" then
        return state
    end
    if type(raw.xp) == "number" and raw.xp == raw.xp then
        state.xp = math.max(0, math.floor(raw.xp))
    end
    if type(raw.lifetimeCash) == "number" and raw.lifetimeCash == raw.lifetimeCash then
        state.lifetimeCash = math.max(0, math.floor(raw.lifetimeCash))
    end
    if type(raw.upgrades) == "table" then
        for key, value in state.upgrades do
            if type(raw.upgrades[key]) == "number" then
                state.upgrades[key] = math.max(0, math.floor(raw.upgrades[key]))
            end
        end
    end
    if type(raw.milestones) == "table" then
        for _, id in raw.milestones do
            if type(id) == "string" then
                state.milestones[id] = true
            end
        end
    end
    if type(raw.lastLogout) == "number" and raw.lastLogout == raw.lastLogout then
        state.lastLogout = math.max(0, math.floor(raw.lastLogout))
    end
    if type(raw.rebirths) == "number" and raw.rebirths == raw.rebirths then
        state.rebirths = math.max(0, math.floor(raw.rebirths))
    end
    return state
end

function Progression.rebirthIncomeMultiplier(state, config)
    local rebirths = type(state.rebirths) == "number" and state.rebirths or 0
    local per = config.Progression.Rebirth and config.Progression.Rebirth.IncomeBonusPerRebirth or 0.35
    return 1 + rebirths * per
end

function Progression.parkValue(plot, config)
    local prog = plot.progression
    local cash = type(plot.cash) == "number" and plot.cash or 0
    local lifetime = type(prog.lifetimeCash) == "number" and prog.lifetimeCash or 0
    local slides = plot.slides and #plot.slides or 0
    local rivers = plot.rivers and #plot.rivers or 0
    local appeal = Progression.appeal(Progression.snapshotFromPlot(plot, true), config)
    return math.floor(lifetime * 0.6 + cash + slides * 420 + rivers * 800 + appeal * 25)
end

function Progression.canRebirth(plot, config)
    if not plot or not plot.progression then
        return false, "Park not ready."
    end
    local minLevel = config.Progression.Rebirth and config.Progression.Rebirth.MinParkLevel or 10
    local level = Progression.levelForXp(plot.progression.xp, config)
    if level < minLevel then
        return false, string.format("Reach Park Level %d to rebirth.", minLevel)
    end
    return true, level
end

function Progression.migrateFromLegacy(plotSnapshot)
    local state = Progression.defaultState()
    local cash = type(plotSnapshot.cash) == "number" and plotSnapshot.cash or 0
    local riders = type(plotSnapshot.riders) == "number" and plotSnapshot.riders or 0
    state.lifetimeCash = math.max(0, math.floor(cash))
    state.xp = riders * 8 + math.floor(state.lifetimeCash / 5)
    return state
end

function Progression.levelForXp(xp, config)
    local thresholds = config.Progression.LevelThresholds
    local level = 1
    for index = #thresholds, 1, -1 do
        if xp >= thresholds[index] then
            level = index
            break
        end
    end
    return level
end

function Progression.levelInfo(xp, config)
    local level = Progression.levelForXp(xp, config)
    local thresholds = config.Progression.LevelThresholds
    local currentFloor = thresholds[level] or 0
    local nextThreshold = thresholds[level + 1]
    if not nextThreshold then
        return {
            level = level,
            xp = xp,
            xpIntoLevel = xp - currentFloor,
            xpForNext = 0,
            isMax = true,
        }
    end
    return {
        level = level,
        xp = xp,
        xpIntoLevel = xp - currentFloor,
        xpForNext = nextThreshold - currentFloor,
        isMax = false,
    }
end

function Progression.maxSlides(level, config)
    local caps = config.Progression.SlideSlotsByLevel
    local cap = 1
    for requiredLevel, slots in caps do
        if level >= requiredLevel and slots > cap then
            cap = slots
        end
    end
    return math.min(cap, config.MaxSlides)
end

function Progression.nextSlideSlotLevel(currentCap, config)
    for level = 1, #config.Progression.LevelThresholds do
        if Progression.maxSlides(level, config) > currentCap then
            return level
        end
    end
    return #config.Progression.LevelThresholds
end

function Progression.isBuildUnlocked(level, kind, config)
    local rules = config.Progression.BuildUnlocks[kind]
    if rules == nil then
        return false
    end
    return level >= rules
end

function Progression.upgradeDef(config, upgradeId)
    return config.Progression.Upgrades[upgradeId]
end

function Progression.upgradeLevel(state, upgradeId)
    return state.upgrades[upgradeId] or 0
end

function Progression.maxUpgradeLevel(config, upgradeId, parkLevel)
    local def = Progression.upgradeDef(config, upgradeId)
    if not def then
        return 0
    end
    local maxLevel = 0
    for index, requiredLevel in def.levelGates do
        if parkLevel >= requiredLevel then
            maxLevel = index
        end
    end
    return math.min(maxLevel, #def.costs)
end

function Progression.upgradeCost(config, upgradeId, nextLevel)
    local def = Progression.upgradeDef(config, upgradeId)
    if not def or nextLevel < 1 or nextLevel > #def.costs then
        return nil
    end
    return def.costs[nextLevel]
end

function Progression.canBuyUpgrade(state, parkLevel, cash, upgradeId, config)
    local def = Progression.upgradeDef(config, upgradeId)
    if not def then
        return false, "Unknown upgrade."
    end
    local current = Progression.upgradeLevel(state, upgradeId)
    local allowedMax = Progression.maxUpgradeLevel(config, upgradeId, parkLevel)
    if current >= allowedMax then
        return false, "Raise your park level to unlock the next tier."
    end
    if current >= #def.costs then
        return false, "This upgrade is maxed out."
    end
    local cost = def.costs[current + 1]
    if cash < cost then
        return false, "Not enough park cash."
    end
    return true, cost
end

function Progression.applyUpgrade(state, upgradeId)
    state.upgrades[upgradeId] = Progression.upgradeLevel(state, upgradeId) + 1
end

function Progression.recordEarnings(state, amount, config)
    if amount <= 0 then
        return 0
    end
    state.lifetimeCash += amount
    local xpGain = math.max(1, math.floor(amount / config.Progression.XpPerCash))
    state.xp += xpGain
    return xpGain
end

function Progression.recordRide(state, config)
    state.xp += config.Progression.XpPerRide
end

function Progression.claimMilestone(state, id, config)
    if state.milestones[id] then
        return 0
    end
    local reward = config.Progression.Milestones[id]
    if not reward then
        return 0
    end
    state.milestones[id] = true
    state.xp += reward.xp or 0
    return reward.xp or 0
end

function Progression.ticketBonus(state, config)
    local level = Progression.upgradeLevel(state, "ticket")
    return level * config.Progression.TicketBonusPerLevel
end

function Progression.admissionPayout(state, config)
    return config.Progression.AdmissionBase + Progression.ticketBonus(state, config)
end

function Progression.ridePayout(state, config, hadSnack)
    local total = config.Progression.RideBase + Progression.ticketBonus(state, config)
    if hadSnack then
        total += config.Progression.SnackBonus
    end
    return total
end

function Progression.riverRidePayout(state, config, hadSnack)
    local total = config.LazyRiver.RideBase + Progression.ticketBonus(state, config)
    if hadSnack then
        total += config.Progression.SnackBonus
    end
    return total
end

function Progression.riverFloatSpeed(state, config)
    local level = Progression.upgradeLevel(state, "queueSpeed")
    return config.LazyRiver.FloatSpeed + level * 2
end

function Progression.maxGuests(state, config)
    local base = config.Progression.BaseMaxGuests
    local perLevel = config.Progression.GuestsPerCapacityLevel
    local capLevel = Progression.upgradeLevel(state, "capacity")
    return base + capLevel * perLevel
end

function Progression.spawnInterval(state, config, parkOpen, appeal)
    if not parkOpen then
        return config.Progression.ClosedSpawnInterval
    end
    local base = config.Progression.BaseSpawnInterval
    local spawnLevel = Progression.upgradeLevel(state, "spawnRate")
    base -= spawnLevel * config.Progression.SpawnIntervalReductionPerLevel
    base = math.max(config.Progression.MinSpawnInterval, base)
    local appealFactor = 1 + (appeal or 0) * config.Progression.AppealSpawnFactor
    return base / appealFactor
end

function Progression.queueWaitMultiplier(state, config)
    local level = Progression.upgradeLevel(state, "queueSpeed")
    return math.max(0.45, 1 - level * config.Progression.QueueSpeedReductionPerLevel)
end

function Progression.guestMoveSpeed(state, config)
    local level = Progression.upgradeLevel(state, "queueSpeed")
    return config.Progression.BaseGuestMoveSpeed + level * config.Progression.GuestSpeedPerQueueLevel
end

function Progression.rideMoveSpeed(state, config)
    local level = Progression.upgradeLevel(state, "queueSpeed")
    return config.Progression.BaseRideMoveSpeed + level * config.Progression.RideSpeedPerQueueLevel
end

function Progression.appeal(snapshot, config)
    local score = config.Progression.BaseAppeal
    score += (snapshot.slides or 0) * config.Progression.AppealPerSlide
    score += (snapshot.lazyRivers or 0) * config.Progression.AppealPerLazyRiver
    score += (snapshot.snacks or 0) * config.Progression.AppealPerSnack
    score += (snapshot.palms or 0) * config.Progression.AppealPerPalm
    score += Progression.upgradeLevel(snapshot.progression, "ticket") * config.Progression.AppealPerTicketLevel
    score += Progression.levelForXp(snapshot.progression.xp, config) * config.Progression.AppealPerParkLevel
    if snapshot.avgSlideThrill and config.Slide then
        score += math.min(config.Slide.ThrillAppealCap, snapshot.avgSlideThrill * config.Slide.ThrillAppealFactor)
    end
    return math.clamp(score, 0, config.Progression.MaxAppeal)
end

function Progression.countCells(cells)
    local snacks, palms = 0, 0
    if type(cells) ~= "table" then
        return snacks, palms
    end
    for _, kind in cells do
        if kind == "Snack" then
            snacks += 1
        elseif kind == "Palm" then
            palms += 1
        end
    end
    return snacks, palms
end

function Progression.offlineEarnings(snapshot, nowUnix, config)
    local prog = snapshot.progression
    local last = prog.lastLogout or 0
    if last <= 0 or not snapshot.open or ((snapshot.slides or 0) == 0 and (snapshot.lazyRivers or 0) == 0) then
        return 0, 0
    end
    local elapsed = math.max(0, (nowUnix or os.time()) - last)
    local maxSeconds = config.Progression.OfflineCapHours * 3600
    elapsed = math.min(elapsed, maxSeconds)
    if elapsed < config.Progression.OfflineMinSeconds then
        return 0, 0
    end
    local minutes = elapsed / 60
    local perGuest = Progression.admissionPayout(prog, config) + Progression.ridePayout(prog, config, false)
    local guestsPerMinute = config.Progression.OfflineGuestsPerMinute
    guestsPerMinute *= (1 + Progression.appeal(snapshot, config) * config.Progression.OfflineAppealFactor)
    local gross = minutes * guestsPerMinute * perGuest * config.Progression.OfflineEfficiency
    local payout = math.floor(gross)
    return payout, elapsed
end

function Progression.catalogEntries(parkLevel, config)
    local entries = {}
    for _, item in config.Progression.Catalog do
        local unlocked = parkLevel >= item.level
        table.insert(entries, {
            id = item.id,
            name = item.name,
            level = item.level,
            unlocked = unlocked,
            playable = item.playable == true,
            blurb = unlocked and item.blurbUnlocked or string.format(item.blurbLocked, item.level),
        })
    end
    return entries
end

function Progression.upgradeSnapshot(state, parkLevel, config)
    local list = {}
    for upgradeId, def in config.Progression.Upgrades do
        local current = Progression.upgradeLevel(state, upgradeId)
        local maxAllowed = Progression.maxUpgradeLevel(config, upgradeId, parkLevel)
        local atMax = current >= #def.costs
        local nextCost = not atMax and def.costs[current + 1] or nil
        table.insert(list, {
            id = upgradeId,
            name = def.name,
            description = def.description,
            level = current,
            maxLevel = #def.costs,
            parkLevelCap = maxAllowed,
            nextCost = current < maxAllowed and nextCost or nil,
            canBuy = current < maxAllowed and current < #def.costs,
        })
    end
    table.sort(list, function(a, b)
        return a.id < b.id
    end)
    return list
end

function Progression.nextGoal(snapshot, config)
    local prog = snapshot.progression
    local level = Progression.levelForXp(prog.xp, config)
    local milestones = config.Progression.Milestones

    local function milestoneGoal(id, fallbackTitle)
        if prog.milestones[id] then
            return nil
        end
        local def = milestones[id]
        return {
            id = id,
            title = def and def.title or fallbackTitle,
            detail = def and def.detail or "",
            progress = 0,
            target = 1,
        }
    end

    if not snapshot.hasEntrance then
        return milestoneGoal("entrance", { title = "Place your entrance", detail = "Free gate on the boardwalk." })
    end
    if (snapshot.slides or 0) == 0 then
        return milestoneGoal("firstSlide", { title = "Build your first slide", detail = "Three points in the Slide Lab." })
    end
    if not snapshot.routeReady then
        return {
            id = "connectQueue",
            title = "Connect path and queue",
            detail = "Paint tiles from the gate to your slide tower.",
            progress = 0,
            target = 1,
        }
    end
    if not snapshot.open then
        return milestoneGoal("openPark", { title = "Open the gates", detail = "Start earning from guest rides." })
    end

    if level >= (config.Progression.BuildUnlocks.LazyRiver or 99)
        and (snapshot.lazyRivers or 0) == 0 then
        local riverGoal = milestoneGoal("firstRiver", {
            title = "Build a lazy river",
            detail = "Select Lazy river in Tools and shape a closed loop.",
        })
        if riverGoal then
            return riverGoal
        end
    end

    for _, upgradeId in config.Progression.GoalUpgradeOrder do
        local def = config.Progression.Upgrades[upgradeId]
        local current = Progression.upgradeLevel(prog, upgradeId)
        local cap = Progression.maxUpgradeLevel(config, upgradeId, level)
        if def and current < cap and current < #def.costs then
            return {
                id = "upgrade_" .. upgradeId,
                title = "Upgrade: " .. def.name,
                detail = def.description,
                progress = current,
                target = math.min(cap, #def.costs),
            }
        end
    end

    local nextLevel = level + 1
    local thresholds = config.Progression.LevelThresholds
    if thresholds[nextLevel] then
        local info = Progression.levelInfo(prog.xp, config)
        return {
            id = "parkLevel",
            title = "Reach Park Level " .. nextLevel,
            detail = "Earn XP from rides and cash to grow your park.",
            progress = info.xpIntoLevel,
            target = info.xpForNext,
        }
    end

    for _, item in config.Progression.Catalog do
        if not item.playable and level < item.level then
            return {
                id = "unlock_" .. item.id,
                title = "Unlock " .. item.name,
                detail = string.format(item.blurbLocked, item.level),
                progress = level,
                target = item.level,
            }
        end
    end

    return {
        id = "expand",
        title = "Expand your water park",
        detail = "Add slides, snacks, and upgrades to boost appeal.",
        progress = 1,
        target = 1,
    }
end

function Progression.evaluateMilestones(snapshot, state, config)
    local awards = 0
    if snapshot.hasEntrance then
        awards += Progression.claimMilestone(state, "entrance", config)
    end
    if (snapshot.slides or 0) > 0 then
        awards += Progression.claimMilestone(state, "firstSlide", config)
    end
    if snapshot.open then
        awards += Progression.claimMilestone(state, "openPark", config)
    end
    if (snapshot.slides or 0) >= 2 then
        awards += Progression.claimMilestone(state, "secondSlide", config)
    end
    if (snapshot.lazyRivers or 0) >= 1 then
        awards += Progression.claimMilestone(state, "firstRiver", config)
    end
    return awards
end

function Progression.snapshotFromPlot(plot, routeReady)
    local snacks, palms = Progression.countCells(plot.cells)
    local rivers = plot.rivers
    return {
        progression = plot.progression,
        hasEntrance = plot.entrance ~= nil,
        slides = plot.slides and #plot.slides or 0,
        lazyRivers = rivers and #rivers or 0,
        snacks = snacks,
        palms = palms,
        open = plot.open == true,
        routeReady = routeReady == true,
    }
end

return Progression

