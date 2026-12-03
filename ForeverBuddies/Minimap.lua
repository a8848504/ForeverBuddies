local launcher = CreateFrame("Button", "ForeverBuddiesMinimapButton", Minimap or UIParent)
launcher:SetSize(30, 30)
launcher:SetFrameStrata("MEDIUM")
launcher:SetClampedToScreen(true)
launcher:SetNormalTexture("Interface\\AddOns\\ForeverBuddies\\Launcher.tga")
launcher:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
launcher:RegisterForClicks("LeftButtonUp")
launcher:SetScript("OnClick", ForeverBuddies_Toggle)

local function place()
    launcher:ClearAllPoints()
    if Minimap then
        local angle = math.rad(tonumber(ForeverBuddiesMinimapAngle) or 225)
        local x = (Minimap:GetWidth() / 2 + 5) * math.cos(angle)
        local y = (Minimap:GetHeight() / 2 + 5) * math.sin(angle)
        launcher:SetPoint("CENTER", Minimap, "CENTER", x, y)
    else
        launcher:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -175, -70)
    end
end

local function followCursor()
    local x, y = GetCursorPosition()
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local scale = Minimap:GetEffectiveScale()
    ForeverBuddiesMinimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
    place()
end

launcher:RegisterForDrag("RightButton")
launcher:SetScript("OnDragStart", function(self)
    if not Minimap then return end
    GameTooltip:Hide()
    self:SetScript("OnUpdate", followCursor)
end)
launcher:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
launcher:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
launcher:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("小伙伴组队")
    GameTooltip:AddLine("左键打开或收起面板", 1, 1, 1)
    if Minimap then GameTooltip:AddLine("按住右键拖动图标", 0.75, 0.8, 0.8) end
    GameTooltip:Show()
end)
launcher:SetScript("OnLeave", function() GameTooltip:Hide() end)
launcher:RegisterEvent("PLAYER_ENTERING_WORLD")
launcher:SetScript("OnEvent", place)
place()
