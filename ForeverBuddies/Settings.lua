local addonName, addon = ...
local presetRoom, presetPassword = addon.room, addon.password
addon.room, addon.password = nil, nil

local function inputError(code, password)
    if type(code) ~= "string" or #code < 4 or #code > 16 or not code:match("^[A-Za-z]+$") then
        return "小队代号需要 4 至 16 位英文字母。"
    end
    if type(password) ~= "string" or #password < 6 or #password > 20 or not password:match("^[A-Za-z0-9]+$") then
        return "频道口令需要 6 至 20 位英文字母或数字。"
    end
end

local function apply(code, password)
    addon.SetRoom("Camp" .. code:lower(), password)
end

function addon.SaveRoom(code, password)
    local err = inputError(code, password)
    if err then return false, err end
    ForeverBuddiesRoomDB = { code = code:lower(), password = password }
    apply(code, password)
    addon.Join()
    addon.QueueRefresh()
    return true
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, loaded)
    if loaded ~= addonName then return end
    local db = ForeverBuddiesRoomDB
    if type(db) == "table" and not inputError(db.code, db.password) then
        apply(db.code, db.password)
        return
    end
    -- 小队专用安装包可附带旧版 Room.lua，公开包由玩家在面板中设置。
    local code = type(presetRoom) == "string" and presetRoom:match("^Camp([A-Za-z]+)$")
    if not inputError(code, presetPassword) then
        ForeverBuddiesRoomDB = { code = code:lower(), password = presetPassword }
        apply(code, presetPassword)
    end
end)

SLASH_FOREVERBUDDIESROOM1 = "/xbroom"
SlashCmdList["FOREVERBUDDIESROOM"] = function(input)
    local code, password = input:match("^%s*(%S+)%s+(%S+)%s*$")
    local ok, err = addon.SaveRoom(code, password)
    if ok then
        addon.ShowSavedRoom()
        print("|cff80d7bd[小伙伴组队]|r 已保存，点击小地图旁的伙伴图标查看名单。")
    else
        print("|cff80d7bd[小伙伴组队]|r " .. err .. " 也可以点击小地图旁的伙伴图标填写。")
    end
end
