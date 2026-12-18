-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_sharedjobs.lua
local UI = JobCreator.UI

local gripIdle = Color(60, 60, 60)
local gripHot = Color(78, 78, 78)
local gripCol = Color(60, 60, 60)

local function Mix(a, b, t, out)
    out.r = a.r + (b.r - a.r) * t
    out.g = a.g + (b.g - a.g) * t
    out.b = a.b + (b.b - a.b) * t
    out.a = 255
    return out
end

local PANEL = {}

PANEL.UIVersion = 2026101102

function PANEL:Init()
    local S = UI.S
    self:DockPadding(S(8), 0, S(8), S(8))

    self.HScroll = self:Add("HorizontalScrollPanel")
    self.HScroll:Dock(FILL)

    local jobs = JobCreator.SharedJobs or {}
    local slots = math.min(math.max(3, #jobs), JobCreator.MaxSharedJobs)

    self.tbl = {}
    for i = 1, slots do
        local panel = self.HScroll:Add("JobCreator:JobPanel")
        panel:SetShared(true)
        if jobs[i] then
            panel:SetJob(jobs[i])
        elseif panel.SetSlot then
            panel:SetSlot((i == 1 and #jobs == 0) and "message" or "stand")
        end
        table.insert(self.tbl, panel)
    end

    self:StyleRail("JCSharedScroll")
    self:PrepareIntro("JCSharedIntro")
end

function PANEL:StyleRail(key)
    local S = UI.S
    local scroll = self.HScroll
    local bar = scroll.Scrollbar
    local gap, thick = S(8), math.max(4, S(6))
    local r = math.floor(thick / 2)

    bar:SetTall(gap + thick)
    bar.Paint = function(s, w, h)
        draw.RoundedBox(r, 0, h - thick, w, thick, XeninUI.Theme.Navbar)
        return true
    end

    bar.GripButton.Paint = function(s, w, h)
        local a = UI.Hover(s, s:IsHovered() or bar.Dragging)
        draw.RoundedBox(r, 0, h - thick, w, thick, Mix(gripIdle, gripHot, a, gripCol))
        return true
    end

    local menu = JobCreator.Menu
    local saved = IsValid(menu) and menu[key]
    if saved and saved > 0 then scroll.Restore = saved end

    scroll.OnScroll = function(s, offset)
        if s.Glide then
            if not s.GlideTo then s.GlidePos = s.CanvasPanel:GetX() end
            s.GlideTo = offset
        else
            s.GlideTo = nil
            s.CanvasPanel:SetPos(offset, 0)
        end

        local m = JobCreator.Menu
        if IsValid(m) then m[key] = bar:GetScroll() end
    end

    scroll.Think = function(s)
        if s.Restore and bar.Enabled and bar.CanvasSize > 1 then
            local want = s.Restore
            s.Restore = nil
            bar:SetScroll(want)
        end

        local to = s.GlideTo
        if not to then return end

        local pos = Lerp(math.min(FrameTime() * 14, 1), s.GlidePos or to, to)
        if math.abs(pos - to) < 0.5 then
            pos = to
            s.GlideTo = nil
        end

        s.GlidePos = pos
        s.CanvasPanel:SetPos(math.Round(pos), 0)
    end

    local function Snap(dir)
        local snaps = scroll.Snaps
        if not snaps or #snaps == 0 then return false end

        local cur, best, bestD = bar:GetScroll(), 1, math.huge
        for i, x in ipairs(snaps) do
            local d = math.abs(x - cur)
            if d < bestD then best, bestD = i, d end
        end

        scroll.Glide = true
        bar:SetScroll(snaps[math.Clamp(best + dir, 1, #snaps)])
        scroll.Glide = nil

        return true
    end

    scroll.OnMouseWheeled = function(s, delta)
        if not bar.Enabled then return false end

        return Snap(-math.Round(delta)) or bar:OnMouseWheeled(delta)
    end

    local press = bar.OnMousePressed
    bar.OnMousePressed = function(b, code)
        local dir = b:CursorPos() > b.GripButton:GetX() and 1 or -1
        if not Snap(dir * (scroll.Cols or 3)) then return press(b, code) end
    end
end

function PANEL:PrepareIntro(flag)
    local menu = JobCreator.Menu
    if not IsValid(menu) or menu[flag] then return end

    self.IntroFlag = flag
    for i = 1, math.min(3, #self.tbl) do
        self.tbl[i]:SetAlpha(0)
    end
end

function PANEL:Think()
    local flag = self.IntroFlag
    if not flag then return end
    self.IntroFlag = nil

    local menu = JobCreator.Menu
    if IsValid(menu) then menu[flag] = true end

    for i = 1, math.min(3, #self.tbl) do
        self.tbl[i]:AlphaTo(255, 0.18, 0.03 * (i - 1))
    end
end

function PANEL:PerformLayout(w, h)
    local S = UI.S
    local pad, gap, top = S(8), S(8), S(8)
    local count = #self.tbl
    local cols = math.max(1, math.min(count, 3))
    local pitch = (w - pad * 2 + gap) / cols
    local barH = count > cols and self.HScroll.Scrollbar:GetTall() or 0
    local ch = math.max(0, h - pad - barH - top)
    local snaps = {}

    for i, v in ipairs(self.tbl) do
        local x = math.Round((i - 1) * pitch)
        v:SetSize(math.Round(i * pitch - gap) - x, ch)
        v:SetPos(x, top)
        snaps[i] = x
    end

    self.HScroll.Snaps = snaps
    self.HScroll.Cols = cols
end

vgui.Register("JobCreator:SharedJobs", PANEL, "EditablePanel")

