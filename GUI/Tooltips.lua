-- Tooltips.lua -- Master Tooltip Dictionary and Universal UI Scanner
local addonName, AML = ...

AML.Tooltips = {}
AML.Tooltips.ScannedTabs = {}

-- ============================================================================
-- MASTER TOOLTIP DICTIONARY (Neutral & Idiot-Proof)
-- Covers every Button, Checkbox, Slider, EditBox, and Terminal Window.
-- ============================================================================
AML.Tooltips.DB = {
    -- 1. Sidebar Navigation & Home
    ["Home"] = { "Return to the main welcome screen.", "View basic instructions on how to start." },
    ["Modules"] = { "Open the control panel to turn features on or off.", "Features that are turned off use zero computer memory." },
    ["Open Modules ->"] = { "Switch to the Modules Dashboard.", "Enable or disable individual addon features." },
    ["Wipe Addon Data"] = { "Permanently deletes all settings, rosters, and chat logs.", "This will factory reset the addon and reload your UI." },
    ["Reload UI"] = { "Reloads the World of Warcraft user interface.", "Useful for applying changes or clearing errors." },
    
    -- 2. Terminal Windows (Scroll Lists)
    ["Phrase Index"] = { "Displays all active words the system is looking for.", "Any chat message containing these words will be instantly hidden." },
    ["Player List"] = { "Displays all players currently on your mute or ignore lists.", "Click a name in this window to view their details or add notes." },
    ["Data Console"] = { "The text box used for moving your roster data in and out.", "Paste code here to import, or copy code from here to export." },

    -- 3. Edit Boxes (Text Inputs)
    ["Phrase Input"] = { "Type the exact word or phrase you want to filter.", "Power Users: Start your phrase with REGEX: to use advanced code patterns.", "Press the Add or Remove buttons to update your list." },
    ["Quick Mute Name"] = { "Type a character's name here to instantly mute them." },
    ["Search Box"] = { "Type a name here to quickly find a specific player in your list." },
    ["Custom Note"] = { "Type a private reminder about why you muted this player.", "This note will appear on their mouse-over tooltip in the game." },
    ["Custom Big Alert Format"] = { "Customize the exact sentence that flashes on your screen.", "Type %[player%] wherever you want the person's name to appear." },
    ["Profile Configuration"] = { "Type a name for your current setup (Example: 'My Main Character').", "Click Save to preserve your settings." },
    ["Continuation Separator"] = { "The text to attach to the end of a long message before starting the next chunk.", "Example: >> or (Continued)" },

    -- 4. Sliders & Dropdowns
    ["History Buffer Size"] = { "Choose how many messages the chat window will remember.", "Slide to 10,000 to keep the most history possible." },
    ["Sort By"] = { "Change how the players in the terminal window are sorted.", "You can sort alphabetically, by date, or by number of matches." },
    ["Profile Selection"] = { "Select a previously saved profile from this menu to load it." },

    -- 5. Standard Buttons
    ["Add"] = { "Add the typed word to your active filter list." },
    ["Remove"] = { "Remove the typed word from your filter list." },
    ["Clear All"] = { "Permanently deletes all phrases in the currently active view." },
    ["Load Recommended"] = { "Automatically adds common spam words (like WTS, WTB, and Boost) to your list." },
    ["Filtered Phrases"] = { "View the list of words that cause messages to be hidden." },
    ["Allowed Phrases"] = { "View the list of 'safe' words.", "Words on this list will never be blocked, even if they match a filtered phrase." },
    ["Mute List"] = { "View players who are hidden from chat by the addon." },
    ["Ignore List"] = { "View players who are permanently blocked by Blizzard's system." },
    ["Add Note"] = { "Save the text you typed into the note box for the selected player." },
    ["Unmute"] = { "Remove the selected player from your list.", "They will immediately be able to message you again." },
    ["Add to Character Ignore List"] = { "Move this player to Blizzard's permanent block system." },
    ["Reset List"] = { "Clear your search box and deselect the current player." },
    ["Import View"] = { "Switch the data console into Import mode so you can paste a code." },
    ["Export View"] = { "Switch the data console into Export mode so you can copy your list." },
    ["Save Format"] = { "Save your custom screen flash sentence." },
    ["Save"] = { "Save your current settings to the profile name typed above." },
    ["Export"] = { "Generate a secure code representing your current settings." },
    ["Import"] = { "Apply the settings code you pasted into the box above." },
    ["Clear History Cache"] = { "Permanently delete all saved chat messages from your hard drive.", "This will instantly reload your screen." },
    ["Reset Total Counter"] = { "Reset your 'Total Messages Filtered' statistic back to zero." },
    ["Submit Feedback"] = { "Information on where to report bugs or suggest new features." },
    ["Mute Player"] = { "Instantly add the typed name to your mute list." },

    -- 6. Checkboxes (Mute Settings)
    ["Automatic Mute Core"] = { "The main switch for the addon.", "Turn this off to completely stop filtering messages." },
    ["Hide Speech Bubbles"] = { "Hides the floating chat text bubbles above a muted player's head." },
    ["Auto-Prompt for Notes"] = { "Opens a small text box on your screen when you mute a player.", "Allows you to quickly type a reason for the mute." },
    ["Show World Tooltips"] = { "Adds a small note to the mouse-over box when you look at a character.", "Lets you instantly see if the person you are looking at is muted." },
    ["Anonymous Tooltips"] = { "Hides your private notes on the mouse-over box.", "Only shows a clean gold icon to prevent accidental leaks if you are streaming." },
    ["Sync Blizzard Ignore"] = { "Automatically moves players from your WoW ignore list into the addon.", "Helps you bypass the standard 50-player block limit." },
    ["Strict Phrase Scanning"] = { "Removes spaces and symbols before checking words.", "Catches players trying to bypass filters (like typing W.T.S instead of WTS)." },
    ["Smart Escalation (3 Strikes)"] = { "Automatically upgrades temporary mutes for repeat offenders.", "Strike 2 is a 7-day mute. Strike 3 is a permanent block." },
    ["Relax in Instances"] = { "Automatically pauses the chat filter while inside a dungeon or raid.", "Ensures you never miss important fight instructions." },
    ["Gibberish Pattern Filter"] = { "Automatically hides messages that consist of random keyboard mashing." },
    ["Streamer Shield Mode"] = { "Hides all player names in the addon menus to protect your privacy.", "Hold the Shift key while hovering over a hidden name to temporarily reveal it." },
    ["Link Scrubbing"] = { "Automatically hides messages containing 3 or more item or achievement links.", "Only applies to Trade and Services channels so normal chat is unaffected." },
    ["Friend Safeguard"] = { "Ensures players on your Friend List are never muted by the addon." },
    ["Guild Safeguard"] = { "Ensures members of your Guild are never muted by the addon." },
    ["Community Safeguard"] = { "Ensures members of your WoW Communities are never muted by the addon." },
    
    -- 6b. Checkboxes (Radio Durations)
    ["10m"] = { "Mute the player for exactly 10 minutes." },
    ["24h"] = { "Mute the player for exactly 24 hours." },
    ["3d"] = { "Mute the player for 3 days." },
    ["7d"] = { "Mute the player for one week." },
    ["30d"] = { "Mute the player for one month." },
    ["Perm"] = { "Mute the player forever until manually unmuted." },

    -- 7. Checkboxes (Social Safety)
    ["Auto-decline Guild Invites"] = { "Automatically says 'No' to guild invites.", "If in the Muted section, only applies to players on your list. If in All, applies globally." },
    ["Auto-decline Group Invites"] = { "Automatically says 'No' to party and dungeon invites.", "If in the Muted section, only applies to players on your list. If in All, applies globally." },
    ["Auto-decline Duel Requests"] = { "Automatically cancels duel challenges.", "If in the Muted section, only applies to players on your list. If in All, applies globally." },

    -- 8. Checkboxes (Alerts & Extender)
    ["Enable Sound Alerts"] = { "Plays a small chime sound whenever a message is hidden." },
    ["Enable Big Screen Alerts"] = { "Flashes a large message in the middle of your screen when someone is muted." },
    ["Show Group Safety Warnings"] = { "Flashes a warning if you join a dungeon with someone who is on your roster." },
    ["Show Addon System Logs"] = { "Turn this off to hide the '[AML] Player added' messages in your standard chat window." },
    ["Silent Addon Startup"] = { "Turn this on to hide the 'Master Online' greeting when you first log in." },
    ["Make URLs Clickable (Copy Links)"] = { "Automatically highlights web links (http://...) posted in chat.", "Clicking the link opens a safe popup window where you can copy the URL." },
    ["Use Arrow Keys for Chat History"] = { "Allows you to press Up and Down on your keyboard to cycle through previously sent messages.", "Bypasses the default WoW requirement of having to hold Alt while pressing the arrows." },

    -- 9. Checkboxes (Channels)
    ["General Channel"] = { "Monitor the General chat window for your current zone." },
    ["Trade Channel"] = { "Monitor the City Trade channel (buying/selling)." },
    ["Services Channel"] = { "Monitor the channel used for grouping and boosting ads." },
    ["Local Defense"] = { "Monitor the zone-wide defense alert channel." },
    ["Local Say Chat"] = { "Monitor messages from people standing near your character." },
    ["Yell Messages"] = { "Monitor loud messages from characters nearby." },
    ["Emote Text Lines"] = { "Monitor text actions (Example: /dance)." },
    ["Party Group Chats"] = { "Monitor your small Party or Dungeon chat window." },
    ["Whisper Text"] = { "Monitor private messages sent directly to you." },
    ["Battle.net Chat"] = { "Monitor private messages from BattleTag friends." },
    ["Raid Group Chat"] = { "Monitor the large Raid group chat window." },
    ["Dungeon Match Chat"] = { "Monitor chat while in the automatic Dungeon Finder." },
    ["NPC Communications"] = { "Apply your Phrase Filter to game NPCs and bosses." },
    ["System Error Alerts"] = { "Apply your Phrase Filter to red error text on your screen." },

    -- 10. Checkboxes (Extended Log)
    ["Keep messages after logging out"] = { "Saves your chat history so it stays there when you log back in." },
    ["Use dense text formatting"] = { "Hides server names and formats lines closely together to save space." },
    ["Stop chat from turning invisible"] = { "Prevents chat messages from fading away over time." },
    ["Share history with all characters"] = { "Allows every character on your account to share the exact same history buffer." },
    ["Save messages from new channels"] = { "Automatically saves chat from new custom channels you join." },
    ["Color names by character class"] = { "Colors player names in the history by their class." },

    -- 11. Checkboxes (Others)
    ["Enable Premade LFG Filtering"] = { "Hides LFG groups containing filtered words.", "If you are the group leader, it will also instantly decline players on your roster who try to join." },
    ["Scrub Personal Metadata"] = { "Turn this on to remove your private notes from the code before sharing it." }
}

-- ============================================================================
-- THE UNIVERSAL HOOK ENGINE
-- ============================================================================

local originalTooltip = AML.Styles.Tooltip
function AML.Styles:Tooltip(owner, title, defaultLines)
    local lines = AML.Tooltips.DB[title] or defaultLines or {}
    if type(lines) == "string" then lines = { lines } end

    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 0.82, 0)
    
    for _, line in ipairs(lines) do
        if line and line ~= "" then
            line = string.gsub(line, "^[•%-]%s*", "")
            GameTooltip:AddLine("|cffcccccc• " .. line .. "|r", 1, 1, 1, true)
        end
    end
    GameTooltip:Show()
end

local originalApplyButton = AML.Styles.ApplyButton
function AML.Styles:ApplyButton(btn, textStr, width, height)
    originalApplyButton(AML.Styles, btn, textStr, width, height)
    
    local originalOnEnter = btn:GetScript("OnEnter")
    local originalOnLeave = btn:GetScript("OnLeave")
    
    btn:SetScript("OnEnter", function(self)
        if originalOnEnter then originalOnEnter(self) end
        
        local key = textStr
        if btn:GetName() == "AML_SortDropdown" then key = "Sort By" end
        if btn:GetName() == "AML_ProfileDropdown" then key = "Profile Selection" end

        local foundTooltip = AML.Tooltips.DB[key]
        if not foundTooltip then
            for _, modMap in pairs(AML.GUI_DisplayMap or {}) do
                if modMap.label == key then foundTooltip = {modMap.tooltip}; break end
            end
        end

        if foundTooltip then AML.Styles:Tooltip(self, key, foundTooltip) end
    end)
    
    btn:SetScript("OnLeave", function(self)
        if originalOnLeave then originalOnLeave(self) end
        GameTooltip:Hide()
    end)
end

local function AttachTooltipToElement(element, key)
    if not element or not key or not AML.Tooltips.DB[key] then return end
    element:HookScript("OnEnter", function(self) AML.Styles:Tooltip(self, key, AML.Tooltips.DB[key]) end)
    element:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function RecursiveScanForTooltips(frame)
    if not frame or not frame.GetChildren then return end
    
    for _, child in ipairs({frame:GetChildren()}) do
        local type = child:GetObjectType()
        local name = child:GetName()

        if type == "CheckButton" then
            if child.Text and child.Text:GetText() then AttachTooltipToElement(child, child.Text:GetText()) end
        
        elseif type == "EditBox" then
            local parent = child:GetParent()
            if parent then
                for _, region in ipairs({parent:GetRegions()}) do
                    if region:GetObjectType() == "FontString" then
                        local text = region:GetText() or ""
                        if string.find(text, "Search:") then AttachTooltipToElement(child, "Search Box")
                        elseif string.find(text, "Custom Note:") then AttachTooltipToElement(child, "Custom Note")
                        elseif string.find(text, "Quick Mute Player") then AttachTooltipToElement(child, "Quick Mute Name")
                        elseif string.find(text, "Custom Big Alert") then AttachTooltipToElement(child, "Custom Big Alert Format")
                        elseif string.find(text, "Profile Config") then AttachTooltipToElement(child, "Profile Configuration")
                        elseif string.find(text, "Continuation Separator") then AttachTooltipToElement(child, "Continuation Separator")
                        end
                    end
                end
            end
            if child:GetParent() and child:GetParent() == AML.activeTabFrames["TermFilter"] then AttachTooltipToElement(child, "Phrase Input") end

        elseif type == "ScrollFrame" and name then
            local parentBg = child:GetParent()
            if name == "AML_TermsScroll" then AttachTooltipToElement(parentBg, "Phrase Index")
            elseif name == "AML_ViewerScroll" then AttachTooltipToElement(parentBg, "Player List")
            elseif name == "AML_BulkScroll" then AttachTooltipToElement(parentBg, "Data Console")
            end

        elseif type == "Slider" and name == "AML_LogSlider" then
            AttachTooltipToElement(child, "History Buffer Size")
        end

        RecursiveScanForTooltips(child)
    end
end

local originalShowTab = AML.GUI_ShowTab
if originalShowTab then
    function AML:GUI_ShowTab(tabID)
        originalShowTab(self, tabID)
        if not AML.Tooltips.ScannedTabs[tabID] and AML.activeTabFrames[tabID] then
            RecursiveScanForTooltips(AML.activeTabFrames[tabID])
            AML.Tooltips.ScannedTabs[tabID] = true
        end
    end
end