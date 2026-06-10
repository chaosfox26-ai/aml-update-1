-- Character_Search.lua -- Roster Explorer and Visual Streamer Shield
local addonName, AML = ...

local selectedPlayer = nil
local currentView = "mute"

local function GetViewerDB()
    if type(AML.DB.Viewer) ~= "table" then AML.DB.Viewer = { lastSearch = "", sortMethod = "Alphabetical" } end
    return AML.DB.Viewer
end

-- FIX: Safely hashes the full Name-Realm format without leaking the realm
local function GetStreamerAlias(fullName)
    if not fullName or fullName == "None" then return "None" end
    local hash = 0
    for i = 1, #fullName do hash = (hash * 31 + string.byte(fullName, i)) % 65536 end
    return string.format("Player-%04X", hash)
end

AML:RegisterModule({
    id = "CharacterSearch",
    title = "Character Search",
    description = "Search your mute and ignore rosters.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        local db = GetViewerDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -10)
        title:SetText("Character Search")
        title:SetTextColor(1, 0.82, 0)

        local btnMuteTab = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnMuteTab, "Mute List", 140, 24)
        btnMuteTab:SetPoint("TOP", tab, "TOP", -75, -40)

        local btnIgnoreTab = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnIgnoreTab, "Ignore List", 140, 24)
        btnIgnoreTab:SetPoint("TOP", tab, "TOP", 75, -40)

        local searchBox = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        searchBox:SetSize(210, 20) 
        searchBox:SetPoint("TOPLEFT", tab, "TOPLEFT", 65, -85) 
        searchBox:SetAutoFocus(false)
        searchBox:SetText(db.lastSearch or "")

        local searchLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        searchLabel:SetPoint("RIGHT", searchBox, "LEFT", -12, 0)
        searchLabel:SetText("Search:")
        searchLabel:SetTextColor(1, 0.82, 0)

        local sortBtn = CreateFrame("Button", "AML_SortDropdown", tab)
        AML.Styles:ApplyButton(sortBtn, db.sortMethod or "Alphabetical", 130, 22)
        sortBtn:SetPoint("LEFT", searchBox, "RIGHT", 15, 0)

        local sortLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        sortLabel:SetPoint("BOTTOMLEFT", sortBtn, "TOPLEFT", 0, 2)
        sortLabel:SetText("Sort By:")
        sortLabel:SetTextColor(0.7, 0.7, 0.7)

        local listBg = CreateFrame("Frame", nil, tab, "BackdropTemplate")
        Mixin(listBg, BackdropTemplateMixin)
        listBg:SetSize(420, 180)
        listBg:SetPoint("TOP", searchBox, "BOTTOM", 45, -15)
        listBg:SetBackdrop({ bgFile = "Interface/ChatFrame/ChatFrameBackground", edgeFile = "Interface/Tooltips/UI-Tooltip-Border", edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        listBg:SetBackdropColor(0, 0, 0, 0.6)

        local scroll = CreateFrame("ScrollFrame", "AML_ViewerScroll", listBg, "UIPanelScrollFrameTemplate")
        scroll:SetSize(390, 160) scroll:SetPoint("CENTER", -10, 0)

        local log = CreateFrame("ScrollingMessageFrame", nil, scroll)
        log:SetSize(390, 160) log:SetFontObject("GameFontNormal") log:SetMaxLines(500) log:SetFading(false) log:SetJustifyH("CENTER") log:SetHyperlinksEnabled(true) scroll:SetScrollChild(log)

        local noteBox = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        noteBox:SetSize(280, 20) noteBox:SetPoint("TOP", listBg, "BOTTOM", 20, -15) noteBox:SetAutoFocus(false)
        local noteLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        noteLabel:SetPoint("RIGHT", noteBox, "LEFT", -10, 0)
        noteLabel:SetText("Custom Note:")
        noteLabel:SetTextColor(1, 0.82, 0)

        local btnNote = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnNote, "Add Note", 90, 22)
        btnNote:SetPoint("TOPLEFT", noteBox, "BOTTOMLEFT", -35, -15)

        local btnAction = CreateFrame("Button", nil, tab) 
        AML.Styles:ApplyButton(btnAction, "Unmute", 190, 22)
        btnAction:SetPoint("LEFT", btnNote, "RIGHT", 10, 0)

        local btnReset = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnReset, "Reset List", 90, 22)
        btnReset:SetPoint("LEFT", btnAction, "RIGHT", 10, 0)

        function AML.RefreshViewerListVisual()
            log:Clear()
            local filter = string.lower(db.lastSearch or "")
            local roster = AML.DB.Roster or {}
            
            local sorted = {}
            for name, data in pairs(roster) do
                -- Only show players who are currently actively muted
                if data.timestamp > 0 or data.isIgnore then
                    local isPlayerIgnored = data.isIgnore or false
                    local shouldShow = (currentView == "mute" and not isPlayerIgnored) or (currentView == "ignore" and isPlayerIgnored)
                    
                    local isStreamer = AML.DB.Core and AML.DB.Core.streamerMode
                    local aliasName = GetStreamerAlias(name)
                    local isMatch = string.find(string.lower(name), filter, 1, true) or (isStreamer and string.find(string.lower(aliasName), filter, 1, true))
                    
                    if shouldShow and (filter == "" or isMatch) then 
                        table.insert(sorted, {name = name, data = data}) 
                    end
                end
            end
            
            table.sort(sorted, function(a, b)
                if db.sortMethod == "Matches" then return (a.data.encounters or 0) > (b.data.encounters or 0)
                elseif db.sortMethod == "Date Added" then return (a.data.timestamp or 0) > (b.data.timestamp or 0)
                elseif db.sortMethod == "Last Seen" then return (a.data.lastSeen or 0) > (b.data.lastSeen or 0)
                else return a.name < b.name end
            end)
            
            local prefix = currentView == "mute" and "[Mute]" or "[Ignore]"
            for _, item in ipairs(sorted) do
                local nameColor = "|cffffff00"
                if item.data.class and RAID_CLASS_COLORS[item.data.class] then nameColor = "|c" .. RAID_CLASS_COLORS[item.data.class].colorStr end
                
                -- Display Name-Realm, unless Streamer mode is active
                local displayName = (AML.DB.Core and AML.DB.Core.streamerMode) and GetStreamerAlias(item.name) or item.name
                log:AddMessage(string.format("|Haml:%s|h%s %s%s|r|h", item.name, prefix, nameColor, displayName))
            end
        end

        local function UpdateView(view)
            currentView = view
            selectedPlayer = nil
            noteBox:SetText("")
            if view == "mute" then
                btnAction.text:SetText("Unmute")
                btnMuteTab.bgTex:SetColorTexture(0.25, 0.25, 0.25, 0.9)
                btnIgnoreTab.bgTex:SetColorTexture(0.15, 0.15, 0.15, 0.95)
            else
                btnAction.text:SetText("Add to Character Ignore List")
                btnIgnoreTab.bgTex:SetColorTexture(0.25, 0.25, 0.25, 0.9)
                btnMuteTab.bgTex:SetColorTexture(0.15, 0.15, 0.15, 0.95)
            end
            AML.RefreshViewerListVisual()
        end

        btnMuteTab:SetScript("OnClick", function() UpdateView("mute") end)
        btnIgnoreTab:SetScript("OnClick", function() UpdateView("ignore") end)

        sortBtn:SetScript("OnClick", function(self)
            MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
                rootDescription:CreateTitle("Sort Method:")
                local methods = {"Alphabetical", "Date Added", "Matches", "Last Seen"}
                for _, m in ipairs(methods) do
                    rootDescription:CreateButton(m, function()
                        db.sortMethod = m; sortBtn.text:SetText(m); AML.RefreshViewerListVisual()
                    end)
                end
            end)
        end)

        btnAction:SetScript("OnClick", function()
            if not selectedPlayer then return end
            if currentView == "mute" then
                -- Disable the mute without destroying their historical data
                AML.DB.Roster[selectedPlayer].timestamp = 0
                AML.DB.Roster[selectedPlayer].duration = 0
            else
                AML.DB.Roster[selectedPlayer].isIgnore = true
            end
            selectedPlayer = nil
            if AML.GUI_UpdateSidebarCounter then AML:GUI_UpdateSidebarCounter() end
            if AML.UpdateChatButtonCount then AML:UpdateChatButtonCount() end
            AML.RefreshViewerListVisual()
        end)

        btnReset:SetScript("OnClick", function() db.lastSearch = ""; searchBox:SetText(""); noteBox:SetText(""); selectedPlayer = nil; AML.RefreshViewerListVisual() end)

        btnNote:SetScript("OnClick", function()
            if not selectedPlayer then return end
            local t = strtrim(noteBox:GetText())
            if t ~= "" then AML.DB.Roster[selectedPlayer].note = t; noteBox:SetText(""); AML.RefreshViewerListVisual() end
        end)

        searchBox:SetScript("OnTextChanged", function(self) db.lastSearch = self:GetText(); AML.RefreshViewerListVisual() end)

        log:SetScript("OnHyperlinkClick", function(self, link)
            selectedPlayer = string.sub(link, 5)
            log:Clear()
            
            local displaySelection = (AML.DB.Core and AML.DB.Core.streamerMode) and GetStreamerAlias(selectedPlayer) or selectedPlayer
            log:AddMessage("|cff00ff00[SELECTED]: " .. displaySelection .. "|r")
            log:AddMessage("Use buttons below to Add Note or " .. btnAction.text:GetText() .. ".")
        end)

        log:SetScript("OnHyperlinkEnter", function(self, link)
            local name = string.sub(link, 5)
            local data = AML.DB.Roster and AML.DB.Roster[name]
            if data then
                local lastSeen = data.lastSeen and date("%m/%d/%y", data.lastSeen) or "Never"
                local addedOn = date("%m/%d/%y", data.timestamp)

                local isStreamer = AML.DB.Core and AML.DB.Core.streamerMode
                local headerName = name
                
                if isStreamer then
                    if IsShiftKeyDown() then headerName = headerName .. " |cff00ff00(REVEALED)|r" else headerName = GetStreamerAlias(headerName) .. " |cff888888[Hold Shift to Reveal]|r" end
                end

                local lines = {}
                if not isStreamer or IsShiftKeyDown() then
                    local infoLine = ""
                    if data.level then infoLine = "|cffffffffLevel " .. data.level end
                    if data.race then infoLine = infoLine .. (infoLine == "" and "|cffffffff" or " ") .. data.race end
                    if data.class then infoLine = infoLine .. (infoLine == "" and "|cffffffff" or " ") .. data.class end
                    if infoLine ~= "" then table.insert(lines, infoLine .. "|r") end
                    if data.guild then table.insert(lines, "Guild: |cffffffff" .. data.guild .. "|r") end
                end
                
                table.insert(lines, "Note: |cffffffff" .. (data.note and data.note ~= "" and data.note or "None") .. "|r")
                table.insert(lines, "Total Matches: |cffffffff" .. (data.encounters or 0) .. "|r")
                
                -- Support Smart Escalation readout
                if data.muteCount and data.muteCount > 0 then
                    table.insert(lines, "Mute Strikes: |cffff0000" .. data.muteCount .. "|r")
                end
                
                table.insert(lines, "Last Interaction: |cff888888" .. lastSeen .. "|r")
                table.insert(lines, "Added On: |cff888888" .. addedOn .. "|r")

                if data.evidence and data.evidence ~= "None" then
                    local displayEvidence = isStreamer and (not IsShiftKeyDown() and "MESSAGE MASKED [Hold Shift]" or data.evidence) or data.evidence
                    table.insert(lines, " ")
                    table.insert(lines, "|cffffd100[System Evidence]:|r")
                    table.insert(lines, "|cffcccccc\"" .. displayEvidence .. "\"|r")
                end

                AML.Styles:Tooltip(self, headerName, lines) 
            end
        end)
        log:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)

        tab:SetScript("OnShow", function() UpdateView(currentView) end)
    end
})