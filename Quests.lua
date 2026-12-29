local _, ns = ...
local quests = { label = "Quest" }
ns.quests = quests
local watches, ticker, refresh = {}, nil, nil
local report = ns.report

local function finished(id)
    local check = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    return check and check(id)
end

local function accepted(id)
    if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(id) end
    return GetQuestLogIndexByID and (GetQuestLogIndexByID(id) or 0) > 0
end

local function describe(point)
    return ("%s (%.1f, %.1f)"):format(point.name, point.x, point.y)
end

local function build(id)
    local db, maps = ns.database()
    if not db or not db.Quest.Exists(id) then return end
    local starts = db.Quest.Get(id, "startedBy") or {}
    local watch = { level = db.Quest.Get(id, "requiredLevel") or 0, maps = {} }
    local function collect(source, ids, loot)
        for _, starter in pairs(ids or {}) do
            if loot or source ~= db.Npc or ns.friendly(starter) then
                local name = source.Get(starter, "name") or "Quest starter"
                for area, points in pairs(source.Get(starter, "spawns") or {}) do
                    local map = maps[area]
                    if map and map > 0 then
                        for _, xy in ipairs(points) do
                            local x, y = xy[1], xy[2]
                            if x and y and x > 0 and y > 0 and x <= 100 and y <= 100 then
                                local _, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x/100, y/100))
                                local point = {name = name, x = x, y = y, pos = pos, map = map}
                                watch.maps[map] = watch.maps[map] or {}
                                table.insert(watch.maps[map], point)
                                watch.first = watch.first or point
                            end
                        end
                    end
                end
            end
        end
    end
    collect(db.Npc, starts[1])
    collect(db.Object, starts[2])
    -- An item-started quest can point to a chest, scroll or hostile drop source.
    for _, item in pairs(starts[3] or {}) do
        collect(db.Object, db.Item.Get(item, "objectDrops"), true)
        collect(db.Npc, db.Item.Get(item, "npcDrops"), true)
    end
    return watch
end

function quests.find(input, callback, choose)
    input = input:gsub("’", "'")
    local db = ns.database()
    if not db then report("Quest reminders require QuestieDB. Enable it and reload."); return end
    local function finish(id)
        if not db.Quest.Exists(id) then report("Unknown quest ID: " .. id); return end
        local name = db.Quest.Get(id, "name") or input
        if finished(id) then report(name .. " is already completed."); return end
        local watch = build(id)
        if not watch or not watch.first then
            report("No mapped NPC or object starter for " .. name .. ". Try a location errand instead.")
            return
        end
        callback(id, name, watch)
    end
    local id = tonumber(input:match("quest:(%d+)") or input:match("^(%d+)$"))
    if id then finish(id); return end
    local function choices(ids)
        local entries = {}
        for _, questID in ipairs(ids) do
            local watch = build(questID)
            local point = watch and watch.first
            local info = point and C_Map.GetMapInfo(point.map)
            local zone = info and info.name or (point and point.name) or "No mapped starter"
            local state = finished(questID) and " (done)" or accepted(questID) and " (in log)" or ""
            table.insert(entries, {id = questID, label = ("%d - %s%s"):format(questID, zone, state)})
        end
        choose(entries, finish)
    end
    ns.lookup(db.Quest, "quest", input, finish, choose and choices)
end

local function nearest(points, player)
    local best, range = points[1], math.huge
    if player then
        for _, point in ipairs(points) do
            if point.pos then
                local dx, dy = player.x - point.pos.x, player.y - point.pos.y
                local distance = math.sqrt(dx*dx + dy*dy)
                if distance < range then best, range = point, distance end
            end
        end
    end
    return best, range
end

local function alert(watch, point, near)
    local token = {}
    watch.notice = token
    local title = (near and "Quest nearby: " or "Quest reminder: ") .. watch.task.text
    local detail = describe(point)
    report(title .. " — " .. detail)
    ns.notify(title, detail, function() return watch.notice == token end, near)
end

local function unlock(watch, point)
    local info = C_Map.GetMapInfo(point.map)
    local title = ("Level %d reached: %s"):format(watch.level, watch.task.text)
    local detail = (info and info.name .. " — " or "") .. describe(point)
    local token = {}
    watch.notice = token
    watch.task.notifiedLevel = watch.level
    report(title .. " — " .. detail)
    ns.notify(title, detail, function() return watch.notice == token end, true)
end

-- PLAYER_LEVEL_UP can fire before UnitLevel reflects the new level.
local reportedLevel = 0
local function check(turnedIn, newLevel)
    local level = math.max(UnitLevel("player"), reportedLevel)
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    local player
    if pos then player = select(2, C_Map.GetWorldPosFromMapPos(map, pos)) end
    local changed = false
    for id, watch in pairs(watches) do
        local task = watch.task
        if id == turnedIn or finished(id) then
            task.done = true
            watch.notice, watches[id] = nil, nil
            changed = true
        else
            local inLog = not not accepted(id)
            local locked = level < watch.level
            local points = not inLog and not locked and watch.maps[map]
            local zone = points and map or nil
            if watch.inLog ~= inLog or watch.locked ~= locked or watch.zone ~= zone then
                watch.notice, watch.near, watch.point = nil, false, nil
                watch.zone, watch.inLog, watch.locked = zone, inLog, locked
                changed = true
            end
            local justUnlocked = newLevel == watch.level and task.notifiedLevel ~= newLevel and not inLog
            if points then
                local point, distance = nearest(points, player)
                if justUnlocked then
                    -- Combine level and arrival alerts when already in the starter zone.
                    watch.near = distance <= 60
                    unlock(watch, point)
                elseif distance <= 60 and not watch.near then
                    watch.near = true
                    alert(watch, point, true)
                elseif watch.near and player and distance > 100 then
                    watch.near, watch.notice = false, nil
                elseif not watch.point then
                    alert(watch, point, false)
                end
                watch.point = point
            elseif justUnlocked then
                unlock(watch, watch.first)
            end
        end
    end
    ns.updateCard()
    if changed and refresh then refresh() end
    if not next(watches) and ticker then ticker:Cancel(); ticker = nil end
end

function quests.sync(tasks, onChange, preparedID, prepared)
    refresh = onChange
    local active = {}
    for _, task in ipairs(tasks) do
        local id = task.questID
        if id and not task.done then
            local watch = watches[id] or (id == preparedID and prepared) or build(id)
            if watch and watch.first then
                watch.task = task
                active[id] = watch
            else
                report("Quest reminder paused: " .. task.text .. ". Check QuestieDB and starter data.")
            end
        end
    end
    for id, watch in pairs(watches) do
        if not active[id] then watch.notice = nil end
    end
    watches = active
    check()
    if next(watches) and not ticker then ticker = C_Timer.NewTicker(2, function() check() end) end
end

function quests.hasStarter(id, map)
    local watch = watches[id]
    return watch and watch.maps[map] ~= nil
end

function quests.status(task)
    local watch = watches[task.questID]
    if not watch then return task.done and "Quest completed" or "Quest paused" end
    if watch.inLog then return "Quest in log — pickup reminders paused" end
    local info = C_Map.GetMapInfo(watch.first.map)
    return ("Quest • Level %d • %s"):format(watch.level, info and info.name or watch.first.name)
end

function quests.tooltip(task)
    local watch = watches[task.questID]
    if watch then
        GameTooltip:AddLine(quests.status(task))
        GameTooltip:AddLine(describe(watch.point or watch.first), 1, 1, 1, true)
    end
    GameTooltip:AddLine("Quest ID: " .. task.questID)
end

local events = CreateFrame("Frame")
events:RegisterEvent("QUEST_TURNED_IN")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", function(_, event, id)
    if event == "PLAYER_LEVEL_UP" then
        local level = tonumber(id)
        if not level then return end
        reportedLevel = level
        if next(watches) then check(nil, level) end
    elseif watches[id] then
        check(id)
    end
end)
