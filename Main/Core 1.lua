-- Core 1.lua -- Frontend Utilities, Roster API, and Module Sandbox
local addonName, AML = ...

-- ============================================================================
-- 1. INSTANT STYLES DECLARATION
-- ============================================================================
AML.Styles = {}
function AML.Styles:ApplyButton(btn, textStr, width, height)
    btn:SetSize(width, height)
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints() bg:SetColorTexture(0.15, 0.15, 0.15, 0.95)
    btn.bgTex = bg
    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(width, 1) border:SetPoint("BOTTOM", 0, 0) border:SetColorTexture(0.3, 0.3, 0.3, 0.5)
    btn.borderTex = border
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER") text:SetText(textStr) text:SetTextColor(0.8, 0.8, 0.8)
    btn.text = text
    btn:SetScript("OnEnter", function(self) self.bgTex:SetColorTexture(0.25, 0.25, 0.25, 0.9) self.borderTex:SetColorTexture(1, 0.82, 0, 0.8) self.text:SetTextColor(1, 1, 1) end)
    btn:SetScript("OnLeave", function(self) if not self.isActive then self.bgTex:SetColorTexture(0.15, 0.15, 0.15, 0.95) self.borderTex:SetColorTexture(0.3, 0.3, 0.3, 0.5) self.text:SetTextColor(0.8, 0.8, 0.8) end end)
end

function AML.Styles:Tooltip(owner, title, lines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 0.82, 0)
    for _, line in ipairs(lines) do GameTooltip:AddLine("|cffffffff" .. line .. "|r", 1, 1, 1, true) end
    GameTooltip:Show()
end

-- ============================================================================
-- 2. THE RAM CACHE & MODULE MANAGER
-- ============================================================================
AML.DB = {} 
AML.Modules = {}
AML.CommunityCache = {}

function AML:RegisterModule(moduleData)
    if not moduleData or not moduleData.id then return end
    AML.Modules[moduleData.id] = {
        id = moduleData.id,
        title = moduleData.title or "Unknown Module",
        description = moduleData.description or "No description provided.",
        defaultState = moduleData.defaultState or false,
        OnEnable = moduleData.OnEnable,
        OnDisable = moduleData.OnDisable,
        BuildUI = moduleData.BuildUI
    }
end

function AML:ToggleModule(id, state)
    local mod = AML.Modules[id]
    if not mod then return end
    if not AML.DB.ModuleStates then AML.DB.ModuleStates = {} end
    AML.DB.ModuleStates[id] = state

    if state and mod.OnEnable then
        local success, err = pcall(mod.OnEnable)
        if not success then
            print("|cffff0000[AML Error]|r Module '" .. mod.title .. "' failed to enable. Auto-disabling. Error: " .. tostring(err))
            AML.DB.ModuleStates[id] = false
        end
    elseif not state and mod.OnDisable then
        pcall(mod.OnDisable)
    end
    if AML.GUI_RefreshSidebar then AML:GUI_RefreshSidebar() end
end

-- ============================================================================
-- 3. UI FEEDBACK WIDGETS & CUSTOM POPUPS
-- ============================================================================
function AML:ShowConfirmDialog(title, text, acceptText, acceptFunc, isDestructive)
    if not AML.ConfirmFrame then
        local bg = CreateFrame("Frame", nil, UIParent)
        bg:SetAllPoints()
        bg:SetFrameStrata("DIALOG")
        bg:SetFrameLevel(100)
        bg:EnableMouse(true) -- Blocks clicks behind it, but no longer visually dims the screen
        
        local f = CreateFrame("Frame", "AML_ConfirmFrame", bg, "BackdropTemplate")
        f:SetSize(420, 180)
        f:SetPoint("CENTER")
        Mixin(f, BackdropTemplateMixin)
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            tile = false, edgeSize = 1,
        })
        f:SetBackdropColor(0.08, 0.08, 0.08, 0.98)
        f:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)

        local topBorder = f:CreateTexture(nil, "OVERLAY")
        topBorder:SetSize(420, 1)
        topBorder:SetPoint("TOP", 0, 0)
        f.topBorder = topBorder

        local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        titleText:SetPoint("TOP", 0, -20)
        f.titleText = titleText

        local bodyText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        bodyText:SetPoint("TOP", titleText, "BOTTOM", 0, -20)
        bodyText:SetWidth(380)
        bodyText:SetJustifyH("CENTER")
        bodyText:SetSpacing(4)
        f.bodyText = bodyText

        local btnAccept = CreateFrame("Button", nil, f)
        AML.Styles:ApplyButton(btnAccept, "Accept", 140, 30)
        btnAccept:SetPoint("RIGHT", f, "BOTTOM", -10, 30)
        f.btnAccept = btnAccept

        local btnCancel = CreateFrame("Button", nil, f)
        AML.Styles:ApplyButton(btnCancel, "Cancel", 140, 30)
        btnCancel:SetPoint("LEFT", f, "BOTTOM", 10, 30)
        btnCancel:SetScript("OnClick", function() bg:Hide() end)
        f.btnCancel = btnCancel

        AML.ConfirmFrame = bg
        AML.ConfirmFrame.dialog = f
    end

    local bg = AML.ConfirmFrame
    local f = bg.dialog
    
    f.titleText:SetText(title)
    f.bodyText:SetText(text)
    f.btnAccept.text:SetText(acceptText)
    
    if isDestructive then
        f.titleText:SetTextColor(1, 0.3, 0.3)
        f.topBorder:SetColorTexture(0.8, 0.2, 0.2, 0.8)
        f.btnAccept.text:SetTextColor(1, 0.4, 0.4)
        f.btnAccept.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6)
        f.btnAccept:SetScript("OnEnter", function(self)
            self.bgTex:SetColorTexture(0.2, 0.1, 0.1, 0.95)
            self.borderTex:SetColorTexture(1, 0.2, 0.2, 0.9)
            self.text:SetTextColor(1, 0.6, 0.6)
        end)
        f.btnAccept:SetScript("OnLeave", function(self)
            self.bgTex:SetColorTexture(0.15, 0.15, 0.15, 0.95)
            self.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6)
            self.text:SetTextColor(1, 0.4, 0.4)
        end)
    else
        f.titleText:SetTextColor(1, 0.82, 0)
        f.topBorder:SetColorTexture(1, 0.82, 0, 0.5)
        f.btnAccept.text:SetTextColor(0.8, 0.8, 0.8)
        f.btnAccept.borderTex:SetColorTexture(0.3, 0.3, 0.3, 0.5)
        f.btnAccept:SetScript("OnEnter", function(self)
            self.bgTex:SetColorTexture(0.25, 0.25, 0.25, 0.9)
            self.borderTex:SetColorTexture(1, 0.82, 0, 0.8)
            self.text:SetTextColor(1, 1, 1)
        end)
        f.btnAccept:SetScript("OnLeave", function(self)
            self.bgTex:SetColorTexture(0.15, 0.15, 0.15, 0.95)
            self.borderTex:SetColorTexture(0.3, 0.3, 0.3, 0.5)
            self.text:SetTextColor(0.8, 0.8, 0.8)
        end)
    end

    f.btnAccept:SetScript("OnClick", function()
        if acceptFunc then acceptFunc() end
        bg:Hide()
    end)

    bg:Show()
end

function AML:PulseHUD()
    if AML.DB.Core and AML.DB.Core.visualFeedbackGlow and _G["AML_ChatNavButton"] and _G["AML_ChatNavButton"].glow then
        _G["AML_ChatNavButton"].glow:Show()
        UIFrameFadeOut(_G["AML_ChatNavButton"].glow, 2, 1, 0)
    end
end

function AML:CreateSocialStyleButton()
    if _G["AML_ChatNavButton"] or not QuickJoinToastButton then return end
    local btn = CreateFrame("Button", "AML_ChatNavButton", UIParent, "BackdropTemplate")
    btn:SetSize(26, 32)
    btn:SetPoint("LEFT", QuickJoinToastButton, "RIGHT", 1, 0)
    
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints() bg:SetColorTexture(0, 0, 0, 1)
    
    local glow = btn:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Buttons\\UI-Panel-Button-Glow")
    glow:SetSize(46, 56) glow:SetPoint("CENTER", 0, 0)
    glow:SetBlendMode("ADD") glow:Hide() btn.glow = glow
    
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 28) icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture("Interface\\AddOns\\AML\\Main\\AML") icon:SetTexCoord(0.02, 0.98, 0.02, 0.98) btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetSize(42, 52) border:SetPoint("CENTER", 0, 0)
    
    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD") highlight:SetAllPoints()

    btn.countText = btn:CreateFontString(nil, "OVERLAY", "NumberFont_Outline_Med")
    btn.countText:SetPoint("BOTTOM", 0, 2) btn.countText:SetScale(0.8)
    
    btn:SetScript("OnMouseDown", function(self) self.icon:SetPoint("CENTER", 1, -1) self.countText:SetPoint("BOTTOM", 1, 1) end)
    btn:SetScript("OnMouseUp", function(self) self.icon:SetPoint("CENTER", 0, 0) self.countText:SetPoint("BOTTOM", 0, 2) end)
    btn:SetScript("OnClick", function() if AML.ToggleGUI then AML:ToggleGUI() end end)
    
    AML.ChatNavButton = btn
end

function AML:UpdateChatButtonCount()
    if not _G["AML_ChatNavButton"] then return end
    local m, i = 0, 0
    if type(AML.DB.Roster) == "table" then
        for _, d in pairs(AML.DB.Roster) do 
            if d.timestamp > 0 or d.isIgnore then
                if d.isIgnore then i = i + 1 else m = m + 1 end 
            end
        end
    end
    local total = m + i
    _G["AML_ChatNavButton"].countText:SetText(total > 0 and total or "")
end

function AML:TriggerNotePopup(playerName)
    if not AML.DB.Core or not AML.DB.Core.showNotePopup then return end
    if not _G["AML_NotePopup"] then
        local f = CreateFrame("Frame", "AML_NotePopup", UIParent, "BackdropTemplate")
        f:SetSize(280, 80) f:SetPoint("CENTER", 0, 150) f:Hide() f:SetFrameStrata("HIGH")
        Mixin(f, BackdropTemplateMixin)
        f:SetBackdrop({ bgFile = "Interface/ChatFrame/ChatFrameBackground", edgeFile = "Interface/Tooltips/UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0, 0, 0, 0.95)
        
        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOP", 0, -12) f.title = title
        
        local edit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        edit:SetSize(240, 20) edit:SetPoint("CENTER", 0, -5) edit:SetAutoFocus(false)
        edit:SetScript("OnEnterPressed", function(self)
            local note = strtrim(self:GetText())
            if f.targetPlayer and AML.DB.Roster and AML.DB.Roster[f.targetPlayer] then AML.DB.Roster[f.targetPlayer].note = note end
            f:Hide()
            if AML.RefreshViewerListVisual then AML.RefreshViewerListVisual() end
        end)
        edit:SetScript("OnEscapePressed", function() f:Hide() end)
        f.edit = edit
    end
    AML_NotePopup.targetPlayer = playerName
    AML_NotePopup.title:SetText("Note for |cffffd100" .. playerName .. "|r:")
    AML_NotePopup.edit:SetText("")
    AML_NotePopup:Show()
    AML_NotePopup.edit:SetFocus()
end

-- ============================================================================
-- 4. UTILITY & SYNC APIS
-- ============================================================================
local isSyncing = false 

function AML:NormalizeIdentity(name)
    if not name or name == "" then return nil end
    local n, s = strsplit("-", name)
    n = n:sub(1,1):upper() .. n:sub(2):lower()
    if not s or s == "" then s = GetNormalizedRealmName() or "" end
    if s and s ~= "" then
        s = s:gsub("%s+", "")
        s = s:sub(1,1):upper() .. s:sub(2):lower()
        return n .. "-" .. s
    end
    return n
end

function AML:GetRosterEntry(name)
    if not name or type(AML.DB.Roster) ~= "table" then return nil, nil end
    local fullName = AML:NormalizeIdentity(name)
    if not fullName then return nil, nil end
    
    local nameOnly = strsplit("-", fullName)
    if AML.DB.Roster[fullName] then return AML.DB.Roster[fullName], fullName end
    if AML.DB.Roster[nameOnly] then return AML.DB.Roster[nameOnly], nameOnly end
    return nil, fullName
end

function AML:PurgeExpiredMutes()
    if type(AML.DB.Roster) ~= "table" then return end
    local currentTime = time()
    local didPurge = false
    local purgeLimit = (AML.DB.Core and AML.DB.Core.autoPurgeDays or 90) * 86400

    for name, data in pairs(AML.DB.Roster) do
        if not data.isIgnore and data.duration and data.duration < 99999 then
            if (currentTime - data.timestamp) >= data.duration then
                AML.DB.Roster[name].timestamp = 0 
                AML.DB.Roster[name].duration = 0 
                didPurge = true
                if AML.DB.Alerts and AML.DB.Alerts.showSystemAddonLogs then
                    print("|cff00ff00[AML]|r Temporary mute expired for: " .. name)
                end
            end
        elseif not data.isIgnore and (data.note == "System Match" or data.note == "Manual Entry") then
            if (currentTime - (data.lastSeen or data.timestamp)) >= purgeLimit then
                AML.DB.Roster[name] = nil
                didPurge = true
            end
        end
    end

    if didPurge then
        if AML.GUI_UpdateSidebarCounter then AML:GUI_UpdateSidebarCounter() end
        if AML.UpdateChatButtonCount then AML:UpdateChatButtonCount() end
        if AML.RefreshViewerListVisual then AML.RefreshViewerListVisual() end
    end
end

function AML:SyncBlizzardIgnoreList()
    if isSyncing or type(AML.DB.Core) ~= "table" or not AML.DB.Core.syncBlizzardIgnore then return end
    isSyncing = true
    local num = C_FriendList.GetNumIgnores()
    if num > 0 then
        for i = num, 1, -1 do
            local name = C_FriendList.GetIgnoreName(i)
            if name and name ~= "Unknown" then
                AML:MutePlayerByName(name, "System Sync", true)
                C_FriendList.DelIgnore(name)
            end
        end
    end
    isSyncing = false
end

function AML:SyncSystemIgnoreOnLogin()
    local roster = AML.DB.Roster
    if type(roster) ~= "table" or type(AML.DB.Core) ~= "table" or not AML.DB.Core.syncBlizzardIgnore then return end
    isSyncing = true 
    for name, data in pairs(roster) do
        if data.isIgnore then C_FriendList.AddIgnore(name) end
    end
    isSyncing = false
end

function AML:UpdateCommunityCache()
    if type(AML.CommunityCache) ~= "table" then AML.CommunityCache = {} end
    wipe(AML.CommunityCache)
    if not C_Club or not C_Club.GetSubscribedClubs then return end
    
    local success, clubs = pcall(C_Club.GetSubscribedClubs)
    if not success or not clubs then return end
    
    for _, club in ipairs(clubs) do
        local s, members = pcall(C_Club.GetClubMembers, club.clubId)
        if s and members then
            for _, memberId in ipairs(members) do
                local s2, info = pcall(C_Club.GetMemberInfo, club.clubId, memberId)
                if s2 and info and info.name then
                    AML.CommunityCache[AML:NormalizeIdentity(info.name)] = true
                end
            end
        end
    end
end

-- ============================================================================
-- 5. ROSTER MANAGEMENT APIS
-- ============================================================================
function AML:MutePlayerByName(name, note, isIgnore, triggerMsg, class, race)
    local entry, targetKey = AML:GetRosterEntry(name)
    if not targetKey then return end
    if type(AML.DB.Roster) ~= "table" then AML.DB.Roster = {} end
    local roster = AML.DB.Roster
    
    local durationSecs = 99999
    if AML.DB.Mutes and AML.DB.Mutes.blockDuration then durationSecs = math.floor(AML.DB.Mutes.blockDuration * 24 * 60 * 60) end

    local currentMutes = entry and entry.muteCount or 0
    local isPerma = isIgnore or false
    local finalNote = note or "System Match"

    if AML.DB.Core and AML.DB.Core.useSmartEscalation and not isIgnore then
        currentMutes = currentMutes + 1
        if currentMutes == 2 then
            durationSecs = 7 * 24 * 60 * 60
            finalNote = finalNote .. " (Strike 2)"
        elseif currentMutes >= 3 then
            durationSecs = 99999
            isPerma = true
            finalNote = finalNote .. " (Strike 3 - Perma Block)"
        end
    else
        if not entry or entry.timestamp == 0 then currentMutes = currentMutes + 1 end
    end

    if not entry or entry.timestamp == 0 or isPerma then
        roster[targetKey] = {
            timestamp = time(), duration = durationSecs, isIgnore = isPerma, 
            encounters = entry and entry.encounters or 0, 
            lastSeen = time(), class = class, race = race, 
            note = finalNote, evidence = triggerMsg or "None",
            muteCount = currentMutes
        }
        if AML.DB.Alerts and AML.DB.Alerts.showSystemAddonLogs then
            print("|cffffd100[AML]|r Player added to roster: " .. targetKey)
        end
    end
    
    if AML.GUI_UpdateSidebarCounter then AML:GUI_UpdateSidebarCounter() end
    if AML.UpdateChatButtonCount then AML:UpdateChatButtonCount() end
    if AML.RefreshViewerListVisual then AML.RefreshViewerListVisual() end
end

function AML:IsSenderSafe(fullName, guid)
    if not fullName or type(AML.DB.Core) ~= "table" then return false end
    local core = AML.DB.Core
    local nameOnly = strsplit("-", fullName)

    if core.useFriendSafeguard and guid and C_FriendList.IsFriend(guid) then return true end
    if core.useFriendSafeguard and C_FriendList.GetFriendInfo(nameOnly) then return true end
    
    if core.useGuildSafeguard and IsInGuild() then
        for i = 1, GetNumGuildMembers() do
            local gName = GetGuildRosterInfo(i)
            if gName and AML:NormalizeIdentity(gName) == fullName then return true end
        end
    end
    if core.useCommunitySafeguard and AML.CommunityCache and AML.CommunityCache[fullName] then return true end
    return false
end