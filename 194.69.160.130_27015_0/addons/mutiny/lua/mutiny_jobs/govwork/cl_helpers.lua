-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_helpers.lua
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

for i = 1, 100 do
    XeninUI:CreateFont("GovWork:" .. i, i)
    XeninUI:CreateFont("GovWork:" .. i .. "B", i)
end

GovWork.GradLeft = GovWork.GradLeft or Material("vgui/gradient-l")
GovWork.GradDown = GovWork.GradDown or Material("gui/gradient_down")

function GovWork.StyledButton(parent, text, color, wide)
    local btn = parent:Add("XeninUI.Button")
    btn:SetText("")
    if wide then btn:SetWide(wide) end
    btn._hoverLerp = 0
    local btnColor = color or XeninUI.Theme.Primary
    btn.Paint = function(s, w, h)
        s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
        draw.RoundedBox(4, 0, 0, w, h, btnColor)
        if s._hoverLerp > 0 then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 30))
        end
        XeninUI:DrawShadowText(text, "GovWork:15", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 200)
    end
    return btn
end

function GovWork.SectionLabel(parent, text, accentColor, margins)
    local sh = ScrH()
    local lbl = parent:Add("Panel")
    lbl:Dock(TOP)
    lbl:SetTall(math.Round(sh * 0.028))
    local m = margins or {}
    lbl:DockMargin(m.left or 0, m.top or 0, m.right or 0, m.bottom or math.Round(sh * 0.005))
    local col = accentColor or XeninUI.Theme.Primary
    local accent = math.Round(sh * 0.005)
    lbl.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(38, 38, 42))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(col, 10))
        draw.RoundedBoxEx(4, 0, 0, accent, h, col, true, false, true, false)
        surface.SetMaterial(GovWork.GradLeft)
        surface.SetDrawColor(ColorAlpha(col, 15))
        surface.DrawTexturedRect(accent, 0, w * 0.3, h)
        draw.SimpleText(string.upper(text), "GovWork:16", accent + math.Round(sh * 0.012), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return lbl
end

function GovWork.ItemRow(parent, accentColor, tall)
    local row = parent:Add("DPanel")
    row:Dock(TOP)
    row:SetTall(tall or 52)
    row:DockMargin(0, 0, 0, 4)
    local col = accentColor or XeninUI.Theme.Primary
    row.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 38))
        draw.RoundedBoxEx(2, 0, 4, 4, h - 8, col, true, false, true, false)
        surface.SetMaterial(GovWork.GradLeft)
        surface.SetDrawColor(ColorAlpha(col, 25))
        surface.DrawTexturedRect(0, 0, w * 0.7, h)
    end
    return row
end

function GovWork.CreateMiniGameFrame(title, accentColor, wide, tall)
    if IsValid(GovWork.ActiveFrame) then
        GovWork.ActiveFrame._completedProperly = true
        GovWork.ActiveFrame:Remove()
    end

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(wide or 480, tall or 380)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(title)
    frame._completedProperly = false
    GovWork.ActiveFrame = frame

    frame.OnRemove = function(s)
        if not s._completedProperly and GovWork.ClientState == "minigame" then
            GovWork.ClientState = "idle"
            GovWork.ClientTask = nil
            GovWork.ClientTarget = nil
            GovWork.SubmitMiniGame(0)
        end
    end

    local accent = accentColor or XeninUI.Theme.Primary

    local content = frame:Add("DPanel")
    content:Dock(FILL)
    content:DockPadding(10, 4, 10, 10)
    content.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, 3, accent)
    end

    frame.Content = content
    frame.AccentColor = accent

    return frame
end

function GovWork.MiniGameComplete(success)
    if IsValid(GovWork.ActiveFrame) then
        GovWork.ActiveFrame._completedProperly = true
        GovWork.ActiveFrame:Remove()
    end
    if success then
        surface.PlaySound("buttons/button9.wav")
    else
        surface.PlaySound("buttons/button10.wav")
    end
end

function GovWork.SubmitMiniGame(kind, ints, strs, onVerdict)
    if onVerdict then
        if GovWork.VerdictHandler then return end
        GovWork.VerdictHandler = onVerdict
    end
    ints = ints or {}
    strs = strs or {}
    net.Start("GovWork.MiniGameResult")
    net.WriteUInt(GovWork.ChallengeId or 0, 32)
    net.WriteUInt(kind, 3)
    net.WriteUInt(#ints, 4)
    for i = 1, #ints do
        net.WriteUInt(ints[i], 32)
    end
    net.WriteUInt(#strs, 3)
    for i = 1, #strs do
        net.WriteString(strs[i])
    end
    net.SendToServer()
end

function GovWork.QuickLine(parent, docktype, tall, tbl)
    local box = parent:Add("DPanel")
    box:Dock(docktype or TOP)
    box:SetTall(tall or 5)
    if tbl then
        box:DockMargin(tbl.left or 0, tbl.top or 0, tbl.right or 0, tbl.bottom or 0)
    end
    box.Paint = function(s, w, h)
        surface.SetDrawColor(50, 50, 50)
        surface.DrawRect(0, math.floor(h / 2), w, 1)
    end
    return box
end

