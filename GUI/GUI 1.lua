-- GUI 1.lua -- Window Skeleton, Navigation Controller, and Master Dictionary
local addonName, AML = ...

AML.guiFrame = nil
AML.activeTabFrames = {}
AML.sidebarButtons = {}

AML.currentMainPage = 1
AML.mainItemsPerPage = 5

-- ============================================================================
-- MASTER DISPLAY DICTIONARY (Neutral & Simplified)
-- ============================================================================
AML.GUI_DisplayMap = {
    ["TermFilter"]      = { cat = "Main",   idx = 1, label = "Phrase Filter",       cardTitle = "Phrase Filter",           cardDesc = "Block specific words and phrases.",     tooltip = "Add words or phrases to your list. If a player types them, their message is hidden and they are muted." },
    ["MuteSettings"]    = { cat = "Main",   idx = 2, label = "Mute Settings",       cardTitle = "Mute Settings",           cardDesc = "Change how mutes and tooltips work.",   tooltip = "Adjust how long mutes last, sync with Blizzard's ignore list, and customize right-click menus." },
    ["CharacterSearch"] = { cat = "Main",   idx = 3, label = "Character Search",    cardTitle = "Character Search",        cardDesc = "View and edit your muted players.",     tooltip = "Search through your roster to unmute players or add custom reminder notes." },
    ["SocialSafety"]    = { cat = "Main",   idx = 4, label = "Interaction Control", cardTitle = "Interaction Control",     cardDesc = "Block unwanted invites and duels.",     tooltip = "Automatically decline guild invites, party invites, or duels from people on your roster." },
    ["ImportExport"]    = { cat = "Main",   idx = 5, label = "Import/Export",       cardTitle = "Import / Export",         cardDesc = "Backup and share your mute list.",      tooltip = "Generate a secure code to share your block list with friends or backup your data." },
    ["GroupFinder"]     = { cat = "Main",   idx = 6, label = "Group Finder",        cardTitle = "Group Finder Filter",     cardDesc = "Hide spam and auto-reject bad applicants.", tooltip = "Hides spam LFG groups, and automatically declines muted players when they apply to your group." },
    ["Channels"]        = { cat = "Main",   idx = 7, label = "Chat Channels",       cardTitle = "Chat Channels",           cardDesc = "Pick which chat tabs to scan.",         tooltip = "Choose whether the addon scans Trade, General, Whispers, or other specific chat channels." },
    ["Alerts"]          = { cat = "Main",   idx = 8, label = "Alerts",              cardTitle = "Alerts & Notifications",  cardDesc = "Setup sounds and screen flashes.",      tooltip = "Choose if you want to hear a chime or see a screen flash when someone is muted." },
    ["Profiles"]        = { cat = "Main",   idx = 9, label = "Profiles",            cardTitle = "Profiles",                cardDesc = "Save settings for your alts.",          tooltip = "Create different settings profiles so your alts can have different rules." },
    ["Statistics"]      = { cat = "Main",   idx = 10, label = "System Stats",       cardTitle = "Statistics",              cardDesc = "View addon performance.",               tooltip = "See exactly how many messages the addon has filtered and who your top offenders are." },
    
    ["ChatExtender"]    = { cat = "Extras", idx = 1, label = "Chat Extender",       cardTitle = "Chat Extender",           cardDesc = "Send unlimited length messages.",       tooltip = "Bypasses the 255 character limit and automatically copies URLs." },
    ["ExtendedLog"]     = { cat = "Extras", idx = 2, label = "Extended Log",        cardTitle = "Chat History",            cardDesc = "Save past chat messages.",              tooltip = "Increase your chat window memory up to 10,000 lines so you don't lose chat when you log out." },
    ["Credits"]         = { cat = "Extras", idx = 3, label = "Credits",             cardTitle = "Credits & Support",       cardDesc = "View addon information.",               tooltip = "Information about the addon version and where to submit feedback." }
}

-- SHARED UI HELPERS
function AML.Styles:InjectActiveBar(btn)
    if not btn.activeBar then
        btn.activeBar = btn:CreateTexture(nil, "OVERLAY")
        btn.activeBar:SetSize(3, 26)
        btn.activeBar:SetPoint("LEFT", btn, "LEFT", 0, 0)
        btn.activeBar:SetColorTexture(1, 0.82, 0, 0.9)
        btn.activeBar:Hide()
    end
end

function AML.Styles:ApplySidebarTooltip(btn, label, tipText)
    btn:SetScript("OnEnter", function(self)
        self.bgTex:SetColorTexture(0.2, 0.2, 0.2, 0.95)
        if not self.isActive then self.borderTex:SetColorTexture(1, 0.82, 0, 0.5) end
        if tipText and tipText ~= "" then AML.Styles:Tooltip(self, label, { tipText }) end
    end)
    btn:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        if not self.isActive then
            self.bgTex:SetColorTexture(0.05, 0.05, 0.05, 1)
            self.borderTex:SetColorTexture(0.15, 0.15, 0.15, 1)
        end
    end)
end

function AML:ToggleGUI()
    if not AML.guiFrame then 
        local success, err = pcall(function() AML:CreateGUI() end)
        if not success then print("|cffff0000[AML Error]|r Failed to build UI: " .. tostring(err)); return end
    end
    
    if AML.guiFrame:IsShown() then 
        AML.guiFrame:Hide() 
    else 
        AML.guiFrame:Show() 
        UIFrameFadeIn(AML.guiFrame, 0.15, 0, 1)
    end
end

function AML:CreateGUI()
    AML.guiFrame = CreateFrame("Frame", "AML_MainConfigWindow", UIParent, "BackdropTemplate")
    local f = AML.guiFrame
    
    f:Hide()
    Mixin(f, BackdropTemplateMixin)
    f:SetSize(670, 540)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    
    f:SetBackdrop({
        bgFile = "Interface/ChatFrame/ChatFrameBackground",
        edgeFile = "Interface/ChatFrame/ChatFrameBackground",
        tile = false, edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    f:SetBackdropColor(0.06, 0.06, 0.06, 0.95)
    f:SetBackdropBorderColor(0.15, 0.15, 0.15, 1)

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -4, -4)

    local brand = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    brand:SetPoint("TOPLEFT", 20, -10) 
    brand:SetSize(120, 40)
    brand:SetJustifyV("MIDDLE")
    brand:SetJustifyH("LEFT")
    brand:SetText("AML")
    brand:SetFont("Fonts\\FRIZQT__.TTF", 28, "OUTLINE")
    brand:SetTextColor(0.95, 0.95, 0.95)

    local dividerLine = f:CreateTexture(nil, "ARTWORK")
    dividerLine:SetSize(1, 540)
    dividerLine:SetColorTexture(0.15, 0.15, 0.15, 1)
    dividerLine:SetPoint("TOPLEFT", 160, 0)

    local function CreateSectionHeader(text, yPos)
        local header = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        header:SetPoint("TOPLEFT", 20, yPos)
        header:SetText(text)
        header:SetTextColor(1, 0.82, 0)

        local grad = f:CreateTexture(nil, "BACKGROUND")
        grad:SetPoint("TOPLEFT", header, "TOPLEFT", -10, 4)
        grad:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 50, -4)
        grad:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
        grad:SetGradient("HORIZONTAL", CreateColor(1, 0.82, 0, 0.15), CreateColor(1, 0.82, 0, 0))

        local underline = f:CreateTexture(nil, "ARTWORK")
        underline:SetSize(130, 1)
        underline:SetColorTexture(1, 0.82, 0, 0.2)
        underline:SetPoint("TOPLEFT", 15, yPos - 18)
        return header
    end

    -- SIDEBAR CONTAINERS
    CreateSectionHeader("Main Menu", -100)

    f.rosterCounter = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.rosterCounter:SetPoint("TOPLEFT", 20, -125)
    f.rosterCounter:SetTextColor(0.65, 0.65, 0.65)
    f.rosterCounter:SetJustifyH("LEFT")
    f.rosterCounter:SetSpacing(3)

    f.btnMainPrev = CreateFrame("Button", nil, f)
    AML.Styles:ApplyButton(f.btnMainPrev, "<", 28, 22)
    f.btnMainPrev:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -315)

    f.btnMainNext = CreateFrame("Button", nil, f)
    AML.Styles:ApplyButton(f.btnMainNext, ">", 28, 22)
    f.btnMainNext:SetPoint("LEFT", f.btnMainPrev, "RIGHT", 70, 0)

    f.pageMainText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.pageMainText:SetPoint("LEFT", f.btnMainPrev, "RIGHT", 5, 0)
    f.pageMainText:SetWidth(60)
    f.pageMainText:SetJustifyH("CENTER")
    f.pageMainText:SetTextColor(0.5, 0.5, 0.5)

    f.btnMainPrev:SetScript("OnClick", function() AML.currentMainPage = AML.currentMainPage - 1; AML:GUI_RefreshSidebar() end)
    f.btnMainNext:SetScript("OnClick", function() AML.currentMainPage = AML.currentMainPage + 1; AML:GUI_RefreshSidebar() end)

    CreateSectionHeader("Extras", -360)

    -- STATIC SIDEBAR BUTTON
    local homeBtn = CreateFrame("Button", nil, f)
    AML.Styles:ApplyButton(homeBtn, "Home", 130, 26)
    homeBtn:SetScript("OnClick", function() AML:GUI_ShowTab("Home") end)
    AML.Styles:InjectActiveBar(homeBtn)
    homeBtn:SetPoint("TOPLEFT", 14, -60)
    AML.Styles:ApplySidebarTooltip(homeBtn, "Home", "Return to the welcome screen.")
    AML.sidebarButtons["Home"] = homeBtn

    -- CONTAINER FRAMES
    f.homeFrame = CreateFrame("Frame", nil, f)
    f.homeFrame:SetSize(480, 450)
    f.homeFrame:SetPoint("TOPLEFT", 165, -75)

    f.modulesFrame = CreateFrame("Frame", nil, f)
    f.modulesFrame:SetSize(480, 450)
    f.modulesFrame:SetPoint("TOPLEFT", 165, -75)

    if AML.GUI_PopulateHomeFrame then AML:GUI_PopulateHomeFrame(f.homeFrame) end
    if AML.GUI_BuildDashboardContainer then AML:GUI_BuildDashboardContainer(f.modulesFrame) end

    AML:GUI_UpdateSidebarCounter()
    if AML.GUI_RefreshSidebar then AML:GUI_RefreshSidebar() end
    AML:GUI_ShowTab("Home")
end

function AML:GUI_ShowTab(tabID)
    if AML.guiFrame.homeFrame then AML.guiFrame.homeFrame:Hide() end
    if AML.guiFrame.modulesFrame then AML.guiFrame.modulesFrame:Hide() end
    for _, frame in pairs(AML.activeTabFrames) do frame:Hide() end

    if tabID == "Home" then
        AML.guiFrame.homeFrame:Show()
    elseif tabID == "Modules" then
        AML.guiFrame.modulesFrame:Show()
    elseif AML.activeTabFrames[tabID] then
        AML.activeTabFrames[tabID]:Show()
    end

    for id, btn in pairs(AML.sidebarButtons) do
        btn.isActive = (id == tabID)
        if btn.isActive then
            btn.bgTex:SetColorTexture(0.12, 0.12, 0.12, 1)
            btn.borderTex:SetColorTexture(1, 0.82, 0, 0.8)
            btn.text:SetTextColor(1, 0.85, 0)
            if btn.activeBar then btn.activeBar:Show() end
        else
            btn.bgTex:SetColorTexture(0.05, 0.05, 0.05, 1)
            btn.borderTex:SetColorTexture(0.15, 0.15, 0.15, 1)
            btn.text:SetTextColor(0.6, 0.6, 0.6)
            if btn.activeBar then btn.activeBar:Hide() end
        end
    end
end

function AML:GUI_UpdateSidebarCounter()
    if not AML.guiFrame or not AML.guiFrame.rosterCounter then return end
    local mCount, iCount = 0, 0
    if type(AML.DB.Roster) == "table" then
        for _, data in pairs(AML.DB.Roster) do
            if data.timestamp > 0 or data.isIgnore then
                if data.isIgnore then iCount = iCount + 1 else mCount = mCount + 1 end
            end
        end
    end
    AML.guiFrame.rosterCounter:SetText(string.format("Muted: |cffffffff%d|r\nIgnored: |cffffffff%d|r", mCount, iCount))
end