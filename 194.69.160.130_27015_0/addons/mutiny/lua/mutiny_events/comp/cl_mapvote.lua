-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_mapvote.lua
MutinyComp = MutinyComp or {}
MutinyComp.MapVote = MutinyComp.MapVote or {}
MutinyComp.MapVote.EndTime = 0
MutinyComp.MapVote.Panel = false
MutinyComp.MapVote.Votes = {}
MutinyComp.MapVote.Counts = {}

local LerpColor = MutinyComp.LerpColor

local PANEL = {}

function PANEL:Init()
    self:SetSize(ScrW(), ScrH())
    self:SetPos(0, 0)
    self:MakePopup()
    self:SetKeyboardInputEnabled(false)

    self.Voters = {}
    self.MapButtons = {}
    self.AnimProgress = 0
    self.StartTime = CurTime()

    local accent = MutinyComp.Colors.primary
    local team = MutinyComp.GetLocalTeam and MutinyComp.GetLocalTeam()
    if team and team ~= "spectators" and MutinyComp.GetTeamColor then
        accent = MutinyComp.GetTeamColor(team)
    end

    self.Colors = {
        bg = Color(12, 13, 17),
        accent = accent,
        text = Color(255, 255, 255),
        textMuted = Color(140, 146, 160),
        cardBg = Color(24, 26, 33),
        cardHover = Color(34, 38, 50),
        cardBorder = Color(45, 49, 62)
    }
end

function PANEL:GetTotalVotes()
    local total = 0
    for _, c in pairs(MutinyComp.MapVote.Counts) do
        total = total + (tonumber(c) or 0)
    end
    return total
end

function PANEL:Think()
    local elapsed = CurTime() - self.StartTime
    self.AnimProgress = math.min(1, elapsed / 0.35)
    self.AnimProgress = 1 - math.pow(1 - self.AnimProgress, 3)

    if MutinyComp.MapVote.EndTime and CurTime() > MutinyComp.MapVote.EndTime + (self.WinnerId and 0 or 2) then
        self:Remove()
        return
    end

    for id, btn in pairs(self.MapButtons) do
        if IsValid(btn) then
            btn.NumVotes = MutinyComp.MapVote.Counts[id] or 0
        end
    end

    local chipCounts = {}

    for k, v in pairs(self.Voters) do
        if not IsValid(v) or not IsValid(v.Player) then
            if IsValid(v) then v:Remove() end
            self.Voters[k] = nil
        else
            local mapId = MutinyComp.MapVote.Votes[v.Player:SteamID()]
            if not mapId then
                v:Remove()
                self.Voters[k] = nil
            else
                local btn = self.MapButtons[mapId]
                if IsValid(btn) then
                    chipCounts[mapId] = (chipCounts[mapId] or 0) + 1
                    local chipIndex = math.min(chipCounts[mapId], 7)

                    local targetX = btn.x + 10 + 30 * (chipIndex - 1)
                    local targetY = btn.y + btn:GetTall() - 38

                    if not v.CurPos or v.CurPos.x ~= targetX or v.CurPos.y ~= targetY then
                        v:MoveTo(targetX, targetY, 0.25)
                        v.CurPos = {x = targetX, y = targetY}
                    end
                end
            end
        end
    end
end

function PANEL:SetMaps(maps)
    self.MapButtons = {}
    self.Maps = maps

    local ss = math.Clamp(ScrH() / 1080, 0.7, 1.5)
    local cols = math.min(#maps, 4)
    local rows = math.ceil(#maps / cols)
    local buttonW = math.floor(280 * ss)
    local buttonH = math.floor(160 * ss)
    local gap = math.floor(14 * ss)

    local gridW = cols * buttonW + (cols - 1) * gap
    local gridH = rows * (buttonH + gap) - gap
    local gridX = (ScrW() - gridW) / 2
    local gridY = ScrH() * 0.5 - gridH / 2 + 40 * ss

    self.HeaderY = gridY - 150 * ss
    self.GridX = gridX
    self.GridY = gridY
    self.GridW = gridW
    self.GridH = gridH
    self.Scale = ss

    for i, mapInfo in ipairs(maps) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)

        local btn = vgui.Create("DButton", self)
        btn:SetPos(gridX + col * (buttonW + gap), gridY + row * (buttonH + gap))
        btn:SetSize(buttonW, buttonH)
        btn:SetText("")
        btn.ID = mapInfo.id
        btn.MapName = mapInfo.name
        btn.NumVotes = 0
        btn.HoverAmt = 0

        btn.Paint = function(pnl, w, h)
            local dimmed = self.WinnerId and pnl.ID ~= self.WinnerId
            local alpha = dimmed and 90 or 255

            local bgCol = LerpColor(pnl.HoverAmt, self.Colors.cardBg, self.Colors.cardHover)
            if pnl.FlashCol then
                bgCol = pnl.FlashCol
            end

            draw.RoundedBox(10, 0, 0, w, h, ColorAlpha(bgCol, alpha))

            local mySid = LocalPlayer():SteamID()
            local isMyVote = MutinyComp.MapVote.Votes[mySid] == pnl.ID

            local borderCol
            if pnl.IsWinner then
                borderCol = MutinyComp.Colors.success
            elseif isMyVote then
                borderCol = self.Colors.accent
            elseif pnl:IsHovered() and self.CanVote and not self.WinnerId then
                borderCol = ColorAlpha(self.Colors.accent, 140)
            else
                borderCol = ColorAlpha(self.Colors.cardBorder, alpha)
            end

            surface.SetDrawColor(borderCol.r, borderCol.g, borderCol.b, borderCol.a or alpha)
            surface.DrawOutlinedRect(0, 0, w, h, 2)

            local textCol = pnl.FlashCol and Color(15, 16, 20) or ColorAlpha(self.Colors.text, alpha)
            MutinyComp.ShadowText(pnl.MapName, "MutinyComp.Header", w / 2, h * 0.24, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local voteCol = pnl.FlashCol and Color(15, 16, 20) or ColorAlpha(self.Colors.accent, alpha)
            MutinyComp.ShadowText(tostring(pnl.NumVotes), "MutinyComp.Title", w / 2, h * 0.52, voteCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            MutinyComp.ShadowText(pnl.NumVotes == 1 and "VOTE" or "VOTES", "MutinyComp.TextTiny", w / 2, h * 0.70, ColorAlpha(self.Colors.textMuted, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local total = self:GetTotalVotes()
            local frac = total > 0 and (pnl.NumVotes / total) or 0
            local barH = 5
            draw.RoundedBox(2, 10, h - barH - 8, w - 20, barH, ColorAlpha(Color(0, 0, 0), 120))
            if frac > 0 then
                draw.RoundedBox(2, 10, h - barH - 8, (w - 20) * frac, barH, pnl.IsWinner and MutinyComp.Colors.success or ColorAlpha(self.Colors.accent, alpha))
            end

            if isMyVote and not pnl.IsWinner then
                local tagW = 86
                draw.RoundedBox(4, w - tagW - 8, 8, tagW, 20, ColorAlpha(self.Colors.accent, 220))
                MutinyComp.ShadowText("YOUR VOTE", "MutinyComp.TextTiny", w - tagW / 2 - 8, 18, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            elseif pnl.IsWinner then
                local tagW = 74
                draw.RoundedBox(4, w - tagW - 8, 8, tagW, 20, MutinyComp.Colors.success)
                MutinyComp.ShadowText("WINNER", "MutinyComp.TextTiny", w - tagW / 2 - 8, 18, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        btn.Think = function(pnl)
            local target = (pnl:IsHovered() and self.CanVote and not self.WinnerId) and 1 or 0
            pnl.HoverAmt = Lerp(FrameTime() * 10, pnl.HoverAmt, target)
        end

        btn.OnCursorEntered = function()
            if self.CanVote and not self.WinnerId then
                surface.PlaySound("UI/buttonrollover.wav")
            end
        end

        btn.DoClick = function()
            if not self.CanVote or self.WinnerId then
                surface.PlaySound("buttons/button10.wav")
                return
            end
            surface.PlaySound("UI/buttonclick.wav")
            net.Start("MutinyComp.MapVoteCast")
            net.WriteString(mapInfo.id)
            net.SendToServer()
        end

        self.MapButtons[mapInfo.id] = btn
    end
end

function PANEL:AddVoter(voter)
    for _, v in pairs(self.Voters) do
        if IsValid(v) and v.Player == voter then
            return
        end
    end

    local container = vgui.Create("Panel", self)
    container:SetSize(28, 28)
    container:SetZPos(100)
    container.Player = voter

    local avatar = vgui.Create("AvatarImage", container)
    avatar:SetSize(24, 24)
    avatar:SetPos(2, 2)
    avatar:SetPlayer(voter, 32)
    avatar:SetTooltip(voter:Nick())

    container.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, self.Colors.accent)
    end

    table.insert(self.Voters, container)
end

function PANEL:Flash(mapId, mapName)
    MutinyComp.MapVote.EndTime = CurTime() + 3.5
    self.WinnerName = mapName
    self.WinnerId = mapId

    local btn = self.MapButtons[mapId]
    if IsValid(btn) then
        btn.IsWinner = true
        local flashCol = self.Colors.accent
        timer.Simple(0.0, function() if IsValid(btn) then btn.FlashCol = flashCol surface.PlaySound("buttons/blip1.wav") end end)
        timer.Simple(0.15, function() if IsValid(btn) then btn.FlashCol = nil end end)
        timer.Simple(0.3, function() if IsValid(btn) then btn.FlashCol = flashCol surface.PlaySound("buttons/blip1.wav") end end)
        timer.Simple(0.45, function() if IsValid(btn) then btn.FlashCol = nil end end)
        timer.Simple(0.6, function() if IsValid(btn) then btn.FlashCol = flashCol surface.PlaySound("buttons/blip1.wav") end end)
        timer.Simple(0.75, function() if IsValid(btn) then btn.FlashCol = nil end end)
    end
end

function PANEL:Paint(w, h)
    local alpha = 255 * self.AnimProgress

    if self.CanVote then
        surface.SetDrawColor(self.Colors.bg.r, self.Colors.bg.g, self.Colors.bg.b, alpha)
        surface.DrawRect(0, 0, w, h)

        for i = 0, 60 do
            local gradAlpha = (1 - (i / 60)) * 0.10 * alpha
            surface.SetDrawColor(self.Colors.accent.r, self.Colors.accent.g, self.Colors.accent.b, gradAlpha)
            surface.DrawRect(0, i * 3, w, 3)
        end
    else
        surface.SetDrawColor(0, 0, 0, 190 * self.AnimProgress)
        surface.DrawRect(0, 0, w, h)
    end

    if not self.GridX then return end

    local ss = self.Scale or 1
    local centerX = w / 2
    local slide = (1 - self.AnimProgress) * 24
    local headerY = self.HeaderY - slide

    MutinyComp.ShadowText("MAP VOTE", "MutinyComp.Title", centerX, headerY, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if self.WinnerName then
        MutinyComp.ShadowText("NEXT MAP: " .. self.WinnerName, "MutinyComp.Header", centerX, headerY + 46 * ss, ColorAlpha(MutinyComp.Colors.success, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    local subtitle = self.CanVote and "Vote for the next arena" or "Spectating - teams are voting"
    MutinyComp.ShadowText(subtitle, "MutinyComp.TextSmall", centerX, headerY + 38 * ss, ColorAlpha(self.Colors.textMuted, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local duration = math.max(self.Duration or 15, 1)
    local timeLeft = math.max(0, MutinyComp.MapVote.EndTime - CurTime())
    local timeCol = timeLeft <= 5 and MutinyComp.Colors.error or self.Colors.text

    MutinyComp.ShadowText(math.ceil(timeLeft), "MutinyComp.HUDLarge", centerX, headerY + 84 * ss, ColorAlpha(timeCol, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local barW = 320 * ss
    local barY = headerY + 118 * ss
    local frac = math.Clamp(timeLeft / duration, 0, 1)
    draw.RoundedBox(2, centerX - barW / 2, barY, barW, 4, ColorAlpha(Color(255, 255, 255), 24 * self.AnimProgress))
    draw.RoundedBox(2, centerX - barW / 2, barY, barW * frac, 4, ColorAlpha(timeLeft <= 5 and MutinyComp.Colors.error or self.Colors.accent, alpha))
end

vgui.Register("MutinyComp.VoteScreen", PANEL, "DPanel")

net.Receive("MutinyComp.MapVoteStart", function()
    local data = net.ReadTable()

    MutinyComp.MapVote.Maps = data.maps or {}
    MutinyComp.MapVote.EndTime = CurTime() + (data.duration or 15)
    MutinyComp.MapVote.Votes = {}
    MutinyComp.MapVote.Counts = {}

    if IsValid(MutinyComp.MapVote.Panel) then
        MutinyComp.MapVote.Panel:Remove()
    end

    local canVote = true
    if istable(data.voters) then
        canVote = false
        local mySid = LocalPlayer():SteamID64()
        for _, sid in ipairs(data.voters) do
            if sid == mySid then
                canVote = true
                break
            end
        end
    end

    MutinyComp.MapVote.Panel = vgui.Create("MutinyComp.VoteScreen")
    MutinyComp.MapVote.Panel.CanVote = canVote
    MutinyComp.MapVote.Panel.Duration = data.duration or 15
    MutinyComp.MapVote.Panel:SetMaps(MutinyComp.MapVote.Maps)
end)

net.Receive("MutinyComp.MapVoteUpdate", function()
    local counts = net.ReadTable()
    local voter = net.ReadEntity()
    local mapId = net.ReadString()

    if istable(counts) then
        MutinyComp.MapVote.Counts = counts
    end

    if IsValid(voter) and IsValid(MutinyComp.MapVote.Panel) then
        MutinyComp.MapVote.Votes[voter:SteamID()] = mapId
        MutinyComp.MapVote.Panel:AddVoter(voter)
    end
end)

net.Receive("MutinyComp.MapVoteEnd", function()
    local mapId = net.ReadString()
    local mapName = net.ReadString()

    if not IsValid(MutinyComp.MapVote.Panel) then return end

    if mapId == "" then
        MutinyComp.MapVote.Panel:Remove()
        MutinyComp.MapVote.Panel = false
        return
    end

    MutinyComp.MapVote.Panel:Flash(mapId, mapName)
end)

