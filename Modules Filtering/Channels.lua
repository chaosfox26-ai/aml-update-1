-- Channels.lua -- Chat Channel Monitoring Configuration
local addonName, AML = ...

local function GetChannelsDB()
    if type(AML.DB.Channels) ~= "table" then 
        AML.DB.Channels = { 
            settings = { general = true, trade = true, services = true, localdefense = true, say = true, yell = true, emote = true, party = true, whisper = true, bnet = true, raid = true, instance = true, npc = false, errors = false } 
        } 
    end
    return AML.DB.Channels
end

AML:RegisterModule({
    id = "Channels",
    title = "Chat Channels Monitor",
    description = "Select which chat channels the system monitors.",
    defaultState = true,
    
    OnEnable = function() GetChannelsDB() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        local db = GetChannelsDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Chat Channels Monitor")
        title:SetTextColor(1, 0.82, 0)

        local desc = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOP", title, "BOTTOM", 0, -10)
        desc:SetWidth(440)
        desc:SetJustifyH("CENTER")
        desc:SetText("Choose which chat places the system should monitor. Green squares mean a chat is being checked.")

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(440, 1)
        line:SetColorTexture(0.5, 0.4, 0.1, 0.4)
        line:SetPoint("TOP", desc, "BOTTOM", 0, -15)

        local divider = tab:CreateTexture(nil, "ARTWORK")
        divider:SetSize(1, 180)
        divider:SetColorTexture(0.3, 0.3, 0.3, 0.4)
        divider:SetPoint("TOP", tab, "TOP", 0, -140)

        local function CreateChannelToggle(label, dbKey, x, y)
            local cb = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", tab, "TOPLEFT", x, y)
            
            local dot = cb:CreateTexture(nil, "OVERLAY")
            dot:SetSize(8, 8)
            dot:SetPoint("LEFT", cb, "RIGHT", 6, 0)
            cb.statusDot = dot

            if cb.Text then
                cb.Text:ClearAllPoints()
                cb.Text:SetPoint("LEFT", dot, "RIGHT", 8, 0)
                cb.Text:SetText(label)
                cb.Text:SetTextColor(1, 1, 1)
                cb.Text:SetFontObject("GameFontHighlightSmall")
            end

            local function UpdateStatusDot(enabled)
                if enabled then cb.statusDot:SetColorTexture(0.1, 0.85, 0.1, 0.95)
                else cb.statusDot:SetColorTexture(0.85, 0.1, 0.1, 0.95) end
            end

            cb:SetScript("OnShow", function(self)
                local val = db.settings[dbKey] or false
                self:SetChecked(val)
                UpdateStatusDot(val)
            end)

            cb:SetScript("OnClick", function(self)
                local val = self:GetChecked()
                db.settings[dbKey] = val
                UpdateStatusDot(val)
            end)
        end

        local leftX = 25
        CreateChannelToggle("General Channel", "general", leftX, -135)
        CreateChannelToggle("Trade Channel", "trade", leftX, -165)
        CreateChannelToggle("Services Channel", "services", leftX, -195)
        CreateChannelToggle("Local Defense", "localdefense", leftX, -225)
        CreateChannelToggle("Local Say Chat", "say", leftX, -255)
        CreateChannelToggle("Yell Messages", "yell", leftX, -285)

        local rightX = 255
        CreateChannelToggle("Emote Text Lines", "emote", rightX, -135)
        CreateChannelToggle("Party Group Chats", "party", rightX, -165)
        CreateChannelToggle("Whisper Text", "whisper", rightX, -195)
        CreateChannelToggle("Battle.net Chat", "bnet", rightX, -225)
        CreateChannelToggle("Raid Group Chat", "raid", rightX, -255)
        CreateChannelToggle("Dungeon Match Chat", "instance", rightX, -285)

        local line2 = tab:CreateTexture(nil, "ARTWORK")
        line2:SetSize(440, 1) line2:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line2:SetPoint("TOP", tab, "TOP", 0, -325)

        CreateChannelToggle("NPC Communications", "npc", 25, -375)
        CreateChannelToggle("System Error Alerts", "errors", 255, -375)
    end
})