-- Credits.lua -- Modular Addon Information and Support
local addonName, AML = ...

AML:RegisterModule({
    id = "Credits",
    title = "Credits & Support",
    description = "View addon details and developer credits.",
    defaultState = true,
    
    OnEnable = function() end,
    OnDisable = function() end,
    
    BuildUI = function(tab)
        local title = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -15)
        title:SetText("Addon Information")
        title:SetTextColor(1, 0.82, 0)

        local versionText = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        versionText:SetPoint("TOP", title, "BOTTOM", 0, -5)
        versionText:SetText("Version 3.0.0 - AES-256 Encrypted Framework")
        versionText:SetTextColor(0, 1, 0)

        local devHeader = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        devHeader:SetPoint("TOP", versionText, "BOTTOM", 0, -30)
        devHeader:SetText("Author & Lead Design")
        
        local devName = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        devName:SetPoint("TOP", devHeader, "BOTTOM", 0, -8)
        devName:SetText("Veally")
        devName:SetTextColor(1, 1, 1)

        local line1 = tab:CreateTexture(nil, "ARTWORK")
        line1:SetSize(440, 1) line1:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line1:SetPoint("TOP", devName, "BOTTOM", 0, -25)

        local specsContainer = CreateFrame("Frame", nil, tab)
        specsContainer:SetSize(400, 100)
        specsContainer:SetPoint("TOP", line1, "BOTTOM", 0, -20)

        local function AddSpecLine(label, val, y)
            local l = specsContainer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            l:SetPoint("TOPLEFT", 0, y)
            l:SetText(label)
            l:SetTextColor(1, 0.82, 0)

            local v = specsContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            v:SetPoint("TOPLEFT", 120, y)
            v:SetText(val)
            v:SetTextColor(0.8, 0.8, 0.8)
        end

        AddSpecLine("Security Engine:", "Hybrid AES-256 + Stream Cipher", 0)
        AddSpecLine("Framework:", "Isolated Modular Sandbox", -20)
        AddSpecLine("History Buffer:", "10,000 Line RAM Cache", -40)
        AddSpecLine("Compatibility:", "Retail API 11.0 / 12.0+", -60)

        local line2 = tab:CreateTexture(nil, "ARTWORK")
        line2:SetSize(440, 1) line2:SetColorTexture(0.5, 0.4, 0.1, 0.3)
        line2:SetPoint("TOP", specsContainer, "BOTTOM", 0, -10)

        local supportText = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        supportText:SetPoint("TOP", line2, "BOTTOM", 0, -20)
        supportText:SetWidth(400)
        supportText:SetJustifyH("CENTER")
        supportText:SetSpacing(4)
        supportText:SetText("Thank you for choosing AML to manage your in-game communications. This project was developed to provide a private, high-performance firewall for modern social interaction management.")
        supportText:SetTextColor(0.7, 0.7, 0.7)

        -- NEW: Special Thanks section
        local specialThanks = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        specialThanks:SetPoint("TOP", supportText, "BOTTOM", 0, -15)
        specialThanks:SetWidth(420)
        specialThanks:SetJustifyH("CENTER")
        specialThanks:SetText("|cffffd100Special Thanks:|r\nTo the authors of UnlimitedChatMessage for documenting the native UI byte-limit workaround.")
        specialThanks:SetTextColor(0.6, 0.6, 0.6)

        local btnBug = CreateFrame("Button", nil, tab)
        AML.Styles:ApplyButton(btnBug, "Submit Feedback", 160, 24)
        btnBug:SetPoint("BOTTOM", tab, "BOTTOM", 0, 30)
        
        btnBug:SetScript("OnClick", function()
            print("|cffffd100[AML]|r To report an issue or suggest a feature, please visit the addon page on CurseForge or GitHub.")
        end)
    end
})