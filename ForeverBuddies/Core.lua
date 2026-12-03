local _, addon = ...
local room, key
local joinTime, joinError, attachedNumber

function addon.SetRoom(name, password)
    if room == name and addon.password == password then return end
    local previous = room
    room, key = name, name:lower()
    addon.room, addon.password = name, password
    attachedNumber, joinTime, joinError = nil, nil, nil
    if previous then
        local number, channelName = GetChannelName(previous)
        if number and number > 0 then
            if DEFAULT_CHAT_FRAME:ContainsChannel(channelName) then
                DEFAULT_CHAT_FRAME:RemoveChannel(channelName)
            end
            LeaveChannelByName(previous)
            if previous == name then
                C_Timer.After(1, function()
                    if room == name and not joinError then addon.Join() end
                end)
            end
        end
        addon.ClearRoomChat()
    end
end

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

function addon.ChannelNumber()
    if not room then return end
    local number, name = GetChannelName(room)
    if number and number > 0 and name and name:lower() == key then
        return number
    end
end

function addon.Join()
    if not room or addon.ChannelNumber() or (joinTime and GetTime() - joinTime < 5) then return end
    joinTime = GetTime()
    joinError = nil
    -- 临时频道跟随游戏会话，每次登录由插件重新加入。
    JoinTemporaryChannel(room, addon.password)
end

local function displayChannel(number)
    -- 发送聊天用频道号；读取成员用频道面板中的索引。两者可能不同。
    for index = 1, GetNumDisplayChannels() do
        local name, header, _, channelNumber, count = GetChannelDisplayInfo(index)
        if not header and channelNumber == number and name and name:lower() == key then
            return index, count or 0
        end
    end
end

function addon.Roster()
    local members = {}
    if not room then return members, "点击「小队设置」填写代号和口令。" end
    local number = addon.ChannelNumber()
    if not number then
        if joinError then return members, joinError end
        if joinTime and GetTime() - joinTime < 8 then return members, "正在加入伙伴频道…" end
        return members, "未连接 · 点击「刷新」重试"
    end
    local index, count = displayChannel(number)
    if not index then return members, "等待游戏载入频道名单…" end
    if GetSelectedDisplayChannel() ~= index then
        if ChannelFrame and ChannelFrame:IsShown() then
            return members, "关闭游戏自带的频道窗口即可同步名单"
        end
        SetSelectedDisplayChannel(index)
    end
    for slot = 1, count do
        local name = C_ChatInfo.GetChannelRosterInfo(index, slot)
        if readable(name) and name and name ~= "" then
            members[#members + 1] = name
        end
    end
    table.sort(members)
    if #members < count or count == 0 then
        return members, "正在同步在线角色…"
    end
    return members, string.format("频道在线 %d 人", count)
end

function addon.IsSelf(name)
    -- 房间仅供同服同阵营角色使用。频道有时会附带服务器后缀。
    return (name:match("^[^-]+") or name) == UnitName("player")
end

function addon.Invite(name)
    if not name or addon.IsSelf(name) then return end
    local members = addon.Roster()
    for _, current in ipairs(members) do
        if current == name then
            if IsInGroup() and not C_PartyInfo.CanInvite() then
                addon.Note("当前队伍没有邀请权限。")
                return
            end
            C_PartyInfo.InviteUnit(name)
            return
        end
    end
    addon.Note("对方已离开频道，或名单仍在同步。")
end

function addon.Chat()
    local number = addon.ChannelNumber()
    if not number then
        addon.Note("尚未加入伙伴频道，请点击「刷新」。")
        return
    end
    -- 用游戏自己的输入框发言，保留输入法、物品链接和服务器的发送结果。
    local editBox = ChatFrameUtil.ChooseBoxForSend(DEFAULT_CHAT_FRAME)
    if editBox:HasFocus() then
        local draft = editBox:GetText()
        if not readable(draft) or draft ~= "" then
            addon.Note("请先发送或清空聊天输入框中的草稿。")
            return
        end
    end
    ChatFrameUtil.OpenChat("", DEFAULT_CHAT_FRAME)
    editBox:SetChannelTarget(number)
    editBox:SetChatType("CHANNEL")
    editBox:UpdateHeader()
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "CHANNEL_UI_UPDATE", "CHANNEL_ROSTER_UPDATE",
    "CHANNEL_COUNT_UPDATE", "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHANNEL_LEFT",
}) do
    events:RegisterEvent(event)
end

local function attachChat()
    local number = addon.ChannelNumber()
    if number and number ~= attachedNumber then
        local _, name = GetChannelName(room)
        if not DEFAULT_CHAT_FRAME:ContainsChannel(name) then
            DEFAULT_CHAT_FRAME:AddChannel(name)
        end
        joinTime, joinError = nil, nil
    end
    attachedNumber = number
end

local noticeText = {
    WRONG_PASSWORD = "频道口令不符，请点击「小队设置」修改。",
    BANNED = "当前角色已被该频道封禁。",
    THROTTLED = "操作太频繁，请稍后刷新。",
}

events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        local login, reload = ...
        if login or reload then
            C_Timer.After(1, function() addon.Join(); attachChat() end)
            C_Timer.After(10, function()
                if not joinError then addon.Join() end
                attachChat()
            end)
            print("|cff80d7bd[小伙伴组队]|r 点击小地图旁的伙伴图标打开面板。")
        end
    elseif event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_CHANNEL_NOTICE" then
        local message, sender, _, _, _, _, _, _, baseName = ...
        if not baseName or baseName:lower() ~= key then return end
        if event == "CHAT_MSG_CHANNEL" then
            if readable(message) and readable(sender) then
                addon.Message(sender, message)
            end
            return
        end
        if readable(message) then joinError = noticeText[message] end
        attachChat()
    elseif event == "CHANNEL_UI_UPDATE" or event == "CHANNEL_LEFT" then
        attachChat()
    end
    addon.QueueRefresh()
end)
