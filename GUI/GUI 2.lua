-- GUI 2.lua -- Content Generators for Sidebar, Home Page, and Modules Dashboard
local addonName, AML = ...

-- ========================================================================
-- 1. HOME PAGE GENERATOR
-- ========================================================================
function AML:GUI_PopulateHomeFrame(homeFrame)
    if not homeFrame then return end

    local homeTitle = homeFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    homeTitle:SetPoint("TOP", 0, -10)
    homeTitle:SetText("Welcome to AML")
    homeTitle:SetTextColor(1, 0.82, 0)

    local homeSub = homeFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    homeSub:SetPoint("TOP", homeTitle, "BOTTOM", 0, -8)
    homeSub:SetText("A simple, private tool to manage your chat.")
    homeSub:SetTextColor(0.8, 0.8, 0.8)

    local function CreateInfoCard(parent, titleText, bodyText, yOffset, isSecure)
        local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        card:SetSize(440, 85)
        card:SetPoint("TOP", parent, "TOP", 0, yOffset)
        Mixin(card, BackdropTemplateMixin)
        card:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        
        if isSecure then
            card:SetBackdropColor(0.05, 0.1, 0.05, 0.9)
            card:SetBackdropBorderColor(0.2, 0.6, 0.2, 0.8)
        else
            card:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
            card:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
        end

        local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 15, -15)
        title:SetText(titleText)
        if isSecure then title:SetTextColor(0, 1, 0) else title:SetTextColor(1, 0.82, 0) end

        local body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        body:SetPoint("BOTTOMRIGHT", -15, 10)
        body:SetJustifyH("LEFT")
        body:SetJustifyV("TOP")
        body:SetText(bodyText)
        body:SetTextColor(0.7, 0.7, 0.7)
    end

    CreateInfoCard(homeFrame, "1. Select Your Modules", "Click the button below to choose which features you want to use. Features that are turned off use absolutely no memory.", -80, false)
    CreateInfoCard(homeFrame, "2. Add Blocked Words", "Go to the 'Phrase Filter' tab to add words you want to block. The addon will automatically hide any chat message containing them.", -180, false)
    CreateInfoCard(homeFrame, "3. Privacy Secured", "Your settings, notes, and chat history are secured with AES-256 encryption. Your data stays safely on your computer.", -280, true)

    if AML.Tooltips and AML.Tooltips.DB then
        AML.Tooltips.DB["Reload UI"] = { "Reloads the World of Warcraft user interface.", "Useful for applying changes or clearing errors." }
        AML.Tooltips.DB["Wipe Addon Data"] = { "Permanently deletes all settings, rosters, and chat logs.", "This will factory reset the addon and reload your UI." }
    end

    local btnWipe = CreateFrame("Button", nil, homeFrame)
    AML.Styles:ApplyButton(btnWipe, "Wipe Addon Data", 140, 30)
    btnWipe:SetPoint("BOTTOM", homeFrame, "BOTTOM", -25, 30) 
    
    btnWipe.text:SetTextColor(1, 0.4, 0.4)
    btnWipe.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6)
    
    local origOnEnter = btnWipe:GetScript("OnEnter")
    local origOnLeave = btnWipe:GetScript("OnLeave")
    btnWipe:SetScript("OnEnter", function(self)
        if origOnEnter then origOnEnter(self) end
        self.borderTex:SetColorTexture(1, 0.2, 0.2, 0.9) 
        self.text:SetTextColor(1, 0.6, 0.6)
    end)
    btnWipe:SetScript("OnLeave", function(self)
        if origOnLeave then origOnLeave(self) end
        self.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6)
        self.text:SetTextColor(1, 0.4, 0.4)
    end)

    btnWipe:SetScript("OnClick", function()
        if AML.ShowConfirmDialog then
            AML:ShowConfirmDialog(
                "AML Factory Reset",
                "Are you sure you want to completely wipe all AML data, including your Mute List, Chat History, and Settings?\n\nThis cannot be undone.",
                "Wipe Everything",
                function()
                    AML.DB = {}
                    _G["AML_GlobalDB"] = {}
                    ReloadUI()
                end,
                true
            )
        end
    end)

    local btnReload = CreateFrame("Button", nil, homeFrame)
    AML.Styles:ApplyButton(btnReload, "Reload UI", 110, 30)
    btnReload:SetPoint("RIGHT", btnWipe, "LEFT", -15, 0)
    btnReload:SetScript("OnClick", function() ReloadUI() end)

    local btnGetStarted = CreateFrame("Button", nil, homeFrame)
    AML.Styles:ApplyButton(btnGetStarted, "Open Modules ->", 170, 30)
    btnGetStarted:SetPoint("LEFT", btnWipe, "RIGHT", 15, 0)
    btnGetStarted.text:SetFontObject("GameFontHighlightLarge")
    btnGetStarted:SetScript("OnClick", function() AML:GUI_ShowTab("Modules") end)
end

-- ========================================================================
-- 2. DASHBOARD CONTAINER GENERATOR
-- ========================================================================
function AML:GUI_BuildDashboardContainer(modulesFrame)
    if not modulesFrame then return end

    local modTitle = modulesFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    modTitle:SetPoint("TOPLEFT", 15, -15)
    modTitle:SetText("Module Dashboard")
    modTitle:SetTextColor(1, 0.82, 0)

    local modDesc = modulesFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    modDesc:SetPoint("TOPLEFT", modTitle, "BOTTOMLEFT", 0, -6)
    modDesc:SetText("Click a card to toggle a feature. Disabled features use no resources.")

    local scrollFrame = CreateFrame("ScrollFrame", "AML_DashboardScroll", modulesFrame)
    scrollFrame:SetSize(465, 370)
    scrollFrame:SetPoint("TOPLEFT", 5, -55)
    
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maxScroll = self:GetVerticalScrollRange()
        local new = current - (delta * 40)
        if new < 0 then new = 0 end
        if new > maxScroll then new = maxScroll end
        self:SetVerticalScroll(new)
    end)
    
    local scrollContent = CreateFrame("Frame", nil, scrollFrame)
    scrollContent:SetSize(465, 370)
    scrollFrame:SetScrollChild(scrollContent)
    AML.guiFrame.scrollContent = scrollContent
end

-- ========================================================================
-- 3. DYNAMIC SIDEBAR POPULATOR
-- ========================================================================
function AML:GUI_RefreshSidebar()
    if not AML.guiFrame then return end

    for id, btn in pairs(AML.sidebarButtons) do
        if id ~= "Home" then btn:Hide() end
    end

    local activeMain = {}
    local activeExtras = {}
    
    for id, mod in pairs(AML.Modules) do
        if AML.DB.ModuleStates and AML.DB.ModuleStates[id] then
            local mapData = AML.GUI_DisplayMap[id] or { cat = "Main", idx = 99, label = mod.title, tooltip = "" }
            table.insert(mapData.cat == "Extras" and activeExtras or activeMain, { id = id, mod = mod, idx = mapData.idx, label = mapData.label, tooltip = mapData.tooltip })
        end
    end

    table.sort(activeMain, function(a, b) return a.idx < b.idx end)
    table.sort(activeExtras, function(a, b) return a.idx < b.idx end)

    -- RENDER MAIN MENU BUTTONS
    local maxMainPages = math.max(1, math.ceil(#activeMain / AML.mainItemsPerPage))
    if AML.currentMainPage > maxMainPages then AML.currentMainPage = maxMainPages end
    if AML.currentMainPage < 1 then AML.currentMainPage = 1 end

    local mainStart = ((AML.currentMainPage - 1) * AML.mainItemsPerPage) + 1
    local mainEnd = math.min(mainStart + AML.mainItemsPerPage - 1, #activeMain)

    local mainYOffset = -155 
    for i = mainStart, mainEnd do
        local entry = activeMain[i]
        local id, mod, btnLabel, tipText = entry.id, entry.mod, entry.label, entry.tooltip
        local btn = AML.sidebarButtons[id]
        if not btn then
            btn = CreateFrame("Button", nil, AML.guiFrame)
            AML.Styles:ApplyButton(btn, btnLabel, 130, 26)
            btn:SetScript("OnClick", function() AML:GUI_ShowTab(id) end)
            AML.Styles:InjectActiveBar(btn)
            AML.sidebarButtons[id] = btn
        end
        btn:SetPoint("TOPLEFT", 14, mainYOffset)
        AML.Styles:ApplySidebarTooltip(btn, btnLabel, tipText)
        btn:Show()
        mainYOffset = mainYOffset - 30

        if not AML.activeTabFrames[id] and mod.BuildUI then
            local contentFrame = CreateFrame("Frame", nil, AML.guiFrame)
            contentFrame:SetSize(480, 450)
            contentFrame:SetPoint("TOPLEFT", 165, -75)
            contentFrame:Hide()
            local success, err = pcall(mod.BuildUI, contentFrame)
            if success then AML.activeTabFrames[id] = contentFrame else print("|cffff0000[AML GUI Error]|r " .. err) end
        end
    end

    if AML.guiFrame.pageMainText then
        AML.guiFrame.pageMainText:SetText(string.format("Page %d / %d", AML.currentMainPage, maxMainPages))
    end

    -- FIX: FORCIBLY RENDER ALL ACTIVE EXTRAS WITHOUT PAGINATION ARRAY MATH
    local extraYOffset = -385
    for _, entry in ipairs(activeExtras) do
        local id, mod, btnLabel, tipText = entry.id, entry.mod, entry.label, entry.tooltip
        local btn = AML.sidebarButtons[id]
        if not btn then
            btn = CreateFrame("Button", nil, AML.guiFrame)
            AML.Styles:ApplyButton(btn, btnLabel, 130, 26)
            btn:SetScript("OnClick", function() AML:GUI_ShowTab(id) end)
            AML.Styles:InjectActiveBar(btn)
            AML.sidebarButtons[id] = btn
        end
        btn:SetPoint("TOPLEFT", 14, extraYOffset)
        AML.Styles:ApplySidebarTooltip(btn, btnLabel, tipText)
        btn:Show()
        extraYOffset = extraYOffset - 30

        if not AML.activeTabFrames[id] and mod.BuildUI then
            local contentFrame = CreateFrame("Frame", nil, AML.guiFrame)
            contentFrame:SetSize(480, 450)
            contentFrame:SetPoint("TOPLEFT", 165, -75)
            contentFrame:Hide()
            local success, err = pcall(mod.BuildUI, contentFrame)
            if success then AML.activeTabFrames[id] = contentFrame else print("|cffff0000[AML GUI Error]|r " .. err) end
        end
    end

    if AML.guiFrame.scrollContent then
        AML:GUI_RebuildDashboardGrid(AML.guiFrame.scrollContent)
    end
end

-- ========================================================================
-- 4. INTERACTIVE GRID RENDERER
-- ========================================================================
function AML:GUI_RebuildDashboardGrid(scrollContent)
    if not scrollContent then return end

    for _, child in ipairs({scrollContent:GetChildren()}) do child:Hide() end

    local allIDs = {}
    for id in pairs(AML.Modules) do table.insert(allIDs, id) end
    table.sort(allIDs)

    local bannerHeightOffset = -5 
    local totalRows = math.ceil(#allIDs / 2)
    local totalHeight = math.abs(bannerHeightOffset) + (totalRows * 48) + 10
    scrollContent:SetSize(465, totalHeight)

    local col, row = 0, 0
    for _, id in ipairs(allIDs) do
        local mod = AML.Modules[id]
        
        local mapData = AML.GUI_DisplayMap and AML.GUI_DisplayMap[id] or {}
        local cardTitle = mapData.cardTitle or mod.title
        local cardDesc = mapData.cardDesc or mod.description
        local cardTip = mapData.tooltip or mod.description

        local cardName = "AML_ModCard_" .. id
        
        local card = _G[cardName]
        if not card then
            card = CreateFrame("Button", cardName, scrollContent, "BackdropTemplate")
            card:SetSize(220, 44) 
            Mixin(card, BackdropTemplateMixin)
            card:SetBackdrop({
                bgFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = 1,
            })
            
            local titleObj = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            titleObj:SetPoint("TOPLEFT", 10, -5)
            titleObj:SetWidth(170)
            titleObj:SetJustifyH("LEFT")
            titleObj:SetWordWrap(false)
            card.titleText = titleObj

            local status = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            status:SetPoint("TOPRIGHT", -10, -5)
            card.statusText = status

            local descObj = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            descObj:SetPoint("TOPLEFT", titleObj, "BOTTOMLEFT", 0, -2)
            descObj:SetPoint("BOTTOMRIGHT", -10, 5)
            descObj:SetJustifyH("LEFT")
            descObj:SetJustifyV("TOP")
            card.descText = descObj
        end
        
        local xOffset = 5 + (col * 225)
        local yOffset = bannerHeightOffset - (row * 48)
        card:SetPoint("TOPLEFT", xOffset, yOffset)
        card:Show()

        card.titleText:SetText(cardTitle)
        card.descText:SetText(cardDesc)

        local function UpdateCardVisuals(enabled)
            if enabled then
                card:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
                card:SetBackdropBorderColor(1, 0.82, 0, 0.6) 
                card.titleText:SetTextColor(1, 0.82, 0)
                card.statusText:SetText("ON")
                card.statusText:SetTextColor(0, 1, 0)
                card.descText:SetTextColor(0.7, 0.7, 0.7)
            else
                card:SetBackdropColor(0.05, 0.05, 0.05, 0.8)
                card:SetBackdropBorderColor(0.15, 0.15, 0.15, 1) 
                card.titleText:SetTextColor(0.5, 0.5, 0.5)
                card.statusText:SetText("OFF")
                card.statusText:SetTextColor(0.5, 0.5, 0.5)
                card.descText:SetTextColor(0.4, 0.4, 0.4)
            end
        end

        local isEnabled = AML.DB.ModuleStates and AML.DB.ModuleStates[id]
        UpdateCardVisuals(isEnabled)

        card:SetScript("OnClick", function()
            local newState = not (AML.DB.ModuleStates and AML.DB.ModuleStates[id])
            AML:ToggleModule(id, newState)
            UpdateCardVisuals(newState)
        end)

        card:SetScript("OnEnter", function(self)
            local state = AML.DB.ModuleStates and AML.DB.ModuleStates[id]
            if state then self:SetBackdropBorderColor(1, 0.95, 0.4, 0.9)
            else self:SetBackdropBorderColor(0.3, 0.3, 0.3, 1) end
            
            AML.Styles:Tooltip(self, cardTitle, { cardTip })
        end)

        card:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            UpdateCardVisuals(AML.DB.ModuleStates and AML.DB.ModuleStates[id])
        end)
        
        col = col + 1
        if col > 1 then
            col = 0
            row = row + 1
        end
    end
end