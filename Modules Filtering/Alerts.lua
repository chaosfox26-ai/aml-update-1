-- Alerts.lua -- Notification Rules and Big Screen Alert Formatting
local addonName, AML = ...

local groupWatcher = CreateFrame("Frame")

local function GetAlertsDB()
    if type(AML.DB.Alerts) ~= "table" then 
        AML.DB.Alerts = { enableSoundAlerts = true, enableFlashAlerts = true, enableGroupWarning = true, showSystemAddonLogs = true, silentLoad = false, alertText = "System added %[player%] to roster." } 
    end
    return AML.DB.Alerts
end

function AML:ShowSystemAlert(playerName, customMsg)
    if not AML.DB.ModuleStates["Alerts"] then return end
    local db = GetAlertsDB()
    if db.enableSoundAlerts then PlaySound(8959, "Master") end
    if db.enableFlashAlerts then
        local raw = customMsg or db.alertText or "System added %[player%] to roster."
        RaidNotice_AddMessage(RaidWarningFrame, "|cffffd100" .. raw:gsub("%%%[player%%]", playerName) .. "|r", ChatTypeInfo["RAID_WARNING"])
    end
end

AML:RegisterModule({
    id = "Alerts",
    title = "Alerts & Notifications",
    description = "Configure audio chimes and screen alerts.",
    defaultState = true,
    
    OnEnable = function()
        GetAlertsDB()
        
        groupWatcher:RegisterEvent("GROUP_ROSTER_UPDATE")
        groupWatcher:SetScript("OnEvent", function()
            local roster = AML.DB.Roster
            local db = GetAlertsDB()
            if not roster or not IsInGroup() or not db.enableGroupWarning then return end
            
            for i = 1, GetNumGroupMembers() do
                local name = GetRaidRosterInfo(i)
                if name then
                    local fullName = AML:NormalizeIdentity(name)
                    if roster[fullName] and roster[fullName].timestamp > 0 then 
                        AML:ShowSystemAlert(fullName, "NOTICE: %[player%] is in your group and on your roster.") 
                        break 
                    end
                end
            end
        end)
    end,
    
    OnDisable = function() 
        groupWatcher:UnregisterAllEvents()
        groupWatcher:SetScript("OnEvent", nil)
    end,
    
    BuildUI = function(tab)
        local db = GetAlertsDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Alerts & Notification Rules")
        title:SetTextColor(1, 0.82, 0)

        local function CreateAlertToggle(label, dbKey, yOffset)
            local cb = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", tab, "TOPLEFT", 40, yOffset)
            
            if cb.Text then
                cb.Text:SetText(label)
                cb.Text:SetFontObject("GameFontHighlight")
            end

            cb:SetScript("OnShow", function(self) self:SetChecked(db[dbKey]) end)
            cb:SetScript("OnClick", function(self) db[dbKey] = self:GetChecked() end)
            return cb
        end

        CreateAlertToggle("Enable Sound Alerts", "enableSoundAlerts", -50)
        CreateAlertToggle("Enable Big Screen Alerts", "enableFlashAlerts", -80)
        CreateAlertToggle("Show Group Safety Warnings", "enableGroupWarning", -110)
        CreateAlertToggle("Show Addon System Logs", "showSystemAddonLogs", -140)
        CreateAlertToggle("Silent Addon Startup", "silentLoad", -170)

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(440, 1) line:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line:SetPoint("TOP", tab, "TOP", 0, -205)

        local formatLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        formatLabel:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 15, -25)
        formatLabel:SetText("Custom Big Alert Format:")

        local editBox = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        editBox:SetSize(260, 20)
        editBox:SetPoint("TOPLEFT", formatLabel, "BOTTOMLEFT", 5, -10)
        editBox:SetAutoFocus(false)
        editBox:SetText(db.alertText or "System added %[player%] to roster.")

        local btnSave = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnSave, "Save Format", 100, 22)
        btnSave:SetPoint("LEFT", editBox, "RIGHT", 15, 0)
        
        btnSave:SetScript("OnClick", function()
            local text = strtrim(editBox:GetText())
            if text ~= "" then
                db.alertText = text
                print("|cff00ff00[AML]|r Custom big screen alert saved.")
            end
        end)

        local syntaxHelp = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        syntaxHelp:SetPoint("TOPLEFT", editBox, "BOTTOMLEFT", -5, -15)
        syntaxHelp:SetJustifyH("LEFT")
        syntaxHelp:SetText("|cff888888Use |r%[player%] |cff888888inside your custom sentence string box to print where the|r\n|cff888888targeted character name details will be inserted automatically.|r")
        syntaxHelp:SetTextColor(0.7, 0.7, 0.7)
    end
})