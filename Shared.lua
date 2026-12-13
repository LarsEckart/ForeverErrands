local addon, ns = ...
local db, maps
local function report(message)
    print("|cffffcc55ForeverErrands|r " .. message)
end

-- QuestieDB supplies its area mappings as Lua source. Read numeric pairs only.
local function connect()
    if db then return true end
    local lib = GetLibQuestieDB and GetLibQuestieDB(6, addon)
    local zones = lib and lib.Support.Get("ZoneDB")
    local data = zones and zones.private
    if not data or type(data.areaIdToUiMapId) ~= "string" then return false end
    maps = {}
    local function loadPairs(source)
        for area, map in source:gmatch("%[(%d+)%]%s*=%s*(%d+)") do
            maps[tonumber(area)] = tonumber(map)
        end
    end
    loadPairs(data.areaIdToUiMapId)
    loadPairs(data.areaIdToUiMapIdOverride or "")
    db = lib
    return true
end

ns.report = report

-- Build each QuestieDB name index once, yielding between batches.
local pending = {}
function ns.lookup(entity, kind, input, finish, choose)
    if pending[kind] then report("A " .. kind .. " lookup is already running."); return end
    pending[kind] = true
    local worker = coroutine.create(function() entity.BuildNameIndexAsync(250) end)
    local function step()
        local ok, err = coroutine.resume(worker)
        if ok and coroutine.status(worker) ~= "dead" then
            C_Timer.After(0, step)
            return
        end
        pending[kind] = nil
        if not ok then report("Lookup failed: " .. tostring(err)); return end
        local title = input:lower():gsub("(%a)([%w']*)", function(a, rest) return a:upper() .. rest end)
        local ids = entity.IdsByName(input) or entity.IdsByName(title)
        if not ids then
            report("Unknown " .. kind .. ". Try its exact name or ID.")
        elseif #ids > 1 and choose then
            choose(ids, finish)
        elseif #ids > 1 then
            report("Multiple matches. Use a numeric ID: " .. table.concat(ids, ", "))
        else
            finish(ids[1])
        end
    end
    report("Looking up " .. input .. " in QuestieDB...")
    step()
end

function ns.database()
    if connect() then return db, maps end
end

function ns.friendly(npc)
    local side = UnitFactionGroup("player") == "Horde" and "H" or "A"
    local faction = db.Npc.Get(npc, "friendlyToFaction")
    return not faction or faction == "AH" or faction == side
end

-- Shopping and quest alerts share one dismissible card.
local notices = {}
local card = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
card:SetSize(330, 100)
card:SetPoint("TOP", UIParent, "TOP", 0, -130)
card:SetFrameStrata("HIGH")
card:SetBackdrop({ bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })
card:SetBackdropColor(.045, .055, .075, .96)
card:SetBackdropBorderColor(.75, .58, .24)
card:Hide()
local heading = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
heading:SetPoint("TOP", 0, -12)
heading:SetWidth(304)
local detail = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
detail:SetPoint("TOP", 0, -40)
detail:SetWidth(310)

local function updateCard()
    for i = #notices, 1, -1 do
        local notice = notices[i]
        if not notice.valid() then
            table.remove(notices, i)
        end
    end
    local notice = notices[1]
    if not notice then card:Hide(); return end
    heading:SetText(notice.title)
    detail:SetText(notice.detail)
    local top = 18 + heading:GetStringHeight()
    detail:SetPoint("TOP", 0, -top)
    card:SetHeight(top + detail:GetStringHeight() + 46)
    card:Show()
end

local open = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
open:SetSize(126, 24)
open:SetPoint("BOTTOMRIGHT", card, "BOTTOM", -4, 10)
open:SetText("Open errands")
open:SetScript("OnClick", function()
    if not ForeverErrandsFrame:IsShown() then SlashCmdList.FOREVERERRANDS("") end
end)
local dismiss = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
dismiss:SetSize(100, 24)
dismiss:SetPoint("BOTTOMLEFT", card, "BOTTOM", 4, 10)
dismiss:SetText("Dismiss")
dismiss:SetScript("OnClick", function()
    table.remove(notices, 1)
    updateCard()
end)

ns.updateCard = updateCard
function ns.notify(title, message, valid, priority)
    local notice = {title = title, detail = message, valid = valid}
    if priority then table.insert(notices, 1, notice) else table.insert(notices, notice) end
    updateCard()
end
