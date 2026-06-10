-- Import_Export.lua -- Bulk Roster Management and Data Transfer
local addonName, AML = ...

local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local b64dec = {}; for i = 1, 64 do b64dec[string.byte(b64chars, i)] = i - 1 end

local function ToBase64Share(data)
    return ((data:gsub('.', function(x) 
        local r, b = "", x:byte()
        for i = 8, 1, -1 do r = r .. (bit.band(bit.rshift(b, i-1), 1)) end
        return r
    end) .. '0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
        if (#x < 6) then return '' end
        local c = 0
        for i = 1, 6 do c = c + bit.lshift(tonumber(x:sub(i,i)), 6-i) end
        return string.char(b64chars:byte(c+1))
    end) .. ({ '', '==', '=' })[#data%3+1])
end

local function FromBase64Share(data)
    data = string.gsub(data, '[^'..b64chars..'=]', '')
    return (data:gsub('.', function(x)
        if (x == '=') then return '' end
        local r, f = "", (b64dec[x:byte()])
        for i = 6, 1, -1 do r = r .. (bit.band(bit.rshift(f, i-1), 1)) end
        return r
    end):gsub('%d%d%d?%d?%d?%d?%d?%d?', function(x)
        if (#x ~= 8) then return '' end
        local c = 0
        for i = 1, 8 do c = c + bit.lshift(tonumber(x:sub(i,i)), 8-i) end
        return string.char(c)
    end))
end

AML:RegisterModule({
    id = "ImportExport",
    title = "Bulk Import / Export",
    description = "Easily backup or share your mute lists.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        if type(AML.DB.Viewer) ~= "table" then AML.DB.Viewer = {} end
        if AML.DB.Viewer.scrubExportMetadata == nil then AML.DB.Viewer.scrubExportMetadata = true end
        local db = AML.DB.Viewer

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Bulk Roster Management")
        title:SetTextColor(1, 0.82, 0)

        local subtitle = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        subtitle:SetPoint("TOP", title, "BOTTOM", 0, -8)
        subtitle:SetText("Secure Data Transfer")

        local bg = CreateFrame("Frame", nil, tab, "BackdropTemplate")
        Mixin(bg, BackdropTemplateMixin)
        bg:SetSize(440, 240)
        bg:SetPoint("TOP", 0, -60)
        bg:SetBackdrop({ bgFile = "Interface/ChatFrame/ChatFrameBackground", edgeFile = "Interface/Tooltips/UI-Tooltip-Border", edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        bg:SetBackdropColor(0, 0, 0, 0.5)

        local scroll = CreateFrame("ScrollFrame", "AML_BulkScroll", bg, "UIPanelScrollFrameTemplate")
        scroll:SetSize(410, 220) scroll:SetPoint("CENTER", -10, 0)

        local editBox = CreateFrame("EditBox", nil, scroll)
        editBox:SetSize(410, 220) editBox:SetMultiLine(true) editBox:SetMaxLetters(99999) editBox:SetAutoFocus(false) editBox:SetFontObject("GameFontHighlight") scroll:SetScrollChild(editBox)

        local scrubCheck = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
        scrubCheck:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 10, -10)
        if scrubCheck.Text then scrubCheck.Text:SetText("Scrub Personal Metadata") end

        scrubCheck:SetScript("OnShow", function(self) self:SetChecked(db.scrubExportMetadata) end)
        scrubCheck:SetScript("OnClick", function(self) db.scrubExportMetadata = self:GetChecked() end)

        local statusText = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        statusText:SetPoint("TOPLEFT", scrubCheck, "BOTTOMLEFT", 10, -10)
        statusText:SetText("|cff888888Ready for data transfer...|r")

        local function ExecuteImport()
            local rawInput = editBox:GetText()
            if not rawInput or rawInput == "" then return end

            local decodedData = rawInput
            if string.find(rawInput, "AML_B64:") then
                decodedData = FromBase64Share(rawInput:gsub("AML_B64:", ""))
                statusText:SetText("|cff00ffff[FORMAT]|r Base64 Share-code decoded.")
            end

            if type(AML.DB.Roster) ~= "table" then AML.DB.Roster = {} end
            local roster = AML.DB.Roster
            
            local count = 0
            for entry in string.gmatch(decodedData, "([^,]+)") do
                local cleanEntry = strtrim(entry)
                if cleanEntry ~= "" then
                    local name, note = string.match(cleanEntry, "([%w%-]+)%s*%[?(.-)%]?$")
                    name = name or cleanEntry
                    note = (note and note ~= "") and note or "Imported Roster"
                    
                    local fullName = AML:NormalizeIdentity(name)
                    if fullName and not roster[fullName] then
                        roster[fullName] = { timestamp = time(), duration = 99999, note = note, encounters = 0, lastSeen = time(), muteCount = 1 }
                        count = count + 1
                    end
                end
            end

            editBox:SetText("")
            if count > 0 then
                statusText:SetText("|cff00ff00[SUCCESS]|r Added " .. count .. " players to your roster.")
                if AML.GUI_UpdateSidebarCounter then AML:GUI_UpdateSidebarCounter() end
            else
                statusText:SetText("|cffffcc00[NOTICE]|r No new entries were found in the data.")
            end
        end

        local function ExecuteExport()
            local exportTable = {}
            local roster = AML.DB.Roster or {}

            local sortedNames = {}
            for name in pairs(roster) do table.insert(sortedNames, name) end
            table.sort(sortedNames)

            for _, name in ipairs(sortedNames) do
                local data = roster[name]
                if data.timestamp > 0 or data.isIgnore then
                    local entry = name
                    if not db.scrubExportMetadata and data.note then
                        if data.note ~= "" and data.note ~= "Manual Entry" and data.note ~= "Imported Roster" and data.note ~= "System Match" then
                            entry = string.format("%s [%s]", name, data.note)
                        end
                    end
                    table.insert(exportTable, entry)
                end
            end
            
            local plainString = table.concat(exportTable, ", ")
            local secureString = "AML_B64:" .. ToBase64Share(plainString)
            
            editBox:SetText(secureString)
            editBox:HighlightText() 
            editBox:SetFocus()
            statusText:SetText("|cff00ff00[SUCCESS]|r List generated. Press Ctrl+C to copy.")
        end

        local btnImport = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnImport, "Import View", 120, 24)
        btnImport:SetPoint("BOTTOM", tab, "BOTTOM", -75, 25)
        btnImport:SetScript("OnClick", function() subtitle:SetText("Data Import"); editBox:SetText(""); scrubCheck:Hide(); statusText:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 10, -10); statusText:SetText("|cff888888Paste data and press Enter.|r") end)

        local btnExport = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnExport, "Export View", 120, 24)
        btnExport:SetPoint("BOTTOM", tab, "BOTTOM", 75, 25)
        btnExport:SetScript("OnClick", function() subtitle:SetText("Data Export"); scrubCheck:Show(); statusText:SetPoint("TOPLEFT", scrubCheck, "BOTTOMLEFT", 10, -10); ExecuteExport() end)

        editBox:SetScript("OnEnterPressed", function() ExecuteImport(); editBox:ClearFocus() end)
        editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

        tab:SetScript("OnShow", function() subtitle:SetText("Data Transfer"); editBox:SetText(""); scrubCheck:Hide(); statusText:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 10, -10); statusText:SetText("|cff888888Ready for data transfer...|r") end)
    end
})