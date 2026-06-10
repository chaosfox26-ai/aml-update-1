-- Chat_Extender.lua -- Unlimited Chat Length & URL Copying
local addonName, AML = ...

local function GetExtenderDB()
    if type(AML.DB.ChatExtender) ~= "table" then
        AML.DB.ChatExtender = { separator = " >>", copyLinks = true, useArrowKeys = false }
    end
    if AML.DB.ChatExtender.useArrowKeys == nil then AML.DB.ChatExtender.useArrowKeys = false end
    return AML.DB.ChatExtender
end

local orig_SendChatMessage
local orig_BNSendWhisper
local orig_SetItemRef

-- 1. URL FORMATTING & FILTERING
local function URLLinkFilter(self, event, msg, ...)
    if AML.DB.ModuleStates and AML.DB.ModuleStates["ChatExtender"] and AML.DB.ChatExtender.copyLinks then
        msg = msg:gsub("(https?://[%w_.~!*:@&+$/?%%#%-=]+)", function(url) return "|cff00ffff|Hurl:" .. url .. "|h[" .. url .. "]|h|r" end)
        msg = msg:gsub("([^/])(www%.[%w_.~!*:@&+$/?%%#%-=]+)", function(prefix, url) return prefix .. "|cff00ffff|Hurl:https://" .. url .. "|h[" .. url .. "]|h|r" end)
        msg = msg:gsub("^(www%.[%w_.~!*:@&+$/?%%#%-=]+)", function(url) return "|cff00ffff|Hurl:https://" .. url .. "|h[" .. url .. "]|h|r" end)
    end
    return false, msg, ...
end

-- 2. CUSTOM URL COPY WINDOW
local function ShowURLCopyPopup(url)
    if not AML.URLPopup then
        local f = CreateFrame("Frame", "AML_URLPopup", UIParent, "BackdropTemplate")
        f:SetSize(400, 110) f:SetPoint("CENTER", 0, 150) f:SetFrameStrata("DIALOG") f:EnableMouse(true)
        Mixin(f, BackdropTemplateMixin)
        f:SetBackdrop({ bgFile = "Interface/ChatFrame/ChatFrameBackground", edgeFile = "Interface/ChatFrame/ChatFrameBackground", tile = false, edgeSize = 1 })
        f:SetBackdropColor(0.06, 0.06, 0.06, 0.98) f:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)

        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15) title:SetText("Copy URL") title:SetTextColor(1, 0.82, 0)

        local edit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        edit:SetSize(340, 20) edit:SetPoint("CENTER", 0, -5) edit:SetAutoFocus(true) f.edit = edit

        local btnClose = CreateFrame("Button", nil, f)
        AML.Styles:ApplyButton(btnClose, "Close", 120, 26) btnClose:SetPoint("BOTTOM", 0, 12)
        btnClose:SetScript("OnClick", function() f:Hide() end)
        edit:SetScript("OnEscapePressed", function() f:Hide() end)
        AML.URLPopup = f
    end
    AML.URLPopup.edit:SetText(url) AML.URLPopup.edit:HighlightText() AML.URLPopup.edit:SetFocus() AML.URLPopup:Show()
end

-- 3. THE EDITBOX UNLOCKER
local function RemoveLimits(editBox)
    if not AML.DB.ModuleStates or not AML.DB.ModuleStates["ChatExtender"] then return end
    if InCombatLockdown() then return end
    
    local db = GetExtenderDB()
    editBox:SetAltArrowKeyMode(not db.useArrowKeys)
    
    editBox:SetMaxBytes(0)
    editBox:SetMaxLetters(0)
    if editBox.SetVisibleTextByteLimit then 
        editBox:SetVisibleTextByteLimit(0) 
    end
end

local combatWatcher = CreateFrame("Frame")
combatWatcher:SetScript("OnEvent", function(self, event)
    if not AML.DB.ModuleStates or not AML.DB.ModuleStates["ChatExtender"] then return end
    local limit = (event == "PLAYER_REGEN_DISABLED") and 255 or 0
    for i = 1, NUM_CHAT_WINDOWS do
        local eb = _G["ChatFrame"..i.."EditBox"]
        if eb then 
            eb:SetMaxBytes(limit)
            eb:SetMaxLetters(limit)
            if eb.SetVisibleTextByteLimit then eb:SetVisibleTextByteLimit(limit) end
        end
    end
end)

local function GetSafeChunk(longMsg, maxLen)
    local currentIndex = 1
    while currentIndex <= #longMsg do
        local char = string.byte(longMsg, currentIndex)
        local charSize = 1
        if char > 240 then charSize = 4
        elseif char > 225 then charSize = 3
        elseif char > 192 then charSize = 2 end
        
        if currentIndex + charSize - 1 > maxLen then break end
        currentIndex = currentIndex + charSize
    end
    
    local safePos = currentIndex - 1
    local searchSpace = string.sub(longMsg, 1, safePos)
    local lastSpace = searchSpace:match(".*()%s")
    if lastSpace and lastSpace > (safePos - 40) then
        safePos = lastSpace - 1
    end
    
    return string.sub(longMsg, 1, safePos), string.sub(longMsg, safePos + 1):gsub("^%s+", "")
end

-- 4. MODULE REGISTRATION
AML:RegisterModule({
    id = "ChatExtender",
    title = "Chat Extender",
    description = "Bypass the 255 character limit and copy URLs.",
    defaultState = true,
    
    OnEnable = function()
        GetExtenderDB()
        combatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
        combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
        
        for i = 1, NUM_CHAT_WINDOWS do
            local eb = _G["ChatFrame"..i.."EditBox"]
            if eb and not eb.AML_Limits_Hooked then
                hooksecurefunc(eb, "SetAttribute", function(self, attr, value)
                    if attr == "chatType" then RemoveLimits(self) end
                end)
                eb:HookScript("OnShow", function(self) RemoveLimits(self) end)
                eb.AML_Limits_Hooked = true
            end
            if eb then RemoveLimits(eb) end
        end
        
        if not orig_SendChatMessage then
            orig_SendChatMessage = _G.C_ChatInfo.SendChatMessage
            
            _G.C_ChatInfo.SendChatMessage = function(msg, chatType, language, channel, ...)
                if AML.DB.ModuleStates and AML.DB.ModuleStates["ChatExtender"] and not InCombatLockdown() then
                    if msg and string.len(msg) > 230 then
                        local separator = AML.DB.ChatExtender.separator
                        if type(separator) ~= "string" or separator == "" then separator = " >>" end
                        
                        local preSeparator = separator:gsub("^%s+", ""):gsub("%s+$", "") .. " "
                        if preSeparator == " " then preSeparator = "> " end
                        
                        local chunks = {}
                        local remaining = msg
                        local isFirstChunk = true
                        
                        while true do
                            local currentPrefix = isFirstChunk and "" or preSeparator
                            local spaceRemaining = 230 - string.len(currentPrefix)
                            
                            if string.len(remaining) <= spaceRemaining then
                                table.insert(chunks, currentPrefix .. remaining)
                                break
                            else
                                local maxChunkLen = spaceRemaining - string.len(separator)
                                local chunk, leftover = GetSafeChunk(remaining, maxChunkLen)
                                table.insert(chunks, currentPrefix .. chunk .. separator)
                                remaining = leftover
                                isFirstChunk = false
                            end
                        end
                        
                        for i, chunk in ipairs(chunks) do
                            C_Timer.After((i - 1) * 0.4, function()
                                orig_SendChatMessage(chunk, chatType, language, channel)
                            end)
                        end
                        return 
                    end
                end
                return orig_SendChatMessage(msg, chatType, language, channel, ...)
            end
            
            _G.SendChatMessage = _G.C_ChatInfo.SendChatMessage
        end

        if not orig_BNSendWhisper then
            orig_BNSendWhisper = _G.BNSendWhisper
            _G.BNSendWhisper = function(bnetIDAccount, msg, ...)
                if AML.DB.ModuleStates and AML.DB.ModuleStates["ChatExtender"] and not InCombatLockdown() then
                    if msg and string.len(msg) > 230 then
                        local separator = AML.DB.ChatExtender.separator
                        if type(separator) ~= "string" or separator == "" then separator = " >>" end
                        
                        local preSeparator = separator:gsub("^%s+", ""):gsub("%s+$", "") .. " "
                        if preSeparator == " " then preSeparator = "> " end
                        
                        local chunks = {}
                        local remaining = msg
                        local isFirstChunk = true
                        
                        while true do
                            local currentPrefix = isFirstChunk and "" or preSeparator
                            local spaceRemaining = 230 - string.len(currentPrefix)
                            
                            if string.len(remaining) <= spaceRemaining then
                                table.insert(chunks, currentPrefix .. remaining)
                                break
                            else
                                local maxChunkLen = spaceRemaining - string.len(separator)
                                local chunk, leftover = GetSafeChunk(remaining, maxChunkLen)
                                table.insert(chunks, currentPrefix .. chunk .. separator)
                                remaining = leftover
                                isFirstChunk = false
                            end
                        end
                        
                        for i, chunk in ipairs(chunks) do
                            C_Timer.After((i - 1) * 0.4, function()
                                orig_BNSendWhisper(bnetIDAccount, chunk)
                            end)
                        end
                        return
                    end
                end
                return orig_BNSendWhisper(bnetIDAccount, msg, ...)
            end
        end

        if not orig_SetItemRef then
            orig_SetItemRef = SetItemRef
            SetItemRef = function(link, text, button, chatFrame)
                if string.sub(link, 1, 3) == "url" then ShowURLCopyPopup(string.sub(link, 5)); return end
                return orig_SetItemRef(link, text, button, chatFrame)
            end
        end

        -- FIX: Added all missing channels (BNet Inform, Whisper Inform, Instance Chat, Officer)
        local chatEvents = { 
            "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", 
            "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", 
            "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_BN_CONVERSATION",
            "CHAT_MSG_EMOTE", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", 
            "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", 
            "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", 
            "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" 
        }
        for _, event in ipairs(chatEvents) do ChatFrame_AddMessageEventFilter(event, URLLinkFilter) end
    end,
    
    OnDisable = function()
        combatWatcher:UnregisterAllEvents()
        for i = 1, NUM_CHAT_WINDOWS do
            local eb = _G["ChatFrame"..i.."EditBox"]
            if eb then 
                eb:SetMaxBytes(255) 
                eb:SetMaxLetters(255) 
                if eb.SetVisibleTextByteLimit then eb:SetVisibleTextByteLimit(255) end
                eb:SetAltArrowKeyMode(true) 
            end
        end
    end,
    
    BuildUI = function(tab)
        local db = GetExtenderDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15); title:SetText("Chat Extender"); title:SetTextColor(1, 0.82, 0)

        local desc = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOP", title, "BOTTOM", 0, -10); desc:SetWidth(440); desc:SetJustifyH("CENTER")
        desc:SetText("Bypass the standard 255 character limit. Type as much as you want; the system will automatically format and send it in consecutive chunks.")

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(440, 1); line:SetColorTexture(0.5, 0.4, 0.1, 0.4); line:SetPoint("TOP", desc, "BOTTOM", 0, -15)

        local sepLabel = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        sepLabel:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 15, -20); sepLabel:SetText("Continuation Separator:"); sepLabel:SetTextColor(1, 0.82, 0)

        local editBox = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        editBox:SetSize(60, 20); editBox:SetPoint("LEFT", sepLabel, "RIGHT", 15, 0); editBox:SetAutoFocus(false)
        editBox:SetText(db.separator or " >>")
        editBox:SetScript("OnTextChanged", function(self) db.separator = self:GetText() end)

        local cb1 = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
        cb1:SetPoint("TOPLEFT", sepLabel, "BOTTOMLEFT", 0, -25)
        if cb1.Text then cb1.Text:SetText("Make URLs Clickable (Copy Links)"); cb1.Text:SetFontObject("GameFontHighlight") end
        cb1:SetScript("OnShow", function(self) self:SetChecked(db.copyLinks) end)
        cb1:SetScript("OnClick", function(self) db.copyLinks = self:GetChecked() end)

        local cb2 = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
        cb2:SetPoint("TOPLEFT", cb1, "BOTTOMLEFT", 0, -5)
        if cb2.Text then cb2.Text:SetText("Use Arrow Keys for Chat History"); cb2.Text:SetFontObject("GameFontHighlight") end
        cb2:SetScript("OnShow", function(self) self:SetChecked(db.useArrowKeys) end)
        cb2:SetScript("OnClick", function(self) 
            db.useArrowKeys = self:GetChecked() 
            for i = 1, NUM_CHAT_WINDOWS do
                local eb = _G["ChatFrame"..i.."EditBox"]
                if eb then eb:SetAltArrowKeyMode(not db.useArrowKeys) end
            end
        end)
    end
})