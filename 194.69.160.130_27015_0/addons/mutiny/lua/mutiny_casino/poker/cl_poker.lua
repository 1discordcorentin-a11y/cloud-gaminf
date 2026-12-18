-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/poker/cl_poker.lua
net.Receive("MutinyPoker.UpdatePlayers", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end
    ent.players = net.ReadTable()
end)

net.Receive("MutinyPoker.SendDeck", function()
    local ent = net.ReadEntity()
    local community = net.ReadBool()
    local deck = net.ReadTable()

    if not IsValid(ent) then return end

    if community then
        ent.communityDeck = deck
    else
        ent.localDeck = deck
    end

    ent.handDirty = true
end)

net.Receive("MutinyPoker.RevealPlayerCards", function()
    local ent = net.ReadEntity()
    local playerKey = net.ReadInt(8)
    local cards = net.ReadTable()

    if not IsValid(ent) then return end

    ent.revealedPlayerCards = ent.revealedPlayerCards or {}
    ent.revealedPlayerCards[playerKey] = cards
end)

net.Receive("MutinyPoker.UpdateSidePots", function()
    local ent = net.ReadEntity()
    local numPots = net.ReadUInt(4)

    local pots = {}
    for i = 1, numPots do
        pots[i] = {
            amount = net.ReadDouble(),
            isMain = net.ReadBool(),
            eligible = net.ReadUInt(4)
        }
    end

    if not IsValid(ent) then return end

    ent.sidePots = pots
end)

net.Receive("MutinyPoker.PayEntry", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end
    ent:openEntryFeeDerma()
end)

net.Receive("MutinyPoker.BettingAction", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end
    local check = net.ReadBool()
    local bet = net.ReadFloat()
    ent:openBettingDerma(check, bet)
end)

net.Receive("MutinyPoker.Notification", function()
    local text = net.ReadString()
    local notifType = net.ReadString()
    if MutinyPoker.AddNotification then
        MutinyPoker.AddNotification(text, notifType)
    end
end)

MutinyPoker.WinEffects = MutinyPoker.WinEffects or {}

net.Receive("MutinyPoker.WinEffect", function()
    local poker = net.ReadEntity()
    local winnerKey = net.ReadInt(8)
    local winnings = net.ReadDouble()

    if not IsValid(poker) or not poker.players or not poker.players[winnerKey] then return end

    local winnerEnt = Entity(poker.players[winnerKey].ind)
    if not IsValid(winnerEnt) then return end

    surface.PlaySound("garrysmod/save_load1.wav")

    MutinyPoker.WinEffects[#MutinyPoker.WinEffects + 1] = {
        ent = winnerEnt,
        poker = poker,
        amount = winnings,
        startTime = CurTime(),
        duration = 4
    }
end)

hook.Add("HUDPaint", "MutinyPoker.WinEffectDraw", function()
    local ss = ScrH() / 1080
    for i = #MutinyPoker.WinEffects, 1, -1 do
        local effect = MutinyPoker.WinEffects[i]
        local age = CurTime() - effect.startTime

        if age > effect.duration then
            table.remove(MutinyPoker.WinEffects, i)
        else
            local ent = effect.ent
            if not IsValid(ent) then
                table.remove(MutinyPoker.WinEffects, i)
            else
                local pos
                if ent:IsPlayer() then
                    pos = ent:EyePos() + Vector(0, 0, 5)
                else
                    pos = ent:GetPos() + Vector(0, 0, 70)
                end

                local screenPos = pos:ToScreen()
                if screenPos.visible then
                    local progress = age / effect.duration
                    local yOffset = progress * 40 * ss
                    local alpha = 255
                    if progress > 0.7 then
                        alpha = 255 * (1 - (progress - 0.7) / 0.3)
                    end

                    local goldColor = Color(255, 230, 0)
                    local text = "+" .. MutinyPoker.FormatMoney(effect.amount)

                    draw.SimpleText(text, "JobCreator:" .. math.Round(36 * ss), screenPos.x + 2 * ss, screenPos.y - yOffset + 2 * ss, ColorAlpha(Color(0, 0, 0), alpha * 0.7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(text, "JobCreator:" .. math.Round(36 * ss), screenPos.x, screenPos.y - yOffset, ColorAlpha(goldColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                    local starText = "Winner"
                    draw.SimpleText(starText, "JobCreator:" .. math.Round(24 * ss), screenPos.x + 1 * ss, screenPos.y - yOffset - 30 * ss + 1 * ss, ColorAlpha(Color(0, 0, 0), alpha * 0.7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(starText, "JobCreator:" .. math.Round(24 * ss), screenPos.x, screenPos.y - yOffset - 30 * ss, ColorAlpha(goldColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end
        end
    end
end)

net.Receive("MutinyPoker.OpenConfig", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end
    local ss = ScrH() / 1080

    local w, h = math.Round(280 * ss), math.Round(280 * ss)

    local win = vgui.Create("DFrame")
    win:SetSize(w, h)
    win:Center()
    win:SetTitle("")
    win:SetDraggable(true)
    win:ShowCloseButton(false)
    win.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(8 * ss, 0, 0, pw, ph, Color(24, 24, 24))
        XeninUI:DrawRoundedBoxEx(8 * ss, 0, 0, pw, 32 * ss, MutinyPoker.Colors.primary, true, true, false, false)
        draw.SimpleText("Table Settings", "JobCreator:18", pw / 2, 16 * ss, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    win:MakePopup()

    local yPos = math.Round(44 * ss)
    local inputH = math.Round(28 * ss)
    local spacing = math.Round(8 * ss)

    local function CreateInput(label, defaultVal, yOffset)
        local container = vgui.Create("DPanel", win)
        container:SetPos(math.Round(10 * ss), yOffset)
        container:SetSize(math.Round(w - 20 * ss), inputH)
        container.Paint = function() end

        local lbl = vgui.Create("DLabel", container)
        lbl:SetPos(0, 0)
        lbl:SetSize(math.Round(80 * ss), inputH)
        lbl:SetText(label)
        lbl:SetFont("JobCreator:14")
        lbl:SetTextColor(MutinyPoker.Colors.textMuted)
        lbl:SetContentAlignment(4)

        local input = vgui.Create("DTextEntry", container)
        input:SetPos(math.Round(85 * ss), 0)
        input:SetSize(math.Round(w - 105 * ss), inputH)
        input:SetValue(tostring(defaultVal))
        input:SetNumeric(true)
        input:SetFont("JobCreator:16")
        input.Paint = function(pnl, ipw, iph)
            XeninUI:DrawRoundedBox(4 * ss, 0, 0, ipw, iph, Color(30, 30, 30))
            pnl:DrawTextEntryText(MutinyPoker.Colors.text, MutinyPoker.Colors.primary, MutinyPoker.Colors.text)
        end
        return input
    end

    local entryInput = CreateInput("Buy-In:", ent:GetEntryBet(), yPos)
    yPos = yPos + inputH + spacing

    local smallBlindInput = CreateInput("Small Blind:", ent:GetSmallBlind(), yPos)
    yPos = yPos + inputH + spacing

    local bigBlindInput = CreateInput("Big Blind:", ent:GetBigBlind(), yPos)
    yPos = yPos + inputH + spacing

    local rakeInput = CreateInput("Rake %:", ent:GetRakePercent(), yPos)
    yPos = yPos + inputH + spacing + math.Round(4 * ss)

    local infoPanel = vgui.Create("DPanel", win)
    infoPanel:SetPos(math.Round(10 * ss), yPos)
    infoPanel:SetSize(math.Round(w - 20 * ss), math.Round(22 * ss))
    infoPanel.Paint = function(pnl, pw, ph)
        draw.SimpleText("Rake: 0-10% of pot paid to you", "JobCreator:12", pw / 2, ph / 2, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local btnH = math.Round(32 * ss)
    local btnW = math.Round((w - 40 * ss) / 3)

    local playBtn = vgui.Create("DButton", win)
    playBtn:SetPos(math.Round(10 * ss), math.Round(h - btnH - 10 * ss))
    playBtn:SetSize(btnW, btnH)
    playBtn:SetText("Play")
    playBtn:SetFont("JobCreator:16")
    playBtn:SetTextColor(color_white)
    playBtn.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and Color(66, 224, 133) or MutinyPoker.Colors.success
        XeninUI:DrawRoundedBox(6 * ss, 0, 0, bw, bh, col)
    end
    playBtn.DoClick = function()
        net.Start("MutinyPoker.UpdateConfig")
            net.WriteEntity(ent)
            net.WriteFloat(tonumber(entryInput:GetValue()) or 0)
            net.WriteFloat(tonumber(rakeInput:GetValue()) or 0)
            net.WriteFloat(tonumber(smallBlindInput:GetValue()) or 50)
            net.WriteFloat(tonumber(bigBlindInput:GetValue()) or 100)
        net.SendToServer()
        win:Close()
        timer.Simple(0.1, function()
            net.Start("MutinyPoker.JoinTable")
                net.WriteEntity(ent)
            net.SendToServer()
        end)
    end

    local saveBtn = vgui.Create("DButton", win)
    saveBtn:SetPos(math.Round(10 * ss + btnW + 5 * ss), math.Round(h - btnH - 10 * ss))
    saveBtn:SetSize(btnW, btnH)
    saveBtn:SetText("Save")
    saveBtn:SetFont("JobCreator:16")
    saveBtn:SetTextColor(color_white)
    saveBtn.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and Color(79, 150, 255) or MutinyPoker.Colors.primary
        XeninUI:DrawRoundedBox(6 * ss, 0, 0, bw, bh, col)
    end
    saveBtn.DoClick = function()
        net.Start("MutinyPoker.UpdateConfig")
            net.WriteEntity(ent)
            net.WriteFloat(tonumber(entryInput:GetValue()) or 0)
            net.WriteFloat(tonumber(rakeInput:GetValue()) or 0)
            net.WriteFloat(tonumber(smallBlindInput:GetValue()) or 50)
            net.WriteFloat(tonumber(bigBlindInput:GetValue()) or 100)
        net.SendToServer()
        win:Close()
    end

    local cancelBtn = vgui.Create("DButton", win)
    cancelBtn:SetPos(math.Round(w - btnW - 10 * ss), math.Round(h - btnH - 10 * ss))
    cancelBtn:SetSize(btnW, btnH)
    cancelBtn:SetText("Cancel")
    cancelBtn:SetFont("JobCreator:16")
    cancelBtn:SetTextColor(color_white)
    cancelBtn.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and Color(255, 88, 88) or Color(40, 40, 40)
        XeninUI:DrawRoundedBox(6 * ss, 0, 0, bw, bh, col)
    end
    cancelBtn.DoClick = function()
        win:Close()
    end
end)

hook.Add("KeyPress", "MutinyPoker.LeaveRequest", function(ply, key)
    if key ~= IN_USE then return end
    if not ply:InVehicle() then return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end
    if veh:GetVehicleClass() ~= "Chair_Office2" then return end

    local parent = veh:GetParent()
    if not IsValid(parent) then return end
    if parent:GetClass() ~= "ent_poker_game" then return end

    if LocalPlayer() == ply then
        parent:openLeaveRequest()
    end
end)

