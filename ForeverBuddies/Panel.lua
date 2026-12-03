local _, addon = ...
local visibleRows = 6
local page = 1
local rows = {}

local panel = CreateFrame("Frame", "ForeverBuddiesPanel", UIParent, "BackdropTemplate")
panel:SetSize(560, 320)
panel:SetPoint("CENTER", 0, 70)
panel:SetFrameStrata("DIALOG")
panel:SetClampedToScreen(true)
panel:SetMovable(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart", panel.StartMoving)
panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
panel:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
panel:SetBackdropColor(0.045, 0.07, 0.09, 0.96)
panel:SetBackdropBorderColor(0.40, 0.57, 0.57)
panel:Hide()
table.insert(UISpecialFrames, "ForeverBuddiesPanel")

local function label(parent, font, x, y, text)
    local region = parent:CreateFontString(nil, "OVERLAY", font)
    region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    region:SetJustifyH("LEFT")
    region:SetText(text)
    return region
end

local function button(parent, text, x, y, width, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 23)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b:SetText(text)
    b:SetScript("OnClick", action)
    return b
end

label(panel, "GameFontNormalLarge", 18, 16, "小伙伴组队")
local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -3, -3)
local roster = CreateFrame("Frame", nil, panel)
roster:SetAllPoints(panel)
local form = CreateFrame("Frame", nil, panel)
form:SetAllPoints(panel)
form:Hide()

local status = label(roster, "GameFontHighlightSmall", 19, 47, "")
label(roster, "GameFontNormal", 19, 78, "在线角色")
label(roster, "GameFontNormal", 262, 78, "伙伴聊天")
local divider = roster:CreateTexture(nil, "ARTWORK")
divider:SetColorTexture(0.24, 0.35, 0.36, 0.8)
divider:SetPoint("TOPLEFT", 244, -76)
divider:SetPoint("BOTTOMLEFT", 244, 16)
divider:SetWidth(1)

local chat = CreateFrame("ScrollingMessageFrame", nil, roster)
chat:SetPoint("TOPLEFT", roster, "TOPLEFT", 262, -101)
chat:SetPoint("BOTTOMRIGHT", roster, "BOTTOMRIGHT", -17, 54)
chat:SetFontObject(GameFontHighlight)
chat:SetJustifyH("LEFT")
chat:SetFading(false)
chat:SetMaxLines(100)
chat:EnableMouseWheel(true)
chat:SetScript("OnMouseWheel", function(self, delta)
    if delta > 0 then self:ScrollUp() else self:ScrollDown() end
end)

function addon.Note(text)
    chat:AddMessage(text, 1, 0.80, 0.40)
end

function addon.ClearRoomChat()
    chat:Clear()
end

function addon.Message(sender, message)
    chat:AddMessage("|cff80d7bd" .. sender .. "|r  " .. message)
end

for i = 1, visibleRows do
    local row = CreateFrame("Frame", nil, roster)
    row:SetPoint("TOPLEFT", 18, -99 - (i - 1) * 28)
    row:SetSize(213, 24)
    row.text = label(row, "GameFontHighlight", 0, 5, "")
    row.text:SetWidth(144)
    row.text:SetWordWrap(false)
    row.invite = button(row, "邀请", 150, 0, 62, function()
        addon.Invite(row.member)
    end)
    rows[i] = row
end

local refresh
local prev = button(roster, "‹", 18, 279, 34, function()
    page = page - 1
    refresh()
end)
local pageNumber = label(roster, "GameFontHighlightSmall", 62, 285, "")
local nextPage = button(roster, "›", 99, 279, 34, function()
    page = page + 1
    refresh()
end)
button(roster, "刷新", 155, 279, 75, function()
    addon.Join()
    refresh()
end)
local talk = button(roster, "频道发言", 262, 279, 95, addon.Chat)

refresh = function()
    local members, description = addon.Roster()
    local pages = math.max(1, math.ceil(#members / visibleRows))
    page = math.max(1, math.min(page, pages))
    pageNumber:SetText(page .. "/" .. pages)
    status:SetText(description)
    prev:SetEnabled(page > 1)
    nextPage:SetEnabled(page < pages)
    talk:SetEnabled(addon.ChannelNumber() ~= nil)
    for i, row in ipairs(rows) do
        local name = members[(page - 1) * visibleRows + i]
        row.member = name
        row:SetShown(name ~= nil)
        if name then
            local isSelf = addon.IsSelf(name)
            row.text:SetText(Ambiguate(name, "short"))
            row.invite:SetText(isSelf and "自己" or "邀请")
            row.invite:SetEnabled(not isSelf)
        end
    end
end

local pending = false
function addon.QueueRefresh()
    if pending or not panel:IsShown() or form:IsShown() then return end
    pending = true
    C_Timer.After(0.12, function()
        pending = false
        if panel:IsShown() and roster:IsShown() then refresh() end
    end)
end

label(form, "GameFontNormal", 20, 55, "小队设置")
label(form, "GameFontHighlight", 20, 80, "和同服同阵营的伙伴填写相同的代号和口令。")
label(form, "GameFontNormal", 20, 122, "小队代号")
label(form, "GameFontNormal", 20, 174, "频道口令")

local function editField(name, top)
    local box = CreateFrame("EditBox", name, form, "InputBoxTemplate")
    box:SetSize(215, 30)
    box:SetPoint("TOPLEFT", form, "TOPLEFT", 96, -top)
    box:SetAutoFocus(false)
    return box
end

local codeBox = editField("ForeverBuddiesCodeInput", 111)
local passwordBox = editField("ForeverBuddiesPasswordInput", 163)
passwordBox:SetPassword(true)
label(form, "GameFontHighlightSmall", 327, 122, "4 至 16 位英文字母")
label(form, "GameFontHighlightSmall", 327, 174, "6 至 20 位字母或数字，区分大小写")
local feedback = label(form, "GameFontHighlight", 20, 223, "")
feedback:SetTextColor(1, 0.65, 0.42)

local function showRoster()
    form:Hide()
    roster:Show()
    refresh()
end

function addon.ShowSavedRoom()
    if panel:IsShown() then showRoster() end
end

local function cancelForm()
    if addon.room then showRoster() else panel:Hide() end
end

local function showForm()
    local db = type(ForeverBuddiesRoomDB) == "table" and ForeverBuddiesRoomDB
    roster:Hide()
    form:Show()
    codeBox:SetText(db and db.code or "")
    passwordBox:SetText(db and db.password or "")
    feedback:SetText("")
end

local function save()
    local ok, err = addon.SaveRoom(codeBox:GetText(), passwordBox:GetText())
    if ok then showRoster() else feedback:SetText(err) end
end

codeBox:SetScript("OnTabPressed", function() passwordBox:SetFocus() end)
passwordBox:SetScript("OnTabPressed", function() codeBox:SetFocus() end)
codeBox:SetScript("OnEnterPressed", function() passwordBox:SetFocus() end)
passwordBox:SetScript("OnEnterPressed", save)
codeBox:SetScript("OnEscapePressed", cancelForm)
passwordBox:SetScript("OnEscapePressed", cancelForm)
form:SetScript("OnHide", function()
    codeBox:ClearFocus()
    passwordBox:ClearFocus()
    passwordBox:SetText("")
end)
button(form, "保存并加入", 20, 274, 110, save)
button(form, "取消", 141, 274, 70, cancelForm)
button(roster, "小队设置", 449, 279, 92, showForm)

-- 事件负责即时刷新，低频重读处理频道名单分批到达或客户端重新排序。
local ticker
panel:SetScript("OnShow", function()
    page = 1
    addon.Join()
    if addon.room then showRoster() else showForm() end
    ticker = C_Timer.NewTicker(3, function()
        if roster:IsShown() then refresh() end
    end)
end)
panel:SetScript("OnHide", function()
    if ticker then ticker:Cancel(); ticker = nil end
end)

function ForeverBuddies_Toggle()
    panel:SetShown(not panel:IsShown())
end
SLASH_FOREVERBUDDIES1 = "/xbdy"
SlashCmdList["FOREVERBUDDIES"] = ForeverBuddies_Toggle
