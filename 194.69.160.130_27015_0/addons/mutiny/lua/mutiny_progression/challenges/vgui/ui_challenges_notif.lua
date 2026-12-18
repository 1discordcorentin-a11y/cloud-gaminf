-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_notif.lua
local PANEL = {}

local gray = Color(170, 170, 170)
local green = Color(0, 138, 0)
function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)
    self:SetSize(1, 60)

    self.Icon = self:Add("XeninUI.Panel")
    self.Icon.Icon = Material("icon16/award_start_gold_1.png")
    self.Icon.Paint = function(s, w, h)
        XeninUI:DrawIcon(4, 4, w-8, h-8, s)
    end

    self.DoneIcon = self.Icon:Add("XeninUI.Panel")
    self.DoneIcon.Icon = "JbzUHgx"
    self.DoneIcon:SetVisible(false)
    self.DoneIcon.Paint = function(s,w,h)
        if (not self.Type) then return end
        if (Challenges.ChallengesData.Challenges[self.Type][self.ChallID] >= self.Goal) then
            draw.RoundedBox(4, 0, 0, w, h, Color(0, 0, 0, 100))
            XeninUI:DrawIcon(w/2-20, h/2-20, 32, 32, s, green)
        end
    end

    self.ChallengeInfo = self:Add("XeninUI.Panel")
    self.ChallengeInfo.Paint = function(s,w,h)
        draw.SimpleText(self.ChallengeName or "Challenge", "JobCreator:18", 4, h/2-(h*0.2)-4, self.TypeColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    self.ChallengeProgress = self:Add("XeninUI.Panel")
    self.ChallengeProgress.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)

        local progress = self.Type and Challenges.ChallengesData.Challenges[self.Type][self.ChallID] or 0
        local goal = self.Goal or 1
        local clr = ColorAlpha(self.TypeColor, 50)

        local progressW = w * (progress / goal)
        draw.RoundedBoxEx(4, 0, 0, progressW, h, clr, true, progressW == w, true, progressW == w)

        local str

        if string.find(self.ChallID, "printer") then
            local formattedProgress = formatDollarAmount(progress)
            local formattedGoal = formatDollarAmount(goal)
            str = progressW == w and "Completed" or formattedProgress .. "/" .. formattedGoal
        else
            str = progressW == w and "Completed" or progress .. "/" .. goal
        end

        draw.SimpleText(str, "XeninUI.SidebarV2.DescSmall", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

end

function PANEL:Paint(w, h)
    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Background, 225))
    draw.RoundedBox(4, 4, 4, w-8, h-8, ColorAlpha(XeninUI.Theme.Background, 125))
end

function PANEL:PerformLayout(w, h)

    self:SetPos(ScrW()/2 - w/2, (ScrH()/4)*3 - h/2)

    self.Icon:SetSize(h-8, h-8)
    self.Icon:SetPos(4, 4)

    self.DoneIcon:SetSize(h-8, h-8)
    self.DoneIcon:SetPos(4, 4)

    local progressBarH = h * 0.2

    local x = h-8 + 12

    self.ChallengeInfo:SetSize(w - h - 8, h - progressBarH - 8)
    self.ChallengeInfo:SetPos(x, 4)

    self.ChallengeProgress:SetSize(w - h - 8, progressBarH)
    self.ChallengeProgress:SetPos(x, h - progressBarH - 10)
end

function PANEL:SetChallenge(challID)
    local chall = Challenges:GetChallenge(challID)
    if (not chall) then return end

    self.ChallID = challID
    self.ChallengeName = chall.Name
    self.Goal = chall.Goal
    self.Type = chall.Type
    self.TypeColor = Challenges.Config.TypeColors[chall.Type]

    if (not chall.Icon) then chall.Icon = "ZYk8LYs" end

    if string.StartsWith(chall.Icon, "material") then
        self.Icon.Icon = Material(chall.Icon)
    else
        self.Icon.Icon = chall.Icon
        XeninUI:DownloadIcon(self.Icon, chall.Icon)
    end
end

vgui.Register("Challenges.Notification", PANEL, "XeninUI.Panel")
