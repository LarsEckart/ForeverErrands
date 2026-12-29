local addon, shopping = ...
local quests = shopping.quests
local prof = shopping.professions
local tasks
local anywhere = "Anywhere"
local locations = {
    "Booty Bay", "Undercity", "Orgrimmar", "Thunder Bluff", "Stormwind City",
    "Ironforge", "Darnassus", "Ratchet", "Gadgetzan", "The Crossroads",
    "Tarren Mill", "Grom'gol Base Camp", "Brill", "Goldshire", "Darkshire",
    "Lakeshire", "Menethil Harbor", "Southshore", "Everlook", "Freewind Post",
    "Camp Taurajo", "Stonard", "Kargath", "Cenarion Hold", "Auberdine",
    "Aerie Peak", "Light's Hope Chapel", "Marshal's Refuge", "Feathermoon Stronghold",
    "Alterac Mountains", "Arathi Highlands", "Ashenvale", "Azshara", "Badlands",
    "Blasted Lands", "Burning Steppes", "Darkshore", "Deadwind Pass", "Desolace",
    "Dun Morogh", "Durotar", "Duskwood", "Dustwallow Marsh", "Eastern Plaguelands",
    "Elwynn Forest", "Felwood", "Feralas", "Hillsbrad Foothills", "Loch Modan",
    "Moonglade", "Mulgore", "Redridge Mountains", "Searing Gorge", "Silithus",
    "Silverpine Forest", "Stonetalon Mountains", "Stranglethorn Vale",
    "Swamp of Sorrows", "Tanaris", "Teldrassil", "The Barrens", "The Hinterlands",
    "Thousand Needles", "Tirisfal Glades", "Un'Goro Crater", "Western Plaguelands",
    "Westfall", "Wetlands", "Winterspring",
}
table.sort(locations)

local function clean(text)
    return (text:gsub("|", ""):match("^%s*(.-)%s*$"))
end

local function places()
    return { GetSubZoneText() or "", GetZoneText() or "", GetRealZoneText() or "" }
end

local function here(place, names)
    if place == anywhere then return false end
    for _, name in ipairs(names) do
        if name:lower() == place:lower() then return true end
    end
    return false
end

local function panel(parent, name)
    local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetBackdrop({ bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })
    f:SetBackdropColor(.045, .055, .075, .98)
    f:SetBackdropBorderColor(.52, .4, .2)
    f:EnableMouse(true)
    return f
end

local function button(parent, text, x, y, width, click)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetText(text)
    b:SetScript("OnClick", click)
    return b
end

local win = panel(UIParent, "ForeverErrandsFrame")
win:SetSize(380, 404)
win:SetPoint("CENTER")
win:SetFrameStrata("DIALOG")
win:SetMovable(true)
win:SetClampedToScreen(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving)
win:SetScript("OnDragStop", win.StopMovingOrSizing)
win:Hide()
table.insert(UISpecialFrames, "ForeverErrandsFrame")
local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -14)
title:SetText("ForeverErrands")
local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -3, -3)

local function input(label, y, width, parent, x)
    parent, x = parent or win, x or 16
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("TOPLEFT", x, -y-5)
    caption:SetText(label)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 24)
    box:SetPoint("TOPLEFT", x+68, -y)
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    return box
end

local task = input("Errand", 44, 278)
local place = input("Where", 75, 181)
place:SetText(anywhere)
local form = CreateFrame("Frame", nil, win)
form:SetPoint("TOPLEFT", 0, -106)
form:SetSize(380, 52)
form:Hide()
local skill = input("Skill", 0, 140, form)
local rank = input("Rank", 0, 57, form, 237)
rank:SetNumeric(true)
rank:SetMaxLetters(4)
local hint = form:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hint:SetPoint("TOPLEFT", 16, -30)
prof.bind(win, task, skill, rank, hint)
local function updateForm()
    local visible = clean(place:GetText()):lower() == prof.label:lower()
    if not visible and form:IsShown() then prof.reset() end
    form:SetShown(visible)
    win:SetHeight(visible and 458 or 404)
end
local body = CreateFrame("Frame", nil, win)
body:SetPoint("BOTTOMLEFT")
body:SetSize(380, 294)
local menu = panel(win)
menu:SetPoint("TOPLEFT", 78, -100)
menu:SetFrameLevel(win:GetFrameLevel() + 20)
menu:Hide()
local options, matches, offset = {}, {}, 0
local pickQuest

local function drawMenu()
    for i, b in ipairs(options) do
        local name = matches[offset+i]
        if name then
            b:SetWidth(pickQuest and 278 or 207)
            b:SetText(pickQuest and name.label or name)
            b:Show()
        else
            b:Hide()
        end
    end
    menu:SetSize(pickQuest and 286 or 215, 8 + 24 * math.min(#options, #matches))
    menu:SetShown(#matches > 0)
end

local function search(query)
    matches, offset, pickQuest = {}, 0, nil
    local seen = {}
    local function include(name)
        local key = name:lower()
        if key ~= "" and not seen[key] and key:find(query, 1, true) then
            seen[key] = true
            table.insert(matches, name)
        end
    end
    include(anywhere)
    include(shopping.label)
    include(quests.label)
    include(prof.label)
    for _, name in ipairs(places()) do include(name) end
    for i = #tasks, 1, -1 do include(tasks[i].place) end
    for _, name in ipairs(locations) do include(name) end
    drawMenu()
end

local function selectPlace(name)
    place:SetText(name)
    updateForm()
    place:ClearFocus()
    menu:Hide()
    task:SetFocus()
    if name == quests.label and task:GetText() == "" then
        shopping.report("Enter a quest title or ID, e.g. Beach Bot or 84135.")
    elseif name == shopping.label and task:GetText() == "" then
        print("|cffffcc55ForeverErrands|r Enter an item name or ID, e.g. Simple Wood or 4470.")
    end
end

for i = 1, 7 do
    options[i] = button(menu, "", 4, 4+(i-1)*24, 207, function(self)
        if pickQuest then
            local finish, id = pickQuest, matches[offset + i].id
            menu:Hide()
            pickQuest = nil
            finish(id)
        else
            selectPlace(self:GetText())
        end
    end)
end
menu:EnableMouseWheel(true)
menu:SetScript("OnMouseWheel", function(_, delta)
    offset = math.max(0, math.min(#matches-#options, offset-delta))
    drawMenu()
end)
place:SetScript("OnEditFocusGained", function(self)
    self:HighlightText()
    search("")
end)
place:SetScript("OnTextChanged", function(self, user)
    updateForm()
    if user then search(clean(self:GetText()):lower()) end
end)
place:SetScript("OnEscapePressed", function(self)
    menu:Hide()
    self:ClearFocus()
end)
button(win, "v", 266, 75, 26, function()
    if menu:IsShown() then
        menu:Hide()
        place:ClearFocus()
    else
        place:SetFocus()
        search("")
    end
end)
task:SetScript("OnEditFocusGained", function() menu:Hide() end)
task:SetScript("OnTabPressed", function()
    if form:IsShown() then skill:SetFocus() else place:SetFocus() end
end)
skill:SetScript("OnTabPressed", function() rank:SetFocus() end)
task:SetScript("OnTextChanged", function(self, user)
    if user and form:IsShown() then prof.editText() end
    if pickQuest then menu:Hide(); pickQuest = nil end
end)

-- The same editor serves the add form and saved rows. Only Save changes a note.
local draft, editing
local editor = panel(win)
editor:SetAllPoints(win)
editor:SetFrameLevel(win:GetFrameLevel() + 30)
editor:Hide()
local heading = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
heading:SetPoint("TOPLEFT", 16, -16)
heading:SetText("Description")
local subject = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
subject:SetPoint("TOPLEFT", 16, -46)
subject:SetWidth(348)
subject:SetJustifyH("LEFT")
subject:SetMaxLines(2)
local scroll = CreateFrame("ScrollFrame", nil, editor, "InputScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 20, -90)
scroll:SetSize(340, 244)
local note = scroll.EditBox
note:SetWidth(320)
note:SetAutoFocus(false)
note:SetMultiLine(true)
note:SetMaxLetters(500)
local function openDescription(item)
    menu:Hide()
    editing = item
    local text = item and item.description or nil
    if not item then text = draft end
    subject:SetText(item and item.text or clean(task:GetText()))
    editor:Show()
    note:SetText(text or "")
    note:SetCursorPosition(0)
    note:SetFocus()
end
local describe = button(win, "Description", 221, 8, 120, function() openDescription() end)
local function setDraft(value)
    draft = value
    describe:SetText(value and "Edit description" or "Description")
end
local function cancel()
    note:ClearFocus()
    editor:Hide()
    editing = nil
end
note:SetScript("OnEscapePressed", cancel)
button(editor, "Cancel", 176, 360, 90, cancel)
button(editor, "Save", 274, 360, 90, function()
    local text = clean(note:GetText())
    if text == "" then text = nil end
    if editing then editing.description = text else setDraft(text) end
    cancel()
end)

-- Lookups may finish later. Keep the note with the submitted errand.
local function applyDraft(item, text)
    if not text then return end
    item.description = text
    if draft == text then setDraft(nil) end
end

local rows, page, completed = {}, 1, false
local refresh
local function refreshIfOpen()
    if win:IsShown() then refresh() end
end
local filter = button(body, "Completed", 14, 256, 110, function()
    completed, page = not completed, 1
    refresh()
end)
local prev = button(body, "<", 250, 256, 30, function() page = page-1; refresh() end)
local nextPage = button(body, ">", 336, 256, 30, function() page = page+1; refresh() end)
local count = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("TOP", body, "TOPLEFT", 308, -262)
local empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("CENTER", body, "CENTER", 0, 19)

for i = 1, 6 do
    local row = CreateFrame("Button", nil, body)
    rows[i] = row
    row:SetSize(350, 40)
    row:SetPoint("TOPLEFT", 15, -2-(i-1)*41)
    row:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(26, 26)
    row.check:SetPoint("LEFT")
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("TOPLEFT", 32, -4)
    row.label:SetSize(315, 16)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.location = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.location:SetPoint("TOPLEFT", 32, -22)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.item.place)
        GameTooltip:AddLine(self.item.text, 1, 1, 1, true)
        if self.item.description then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(self.item.description, 1, 1, 1, true)
        end
        if self.item.questID then quests.tooltip(self.item) end
        if self.item.skill then GameTooltip:AddLine(prof.status(self.item)) end
        GameTooltip:AddLine("Click to edit description", .6, .8, 1)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        openDescription(self.item)
    end)
    row.check:SetScript("OnClick", function()
        row.item.done = not completed
        if row.item.itemID then shopping.sync(tasks) end
        if row.item.questID then quests.sync(tasks, refreshIfOpen) end
        if row.item.skill then prof.sync(tasks, refreshIfOpen) end
        refresh()
    end)
end

local function isLocal(item, names, map)
    if item.itemID then return shopping.hasSeller(item.itemID, map) end
    if item.questID then return quests.hasStarter(item.questID, map) end
    return not item.skill and here(item.place, names)
end

refresh = function()
    local names = places()
    local map = not completed and C_Map.GetBestMapForUnit("player")
    local visible, others = {}, {}
    -- Group before paging, keeping newest first without moving saved errands.
    for i = #tasks, 1, -1 do
        local item = tasks[i]
        if (item.done or false) == completed then
            if completed or isLocal(item, names, map) then
                table.insert(visible, item)
            else
                table.insert(others, item)
            end
        end
    end
    for _, item in ipairs(others) do table.insert(visible, item) end
    local pages = math.max(1, math.ceil(#visible/#rows))
    page = math.max(1, math.min(page, pages))
    prev:SetEnabled(page > 1)
    nextPage:SetEnabled(page < pages)
    count:SetText(page .. "/" .. pages)
    filter:SetText(completed and "Active" or "Completed")
    title:SetText(completed and "Completed errands" or "ForeverErrands")
    empty:SetText(completed and "No completed errands." or "All caught up!")
    empty:SetShown(#visible == 0)
    for i, row in ipairs(rows) do
        local item = visible[(page-1)*#rows+i]
        row.item = item
        row:SetShown(item ~= nil)
        if item then
            row.check:SetChecked(completed)
            row.label:SetText(item.text)
            row.location:SetText(item.skill and prof.status(item) or item.questID and quests.status(item) or
                (here(item.place, names) and "|cff70ed94Here: " .. item.place .. "|r" or item.place))
        end
    end
end

local function buy(input, fromWindow)
    local description = fromWindow and draft
    shopping.find(input, function(id, text)
        local existing
        for _, item in ipairs(tasks) do
            if item.itemID == id then existing = item; break end
        end
        if existing then
            existing.done = false
        else
            existing = {text = text, place = shopping.label, itemID = id}
            table.insert(tasks, existing)
        end
        applyDraft(existing, description)
        shopping.sync(tasks)
        print("|cffffcc55ForeverErrands|r Watching for nearby vendors: " .. text)
        if win:IsShown() then
            if fromWindow and clean(task:GetText()) == input then task:SetText("") end
            completed, page = false, 1
            refresh()
        end
    end)
end

local function addQuest(input, fromWindow)
    local description = fromWindow and draft
    local function choose(entries, finish)
        if not win:IsShown() or clean(task:GetText()) ~= input or
                clean(place:GetText()):lower() ~= quests.label:lower() then return end
        place:ClearFocus()
        task:ClearFocus()
        matches, offset, pickQuest = entries, 0, finish
        drawMenu()
    end
    quests.find(input, function(id, name, watch)
        local existing
        for _, item in ipairs(tasks) do
            if item.questID == id then existing = item; break end
        end
        if not existing then
            existing = {questID = id, text = name, place = quests.label}
            table.insert(tasks, existing)
        end
        existing.done = false
        applyDraft(existing, description)
        quests.sync(tasks, refreshIfOpen, id, watch)
        shopping.report(name .. ": " .. quests.status(existing))
        if fromWindow and clean(task:GetText()) == input then task:SetText("") end
        completed, page = false, 1
        refreshIfOpen()
    end, fromWindow and choose)
end

local function add()
    local text, name = clean(task:GetText()), clean(place:GetText())
    if text == "" then task:SetFocus(); return end
    if name:lower() == prof.label:lower() then
        menu:Hide()
        local saved = prof.save(tasks, text)
        if saved then
            applyDraft(saved, draft)
            task:SetText("")
            task:SetFocus()
            completed, page = false, 1
            prof.sync(tasks, refreshIfOpen)
            refresh()
        end
        return
    end
    if name:lower() == quests.label:lower() then
        menu:Hide()
        addQuest(text, true)
        return
    end
    if name:lower() == shopping.label:lower() then
        menu:Hide()
        buy(text, true)
        return
    end
    if name == "" or name:lower() == "anywhere" then name = anywhere end
    table.insert(tasks, {text = text, place = name, description = draft})
    setDraft(nil)
    task:SetText("")
    selectPlace(name)
    completed, page = false, 1
    refresh()
end
button(win, "Add", 298, 75, 68, add)
task:SetScript("OnEnterPressed", add)
rank:SetScript("OnEnterPressed", add)
skill:SetScript("OnEnterPressed", function() rank:SetFocus() end)
place:SetScript("OnEnterPressed", function()
    local query = clean(place:GetText()):lower()
    if menu:IsShown() and query ~= "" then
        for _, name in ipairs(matches) do
            if name:lower() == query then selectPlace(name); add(); return end
        end
        if #matches == 1 then selectPlace(matches[1]) end
    end
    add()
end)
win:SetScript("OnHide", function()
    cancel()
    menu:Hide()
    task:ClearFocus()
    place:ClearFocus()
    skill:ClearFocus()
    rank:ClearFocus()
end)
SLASH_FOREVERERRANDS1 = "/todo"
SLASH_FOREVERERRANDS2 = "/errands"
SlashCmdList.FOREVERERRANDS = function(message)
    if clean(message or ""):lower() == "debug" then shopping.debug(); return end
    local input = clean(message or ""):match("^[Bb][Uu][Yy]%s+(.+)$")
    if input then buy(input); return end
    local quest = clean(message or ""):match("^[Qq][Uu][Ee][Ss][Tt]%s+(.+)$")
    if quest then addQuest(quest); return end
    if win:IsShown() then win:Hide(); return end
    completed, page = false, 1
    refresh()
    win:Show()
    task:SetFocus()
end

-- Track locations rather than events: several zone events can fire per crossing.
local inside = {}
local function checkArrival()
    local current, names = {}, places()
    for _, item in ipairs(tasks) do
        if not item.done and not item.itemID and not item.questID and not item.skill and here(item.place, names) then
            current[item.place] = true
            if not inside[item.place] then
                local message = item.place .. ": " .. item.text
                print("|cffffcc55ForeverErrands|r " .. message .. "  (/todo)")
                UIErrorsFrame:AddMessage(message, 1, .82, .25)
            end
        end
    end
    inside = current
    if win:IsShown() then refresh() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addon then return end
        self:UnregisterEvent(event)
        ForeverErrandsDB = ForeverErrandsDB or {}
        tasks = ForeverErrandsDB
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("ZONE_CHANGED")
        self:RegisterEvent("ZONE_CHANGED_INDOORS")
        self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    else
        if event == "PLAYER_ENTERING_WORLD" then
            shopping.sync(tasks)
            quests.sync(tasks, refreshIfOpen)
            prof.sync(tasks, refreshIfOpen)
        end
        checkArrival()
    end
end)
