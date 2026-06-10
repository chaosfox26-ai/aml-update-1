-- Extended_log.lua -- High-Capacity Modular History Buffer
local addonName, AML = ...

local LogEngine = CreateFrame("Frame")

local function GetLogDB()
    if type(AML.DB.ExtendedLog) ~= "table" then
        AML.DB.ExtendedLog = {
            maxLogLines = 10000,
            restoreChatHistory = true,
            usePratFormatting = true,
            disableChatFading = true,
            shareLogsWithAlts = true,
            useClassColors = true,
            charLogs = {} 
        }
    end
    if type(AML.DB.ExtendedLog.charLogs) ~= "table" then AML.DB.ExtendedLog.charLogs = {} end
    return AML.DB.ExtendedLog
end

local function GetStorageArray()
    local db = GetLogDB()
    if db.shareLogsWithAlts then
        if not AML.DB.SharedLogs then AML.DB.SharedLogs = {} end
        return AML.DB.SharedLogs
    else
        local playerKey = UnitName("player") .. "-" .. (GetNormalizedRealmName() or "Unknown")
        if type(db.charLogs[playerKey]) ~= "table" then db.charLogs[playerKey] = {} end
        return db.charLogs[playerKey]
    end
end

local function SaveMessage(event, msg, sender, ...)
    local db = GetLogDB()
    if not db.restoreChatHistory or not msg then return end

    local storage = GetStorageArray()
    local channelIndex = select(8, ...) or 0
    local guid = select(12, ...)
    local timestamp = date("%H:%M")
    local classHex = ""

    if db.useClassColors and guid and guid ~= "" then
        local _, class = GetPlayerInfoByGUID(guid)
        if class and RAID_CLASS_COLORS[class] then classHex = RAID_CLASS_COLORS[class].colorStr end
    end

    local rawEntry = msg .. "@@" .. (sender or "") .. "@@" .. timestamp .. "@@" .. channelIndex .. "@@" .. event .. "@@" .. classHex
    table.insert(storage, rawEntry)
    if #storage > db.maxLogLines then table.remove(storage, 1) end
end

local function HandleLogEvent(self, event, ...)
    if string.find(event, "CHAT_MSG_") or event == "CHAT_MSG_SYSTEM" then SaveMessage(event, ...) end
end

local function RestoreHistory()
    local db = GetLogDB()
    local storage = GetStorageArray()
    if not storage or #storage == 0 then return end
    
    local frame = ChatFrame1 or DEFAULT_CHAT_FRAME
    for _, data in ipairs(storage) do
        local parts = { strsplit("@@", data) }
        local msg, fullSender, time, cIndex, ev, class = parts[1], parts[2], parts[3], parts[4], parts[5], parts[6]
        
        if msg and msg ~= "" then
            local timeTag = "|cff888888[".. (time or "00:00") .."]|r "
            local eventType = ev and string.sub(ev, 10) or "SAY"
            local colorInfo = ChatTypeInfo[eventType] or ChatTypeInfo["SAY"]
            local hexPrefix = string.format("|cff%02x%02x%02x", colorInfo.r * 255, colorInfo.g * 255, colorInfo.b * 255)

            local chanTag = ""
            local idx = tonumber(cIndex) or 0
            if idx > 0 then chanTag = hexPrefix .. "[" .. idx .. "]|r " end

            if fullSender and fullSender ~= "" then
                local displayName = fullSender
                if db.usePratFormatting then displayName = fullSender:gsub("%-.+", "") end
                
                local nameColor = (class and class ~= "") and "|c"..class or "|cffffff00"
                local link = string.format("%s|Hplayer:%s|h[%s]|h|r", nameColor, fullSender, displayName)
                frame:AddMessage(timeTag .. chanTag .. link .. ": " .. hexPrefix .. msg .. "|r")
            else
                frame:AddMessage(timeTag .. hexPrefix .. msg .. "|r")
            end
        end
    end
end

AML:RegisterModule({
    id = "ExtendedLog",
    title = "Chat History Buffer",
    description = "Saves up to 10k chat lines across sessions.",
    defaultState = true,
    
    OnEnable = function()
        local db = GetLogDB()
        for i = 1, NUM_CHAT_WINDOWS do
            local f = _G["ChatFrame"..i]
            if f and f.SetMaxLines then 
                f:SetMaxLines(db.maxLogLines) 
                f:SetFading(not db.disableChatFading) 
            end
        end

        C_Timer.After(2, RestoreHistory)

        -- FIX: Purged the dead BN_CONVERSATION event from the API list
        local events = { 
            "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", 
            "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", 
            "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", 
            "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", 
            "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", 
            "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", 
            "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", 
            "CHAT_MSG_SYSTEM", "CHAT_MSG_MONSTER_YELL" 
        }
        for _, e in ipairs(events) do LogEngine:RegisterEvent(e) end
        LogEngine:SetScript("OnEvent", HandleLogEvent)
    end,
    
    OnDisable = function()
        LogEngine:UnregisterAllEvents()
        LogEngine:SetScript("OnEvent", nil)
    end,
    
    BuildUI = function(tab)
        local db = GetLogDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("History Buffer Size")
        title:SetTextColor(1, 0.82, 0)

        local slider = CreateFrame("Slider", "AML_LogSlider", tab, "BackdropTemplate")
        slider:SetSize(360, 16)
        slider:SetPoint("TOP", title, "BOTTOM", 0, -15)
        slider:SetOrientation("HORIZONTAL")
        Mixin(slider, BackdropTemplateMixin)
        slider:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 }
        })
        
        local thumb = slider:CreateTexture(nil, "ARTWORK")
        thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        thumb:SetSize(32, 32)
        slider:SetThumbTexture(thumb)

        slider:SetMinMaxValues(50, 10000)
        slider:SetValueStep(50)
        slider:SetObeyStepOnDrag(true)

        local midLbl = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        midLbl:SetPoint("TOP", slider, "BOTTOM", 0, -5)
        midLbl:SetText(db.maxLogLines)
        midLbl:SetTextColor(0.8, 0.8, 0.8)

        slider:SetScript("OnValueChanged", function(self, value)
            local val = math.floor(value)
            db.maxLogLines = val
            midLbl:SetText(val)
            for i = 1, NUM_CHAT_WINDOWS do
                local f = _G["ChatFrame"..i]
                if f and f.SetMaxLines then f:SetMaxLines(val) end
            end
        end)
        slider:SetValue(db.maxLogLines)

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(450, 1)
        line:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line:SetPoint("TOP", slider, "BOTTOM", 0, -35)

        local function CreateSetting(relativeTo, label, dbKey, isFirst)
            local cb = CreateFrame("CheckButton", "AML_LogCheck_" .. dbKey, tab, "UICheckButtonTemplate")
            if isFirst then cb:SetPoint("TOPLEFT", relativeTo, "BOTTOMLEFT", 15, -20)
            else cb:SetPoint("TOPLEFT", relativeTo, "BOTTOMLEFT", 0, -5) end
            
            if cb.Text then
                cb.Text:SetText(label)
                cb.Text:SetFontObject("GameFontHighlight")
            end
            
            cb:SetScript("OnShow", function(self) self:SetChecked(db[dbKey]) end)
            cb:SetScript("OnClick", function(self) db[dbKey] = self:GetChecked() end)
            return cb
        end

        local c1 = CreateSetting(line, "Keep messages after logging out", "restoreChatHistory", true)
        local c2 = CreateSetting(c1, "Use dense text formatting", "usePratFormatting", false)
        local c3 = CreateSetting(c2, "Stop chat from turning invisible", "disableChatFading", false)
        local c4 = CreateSetting(c3, "Share history with all characters", "shareLogsWithAlts", false)
        local c5 = CreateSetting(c4, "Color names by character class", "useClassColors", false)

        local btnClear = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnClear, "Clear History Cache", 160, 24)
        btnClear:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -20, -250)
        
        btnClear:SetScript("OnClick", function()
            if AML.ShowConfirmDialog then
                AML:ShowConfirmDialog(
                    "Clear History",
                    "Are you sure you want to permanently delete all saved chat messages from your hard drive?",
                    "Delete Logs",
                    function()
                        db.charLogs = {}
                        if AML.DB.SharedLogs then AML.DB.SharedLogs = {} end
                        ReloadUI() 
                    end,
                    true
                )
            end
        end)
    end
})