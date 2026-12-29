local addon, shopping = ...
shopping.label = "Nearby vendor"
local db, maps, ticker
local watched, nearby = {}, {}
local report, updateCard = shopping.report, shopping.updateCard
local function connect()
    db, maps = shopping.database()
    return db ~= nil
end

local function sellers(id)
    local byMap = {}
    for _, npc in pairs(db.Item.Get(id, "vendors") or {}) do
        if shopping.friendly(npc) then
            for area, points in pairs(db.Npc.Get(npc, "spawns") or {}) do
                local map = maps[area]
                if map and map > 0 then
                    for _, point in ipairs(points) do
                        local x, y = point[1], point[2]
                        if x and y and x > 0 and y > 0 and x <= 100 and y <= 100 then
                            local _, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x/100, y/100))
                            if pos then
                                byMap[map] = byMap[map] or {}
                                table.insert(byMap[map], {
                                    npc = npc, pos = pos, name = db.Npc.Get(npc, "name") or "Vendor", x = x, y = y,
                                })
                            end
                        end
                    end
                end
            end
        end
    end
    return byMap
end

local function check(debugMode)
    local inspect = debugMode == true
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if inspect then
        local coords = pos and ("%.2f, %.2f"):format(pos.x*100, pos.y*100) or "position unavailable"
        report(("Map %s: %s; timer: %s"):format(tostring(map), coords, ticker and "on" or "off"))
        if not next(watched) then report("No active shopping reminders.") end
    end
    if not pos then return end
    local _, player = C_Map.GetWorldPosFromMapPos(map, pos)
    if not player then
        if inspect then report("World position unavailable.") end
        return
    end

    for id, watch in pairs(watched) do
        local closest, distance, candidate, range
        local alerted = nearby[id] or {}
        local stillNear = {}
        local vendors = watch.maps[map] or {}
        for _, vendor in ipairs(vendors) do
            local dx, dy = player.x - vendor.pos.x, player.y - vendor.pos.y
            local yards = math.sqrt(dx*dx + dy*dy)
            if not distance or yards < distance then
                closest, distance = vendor, yards
            end
            -- Rearm each seller independently after leaving their 100-yard radius.
            if yards <= 100 and alerted[vendor.npc] then
                stillNear[vendor.npc] = true
            elseif yards <= 60 and (not range or yards < range) then
                candidate, range = vendor, yards
            end
        end
        if inspect then
            report(("%s: %d sellers on this map."):format(watch.text, #vendors))
            if closest then
                report(("Closest: %s at %.2f, %.2f (~%.1f yd); %s"):format(
                    closest.name, closest.x, closest.y, distance,
                    alerted[closest.npc] and "already alerted" or "not alerted"))
            end
        else
            nearby[id] = stillNear
            if candidate then
                stillNear[candidate.npc] = true
                local message = ("%s: %s (~%.0f yd, %.1f, %.1f)"):format(
                    watch.text, candidate.name, range, candidate.x, candidate.y)
                report(message .. "  (/todo)")
                local itemID, npc = id, candidate.npc
                shopping.notify(watch.text, ("%s nearby  (%.1f, %.1f)"):format(
                    candidate.name, candidate.x, candidate.y), function()
                    return nearby[itemID] and nearby[itemID][npc]
                end, true)
            end
        end
    end
    if not inspect then updateCard() end
end

function shopping.hasSeller(id, map)
    local watch = watched[id]
    return watch and watch.maps[map] ~= nil
end

function shopping.debug()
    check(true)
end

function shopping.sync(tasks)
    local active = {}
    for _, task in ipairs(tasks) do
        local id = task.itemID
        if id and not task.done then
            if not connect() then
                report("Shopping reminders paused. Enable QuestieDB and reload.")
                return
            end
            active[id] = watched[id] or { text = task.text, maps = sellers(id) }
        end
    end
    watched = active
    for id in pairs(nearby) do
        if not active[id] then nearby[id] = nil end
    end
    updateCard()
    if next(active) and not ticker then
        ticker = C_Timer.NewTicker(2, check)
    elseif not next(active) and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

function shopping.find(input, callback)
    if not connect() then
        report("Nearby vendor requires QuestieDB. Enable it and reload.")
        return
    end
    local original = input:gsub("^[Bb][Uu][Yy]%s+", "")
    local query = original:lower()
    local function finish(id)
        local name = db.Item.Exists(id) and db.Item.Get(id, "name")
        if not name then
            report("Unknown item. Try the exact item name or ID.")
            return
        end
        local locations = sellers(id)
        if not next(locations) then
            report("No mapped friendly vendors found for " .. name .. ".")
            return
        end
        watched[id] = { text = "Buy " .. name, maps = locations }
        callback(id, "Buy " .. name)
    end
    local id = tonumber(query:match("item:(%d+)") or query:match("^(%d+)$"))
    if not id and C_Item and C_Item.GetItemInfoInstant then
        local cached = C_Item.GetItemInfoInstant(original)
        local name = cached and db.Item.Get(cached, "name")
        if name and name:lower() == query then id = cached end
    end
    if id then finish(id); return end
    shopping.lookup(db.Item, "item", original, finish)
end
