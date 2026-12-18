-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_challenge.lua
local PANEL = {}

local gray = Color(170, 170, 170)
local green = Color(0, 138, 0)
local xpRewards = {
    ["Daily"] = 250,
    ["Weekly"] = 3000,
    ["Monthly"] = 7000
}
function PANEL:Init()
    self.Icon = self:Add("XeninUI.Panel")
    self.Icon.Icon = Material("icon16/award_star_gold_1.png")
    self.Icon.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
        XeninUI:DrawIcon(4, 4, w-8, h-8, s)
    end

    self.DoneIcon = self.Icon:Add("XeninUI.Panel")
    self.DoneIcon.Icon = "JbzUHgx"
    XeninUI:DownloadIcon(self.DoneIcon, self.DoneIcon.Icon)
    self.DoneIcon.Paint = function(s,w,h)
        if (not self.Type) then return end
        if ((Challenges.ChallengesData.Challenges[self.Type][self.ChallID] or 0) >= self.Goal) then
            draw.RoundedBox(4, 0, 0, w, h, Color(0, 0, 0, 100))
            XeninUI:DrawIcon(w/2-20, h/2-20, 32, 32, s, green)
        end
    end

    self.ChallengeInfo = self:Add("XeninUI.Panel")
    self.ChallengeInfo.Paint = function(s,w,h)
        if (self.ChallengeDescription) then
            draw.SimpleText(self.ChallengeName or "Challenge", "XeninUI.SidebarV2.Name", 4, 4, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(self.ChallengeDescription, "XeninUI.SidebarV2.DescSmall", 4, 4 + draw.GetFontHeight("XeninUI.SidebarV2.Name"), gray, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(self.ChallengeName or "Challenge", "XeninUI.SidebarV2.Name", 4, h/2-(h*0.2), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        if (self.RewardText) then
            draw.SimpleText(self.RewardText or "Reward", "XeninUI.SidebarV2.DescSmall", w-4, 4, self.TypeColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

            local xpReward = self.Type and xpRewards[self.Type]
            if xpReward then
                local xpText = "+ " .. string.Comma(xpReward) .. " XP"
                draw.SimpleText(xpText, "XeninUI.SidebarV2.DescSmall", w-4, 4 + draw.GetFontHeight("XeninUI.SidebarV2.DescSmall"), Color(56, 255, 133), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end
        end
    end

    self.ChallengeProgress = self:Add("XeninUI.Panel")
    local function formatTime(minutes)
        local h = math.floor(minutes / 60)
        local m = minutes % 60
        return string.format("%d hours %d minutes", h, m)
    end

    self.ChallengeProgress.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)

        local progress = self.Type and Challenges.ChallengesData.Challenges[self.Type][self.ChallID] or 0
        local goal = self.Goal or 1
        local clr = ColorAlpha(self.TypeColor, 50)

        local progressW = w * (progress / goal)
        draw.RoundedBoxEx(4, 0, 0, progressW, h, clr, true, progressW == w, true, progressW == w)

        local containsPlayOrMayor = string.find(self.ChallID, "play") or string.find(self.ChallID, "mayor") or string.find(self.ChallID, "cinema") or string.find(self.ChallID, "hotel")
        local containsPrint = string.find(self.ChallID, "print")
        local str
        if containsPlayOrMayor then
            str = progressW == w and "Completed" or formatTime(progress) .. " / " .. formatTime(goal)
        elseif containsPrint then
            str = progressW == w and "Completed" or formatDollarAmount(progress) .. " / " .. formatDollarAmount(goal)
        else
            str = progressW == w and "Completed" or nFormatAmount(progress) .. "/" .. nFormatAmount(goal)
        end

        draw.SimpleText(str, "XeninUI.SidebarV2.DescSmall", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:Paint(w, h)
    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Background, 125))

    if (self.EventColor) then
        draw.RoundedBoxEx(4, 0, 0, 3, h, self.EventColor, true, false, true, false)
    end
end

function PANEL:PerformLayout(w, h)
    self.Icon:SetSize(h-8, h-8)
    self.Icon:SetPos(4, 4)

    self.DoneIcon:SetSize(h-8, h-8)
    self.DoneIcon:SetPos(4, 4)

    local progressBarH = h * 0.2

    local x = h-8 + 12

    self.ChallengeInfo:SetSize(w - h - 8, h - progressBarH - 8)
    self.ChallengeInfo:SetPos(x, 4)

    self.ChallengeProgress:SetSize(w - h - 8, progressBarH)
    self.ChallengeProgress:SetPos(x, h - progressBarH - 4)
end

function PANEL:SetChallenge(challID)
    local chall = Challenges:GetChallenge(challID)
    if (not chall) then return end

    self.ChallID = challID
    self.ChallengeName = chall.Name
    self.ChallengeDescription = chall.Event and (chall.Event .. " Event: " .. chall.Description) or chall.Description
    self.RewardText = chall.RewardDisplay
    self.Goal = chall.Goal
    self.Type = chall.Type
    self.EventColor = chall.EventColor
    self.TypeColor = chall.EventColor or Challenges.Config.TypeColors[chall.Type]

    if (not chall.Icon) then chall.Icon = "ZYk8LYs" end

    if string.StartsWith(chall.Icon, "material") then
        self.Icon.Icon = Material(chall.Icon)
    else
        self.Icon.Icon = chall.Icon
        XeninUI:DownloadIcon(self.Icon, chall.Icon)
    end
end

vgui.Register("Challenges.Challenge", PANEL, "XeninUI.Panel")
