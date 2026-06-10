-- Term_Filter.lua -- Phrase Blacklist and Whitelist Management
local addonName, AML = ...

AML:RegisterModule({
    id = "TermFilter",
    title = "Phrase Filter",
    description = "Manage the list of monitored trigger words.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        if type(AML.DB.Terms) ~= "table" then AML.DB.Terms = { keywords = {}, exclusions = {} } end
        local db = AML.DB.Terms

        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", tab, "TOP", 0, -20)
        title:SetText("Phrase Filter Configuration")
        title:SetTextColor(1, 0.82, 0)

        local subtitle = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subtitle:SetPoint("TOP", title, "BOTTOM", 0, -8)
        subtitle:SetText("Active View: Filtered Phrases")

        local listBg = CreateFrame("Frame", nil, tab, "BackdropTemplate")
        Mixin(listBg, BackdropTemplateMixin)
        listBg:SetSize(420, 200)
        listBg:SetPoint("TOP", 0, -60)
        listBg:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        listBg:SetBackdropColor(0, 0, 0, 0.6)
        
        local scroll = CreateFrame("ScrollFrame", "AML_TermsScroll", listBg, "UIPanelScrollFrameTemplate")
        scroll:SetSize(390, 180)
        scroll:SetPoint("CENTER", -10, 0)

        local display = CreateFrame("ScrollingMessageFrame", nil, scroll)
        display:SetSize(390, 180)
        display:SetFontObject("GameFontHighlight")
        display:SetMaxLines(500)
        display:SetFading(false)
        display:SetJustifyH("CENTER")
        display:SetHyperlinksEnabled(true)
        scroll:SetScrollChild(display)

        local input = CreateFrame("EditBox", nil, tab, "InputBoxTemplate")
        input:SetSize(280, 20)
        input:SetPoint("TOP", listBg, "BOTTOM", 0, -20)
        input:SetAutoFocus(false)

        local btnRem = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnRem, "Remove", 90, 22)
        btnRem:SetPoint("TOP", input, "BOTTOM", 0, -15) 

        local btnAdd = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnAdd, "Add", 90, 22)
        btnAdd:SetPoint("RIGHT", btnRem, "LEFT", -15, 0)

        local btnClearAll = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnClearAll, "Clear All", 90, 22)
        btnClearAll:SetPoint("LEFT", btnRem, "RIGHT", 15, 0)
        
        if btnClearAll.text then btnClearAll.text:SetTextColor(1, 0.4, 0.4) end
        if btnClearAll.borderTex then btnClearAll.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6) end
        
        local origOnEnter = btnClearAll:GetScript("OnEnter")
        local origOnLeave = btnClearAll:GetScript("OnLeave")
        btnClearAll:SetScript("OnEnter", function(self)
            if origOnEnter then origOnEnter(self) end
            self.borderTex:SetColorTexture(1, 0.2, 0.2, 0.9) 
            self.text:SetTextColor(1, 0.6, 0.6)
        end)
        btnClearAll:SetScript("OnLeave", function(self)
            if origOnLeave then origOnLeave(self) end
            self.borderTex:SetColorTexture(0.8, 0.2, 0.2, 0.6)
            self.text:SetTextColor(1, 0.4, 0.4)
        end)

        local currentView = "keywords" 

        local function RefreshDisplay()
            display:Clear()
            local list = (currentView == "keywords") and db.keywords or db.exclusions
            table.sort(list, function(a, b) return string.lower(a) < string.lower(b) end)
            
            for _, word in ipairs(list) do
                display:AddMessage(string.format("|Hamlterm:%s|h%s|h", word, word))
            end
            
            if currentView == "keywords" then
                subtitle:SetText("Active View: |cffffd100Filtered Phrases|r")
            else
                subtitle:SetText("Active View: |cff33ff33Allowed Phrases|r")
            end
        end

        display:SetScript("OnHyperlinkClick", function(self, link)
            if string.sub(link, 1, 8) == "amlterm:" then
                local word = string.sub(link, 9)
                input:SetText(word)
                input:SetFocus()
                input:HighlightText()
                PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
            end
        end)

        display:SetScript("OnHyperlinkEnter", function(self, link)
            if string.sub(link, 1, 8) == "amlterm:" then
                local word = string.sub(link, 9)
                AML.Styles:Tooltip(self, word, { "Click to select this phrase for removal." })
            end
        end)

        display:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)

        btnAdd:SetScript("OnClick", function()
            local text = strtrim(input:GetText() or "")
            if text == "" then return end
            
            local list = (currentView == "keywords") and db.keywords or db.exclusions
            for _, w in ipairs(list) do
                if string.lower(w) == string.lower(text) then return end 
            end

            table.insert(list, text)
            input:SetText("")
            RefreshDisplay()
        end)

        btnRem:SetScript("OnClick", function()
            local text = strtrim(input:GetText() or "")
            if text == "" then return end
            
            local list = (currentView == "keywords") and db.keywords or db.exclusions
            for i, word in ipairs(list) do
                if string.lower(word) == string.lower(text) then
                    table.remove(list, i)
                    input:SetText("")
                    RefreshDisplay()
                    return
                end
            end
        end)

        -- FIX: Use the new custom AML Dialog instead of the ugly Blizzard StaticPopup
        btnClearAll:SetScript("OnClick", function()
            local listName = (currentView == "keywords") and "Filtered Phrases" or "Allowed Phrases"
            AML:ShowConfirmDialog(
                "Clear " .. listName,
                "Are you sure you want to completely clear your " .. listName .. " list?\n\nThis cannot be undone.",
                "Clear List",
                function()
                    if currentView == "keywords" then
                        wipe(db.keywords)
                    else
                        wipe(db.exclusions)
                    end
                    input:SetText("")
                    RefreshDisplay()
                end,
                true -- Marks it as destructive (red)
            )
        end)

        local btnToggleKeywords = CreateFrame("Button", nil, tab)
        btnToggleKeywords:SetPoint("BOTTOM", tab, "BOTTOM", -140, 30)
        AML.Styles:ApplyButton(btnToggleKeywords, "Filtered Phrases", 130, 24)
        btnToggleKeywords:SetScript("OnClick", function() currentView = "keywords" RefreshDisplay() end)

        local btnToggleExclusions = CreateFrame("Button", nil, tab)
        btnToggleExclusions:SetPoint("BOTTOM", tab, "BOTTOM", 0, 30)
        AML.Styles:ApplyButton(btnToggleExclusions, "Allowed Phrases", 130, 24)
        btnToggleExclusions:SetScript("OnClick", function() currentView = "exclusions" RefreshDisplay() end)

        local btnRecommend = CreateFrame("Button", nil, tab)
        btnRecommend:SetPoint("BOTTOM", tab, "BOTTOM", 140, 30)
        AML.Styles:ApplyButton(btnRecommend, "Load Recommended", 130, 24)
        
        btnRecommend:SetScript("OnClick", function()
            local starter = {"wts", "wtb", "boost", "carry", "gallywix", "discount", "selling", "hand-leveled"}
            local target = db.keywords
            
            for _, word in ipairs(starter) do
                local found = false
                for _, existing in ipairs(target) do if string.lower(existing) == word then found = true break end end
                if not found then table.insert(target, word) end
            end
            
            currentView = "keywords"
            RefreshDisplay()
        end)

        tab:SetScript("OnShow", RefreshDisplay)
    end
})