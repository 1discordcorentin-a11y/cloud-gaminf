-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_reroll.lua
local PANEL = {}

local gray = Color(170, 170, 170)
local green = Color(0, 255, 0)
local red = Color(255, 0, 0)
local yellow = Color(255, 200, 0)

function PANEL:Init()

    self.Header = self:Add("XeninUI.Panel")
    self.Header:Dock(TOP)
    self.Header:SetTall(60)
    self.Header:DockMargin(10, 10, 10, 5)
    self.Header.Paint = function(pnl, w, h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        local rerolls = Challenges.ChallengesData.RerollsAvailable or 0
        local text = "Available Rerolls: " .. rerolls
        local color = rerolls > 0 and green or red

        draw.SimpleText(text, "XeninUI.Frame.Title", w/2, h/2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.InfoPanel = self:Add("XeninUI.Panel")
    self.InfoPanel:Dock(TOP)
    self.InfoPanel:SetTall(45)
    self.InfoPanel:DockMargin(10, 5, 10, 10)
    self.InfoPanel.Paint = function(pnl, w, h)
        draw.SimpleText("Select a challenge below to reroll it into a new one", "XeninUI.SidebarV2.DescSmall", w/2, h/2 - 10, gray, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Each player gets 3 free re-rolls per month. Purchase additional re-rolls on our !store", "XeninUI.SidebarV2.DescSmall", w/2, h/2 + 10, yellow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.Content = self:Add("XeninUI.ScrollPanel")
    self.Content:Dock(FILL)
    self.Content:DockMargin(10, 0, 10, 10)

    self.ChallengesDirty = true
end

function PANEL:Think()
    if self.ChallengesDirty then
        self:UpdateChallenges(true)
    end
end

function PANEL:UpdateRerolls()
    if IsValid(self.Header) then
        self.Header:InvalidateLayout()
    end
end

function PANEL:UpdateChallenges(force)
    if not IsValid(self.Content) then
        return
    end

    if not force and not self:IsVisible() then
        self.ChallengesDirty = true
        return
    end

    self.ChallengesDirty = nil

    self.Content:Clear()

    if not Challenges.ChallengesData then
        return
    end

    if not Challenges.ChallengesData.Challenges then
        return
    end

    local types = {"Daily", "Weekly", "Monthly"}
    local hasAnyChallenge = false

    for _, ctype in ipairs(types) do
        if not Challenges.ChallengesData.Challenges[ctype] then
            continue
        end

        local activeChallenges = {}

        for challID, progress in pairs(Challenges.ChallengesData.Challenges[ctype]) do
            if challID ~= "Expires" then
                local chall = Challenges:GetChallenge(challID)
                if chall and progress < chall.Goal then
                    table.insert(activeChallenges, {id = challID, progress = progress, chall = chall})
                end
            end
        end

        if #activeChallenges == 0 then continue end

        hasAnyChallenge = true

        local typeHeader = self.Content:Add("XeninUI.Panel")
        typeHeader:Dock(TOP)
        typeHeader:SetTall(35)
        typeHeader:DockMargin(0, 5, 10, 5)
        typeHeader.Paint = function(pnl, w, h)
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(Challenges.Config.TypeColors[ctype], 100))
            draw.SimpleText(ctype .. " Challenges", "XeninUI.SidebarV2.Name", 10, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        for _, challData in ipairs(activeChallenges) do
            local challID = challData.id
            local progress = challData.progress
            local chall = challData.chall

            local challPanel = self.Content:Add("XeninUI.Panel")
            challPanel:Dock(TOP)
            challPanel:SetTall(85)
            challPanel:DockMargin(0, 5, 10, 5)
            challPanel.ChallID = challID
            challPanel.Progress = progress
            challPanel.Chall = chall
            challPanel.CType = ctype

            challPanel.Paint = function(pnl, w, h)

                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Background, 125))

                if pnl:IsHovered() and (Challenges.ChallengesData.RerollsAvailable or 0) > 0 then
                    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(Challenges.Config.TypeColors[ctype], 30))
                end

                draw.RoundedBox(4, 5, 5, 70, 70, XeninUI.Theme.Background)

                draw.SimpleText(chall.Name, "XeninUI.SidebarV2.Name", 85, 15, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                draw.SimpleText(chall.Description, "XeninUI.SidebarV2.DescSmall", 85, 35, gray, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                local progressText = progress .. "/" .. chall.Goal
                draw.SimpleText("Progress: " .. progressText, "XeninUI.SidebarV2.DescSmall", 85, 55, Challenges.Config.TypeColors[ctype], TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end

            local icon = challPanel:Add("XeninUI.Panel")
            icon:SetSize(62, 62)
            icon:SetPos(9, 9)
            icon:SetMouseInputEnabled(false)
            if string.StartsWith(chall.Icon or "", "material") then
                icon.Icon = Material(chall.Icon)
            else
                icon.Icon = chall.Icon or "ZYk8LYs"
                XeninUI:DownloadIcon(icon, icon.Icon)
            end
            icon.Paint = function(s, w, h)
                XeninUI:DrawIcon(0, 0, w, h, s)
            end

            local rerollBtn = challPanel:Add("XeninUI.Button")
            rerollBtn:SetSize(100, 30)
            rerollBtn:SetText("")
            rerollBtn.Paint = function(btn, w, h)
                local color = (Challenges.ChallengesData.RerollsAvailable or 0) > 0 and
                    (btn:IsHovered() and ColorAlpha(green, 150) or ColorAlpha(green, 100)) or
                    ColorAlpha(red, 100)

                draw.RoundedBox(4, 0, 0, w, h, color)
                draw.SimpleText("REROLL", "XeninUI.SidebarV2.DescSmall", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            rerollBtn.DoClick = function()
                if (Challenges.ChallengesData.RerollsAvailable or 0) <= 0 then
                    XeninUI:SimpleQuery(
                        "No Rerolls Available",
                        "You don't have any rerolls available! You can purchase more from the store.",
                        "OK",
                        function() end
                    )
                    return
                end

                XeninUI:SimpleQuery(
                    "Confirm Reroll",
                    "Are you sure you want to reroll this challenge?\n\n" .. chall.Name .. "\n\nThis will use 1 reroll and cannot be undone.",
                    "Yes",
                    function()
                        net.Start("Challenges.RequestReroll")
                            net.WriteString(challID)
                        net.SendToServer()
                    end,
                    "No"
                )
            end

            challPanel.PerformLayout = function(self, w, h)
                if IsValid(rerollBtn) then
                    rerollBtn:SetPos(w - 110, h/2 - 15)
                end
            end
        end
    end

    if not hasAnyChallenge then
        local noChalls = self.Content:Add("XeninUI.Panel")
        noChalls:Dock(FILL)
        noChalls:SetTall(200)
        noChalls.Paint = function(pnl, w, h)
            draw.SimpleText("No active challenges to reroll!", "XeninUI.Frame.Title", w/2, h/2, gray, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Complete or wait for new challenges", "XeninUI.SidebarV2.Name", w/2, h/2 + 30, gray, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:PerformLayout(w, h)

end

vgui.Register("Challenges.Rerolls", PANEL, "XeninUI.Panel")
