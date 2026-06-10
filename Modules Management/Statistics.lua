-- Statistics.lua -- Modular Performance Analytics and System Totals
local addonName, AML = ...

local function GetStreamerAlias(name)
    if not name or name == "None" then return "None" end
    local hash = 0
    for i = 1, #name do hash = (hash * 31 + string.byte(name, i)) % 65536 end
    return string.format("Player-%04X", hash)
end

AML:RegisterModule({
    id = "Statistics",
    title = "System Stats",
    description = "View filter performance and message totals.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("System Statistics")
        title:SetTextColor(1, 0.82, 0)

        local subtitle = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subtitle:SetPoint("TOP", title, "BOTTOM", 0, -5)
        subtitle:SetText("Detailed performance report for communication management.")
        subtitle:SetTextColor(0.6, 0.6, 0.6)

        local statsContainer = CreateFrame("Frame", nil, tab)
        statsContainer:SetSize(440, 220)
        statsContainer:SetPoint("TOP", tab, "TOP", 0, -60)

        local function CreateStatLine(label, valueFunc, yOffset, helpText, isIntelLine)
            local l = statsContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            l:SetPoint("TOPLEFT", statsContainer, "TOPLEFT", 20, yOffset)
            l:SetText(label)
            l:SetTextColor(1, 0.82, 0)

            local v = statsContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
            v:SetPoint("TOPRIGHT", statsContainer, "TOPRIGHT", -20, yOffset + 2)
            v:SetTextColor(1, 1, 1)
            
            local mouseFrame = CreateFrame("Frame", nil, statsContainer)
            mouseFrame:SetSize(420, 25)
            mouseFrame:SetPoint("TOPLEFT", 10, yOffset + 10)
            
            mouseFrame:SetScript("OnEnter", function(self)
                local isStreamer = AML.DB.Core and AML.DB.Core.streamerMode
                
                if isIntelLine and isStreamer then
                    local topOffender, topCount = "None", 0
                    local roster = AML.DB.Roster or {}
                    for name, data in pairs(roster) do
                        if (data.encounters or 0) > topCount then
                            topCount = data.encounters; topOffender = name
                        end
                    end
                    
                    local tooltipLines = {}
                    local displayTitle = ""
                    if IsShiftKeyDown() then
                        displayTitle = "Top Offender: |cff00ff00" .. topOffender .. "|r"
                        table.insert(tooltipLines, "This is the player who has triggered your phrase filters the most.")
                    else
                        displayTitle = "Top Offender: |cff888888[Hidden]|r"
                        table.insert(tooltipLines, "Streamer Shield Mode is ACTIVE.")
                        table.insert(tooltipLines, " ")
                        table.insert(tooltipLines, "• |cffffd100Hold SHIFT|r to reveal the true identity of this player.")
                    end
                    AML.Styles:Tooltip(self, displayTitle, tooltipLines)
                else
                    AML.Styles:Tooltip(self, label, { helpText })
                end
            end)
            mouseFrame:SetScript("OnLeave", function() GameTooltip:Hide() end)

            tab:HookScript("OnShow", function() v:SetText(valueFunc()) end)
        end

        CreateStatLine("Total Messages Filtered:", function() 
            return (AML.DB.Core and AML.DB.Core.totalBlockedMessages) or 0 
        end, 0, "This is the total number of chat lines the system has hidden from you across all characters.")

        CreateStatLine("Roster Size:", function() 
            local count = 0
            if AML.DB.Roster then 
                for _, d in pairs(AML.DB.Roster) do 
                    -- FIX: Only count active mutes
                    if d.timestamp > 0 or d.isIgnore then count = count + 1 end 
                end 
            end
            return count
        end, -40, "This is the total number of active players currently stored in your account-wide list.")

        CreateStatLine("System Sync Entries:", function() 
            local count = 0
            if AML.DB.Roster then 
                for _, d in pairs(AML.DB.Roster) do 
                    if d.isIgnore then count = count + 1 end 
                end 
            end
            return count
        end, -80, "This is the number of players who are set to be permanently blocked and shared with the Blizzard ignore system.")

        CreateStatLine("Top Match:", function() 
            local topOffender, topCount = "None", 0
            local roster = AML.DB.Roster or {}
            for name, data in pairs(roster) do
                if (data.encounters or 0) > topCount then
                    topCount = data.encounters; topOffender = name
                end
            end
            
            if AML.DB.Core and AML.DB.Core.streamerMode then topOffender = GetStreamerAlias(topOffender) end

            if topOffender ~= "None" then
                if string.len(topOffender) > 15 then topOffender = string.sub(topOffender, 1, 13) .. ".." end
                return topOffender .. " (" .. topCount .. ")"
            else return "None" end
        end, -120, "This is the player who has triggered your phrase filters the most.", true) 

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(400, 1) line:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line:SetPoint("TOP", statsContainer, "TOP", 0, -170)

        local healthTitle = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        healthTitle:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 20, -20)
        healthTitle:SetText("System Health Status:")
        healthTitle:SetTextColor(0.6, 0.6, 0.6)

        local healthStatus = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        healthStatus:SetPoint("LEFT", healthTitle, "RIGHT", 10, 0)
        
        tab:HookScript("OnShow", function()
            if AML.DB.Core and AML.DB.Core.enableAddon then
                healthStatus:SetText("OPTIMAL (Scanning Active)")
                healthStatus:SetTextColor(0, 1, 0)
            else
                healthStatus:SetText("OFFLINE (System Disabled)")
                healthStatus:SetTextColor(1, 0, 0)
            end
        end)

        local btnReset = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnReset, "Reset Total Counter", 160, 24)
        btnReset:SetPoint("TOP", healthTitle, "BOTTOM", 0, -40)
        
        btnReset:SetScript("OnClick", function()
            if AML.DB.Core then AML.DB.Core.totalBlockedMessages = 0 end
            print("|cffffd100[AML]|r Statistics counter has been reset.")
            tab:Hide() tab:Show()
        end)
    end
})