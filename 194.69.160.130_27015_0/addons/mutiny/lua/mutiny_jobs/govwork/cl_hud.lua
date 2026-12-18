-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_hud.lua
local IsValid = IsValid
local CurTime = CurTime
local LocalPlayer = LocalPlayer
local ScrW = ScrW
local ScrH = ScrH

GovWork.ClientState = GovWork.ClientState or "idle"
GovWork.ClientTask = GovWork.ClientTask or nil
GovWork.ClientTarget = GovWork.ClientTarget or nil
GovWork.ClientTaskStart = GovWork.ClientTaskStart or 0
GovWork.SessionEarnings = GovWork.SessionEarnings or 0
GovWork.SessionTasks = GovWork.SessionTasks or 0
GovWork.PaymentPopups = GovWork.PaymentPopups or {}
GovWork.DeliveryPhase = GovWork.DeliveryPhase or 0
GovWork.PatrolProgress = GovWork.PatrolProgress or 0
GovWork.PatrolTotal = GovWork.PatrolTotal or 0
GovWork.PromptAlpha = GovWork.PromptAlpha or 0
if GovWork.WorkEnabled == nil then GovWork.WorkEnabled = true end

net.Receive("GovWork.SyncWorkEnabled", function()
    GovWork.WorkEnabled = net.ReadBool()
end)

net.Receive("GovWork.AssignTask", function()
    local taskType = net.ReadUInt(4)
    local pos = net.ReadVector()

    GovWork.ClientState = "walking"
    GovWork.ClientTask = taskType
    GovWork.ClientTarget = pos
    GovWork.ClientTaskStart = CurTime()
    GovWork.DeliveryPhase = (taskType == 6) and 1 or 0
    GovWork.PatrolProgress = 0
    GovWork.PatrolTotal = 0

    if taskType == 7 then
        GovWork.PatrolProgress = 0
        GovWork.PatrolTotal = 0
    end

    surface.PlaySound("buttons/button9.wav")
end)

net.Receive("GovWork.CancelTask", function()
    GovWork.ClientState = "idle"
    GovWork.ClientTask = nil
    GovWork.ClientTarget = nil
    GovWork.DeliveryPhase = 0
    GovWork.PatrolProgress = 0

    if IsValid(GovWork.ActiveFrame) then
        GovWork.ActiveFrame:Remove()
    end
end)

net.Receive("GovWork.TaskResult", function()
    local success = net.ReadBool()
    local pay = net.ReadUInt(32)

    GovWork.ClientState = "idle"
    GovWork.ClientTask = nil
    GovWork.ClientTarget = nil
    GovWork.DeliveryPhase = 0
    GovWork.PatrolProgress = 0

    if success and pay > 0 then
        GovWork.SessionEarnings = GovWork.SessionEarnings + pay
        GovWork.SessionTasks = GovWork.SessionTasks + 1
        table.insert(GovWork.PaymentPopups, {
            amount = pay,
            start = CurTime(),
            duration = 1.5,
        })
    end
end)

net.Receive("GovWork.DeliveryPickup", function()
    local dropPos = net.ReadVector()
    GovWork.ClientState = "delivery"
    GovWork.ClientTarget = dropPos
    GovWork.DeliveryPhase = 2
    surface.PlaySound("buttons/lightswitch2.wav")
end)

net.Receive("GovWork.PatrolCheckpoint", function()
    local reached = net.ReadUInt(4)
    local total = net.ReadUInt(4)
    local nextPos = net.ReadVector()

    GovWork.ClientState = "patrol"
    GovWork.ClientTarget = nextPos
    GovWork.PatrolProgress = reached
    GovWork.PatrolTotal = total
    surface.PlaySound("buttons/lightswitch2.wav")
end)

net.Receive("GovWork.StartMiniGame", function()
    local taskType = net.ReadUInt(4)
    GovWork.ChallengeId = net.ReadUInt(32)
    GovWork.VerdictHandler = nil
    GovWork.ClientState = "minigame"

    if taskType == 1 then
        GovWork.OpenRecordsMiniGame()
    elseif taskType == 2 then
        GovWork.OpenCashMiniGame()
    elseif taskType == 3 then
        GovWork.OpenDocumentsMiniGame()
    elseif taskType == 4 then
        GovWork.OpenBailMiniGame()
    elseif taskType == 5 then
        GovWork.OpenReportsMiniGame()
    end
end)

net.Receive("GovWork.MiniGameVerdict", function()
    local id = net.ReadUInt(32)
    local verdict = net.ReadUInt(2)
    if id ~= GovWork.ChallengeId then return end

    local handler = GovWork.VerdictHandler
    GovWork.VerdictHandler = nil
    if verdict == 3 then
        if IsValid(GovWork.ActiveFrame) then
            GovWork.MiniGameComplete(false)
        end
        return
    end
    if handler then
        handler(verdict)
    end
end)

local function DrawWaypoint(pos, col, label)
    if not pos then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local ss = ScrH() / 1080
    local screenPos = pos:ToScreen()
    local dist = lp:GetPos():Distance(pos)
    local meters = math.ceil(dist / 52.5)

    if screenPos.visible then
        local size = math.Clamp(16 * ss - (dist / 500), 8 * ss, 16 * ss)
        draw.RoundedBox(size, screenPos.x - size, screenPos.y - size, size * 2, size * 2, ColorAlpha(col, 200))
        draw.RoundedBox(size - 2 * ss, screenPos.x - size + 2 * ss, screenPos.y - size + 2 * ss, size * 2 - 4 * ss, size * 2 - 4 * ss, ColorAlpha(col, 100))
        XeninUI:DrawShadowText(meters .. "m", "GovWork:" .. math.Round(16 * ss), screenPos.x, screenPos.y + size + 4 * ss, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, 180)
        if label then
            XeninUI:DrawShadowText(label, "GovWork:" .. math.Round(14 * ss), screenPos.x, screenPos.y + size + 22 * ss, ColorAlpha(color_white, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, 150)
        end
    else
        local cx, cy = ScrW() / 2, ScrH() / 2
        local dx = screenPos.x - cx
        local dy = screenPos.y - cy
        local ang = math.atan2(dy, dx)
        local edgeX = cx + math.cos(ang) * (ScrW() * 0.45)
        local edgeY = cy + math.sin(ang) * (ScrH() * 0.45)
        edgeX = math.Clamp(edgeX, 40 * ss, ScrW() - 40 * ss)
        edgeY = math.Clamp(edgeY, 40 * ss, ScrH() - 40 * ss)

        draw.RoundedBox(6 * ss, edgeX - 12 * ss, edgeY - 12 * ss, 24 * ss, 24 * ss, ColorAlpha(col, 180))
        XeninUI:DrawShadowText(meters .. "m", "GovWork:" .. math.Round(14 * ss), edgeX, edgeY + 18 * ss, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, 150)
    end
end

hook.Add("HUDPaint", "GovWork.HUD", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    if not GovWork.IsGovernment(lp) then
        GovWork.SessionEarnings = 0
        GovWork.SessionTasks = 0
        return
    end
    if GovWork.WorkEnabled == false then return end

    local sw, sh = ScrW(), ScrH()
    local ss = ScrH() / 1080
    local state = GovWork.ClientState
    local taskType = GovWork.ClientTask
    local target = GovWork.ClientTarget

    if target and state ~= "minigame" and state ~= "idle" then
        local info = GovWork.TaskInfo[taskType]
        local col = info and info.color or Color(33, 150, 243)
        local label = nil
        if state == "delivery" and GovWork.DeliveryPhase == 1 then
            label = "Pick Up Food"
        elseif state == "delivery" and GovWork.DeliveryPhase == 2 then
            label = "Deliver to Jail"
        end
        DrawWaypoint(target, col, label)

        local dist = lp:GetPos():Distance(target)
        if dist < GovWork.ActivateRadius * 1.5 and state == "walking" and taskType ~= 7 then
            local promptAlpha = math.Clamp((GovWork.ActivateRadius * 1.5 - dist) / 50 * 255, 0, 255)
            GovWork.PromptAlpha = Lerp(FrameTime() * 6, GovWork.PromptAlpha, promptAlpha)
            if GovWork.PromptAlpha > 5 then
                local promptText = "Press E - " .. (info and info.name or "Activate")
                XeninUI:DrawShadowText(promptText, "GovWork:" .. math.Round(20 * ss), sw / 2, sh * 0.55, ColorAlpha(color_white, GovWork.PromptAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, math.floor(GovWork.PromptAlpha * 0.7))
            end
        else
            GovWork.PromptAlpha = Lerp(FrameTime() * 6, GovWork.PromptAlpha, 0)
        end
    end

    if state == "delivery" and GovWork.DeliveryPhase == 2 then
        if MutinyHUD.Begin("govwork.carrybar") then
            local carryW = math.Round(sh * 0.18)
            local carryH = math.Round(sh * 0.025)
            local carryX = sw / 2 - carryW / 2
            local carryY = math.Round(sh * 0.08)
            draw.RoundedBox(4, carryX, carryY, carryW, carryH, Color(30, 30, 34, 200))
            draw.RoundedBox(4, carryX, carryY, carryW, carryH, ColorAlpha(Color(255, 152, 0), 20))
            XeninUI:DrawShadowText("CARRYING FOOD TRAY", "GovWork:" .. math.Round(13 * ss), sw / 2, carryY + carryH / 2, Color(255, 200, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 150)

            MutinyHUD.End()
        end
    end

    if #GovWork.PaymentPopups > 0 then
        local drawing = MutinyHUD.Begin("govwork.paypopup")

        for i = #GovWork.PaymentPopups, 1, -1 do
            local popup = GovWork.PaymentPopups[i]
            local elapsed = CurTime() - popup.start
            local frac = elapsed / popup.duration

            if frac >= 1 then
                table.remove(GovWork.PaymentPopups, i)
            elseif drawing then
                local alpha = math.Clamp((1 - frac) * 255, 0, 255)
                local yOffset = frac * sh * 0.08
                XeninUI:DrawShadowText("+" .. DarkRP.formatMoney(popup.amount), "GovWork:" .. math.Round(28 * ss), sw / 2, sh * 0.4 - yOffset, ColorAlpha(Color(76, 175, 80), alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, math.floor(alpha * 0.6))
            end
        end

        if drawing then
            MutinyHUD.End()
        end
    end
end)

hook.Add("PlayerBindPress", "GovWork.UsePress", function(ply, bind, pressed)
    if not pressed then return end
    if not string.find(bind, "+use") then return end
    if not GovWork.IsGovernment(ply) then return end
    if GovWork.ClientState ~= "walking" then return end
    if not GovWork.ClientTarget then return end
    if GovWork.ClientTask == 7 then return end

    local dist = ply:GetPos():Distance(GovWork.ClientTarget)
    if dist > GovWork.ActivateRadius * 1.5 then return end

    net.Start("GovWork.Activate")
    net.SendToServer()
end)

