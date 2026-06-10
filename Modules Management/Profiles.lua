-- Profiles.lua -- Modular Profile Management and Settings Persistence
local addonName, AML = ...

local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local b64dec = {}; for i = 1, 64 do b64dec[string.byte(b64chars, i)] = i - 1 end

local function ToBase64Profile(data)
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

local function FromBase64Profile(data)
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

local function Serialize(val)
    local t = type(val)
    if t == "number" or t == "boolean" then return tostring(val)
    elseif t == "string" then return string.format("%q", val)
    elseif t == "table" then
        local res = "{"
        for k, v in pairs(val) do
            if type(k) == "string" then res = res .. string.format("[%q]=", k) .. Serialize(v) .. ","
            else res = res .. string.format("[%s]=", k) .. Serialize(v) .. "," end
        end
        return res .. "}"
    end
    return 'nil'
end

local function Deserialize(str)
    if type(str) ~= "string" or str == "" then return {} end
    local f = loadstring("return " .. str)
    if f then setfenv(f, {}); local success, result = pcall(f); if success then return result end end
    return {}
end

local keysToSave = { "ModuleStates", "Core", "Terms", "Mutes", "Alerts", "Channels", "GroupFinder", "Social", "Viewer", "ExtendedLog" }

local function SaveProfile(profileName)
    if not profileName or profileName == "" then return end
    if type(AML.DB.Profiles) ~= "table" then AML.DB.Profiles = {} end
    
    local newProfile = {}
    for _, key in ipairs(keysToSave) do
        if AML.DB[key] then newProfile[key] = CopyTable(AML.DB[key]) end
    end
    
    AML.DB.Profiles[profileName] = newProfile
    AML.DB.ActiveProfile = profileName
    print("|cff00ff00[AML]|r Configuration saved to slot: " .. profileName)
end

local function LoadProfile(profileName)
    if not AML.DB.Profiles or not AML.DB.Profiles[profileName] then return end
    local data = AML.DB.Profiles[profileName]
    
    for _, key in ipairs(keysToSave) do
        if data[key] then AML.DB[key] = CopyTable(data[key]) end
    end
    
    AML.DB.ActiveProfile = profileName
    print("|cff00ff00[AML]|r Loading profile: " .. profileName .. ". Reloading UI...")
    C_Timer.After(1, ReloadUI)
end

AML:RegisterModule({
    id = "Profiles",
    title = "Profile Management",
    description = "Save and load settings across characters.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        if type(AML.DB.Profiles) ~= "table" then AML.DB.Profiles = {} end
        if not AML.DB.ActiveProfile then AML.DB.ActiveProfile = "Default" end

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Profile Management")
        title:SetTextColor(1, 0.82, 0)

        local dropdownBtn = CreateFrame("Button", "AML_ProfileDropdown", tab)
        AML.Styles:ApplyButton(dropdownBtn, AML.DB.ActiveProfile, 180, 22)
        dropdownBtn:SetPoint("TOP", tab, "TOP", 40, -65)

        local dropLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        dropLabel:SetPoint("RIGHT", dropdownBtn, "LEFT", -15, 0)
        dropLabel:SetText("Active Profile Slot:")
        dropLabel:SetTextColor(1, 0.82, 0)

        dropdownBtn:SetScript("OnClick", function(self)
            MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
                rootDescription:CreateTitle("Switch Active Slot")
                local names = {}
                for n in pairs(AML.DB.Profiles) do table.insert(names, n) end
                table.sort(names)

                for _, pName in ipairs(names) do
                    rootDescription:CreateButton(pName, function() LoadProfile(pName) end)
                end
                
                if #names == 0 then rootDescription:CreateButton("No Saved Profiles", function() end) end
            end)
        end)
        
        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(440, 1) line:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line:SetPoint("TOP", dropdownBtn, "BOTTOM", -40, -35)

        local configLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        configLabel:SetPoint("TOP", line, "BOTTOM", 0, -30)
        configLabel:SetText("Profile Configuration:")
        configLabel:SetTextColor(1, 0.82, 0)

        local editBox = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        editBox:SetSize(280, 24) editBox:SetPoint("TOP", configLabel, "BOTTOM", 0, -10) editBox:SetAutoFocus(false)

        local function CreateProfileBtn(label, xOffset, func)
            local btn = CreateFrame("Button", nil, tab)
            AML.Styles:ApplyButton(btn, label, 80, 24)
            btn:SetPoint("TOP", editBox, "BOTTOM", xOffset, -20)
            btn:SetScript("OnClick", func)
            return btn
        end

        CreateProfileBtn("Save", -95, function()
            local name = strtrim(editBox:GetText())
            if name ~= "" then
                SaveProfile(name)
                dropdownBtn.text:SetText(name) 
                editBox:SetText("")
            end
        end)

        CreateProfileBtn("Export", 0, function()
            local currentData = AML.DB.Profiles[AML.DB.ActiveProfile] or {}
            local code = "AMLP:" .. ToBase64Profile(Serialize(currentData))
            editBox:SetText(code)
            editBox:HighlightText()
            editBox:SetFocus()
            print("|cffffd100[AML]|r Profile code generated. Copy with Ctrl+C.")
        end)

        CreateProfileBtn("Import", 95, function()
            local inputString = strtrim(editBox:GetText())
            if string.find(inputString, "^AMLP:") then
                local rawString = FromBase64Profile(inputString:gsub("AMLP:", ""))
                local importData = Deserialize(rawString)
                if type(importData) == "table" and importData.Core then
                    AML.DB.Profiles["Imported"] = importData
                    LoadProfile("Imported")
                else
                    print("|cffff0000[AML Error]|r Profile code is corrupt.")
                end
            end
        end)
    end
})