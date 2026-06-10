-- Social_Safety.lua -- Modular Automatic Interaction and Invitation Filtering
local addonName, AML = ...

local socialWatcher = CreateFrame("Frame")

local function GetSocialDB()
    if type(AML.DB.Social) ~= "table" then
        AML.DB.Social = {
            muted = { declineGuild = true, declineParty = true, declineDuels = true },
            all = { declineGuild = false, declineParty = false, declineDuels = false }
        }
    end
    return AML.DB.Social
end

local function HandleSocialEvent(self, event, sender)
    if not sender or sender == "" then return end
    local roster = AML.DB.Roster or {}
    local db = GetSocialDB()

    -- FIX: Ensures cross-server invite matching
    local fullName = AML:NormalizeIdentity(sender)
    local isRostered = roster[fullName] and roster[fullName].timestamp > 0

    if AML.IsSenderSafe and AML:IsSenderSafe(fullName) then return end

    if event == "GUILD_INVITE_REQUEST" then
        if db.all.declineGuild or (db.muted.declineGuild and isRostered) then
            DeclineGuild(); StaticPopup_Hide("GUILD_INVITE")
        end
    elseif event == "PARTY_INVITE_REQUEST" then
        if db.all.declineParty or (db.muted.declineParty and isRostered) then
            DeclineGroup(); StaticPopup_Hide("PARTY_INVITE"); StaticPopup_Hide("GROUP_INVITE")
        end
    elseif event == "DUEL_REQUESTED" then
        if db.all.declineDuels or (db.muted.declineDuels and isRostered) then
            CancelDuel(); StaticPopup_Hide("DUEL_REQUESTED")
        end
    end
end

AML:RegisterModule({
    id = "SocialSafety",
    title = "Social Safety Shield",
    description = "Auto-decline unwanted invites and duels.",
    defaultState = true,
    
    OnEnable = function()
        GetSocialDB()
        socialWatcher:RegisterEvent("GUILD_INVITE_REQUEST")
        socialWatcher:RegisterEvent("PARTY_INVITE_REQUEST")
        socialWatcher:RegisterEvent("DUEL_REQUESTED")
        socialWatcher:SetScript("OnEvent", HandleSocialEvent)
    end,
    
    OnDisable = function()
        socialWatcher:UnregisterAllEvents()
        socialWatcher:SetScript("OnEvent", nil)
    end,
    
    BuildUI = function(tab)
        local db = GetSocialDB()

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Interaction Control")
        title:SetTextColor(1, 0.82, 0)

        local mutedHeader = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        mutedHeader:SetPoint("TOPLEFT", tab, "TOPLEFT", 40, -50)
        mutedHeader:SetText("Muted Players")
        mutedHeader:SetTextColor(1, 0.82, 0)

        local function CreateSafetyCheck(parent, label, subTable, dbKey, x, y)
            local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
            
            if cb.Text then
                cb.Text:SetText(label)
                cb.Text:SetFontObject("GameFontHighlight")
            end

            cb:SetScript("OnShow", function(self) self:SetChecked(GetSocialDB()[subTable][dbKey]) end)
            cb:SetScript("OnClick", function(self) GetSocialDB()[subTable][dbKey] = self:GetChecked() end)
            return cb
        end

        CreateSafetyCheck(tab, "Auto-decline Guild Invites", "muted", "declineGuild", 40, -75)
        CreateSafetyCheck(tab, "Auto-decline Group Invites", "muted", "declineParty", 40, -105)
        CreateSafetyCheck(tab, "Auto-decline Duel Requests", "muted", "declineDuels", 40, -135)

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(440, 1)
        line:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line:SetPoint("TOP", tab, "TOP", 0, -175)

        local allHeader = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        allHeader:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 15, -15)
        allHeader:SetText("All Players")
        allHeader:SetTextColor(1, 0.82, 0)

        CreateSafetyCheck(tab, "Auto-decline Guild Invites", "all", "declineGuild", 40, -225)
        CreateSafetyCheck(tab, "Auto-decline Group Invites", "all", "declineParty", 40, -255)
        CreateSafetyCheck(tab, "Auto-decline Duel Requests", "all", "declineDuels", 40, -285)

        local footer = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        footer:SetPoint("BOTTOM", tab, "BOTTOM", 0, 40)
        footer:SetWidth(400)
        footer:SetJustifyH("CENTER")
        footer:SetText("Note: Settings for 'All Players' take priority. If enabled, the system will not check your roster and will decline all incoming requests.")
        footer:SetTextColor(0.7, 0.7, 0.7)
    end
})