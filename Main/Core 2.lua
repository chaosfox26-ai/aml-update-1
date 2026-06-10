-- Core 2.lua -- Chat Engine, Event Hooks, and Lifecycle
local addonName, AML = ...

-- ============================================================================
-- 1. WORLD TOOLTIPS & INTELLIGENCE HOOKS
-- ============================================================================
if TooltipDataProcessor then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(self)
        local core = AML.DB.Core
        if not core or not core.enableAddon or not core.showWorldTooltips then return end
        
        local _, unit = self:GetUnit()
        if not unit then return end
        
        local success, isPlayer = pcall(UnitIsPlayer, unit)
        if not success or not isPlayer then return end
        
        local name, realm = UnitName(unit)
        local rawName = (realm and realm ~= "") and name .. "-" .. realm or name
        local fullName = AML:NormalizeIdentity(rawName)
        local roster = AML.DB.Roster or {}
        local data = roster[fullName]

        if data and data.timestamp > 0 then
            self:AddLine(" ")
            if core.anonymousTooltips then
                self:AddLine("|TInterface\\AddOns\\AML\\Main\\AML:16:16:0:0|t |cffffd100Communication Roster Entry|r")
            else
                local status = data.isIgnore and "|cffff0000[System Ignored]|r" or "|cffffd100[Muted]|r"
                self:AddDoubleLine("|cff00ffffAML Status:|r", status)
                if data.encounters and data.encounters > 0 then self:AddDoubleLine("|cff00ffffMatches:|r", "|cffffffff" .. data.encounters .. "|r") end
                if data.note and data.note ~= "" and data.note ~= "None" then self:AddLine("|cff888888\"" .. data.note .. "\"|r") end
            end
        end
    end)
end

local intelFrame = CreateFrame("Frame")
intelFrame:RegisterEvent("WHO_LIST_UPDATE")
intelFrame:SetScript("OnEvent", function()
    local num = C_FriendList.GetNumWhoResults()
    if num == 0 then return end
    for i = 1, num do
        local info = C_FriendList.GetWhoInfo(i)
        if info then
            local rawName = info.fullCharacterName or info.name
            local entry = AML:GetRosterEntry(rawName)
            if entry then
                entry.level = info.level or entry.level
                entry.guild = (info.fullGuildName and info.fullGuildName ~= "") and info.fullGuildName or (info.guildName ~= "" and info.guildName) or "No Guild"
                entry.class = info.filename or entry.class
            end
        end
    end
end)

local ignorePatterns = { "already being ignored", "is now being ignored", "is no longer being ignored", "Added .+ to ignore list", "Removed .+ from ignore list", "Unknown friend response" }
ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, msg)
    if ERR_IGNORE_ALREADY and #ignorePatterns == 6 then table.insert(ignorePatterns, ERR_IGNORE_ALREADY:gsub("%%s", ".+")) end
    if ERR_IGNORE_ADDED and #ignorePatterns == 7 then table.insert(ignorePatterns, ERR_IGNORE_ADDED:gsub("%%s", ".+")) end
    for _, p in ipairs(ignorePatterns) do if msg:find(p) then return true end end
end)

-- ============================================================================
-- 2. TEXT NORMALIZATION & DE-OBFUSCATION
-- ============================================================================
local function GetLinkCount(msg) return msg and select(2, msg:gsub("|H", "")) or 0 end

local function GetMessageNoiseLevel(text)
    if not text then return 0 end
    local len = string.len(text)
    if len < 10 then return 0 end
    local upperCount = select(2, text:gsub("%u", ""))
    local symCount = select(2, text:gsub("[%p%c]", ""))
    return (upperCount + (symCount * 2)) / len > 0.5 and 2 or 0
end

local function IsGibberish(text)
    if not text or string.len(text) < 12 then return false end
    local _, consonants = text:lower():gsub("[bcdfghjklmnpqrstvwxyz]", "")
    if consonants > (string.len(text) * 0.7) then return true end
    return text:find("(.)%1%1%1%1") ~= nil
end

local function NormalizeText(text)
    local s = text:lower()
    s = s:gsub("[àáâãäåāăąǟǡǣа]", "a"):gsub("[ḃḅḇбв]", "b"):gsub("[çćĉċčс]", "c"):gsub("[ďđḍḏḑ]", "d")
    s = s:gsub("[èéêëēĕėęěеё]", "e"):gsub("[ìíîïĩīĭįıи]", "i"):gsub("[ñńņňŉ]", "n"):gsub("[òóôõöøōŏőо]", "o")
    s = s:gsub("[ùúûüũūŭůűųу]", "u"):gsub("[ýÿŷý]", "y"):gsub("[т]", "t"):gsub("[р]", "p")
    s = s:gsub("[х]", "x"):gsub("[м]", "m"):gsub("[к]", "k")
    return s
end

local function DeObfuscate(str)
    if not str then return "" end
    str = str:gsub("vv", "w"):gsub("\\/\\/", "w"):gsub("\\/", "v"):gsub("|\\|", "n")
    str = str:gsub("|v|", "m"):gsub("@", "a"):gsub("4", "a"):gsub("0", "o")
    str = str:gsub("3", "e"):gsub("1", "i"):gsub("!", "i"):gsub("%$", "s")
    str = str:gsub("5", "s"):gsub("7", "t"):gsub("ß", "b"):gsub("8", "b")
    return str
end

-- ============================================================================
-- 3. CHAT FILTERING ENGINE
-- ============================================================================
local channelMap = { ["CHAT_MSG_SAY"] = "say", ["CHAT_MSG_YELL"] = "yell", ["CHAT_MSG_EMOTE"] = "emote", ["CHAT_MSG_WHISPER"] = "whisper", ["CHAT_MSG_BN_WHISPER"] = "bnet", ["CHAT_MSG_PARTY"] = "party", ["CHAT_MSG_PARTY_LEADER"] = "party", ["CHAT_MSG_RAID"] = "raid", ["CHAT_MSG_RAID_LEADER"] = "raid", ["CHAT_MSG_GUILD"] = "guild", ["CHAT_MSG_OFFICER"] = "guild", ["CHAT_MSG_INSTANCE_CHAT"] = "instance", ["CHAT_MSG_INSTANCE_CHAT_LEADER"] = "instance", ["CHAT_MSG_MONSTER_YELL"] = "npc", ["UI_ERROR_MESSAGE"] = "errors" }

local blockedBubbleTexts = {}
local bubbleScanner = CreateFrame("Frame")
bubbleScanner:SetScript("OnUpdate", function()
    if AML.DB.Mutes and AML.DB.Mutes.hideBubbles and C_ChatBubbles then
        local now = GetTime()
        local bubbles = C_ChatBubbles.GetAllChatBubbles()
        for _, bubble in ipairs(bubbles) do
            local frame = bubble:GetChildren()
            if frame and not frame:IsForbidden() then
                for _, region in ipairs({frame:GetRegions()}) do
                    if region:GetObjectType() == "FontString" then
                        local text = region:GetText()
                        if text and blockedBubbleTexts[text] then bubble:Hide() end
                    end
                end
            end
        end
        for txt, timeBlocked in pairs(blockedBubbleTexts) do
            if now - timeBlocked > 5 then blockedBubbleTexts[txt] = nil end
        end
    end
end)

local function ExecuteFilter(msg, sender, eventName, guid, channelName)
    if not msg or not sender or sender == "" or sender == UnitName("player") then return false end
    if type(AML.DB.Core) ~= "table" or not AML.DB.Core.enableAddon then return false end
    local core = AML.DB.Core

    if core.relaxInInstances and IsInInstance() and (eventName:find("_PARTY") or eventName:find("_RAID")) then return false end

    if AML.PurgeExpiredMutes then AML:PurgeExpiredMutes() end

    local entry, targetKey = AML:GetRosterEntry(sender)

    if entry and entry.timestamp > 0 then
        entry.lastSeen = time()
        entry.encounters = (entry.encounters or 0) + 1
        core.totalBlockedMessages = (core.totalBlockedMessages or 0) + 1
        blockedBubbleTexts[msg] = GetTime() 
        return true 
    end

    if AML:IsSenderSafe(targetKey, guid) then return false end

    if AML.DB.ModuleStates and AML.DB.ModuleStates["Channels"] and type(AML.DB.Channels) == "table" then
        local key = channelMap[eventName]
        if eventName == "CHAT_MSG_CHANNEL" and channelName then
            local lc = string.lower(channelName)
            if string.find(lc, "trade") then key = "trade"
            elseif string.find(lc, "services") then key = "services"
            elseif string.find(lc, "general") then key = "general"
            elseif string.find(lc, "localdefense") then key = "localdefense" end
        end
        if key and AML.DB.Channels.settings and AML.DB.Channels.settings[key] == false then return false end
    end

    if core.useLinkScrubbing and eventName == "CHAT_MSG_CHANNEL" and channelName and GetLinkCount(msg) >= 3 then
        local lc = string.lower(channelName)
        if string.find(lc, "trade") or string.find(lc, "services") then
            AML:MutePlayerByName(targetKey, "System Match: Excessive Links", false, msg)
            AML:PulseHUD()
            if AML.TriggerNotePopup then AML:TriggerNotePopup(targetKey) end
            core.totalBlockedMessages = (core.totalBlockedMessages or 0) + 1
            blockedBubbleTexts[msg] = GetTime()
            return true
        end
    end

    if core.useGibberishFilter and eventName ~= "CHAT_MSG_SYSTEM" and IsGibberish(msg) then
        AML:MutePlayerByName(targetKey, "Heuristic Match", false, msg)
        AML:PulseHUD()
        if AML.TriggerNotePopup then AML:TriggerNotePopup(targetKey) end
        core.totalBlockedMessages = (core.totalBlockedMessages or 0) + 1
        blockedBubbleTexts[msg] = GetTime()
        return true
    end

    if type(AML.DB.Terms) == "table" then
        local cleanMsg = NormalizeText(msg)
        
        if AML.DB.Terms.exclusions then
            for _, exPhrase in ipairs(AML.DB.Terms.exclusions) do
                if string.find(cleanMsg, NormalizeText(exPhrase), 1, true) then return false end
            end
        end

        if AML.DB.Terms.keywords then
            local clean = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
            local deobfuscated = core.useStrictScan and DeObfuscate(clean) or clean
            local compare = core.useStrictScan and deobfuscated:gsub("[%s%p%c]", "") or deobfuscated

            for _, phrase in ipairs(AML.DB.Terms.keywords) do
                local match = true
                if string.sub(phrase, 1, 6) == "REGEX:" then
                    local pattern = string.sub(phrase, 7)
                    local s, res = pcall(function() return string.find(clean, pattern) end)
                    if s and res then match = true else match = false end
                else
                    local parts = { strsplit("+", phrase) }
                    for _, p in ipairs(parts) do
                        local compP = NormalizeText(p)
                        compP = core.useStrictScan and compP:gsub("[%s%p%c]", "") or compP
                        if not string.find(compare, strtrim(compP), 1, true) then match = false break end
                    end
                end

                if match then
                    local _, class, _, race = GetPlayerInfoByGUID(guid)
                    AML:MutePlayerByName(targetKey, "Phrase Match", false, msg, class, race)
                    if AML.ShowSystemAlert then AML:ShowSystemAlert(targetKey) end
                    AML:PulseHUD()
                    if AML.TriggerNotePopup then AML:TriggerNotePopup(targetKey) end
                    core.totalBlockedMessages = (core.totalBlockedMessages or 0) + 1
                    blockedBubbleTexts[msg] = GetTime()
                    return true
                end
            end
        end
    end
    return false
end

-- FIX: Removed dead BN_CONVERSATION event hook
local chatEvents = { 
    "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", 
    "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER", 
    "CHAT_MSG_EMOTE", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", 
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", 
    "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", 
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", 
    "CHAT_MSG_MONSTER_YELL" 
}
for _, event in ipairs(chatEvents) do
    ChatFrame_AddMessageEventFilter(event, function(_, filterEvent, msg, sender, _, _, _, _, _, _, _, guid, _, ...)
        if ExecuteFilter(msg, sender, filterEvent, guid, select(4, ...)) then return true end
    end)
end

local errorWatcher = CreateFrame("Frame")
errorWatcher:RegisterEvent("UI_ERROR_MESSAGE")
errorWatcher:SetScript("OnEvent", function(_, _, _, msg)
    if ExecuteFilter(msg, "System", "UI_ERROR_MESSAGE") then UIErrorsFrame:Clear() end
end)

-- ============================================================================
-- 4. HYBRID ENCRYPTION LIFECYCLE (STARTUP & SHUTDOWN)
-- ============================================================================
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("IGNORELIST_UPDATE")
loader:RegisterEvent("CLUB_MEMBER_ADDED")
loader:RegisterEvent("CLUB_MEMBER_REMOVED")
loader:RegisterEvent("PLAYER_LOGOUT")

loader:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then 
        if not _G["AML_GlobalDB"] then _G["AML_GlobalDB"] = {} end
        
        if _G["AML_GlobalDB"].Vault_Core then AML.DB = AML.Security:DecryptCoreDB(_G["AML_GlobalDB"].Vault_Core) end
        if type(AML.DB) ~= "table" then AML.DB = {} end
        if not AML.DB.ModuleStates then AML.DB.ModuleStates = {} end
        if not AML.DB.Roster then AML.DB.Roster = {} end
        if not AML.DB.Core then AML.DB.Core = { enableAddon = true, totalBlockedMessages = 0, visualFeedbackGlow = true, showNotePopup = true, useLinkScrubbing = true, useGibberishFilter = true, useCommunitySafeguard = false, useSmartEscalation = true, autoPurgeDays = 90 } end
        if AML.DB.Core.useCommunitySafeguard == nil then AML.DB.Core.useCommunitySafeguard = false end
        if AML.DB.Core.useSmartEscalation == nil then AML.DB.Core.useSmartEscalation = true end
        if AML.DB.Core.autoPurgeDays == nil then AML.DB.Core.autoPurgeDays = 90 end
        
        if _G["AML_GlobalDB"].Vault_Logs then AML.DB.ExtendedLog = AML.Security:DecryptLogDB(_G["AML_GlobalDB"].Vault_Logs) end
        
    elseif event == "PLAYER_LOGIN" then
        if AML.CreateSocialStyleButton then AML:CreateSocialStyleButton() end
        if AML.UpdateChatButtonCount then AML:UpdateChatButtonCount() end

        for id, mod in pairs(AML.Modules) do
            if AML.DB.ModuleStates[id] == nil then AML.DB.ModuleStates[id] = mod.defaultState end
            if AML.DB.ModuleStates[id] then AML:ToggleModule(id, true) end
        end

        C_Timer.After(2, function()
            if AML.PurgeExpiredMutes then AML:PurgeExpiredMutes() end
            if AML.SyncSystemIgnoreOnLogin then AML:SyncSystemIgnoreOnLogin() end
            if AML.SyncBlizzardIgnoreList then AML:SyncBlizzardIgnoreList() end
            if AML.DB.Core.useCommunitySafeguard and AML.UpdateCommunityCache then AML:UpdateCommunityCache() end
        end)

        if not AML.DB.Alerts or not AML.DB.Alerts.silentLoad then print("|cffffd100[AML]|r Master Online.") end

    elseif event == "IGNORELIST_UPDATE" then
        if AML.SyncBlizzardIgnoreList then AML:SyncBlizzardIgnoreList() end

    elseif event == "CLUB_MEMBER_ADDED" or event == "CLUB_MEMBER_REMOVED" then
        if AML.DB.Core and AML.DB.Core.useCommunitySafeguard and AML.UpdateCommunityCache then 
            C_Timer.After(1, function() AML:UpdateCommunityCache() end) 
        end

    elseif event == "PLAYER_LOGOUT" then
        if _G["AML_GlobalDB"] then
            local logMemory = AML.DB.ExtendedLog
            AML.DB.ExtendedLog = nil
            _G["AML_GlobalDB"].Vault_Core = AML.Security:EncryptCoreDB(AML.DB)
            if logMemory then
                _G["AML_GlobalDB"].Vault_Logs = AML.Security:EncryptLogDB(logMemory)
                AML.DB.ExtendedLog = logMemory 
            end
        end
    end
end)

SLASH_AML1 = "/aml"
SlashCmdList["AML"] = function() if AML.ToggleGUI then AML:ToggleGUI() end end