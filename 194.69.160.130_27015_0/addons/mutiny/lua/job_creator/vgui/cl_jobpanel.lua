-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_jobpanel.lua
local UI = JobCreator.UI

local gradDown = Material("gui/gradient_down")

local cardBg = Color(42, 42, 42)
local footerBg = Color(35, 35, 38)
local footerHot = Color(44, 44, 48)
local footerDown = Color(31, 31, 34)
local hairline = Color(45, 45, 48)
local titleText = Color(231, 231, 235)
local mutedText = Color(175, 175, 175)
local dimOverlay = Color(0, 0, 0, 120)
local footerShade = Color(30, 30, 32, 220)
local disabledRedLight = Color(255, 95, 95)
local reasonText = Color(215, 215, 218)

local borderCol = Color(0, 0, 0)
local footerCol = Color(0, 0, 0)
local labelCol = Color(0, 0, 0)
local flashCol = Color(255, 255, 255, 0)

local VALID_MODEL = "player_manager%.AddValidModel%(%s*[\"'](.-)[\"']%s*,%s*[\"'](%g-)[\"']%s*%g*%)"

JobCreator.PreviewModels = JobCreator.PreviewModels or {}
local modelcache = JobCreator.PreviewModels

local function Mix(a, b, t, out)
    out.r = a.r + (b.r - a.r) * t
    out.g = a.g + (b.g - a.g) * t
    out.b = a.b + (b.b - a.b) * t
    out.a = 255
    return out
end

local function Scale(c, k, out)
    out.r = c.r * k
    out.g = c.g * k
    out.b = c.b * k
    out.a = 255
    return out
end

local function Lift(c, floor)
    local l = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
    if l >= floor then return c end

    local t = (floor - l) / math.max(255 - l, 1)
    return Color(c.r + (255 - c.r) * t, c.g + (255 - c.g) * t, c.b + (255 - c.b) * t)
end

local function StoredModel(info)
    if not istable(info.actualmodels) then return end

    for _, mdl in ipairs(info.actualmodels) do
        if isstring(mdl) and mdl ~= "models/cs_fix.mdl" and file.Exists(mdl, "GAME") then
            return mdl
        end
    end
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    self.Job = nil
    self.HoverAmt = 0
    self.DownAmt = 0

    self.Model = self:Add("DModelPanel")
    self.Model:Dock(FILL)
    self.Model:SetMouseInputEnabled(false)

    self.CreateNew = self:Add("XeninUI.Button")
    self.CreateNew:Dock(FILL)
    self.CreateNew.Paint = function(s, w, h)
        self:PaintFace(w, h)
    end
    self.CreateNew.DoClick = function()
        self:Activate()
    end
end

function PANEL:Interactive()
    return self.Job ~= nil or (not self.SharedJob and self.Slot ~= "stand")
end

function PANEL:Think()
    local btn = self.CreateNew
    local live = self:Interactive()
    local hot = live and btn:IsHovered()
    local ft = FrameTime()

    self.HoverAmt = Lerp(math.min(ft * 8, 1), self.HoverAmt, hot and 1 or 0)
    self.DownAmt = Lerp(math.min(ft * 20, 1), self.DownAmt, (hot and btn:IsDown()) and 1 or 0)

    if self.FlashAmt then
        self.FlashAmt = self.FlashAmt - ft * 3.5
        if self.FlashAmt <= 0 then self.FlashAmt = nil end
    end

    local cursor = live and "hand" or "arrow"
    if self.CursorKind ~= cursor then
        self.CursorKind = cursor
        btn:SetCursor(cursor)
    end
end

function PANEL:Activate()
    if not self:Interactive() then return end
    self.FlashAmt = 1

    if self.SharedJob then
        local jobName = tostring(self.Job.name or "")
        local jobID = self.Job.id
        UI.Confirm("Leave job", "Leave " .. jobName .. "? Only the owner can add you back.", "Leave job", "danger", function()
            net.Start("JobCreator:RemovePly")
            net.WriteString(jobID)
            net.SendToServer()
            if IsValid(JobCreator.Menu) then JobCreator.Menu:Remove() end
        end)
        return
    end

    local mainPanel = UI.Main(self)
    if not IsValid(mainPanel) then return end

    if self.Job then
        local p = mainPanel:SetPanel("JobCreator:Inspect")
        if IsValid(p) and p.SetData then p:SetData(self.Job) end
        return
    end

    JobCreator.Editing = nil
    JobCreator.CurrentJob = {}
    JobCreator.CurrentJob.ActualModels = {}
    JobCreator.CurrentJob.Weapons = {}
    JobCreator.CurrentJob.Extras = {}
    JobCreator.CurrentJob.People = {}

    mainPanel:SetPanel("JobCreator:TypeSelector")
end

function PANEL:SetShared(bool)
    self.SharedJob = bool
end

function PANEL:SetSlot(kind)
    self.Slot = kind
    self:InvalidateLayout()
end

function PANEL:LoadModel(info, mdl)
    if not IsValid(self) or self.Job ~= info then return end

    local mp = self.Model
    mp:SetModel(mdl)

    local ent = mp.Entity
    if not IsValid(ent) then
        self.PreviewFailed = true
        return
    end

    mp:SetAnimSpeed(1)
    mp.LayoutEntity = function(pnl)
        pnl:RunAnimation()
        pnl:SetFOV(20 - 1.2 * (self.HoverAmt or 0))
    end

    local mn, mx = ent:GetRenderBounds()
    local size = math.max(math.abs(mn.x) + math.abs(mx.x), math.abs(mn.y) + math.abs(mx.y), math.abs(mn.z) + math.abs(mx.z))
    mp:SetFOV(20)
    mp:SetCamPos(Vector(size * 1.22, size * 1.22, size * 1.22))
    mp:SetLookAt((mn + mx) * 0.5 + Vector(0, 0, 2))
    ent:SetAngles(Angle(-8, 45, 0))

    local seq = ent:LookupSequence("idle_all_01")
    if seq and seq > 0 then
        ent:SetSequence(seq)
        ent:SetCycle(math.Rand(0, 1))
    end

    mp.FadeAt = SysTime()

    JobCreator:AttachModelFX(mp, self.Tint or XeninUI.Theme.Primary, { dur = 0.8, ambientMax = 6 })
end

function PANEL:FetchPreview(info, ids, i, fallback)
    local id = ids[i]

    if not id then
        if fallback then
            modelcache[tostring(info.model or "")] = fallback
            return self:LoadModel(info, fallback)
        end

        self.PreviewFailed = true
        JobCreator:LocalNotify("Could not download the model preview.", "error", 3)
        return
    end

    JobCreator.WhenPackCleared(id, function(cleared)
        if not IsValid(self) or self.Job ~= info then return end
        if cleared then return self:DownloadPreview(info, ids, i, fallback) end
        self:FetchPreview(info, ids, i + 1, fallback)
    end)
end

function PANEL:DownloadPreview(info, ids, i, fallback)
    steamworks.DownloadUGC(ids[i], function(path)
        if not IsValid(self) or self.Job ~= info then return end

        local mounted, files = false, nil
        if path then mounted, files = game.MountGMA(path) end

        if mounted then
            local stored = StoredModel(info)
            if stored then return self:LoadModel(info, stored) end

            if not fallback and istable(files) then
                for _, v in ipairs(files) do
                    if string.find(v, ".lua", 1, true) then
                        local contents = file.Read(v, "GAME")
                        if contents then
                            for _, mdl in string.gmatch(contents, VALID_MODEL) do
                                fallback = mdl
                            end
                        end
                    end
                end
            end
        end

        self:FetchPreview(info, ids, i + 1, fallback)
    end)
end

function PANEL:SetJob(info)
    local c = info.color
    self.Job = info
    self.Tint = istable(c) and Color(tonumber(c.r) or 255, tonumber(c.g) or 255, tonumber(c.b) or 255) or nil
    self.Edge = self.Tint and Lift(self.Tint, 90) or nil
    self.PreviewFailed = nil
    self:InvalidateLayout()

    local key = tostring(info.model or "")
    local mdl = StoredModel(info) or modelcache[key]
    if mdl then return self:LoadModel(info, mdl) end

    local ids = {}
    for _, id in ipairs(string.Explode(" ", key)) do
        if tonumber(id) then ids[#ids + 1] = id end
    end

    if #ids == 0 then
        self.PreviewFailed = true
        return
    end

    self:FetchPreview(info, ids, 1)
end

function PANEL:PerformLayout(w, h)
    self.ReasonLines = nil
    self.NoteLines = nil
    if w <= 0 then return end

    local job = self.Job
    local font = UI.Font(14)
    local maxW = w - UI.S(36)

    if not job and self.Slot == "message" then
        self.NoteLines = UI.Wrap("Jobs other players add you to show up here", font, maxW)
        return
    end

    if not (job and job.disabled) then return end

    local reason = string.Trim(tostring(job.disableReason or ""))
    if reason == "" then return end

    local lines = UI.Wrap(reason, font, maxW)

    if #lines > 3 then
        lines = { lines[1], lines[2], UI.Fit(lines[3] .. " " .. lines[4] .. " ...", font, maxW) }

        if UI.Tooltip and not self.ReasonTip then
            self.ReasonTip = true
            UI.Tooltip(self.CreateNew, reason)
        end
    end

    self.ReasonLines = lines
end

function PANEL:PaintPreview(w, h)
    local S, Font, C = UI.S, UI.Font, UI.C
    local cy = math.floor(h * 0.45)
    local font = Font(14)

    if self.PreviewFailed then
        draw.SimpleText("No preview", font, w / 2, cy, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    XeninUI:DrawLoadingCircle(w / 2, cy - S(24), S(30), UI.Readable(self.Tint))
    draw.SimpleText(UI.Fit("Preview downloading", font, w - S(24)), font, w / 2, cy + S(8), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:PaintDisabled(w, h)
    local S, Font = UI.S, UI.Font
    local red = XeninUI.Theme.Red

    draw.RoundedBox(4, 2, 2, w - 4, h - 4, dimOverlay)
    surface.SetDrawColor(red.r, red.g, red.b, 40)
    surface.SetMaterial(gradDown)
    surface.DrawTexturedRect(2, 2, w - 4, math.floor(h * 0.5))

    local lines = self.ReasonLines
    local n = lines and #lines or 0
    local lh = S(18)
    local block = S(24) + (n > 0 and S(6) + n * lh or 0)
    local y = math.floor(h * 0.46 - block / 2)

    XeninUI:DrawShadowText("DISABLED", Font(20), w / 2, y + S(12), disabledRedLight, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, 200)

    if n == 0 then return end

    local font = Font(14)
    y = y + S(30)
    for i = 1, n do
        XeninUI:DrawShadowText(lines[i], font, w / 2, y + (i - 1) * lh + lh / 2, reasonText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 200)
    end
end

function PANEL:PaintNote(w, h)
    local S, Font, C = UI.S, UI.Font, UI.C
    local lines = self.NoteLines or {}
    local lh = S(18)
    local y = math.floor(h / 2 - (S(22) + #lines * lh) / 2)

    draw.SimpleText("No shared jobs", Font(16), w / 2, y + S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local font = Font(14)
    for i, line in ipairs(lines) do
        draw.SimpleText(line, font, w / 2, y + S(22) + (i - 1) * lh + lh / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:PaintFace(w, h)
    local S, Font = UI.S, UI.Font
    local hover, down = self.HoverAmt or 0, self.DownAmt or 0
    local job = self.Job

    if job then
        local isDisabled = job.disabled
        local nameFont = Font(22)

        if isDisabled then
            self:PaintDisabled(w, h)
        elseif not IsValid(self.Model.Entity) then
            self:PaintPreview(w, h)
        end

        XeninUI:DrawShadowText(UI.Fit(job.name, nameFont, w - S(24)), nameFont, w / 2, S(10), isDisabled and disabledRedLight or UI.Readable(self.Tint), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 2, 200)

        surface.SetDrawColor(footerShade)
        surface.SetMaterial(gradDown)
        surface.DrawTexturedRectRotated(w / 2, h - S(36), w - 4, S(60), 180)

        local fh = S(30)
        local fy = h - 2 - fh
        Mix(footerBg, footerHot, hover, footerCol)
        if down > 0 then Mix(footerCol, footerDown, down, footerCol) end
        draw.RoundedBoxEx(4, 2, fy, w - 4, fh, footerCol, false, false, true, true)
        surface.SetDrawColor(hairline)
        surface.DrawRect(2, fy, w - 4, 1)

        local base = isDisabled and disabledRedLight or titleText
        local hot = (self.SharedJob and not isDisabled) and disabledRedLight or base
        Mix(Scale(base, 0.72, labelCol), hot, hover, labelCol)
        XeninUI:DrawShadowText(self.SharedJob and "REMOVE" or "INSPECT", Font(16), w / 2, fy + fh / 2 + math.Round(down), labelCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 200)
        return
    end

    if self.Slot == "message" then
        self:PaintNote(w, h)
        return
    end

    if not self:Interactive() then return end

    local font = Font(16)
    Scale(mutedText, 0.5 + 0.5 * hover, labelCol)

    local cx, cy = math.floor(w / 2), math.floor(h / 2) - S(14)
    local arm = math.Round(S(13) * (1 + 0.12 * hover - 0.1 * down))
    local th = math.max(2, S(4))
    local half = math.floor(th / 2)
    draw.RoundedBox(half, cx - arm, cy - half, arm * 2, th, labelCol)
    draw.RoundedBox(half, cx - half, cy - arm, th, arm * 2, labelCol)

    draw.SimpleText("CREATE NEW", font, w / 2, h / 2 + S(20), labelCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:Paint(w, h)
    local job = self.Job
    local tint = self.Tint or XeninUI.Theme.Primary

    draw.RoundedBox(4, 0, 0, w, h, job and cardBg or UI.C.Stage)

    if job then
        surface.SetDrawColor(tint.r, tint.g, tint.b, 25)
        surface.SetMaterial(gradDown)
        surface.DrawTexturedRect(0, 0, w, math.floor(h * 0.4))
    end

    local base = XeninUI.Theme.Primary
    if job then
        base = job.disabled and XeninUI.Theme.Red or (self.Edge or tint)
    end

    local boost = 40 * (self.HoverAmt or 0)
    borderCol.r = math.min(base.r + boost, 255)
    borderCol.g = math.min(base.g + boost, 255)
    borderCol.b = math.min(base.b + boost, 255)

    XeninUI:MaskInverse(function()
        XeninUI:DrawRoundedBox(4, 2, 2, w - 4, h - 4, color_white)
    end, function()
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, borderCol)
    end)
end

function PANEL:PaintOver(w, h)
    local f = self.FlashAmt
    if not f then return end

    flashCol.a = 45 * f
    draw.RoundedBox(4, 0, 0, w, h, flashCol)
end

vgui.Register("JobCreator:JobPanel", PANEL, "EditablePanel")

