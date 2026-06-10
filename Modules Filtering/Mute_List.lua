-- Mute_List.lua -- Communication Roster and Advanced System Settings
local addonName, AML = ...

local function GetMuteDB()
    if type(AML.DB.Mutes) ~= "table" then AML.DB.Mutes = { blockDuration = 99999, hideBubbles = true } end
    return AML.DB.Mutes
end

local function GetCoreDB()
    if type(AML.DB.Core) ~= "table" then 
        AML.DB.Core = { enableAddon = true, useStrictScan = true, useFriendSafeguard = true, useGuildSafeguard = true, useCommunitySafeguard = false, syncBlizzardIgnore = true, showNotePopup = true, useGibberishFilter = true, showWorldTooltips = true, relaxInInstances = true, streamerMode = false, anonymousTooltips = true, useLinkScrubbing = true, useSmartEscalation = true } 
    end
    if AML.DB.Core.useCommunitySafeguard == nil then AML.DB.Core.useCommunitySafeguard = false end
    if AML.DB.Core.useSmartEscalation == nil then AML.DB.Core.useSmartEscalation = true end
    return AML.DB.Core
end

AML:RegisterModule({
    id = "MuteSettings",
    title = "Core Mute Settings",
    description = "Adjust global mute rules and right-click menus.",
    defaultState = true,
    
    OnEnable = function()
        GetMuteDB()
        GetCoreDB()
        
        if Menu and Menu.ModifyMenu and not AML.MenuHooked then
            local function AddAMLToMenu(owner, rootDescription, contextData)
                if not AML.DB.ModuleStates["MuteSettings"] then return end
                
                -- Capture the target's name safely whether from chat or unit frame
                local rawName = contextData.name or (contextData.unit and GetUnitName(contextData.unit, true))
                if not rawName or rawName == "" then return end

                -- Prevent self-muting
                local playerName = GetUnitName("player", true)
                if rawName == playerName or rawName == UnitName("player") then return end

                -- Route through Universal Roster Lookup to resolve Legacy records and capitalization
                local entry, targetKey = AML:GetRosterEntry(rawName)
                if not targetKey then return end

                local isCurrentlyMuted = entry and entry.timestamp > 0

                rootDescription:CreateDivider()
                rootDescription:CreateTitle("|cffffd100AML Options|r")

                if isCurrentlyMuted then
                    rootDescription:CreateButton("Unmute Player", function()
                        AML.DB.Roster[targetKey].timestamp = 0
                        AML.DB.Roster[targetKey].duration = 0
                        print("|cff00ff00[AML]|r Player unmuted: " .. targetKey)
                        if AML.GUI_UpdateSidebarCounter then AML:GUI_UpdateSidebarCounter() end
                        if AML.RefreshViewerListVisual then AML.RefreshViewerListVisual() end
                    end)
                else
                    rootDescription:CreateButton("Mute Player", function()
                        if AML.MutePlayerByName then AML:MutePlayerByName(targetKey, "Menu Entry") end
                    end)
                end
            end

            local menuTypes = {"MENU_UNIT_PLAYER", "MENU_UNIT_CHAT", "MENU_UNIT_FRIEND", "MENU_UNIT_GUILD", "MENU_UNIT_COMMUNITIES_MEMBER"}
            for _, menuType in ipairs(menuTypes) do Menu.ModifyMenu(menuType, AddAMLToMenu) end
            AML.MenuHooked = true
        end
    end,
    
    OnDisable = function() end,
    
    BuildUI = function(tab)
        local muteDB = GetMuteDB()
        local coreDB = GetCoreDB()

        local function CreateSetting(label, targetDB, dbKey, x, y)
            local cb = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", tab, "TOPLEFT", x, y)
            
            if cb.Text then
                cb.Text:SetText(label)
                cb.Text:SetFontObject("GameFontHighlight")
            end
            
            cb:SetScript("OnShow", function(self) self:SetChecked(targetDB[dbKey]) end)
            cb:SetScript("OnClick", function(self) targetDB[dbKey] = self:GetChecked() end)
            return cb
        end

        local col1X, col2X = 20, 240
        
        -- ROW 1
        CreateSetting("Automatic Mute Core", coreDB, "enableAddon", col1X, -20)
        CreateSetting("Sync Blizzard Ignore", coreDB, "syncBlizzardIgnore", col2X, -20)
        
        -- ROW 2
        CreateSetting("Hide Speech Bubbles", muteDB, "hideBubbles", col1X, -50)
        CreateSetting("Strict Phrase Scanning", coreDB, "useStrictScan", col2X, -50)
        
        -- ROW 3
        CreateSetting("Auto-Prompt for Notes", coreDB, "showNotePopup", col1X, -80)
        CreateSetting("Gibberish Pattern Filter", coreDB, "useGibberishFilter", col2X, -80)
        
        -- ROW 4
        CreateSetting("Show World Tooltips", coreDB, "showWorldTooltips", col1X, -110)
        CreateSetting("Link Scrubbing", coreDB, "useLinkScrubbing", col2X, -110)
        
        -- ROW 5
        CreateSetting("Anonymous Tooltips", coreDB, "anonymousTooltips", col1X, -140)
        CreateSetting("Streamer Shield Mode", coreDB, "streamerMode", col2X, -140)
        
        -- ROW 6
        CreateSetting("Smart Escalation (3 Strikes)", coreDB, "useSmartEscalation", col1X, -170)
        CreateSetting("Relax in Instances", coreDB, "relaxInInstances", col2X, -170)

        -- DIVIDER 1: SAFEGUARDS
        local line1 = tab:CreateTexture(nil, "ARTWORK")
        line1:SetSize(440, 1) line1:SetColorTexture(0.5, 0.4, 0.1, 0.4)
        line1:SetPoint("TOPLEFT", tab, "TOPLEFT", 15, -205)

        local safeHeader = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        safeHeader:SetPoint("TOPLEFT", tab, "TOPLEFT", 20, -215)
        safeHeader:SetText("Safety Whitelists")
        safeHeader:SetTextColor(1, 0.82, 0)

        CreateSetting("Friend Safeguard", coreDB, "useFriendSafeguard", 20, -240)
        CreateSetting("Guild Safeguard", coreDB, "useGuildSafeguard", 160, -240)
        CreateSetting("Community Safeguard", coreDB, "useCommunitySafeguard", 295, -240)

        -- DIVIDER 2: MUTE DURATION
        local line2 = tab:CreateTexture(nil, "ARTWORK")
        line2:SetSize(440, 1) line2:SetColorTexture(0.5, 0.4, 0.1, 0.4)
        line2:SetPoint("TOPLEFT", tab, "TOPLEFT", 15, -280)

        local durationHeader = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        durationHeader:SetPoint("TOPLEFT", tab, "TOPLEFT", 20, -290)
        durationHeader:SetText("Mute Duration")
        durationHeader:SetTextColor(1, 0.82, 0)

        local durationOptions = {
            { name = "10m", days = 0.00694 },
            { name = "24h", days = 1 },
            { name = "3d", days = 3 },
            { name = "7d", days = 7 },
            { name = "30d", days = 30 },
            { name = "Perm", days = 99999 }
        }

        local radioButtons = {}
        for i, opt in ipairs(durationOptions) do
            local rb = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
            rb:SetSize(22, 22)
            rb:SetPoint("TOPLEFT", tab, "TOPLEFT", 20 + ((i - 1) * 65), -310)
            
            if rb.Text then
                rb.Text:SetText(opt.name)
                rb.Text:SetFontObject("GameFontNormal")
            end

            rb:SetScript("OnClick", function(self)
                for _, btn in ipairs(radioButtons) do btn:SetChecked(false) end
                self:SetChecked(true)
                muteDB.blockDuration = opt.days
            end)
            rb:SetScript("OnShow", function(self)
                if opt.name == "10m" then self:SetChecked(muteDB.blockDuration > 0.006 and muteDB.blockDuration < 0.008)
                else self:SetChecked(math.abs(muteDB.blockDuration - opt.days) < 0.01) end
            end)
            table.insert(radioButtons, rb)
        end

        -- DIVIDER 3: QUICK MUTE
        local line3 = tab:CreateTexture(nil, "ARTWORK")
        line3:SetSize(440, 1) line3:SetColorTexture(0.5, 0.4, 0.1, 0.4)
        line3:SetPoint("TOPLEFT", tab, "TOPLEFT", 15, -350)

        local quickLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        quickLabel:SetPoint("TOPLEFT", tab, "TOPLEFT", 20, -365)
        quickLabel:SetText("Quick Mute Player Name:")
        quickLabel:SetTextColor(1, 0.82, 0)

        local edit = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        edit:SetSize(240, 20) edit:SetPoint("TOPLEFT", quickLabel, "BOTTOMLEFT", 5, -10) edit:SetAutoFocus(false)

        local btnMute = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnMute, "Mute Player", 120, 22)
        btnMute:SetPoint("LEFT", edit, "RIGHT", 15, 0)
        btnMute:SetScript("OnClick", function() 
            if AML.MutePlayerByName then AML:MutePlayerByName(edit:GetText()) end
            edit:SetText("") 
        end)
    end
})