local _, ns = ...
local prof = { label = "Profession" }
ns.professions = prof
local active, ranks, notices = {}, {}, {}
local refresh, atBank, pending

local function readSkills()
    local result = {}
    local function remember(name, rank)
        if name and rank then result[name:lower()] = rank end
    end
    if GetProfessions and GetProfessionInfo then
        for _, index in pairs({ GetProfessions() }) do
            local name, _, rank = GetProfessionInfo(index)
            remember(name, rank)
        end
    end
    if C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo then
        for i = 1, C_SkillInfo.GetNumSkillLines() do
            local line = C_SkillInfo.GetSkillLineInfo(i)
            if line and not line.isHeader then remember(line.name, line.rank) end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank = GetSkillLineInfo(i)
            if not header then remember(name, rank) end
        end
    end
    return result
end

local requirement = (ITEM_MIN_SKILL or "Requires %s (%d)"):gsub("%%%d%$", "%%")
requirement = requirement:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
requirement = "^" .. requirement:gsub("%%s", "(.-)"):gsub("%%d", "(%%d+)") .. "$"

local function scan(link)
    if not C_TooltipInfo or not C_TooltipInfo.GetHyperlink then return end
    local data = C_TooltipInfo.GetHyperlink(link)
    local skill, target, known
    for _, line in ipairs(data and data.lines or {}) do
        local text = (line.leftText or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        if text == ITEM_SPELL_KNOWN or text == ITEM_ALREADY_KNOWN or text:lower() == "already known" then
            known = true
        end
        local name, rank = text:match(requirement)
        if name and rank then skill, target = name, tonumber(rank) end
    end
    return skill, target, known
end

local function learned(item, spell)
    if not item.patternID then return false end
    if item.recipeSpell then
        if spell == item.recipeSpell then return true end
        local knows = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
        if knows and knows(item.recipeSpell) then return true end
    end
    -- Some Forever recipes have no taught spell in QuestieDB. Never infer
    -- learning just from the item leaving the bags (it may have been banked).
    local _, _, known = scan("item:" .. item.patternID)
    return known
end

local function progress(item)
    local rank = ranks[item.skill:lower()]
    local label = ("%s %s/%d"):format(item.skill, rank or "?", item.targetRank)
    return label, rank and rank >= item.targetRank
end

function prof.status(item)
    local label, ready = progress(item)
    if item.done then return label end
    if ready then label = "|cff70ed94Ready: " .. label .. "|r" end
    if item.banked then label = label .. "  •  In bank" end
    return label
end

local function alert(item, label, bank)
    local token = {}
    notices[item] = token
    local detail = label
    if item.patternID then
        if bank or item.banked then
            detail = label .. " — Retrieve from your bank"
        elseif not item.carried then
            detail = label .. " — Check your bank"
        end
    end
    ns.report(item.text .. ": " .. detail)
    ns.notify(item.text, detail, function() return notices[item] == token end, bank)
end

local function check(spell)
    if not next(active) then return end
    ranks = readSkills()
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for item in pairs(active) do
        if learned(item, spell) then
            item.done, active[item], notices[item] = true, nil, nil
        else
            if item.patternID and count then
                local carried = (count(item.patternID, false) or 0) > 0
                if carried then
                    if item.banked then notices[item] = nil end
                    item.banked = nil
                elseif atBank then
                    item.banked = (count(item.patternID, true) or 0) > 0 or nil
                end
                item.carried = carried or nil
            end
            local label, ready = progress(item)
            if ready and atBank and item.banked and not active[item].bankAlert then
                active[item].bankAlert = true
                item.skillNotified = true
                alert(item, label, true)
            elseif ready and not item.skillNotified then
                item.skillNotified = true
                alert(item, label, false)
            end
        end
    end
    ns.updateCard()
    refresh()
end

function prof.sync(tasks, onChange)
    refresh = onChange
    local nextActive = {}
    for _, item in ipairs(tasks) do
        if item.skill and not item.done then nextActive[item] = active[item] or {} end
    end
    for item in pairs(active) do
        if not nextActive[item] then notices[item] = nil end
    end
    active = nextActive
    ns.updateCard()
    check()
end

local events = CreateFrame("Frame")
for _, event in ipairs({"SKILL_LINES_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
        "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "NEW_RECIPE_LEARNED"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, id)
    if event == "BANKFRAME_OPENED" then
        atBank = true
    elseif event == "BANKFRAME_CLOSED" then
        atBank = false
        for _, state in pairs(active) do state.bankAlert = nil end
    elseif event == "NEW_RECIPE_LEARNED" then
        check(id)
    end
    if pending or not next(active) then return end
    pending = true
    C_Timer.After(0.25, function() pending = nil; check() end)
end)

-- Only capture item links while the profession form is selected.
function prof.bind(win, task, skill, target, hint)
    local patternID
    local function capture(link)
        if not win:IsShown() or not skill:IsVisible() then return end
        if not IsShiftKeyDown() or type(link) ~= "string" then return end
        local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        if chat and chat:HasFocus() then return end
        local id = tonumber(link:match("item:(%d+)"))
        if not id then return end
        local getInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
        if getInfo then
            local _, _, _, _, _, class = getInfo(id)
            if class and class ~= 9 then hint:SetText("Choose a recipe or pattern."); return end
        end
        local name = link:match("%[(.-)%]")
        if not name then return end
        local profession, rank, known = scan(link)
        if known then hint:SetText("You already know this recipe."); return end
        patternID = id
        task:SetText(name)
        task:SetCursorPosition(0)
        skill:SetText(profession or "")
        target:SetText(rank and tostring(rank) or "")
        hint:SetText(rank and "Pattern linked. Click Add to watch it." or "Pattern linked. Enter the skill and rank.")
    end
    if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", capture) end
    if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", capture) end

    function prof.reset()
        patternID = nil
        skill:SetText("")
        target:SetText("")
        hint:SetText("Shift-click a pattern or enter a skill and rank.")
    end
    function prof.editText()
        if patternID then prof.reset() end
    end
    function prof.save(tasks, text)
        local name = skill:GetText():gsub("|", ""):match("^%s*(.-)%s*$")
        local rank = tonumber(target:GetText())
        if name == "" or not rank or rank < 1 or rank ~= math.floor(rank) then
            hint:SetText("Enter a skill and rank, e.g. Tailoring and 225.")
            return false
        end
        local item
        for _, old in ipairs(tasks) do
            if patternID and old.patternID == patternID then item = old; break end
        end
        if not item then item = {}; table.insert(tasks, item) end
        item.text, item.place, item.skill, item.targetRank = text, prof.label, name, rank
        item.patternID, item.done, item.skillNotified = patternID, false, nil
        if patternID then
            local db = ns.database()
            local spell = db and db.Item.Get(patternID, "teachesSpell")
            item.recipeSpell = spell and spell > 0 and spell or nil
        end
        prof.reset()
        return true
    end
    prof.reset()
end
