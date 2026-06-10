-- Group_Finder.lua -- Modular LFG Search Result Filtering & Auto-Decline
local addonName, AML = ...

local lfgWatcher = CreateFrame("Frame")

local function IsLFGGroupFiltered(searchResultID)
    if type(AML.DB.GroupFinder) ~= "table" then AML.DB.GroupFinder = { enableLFGFilter = true } end
    local db = AML.DB.GroupFinder

    if type(AML.DB.Terms) ~= "table" or not AML.DB.Terms.keywords then return false end
    if not db.enableLFGFilter then return false end
    
    local resultInfo = C_LFGList.GetSearchResultInfo(searchResultID)
    if not resultInfo then return false end

    local groupName = string.lower(resultInfo.name or "")
    local commentText = string.lower(resultInfo.comment or "")
    local leaderName = string.lower(resultInfo.leaderName or "")

    for _, word in ipairs(AML.DB.Terms.keywords) do
        local lowerWord = string.lower(word)
        if string.find(groupName, lowerWord, 1, true) or 
           string.find(commentText, lowerWord, 1, true) or
           string.find(leaderName, lowerWord, 1, true) then
            return true
        end
    end

    return false
end

local function ApplyLFGFilter()
    if type(AML.DB.GroupFinder) ~= "table" then AML.DB.GroupFinder = { enableLFGFilter = true } end
    if not AML.DB.GroupFinder.enableLFGFilter then return end

    local scrollBox = LFGListFrame and LFGListFrame.SearchPanel and LFGListFrame.SearchPanel.ScrollBox
    if not scrollBox or not scrollBox.GetDataProvider then return end

    local dataProvider = scrollBox:GetDataProvider()
    if not dataProvider or not dataProvider.SetFilter then return end

    dataProvider:SetFilter(function(elementData)
        if elementData and elementData.resultID then
            if IsLFGGroupFiltered(elementData.resultID) then
                return false
            end
        end
        return true
    end)
end

local function HandleLFGApplicantUpdate()
    if type(AML.DB.GroupFinder) ~= "table" or not AML.DB.GroupFinder.enableLFGFilter then return end
    if type(AML.DB.Roster) ~= "table" then return end
    
    if not UnitIsGroupLeader("player") and IsInGroup() then return end

    local applicants = C_LFGList.GetApplicants()
    if not applicants then return end

    for _, applicantID in ipairs(applicants) do
        local info = C_LFGList.GetApplicantInfo(applicantID)
        if info and info.status == "applied" then
            for i = 1, info.numMembers do
                local name = C_LFGList.GetApplicantMemberInfo(applicantID, i)
                if name then
                    -- FIX: Ensures cross-realm applicants are matched perfectly against the roster
                    local fullName = AML:NormalizeIdentity(name)
                    if AML.DB.Roster[fullName] and AML.DB.Roster[fullName].timestamp > 0 then
                        C_LFGList.DeclineApplicant(applicantID)
                        if AML.DB.Alerts and AML.DB.Alerts.showSystemAddonLogs then
                            print("|cffffd100[AML]|r Auto-declined LFG applicant from roster: " .. fullName)
                        end
                        break
                    end
                end
            end
        end
    end
end

AML:RegisterModule({
    id = "GroupFinder",
    title = "LFG Premade Filter",
    description = "Hides LFG groups containing blacklisted words.",
    defaultState = true,
    
    OnEnable = function()
        if type(AML.DB.GroupFinder) ~= "table" then AML.DB.GroupFinder = { enableLFGFilter = true } end
        
        lfgWatcher:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
        lfgWatcher:RegisterEvent("LFG_LIST_APPLICANT_LIST_UPDATED")
        
        lfgWatcher:SetScript("OnEvent", function(self, event) 
            if event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then ApplyLFGFilter()
            elseif event == "LFG_LIST_APPLICANT_LIST_UPDATED" then HandleLFGApplicantUpdate() end
        end)
        
        ApplyLFGFilter()
    end,
    
    OnDisable = function()
        lfgWatcher:UnregisterAllEvents()
        lfgWatcher:SetScript("OnEvent", nil)
        local scrollBox = LFGListFrame and LFGListFrame.SearchPanel and LFGListFrame.SearchPanel.ScrollBox
        if scrollBox and scrollBox.GetDataProvider then
            local dp = scrollBox:GetDataProvider()
            if dp and dp.SetFilter then dp:SetFilter(nil) end
        end
    end,
    
    BuildUI = function(tab)
        local db = AML.DB.GroupFinder

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Premade Group Finder Filter")
        title:SetTextColor(1, 0.82, 0)

        local desc = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOP", title, "BOTTOM", 0, -25)
        desc:SetWidth(440)
        desc:SetJustifyH("CENTER")
        desc:SetSpacing(5)
        desc:SetText("This module links your phrase filter directly to Blizzard's LFG indexing systems. Premade groups containing matched phrases will be hidden, and muted players will be auto-declined if they apply to your group.")

        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetSize(420, 1)
        line:SetColorTexture(0.5, 0.4, 0.1, 0.4)
        line:SetPoint("TOP", desc, "BOTTOM", 0, -25)

        local toggle = CreateFrame("CheckButton", nil, tab, "UICheckButtonTemplate")
        toggle:SetPoint("TOP", line, "BOTTOM", -100, -35)
        
        if toggle.Text then
            toggle.Text:SetText("Enable Premade LFG Filtering")
            toggle.Text:SetFontObject("GameFontHighlight")
        end

        toggle:SetScript("OnShow", function(self) self:SetChecked(db.enableLFGFilter) end)
        toggle:SetScript("OnClick", function(self)
            db.enableLFGFilter = self:GetChecked()
            if not db.enableLFGFilter then
                local dp = LFGListFrame and LFGListFrame.SearchPanel and LFGListFrame.SearchPanel.ScrollBox and LFGListFrame.SearchPanel.ScrollBox:GetDataProvider()
                if dp then dp:SetFilter(nil) end
            else
                ApplyLFGFilter()
            end
        end)
    end
})