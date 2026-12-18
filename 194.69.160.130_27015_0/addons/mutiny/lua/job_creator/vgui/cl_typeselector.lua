-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_typeselector.lua
local UI = JobCreator.UI

local matTick = Material("xenin/tick.png", "smooth")

local hoverCol = Color(255, 255, 255, 0)
local liftCol = Color(255, 255, 255, 0)
local flashCol = Color(255, 255, 255, 0)
local pressCol = Color(0, 0, 0, 0)

local CIV_MODELS = {
    "models/player/Group01/male_02.mdl",
    "models/player/Group01/male_04.mdl",
    "models/player/Group01/male_06.mdl",
    "models/player/Group01/male_07.mdl",
    "models/player/Group01/male_09.mdl",
}

local function Prune(jobType)
    local job = JobCreator.CurrentJob
    job.Weapons = job.Weapons or {}
    job.Extras = job.Extras or {}

    if job.JobType == jobType then return end

    local police = jobType == "police"

    for id in pairs(job.Weapons) do
        if not JobCreator:WepIDValidForType(id, jobType) then
            job.Weapons[id] = nil
        end
    end

    for id in pairs(job.Extras) do
        local data = JobCreator:ExtraIDToData(id)
        if not data or not (data.BothJobs or ((data.PoliceOnly or false) == police)) then
            job.Extras[id] = nil
        end
    end
end

local function Mix(a, b, t, out)
    out.r = a.r + (b.r - a.r) * t
    out.g = a.g + (b.g - a.g) * t
    out.b = a.b + (b.b - a.b) * t
    out.a = 255
    return out
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local S = UI.S

    self:DockPadding(S(12), S(12), S(12), S(12))

    self.Header = UI.Header(self, {
        title = "Create a job",
        sub = "Jobs start at " .. JobCreator:FormatCurrency(JobCreator.BaseJobCost or 0),
        back = "Back",
        onBack = function() self:GoHome() end,
        credits = true,
    })
    self.GoBack = self.Header.Back

    self.Split = self:Add("Panel")
    self.Split:Dock(FILL)

    local civModel = JobCreator:FindJobModel({ "thief" }, CIV_MODELS[math.random(#CIV_MODELS)])
    local polModel = JobCreator:FindJobModel({ "police officer", "police", "civil protection" }, "models/player/police.mdl")

    self.Civilian = self:TypeCard("civilian", {
        name = "Civilian",
        tagline = "Citizen role",
        button = "Choose civilian",
        col = UI.C.Civilian,
        perks = {
            "Your own workshop playermodel",
            "Criminal, casino and business abilities",
            "Up to " .. JobCreator.MaxWeapons .. " weapons",
        },
        model = civModel,
        opts = {
            yaw = 8,
            zoomFov = 28,
            sequences = { "idle_all_0" .. math.random(1, 2), "idle_all_01" },
        },
    }, 0)

    self.Police = self:TypeCard("police", {
        name = "Police",
        tagline = "Law enforcement role",
        button = "Choose police",
        col = UI.C.Police,
        perks = {
            "Your own workshop playermodel",
            "Cuffs, taser and arrest gear included",
            "Up to " .. JobCreator.MaxPoliceWeapons .. " weapons and police gear",
        },
        model = polModel,
        opts = {
            yaw = -8,
            zoomFov = 28,
            weapon = "models/weapons/w_pistol.mdl",
            weaponSeqs = { idle_pistol = true, idle_passive = true },
            sequences = { "idle_pistol", "idle_passive", "idle_all_01" },
        },
    }, 0.09)

    self.Split.PerformLayout = function(s, w, h)
        local cw = math.floor((w - S(10)) / 2)

        self.Civilian:SetPos(0, 0)
        self.Civilian:SetSize(cw, h)

        self.Police:SetPos(w - cw, 0)
        self.Police:SetSize(cw, h)
    end
end

function PANEL:TypeCard(jobType, def, delay)
    local S, C, Font = UI.S, UI.C, UI.Font

    local card = self.Split:Add("DButton")
    card:SetText("")
    card:DockPadding(S(12), S(12), S(12), S(12))
    card:SetAlpha(0)
    card:AlphaTo(255, 0.22, delay or 0)

    local function Choose()
        card.FlashAt = RealTime()
        self:Choose(jobType)
    end

    local btn = UI.Button(card, def.button, "secondary", Choose)
    btn:Dock(BOTTOM)
    btn:SetTall(S(42))

    local function Hot()
        return card:IsHovered() or btn:IsHovered()
    end

    local nameCol = Color(255, 255, 255)

    local text = card:Add("Panel")
    text:Dock(BOTTOM)
    text:SetTall(S(112))
    text:DockMargin(0, S(10), 0, S(10))
    text:SetMouseInputEnabled(false)
    text.Paint = function(s, w, h)
        local nameFont, lineFont = Font(24), Font(14)

        draw.SimpleText(UI.Fit(def.name, nameFont, w), nameFont, 0, S(13), Mix(C.Text, def.col, card.HoverAmt or 0, nameCol), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.Fit(def.tagline, lineFont, w), lineFont, 0, S(38), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local tick = S(12)
        local col = def.col

        for i, perk in ipairs(def.perks) do
            local cy = S(60) + (i - 1) * S(20)

            surface.SetDrawColor(col.r, col.g, col.b, 255)
            surface.SetMaterial(matTick)
            surface.DrawTexturedRect(0, math.floor(cy - tick / 2), tick, tick)

            draw.SimpleText(UI.Fit(perk, lineFont, w - S(20)), lineFont, S(20), cy, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local opts = def.opts
    opts.zoomWhen = function()
        return IsValid(card) and Hot()
    end
    opts.ambient = 10
    opts.fxColor = def.col

    local stage = UI.Stage(card)
    stage:Dock(FILL)
    stage:SetModel(def.model, opts)
    card.Stage = stage

    local stagePaint = stage.Paint
    stage.Paint = function(s, w, h)
        stagePaint(s, w, h)

        local a = card.HoverAmt or 0
        if a > 0.01 then
            liftCol.a = 7 * a
            draw.RoundedBox(S(8), 0, 0, w, h, liftCol)
        end
    end

    local textIdle = UI.Kinds.secondary[3]
    local textHot = UI.Kinds.confirm[3]
    local textCol = Color(textIdle.r, textIdle.g, textIdle.b)

    card.Paint = function(s, w, h)
        UI.PaintCard(w, h)

        local a = UI.Hover(s, Hot())
        if a > 0.01 then
            hoverCol.a = 8 * a
            draw.RoundedBox(S(8), 0, 0, w, h, hoverCol)
        end
    end

    card.PaintOver = function(s, w, h)
        local p = s.PressAmt or 0
        if p > 0.01 then
            pressCol.a = 30 * p
            draw.RoundedBox(S(8), 0, 0, w, h, pressCol)
        end

        local f = s.FlashAt and 1 - (RealTime() - s.FlashAt) / 0.3 or 0
        if f <= 0 then return end

        flashCol.a = 50 * f
        draw.RoundedBox(S(8), 0, 0, w, h, flashCol)
    end

    card.Think = function(s)
        local hot = Hot()
        local want = hot and "confirm" or "secondary"
        if btn.Kind ~= want then btn:SetKind(want) end

        btn.TextCol = Mix(textIdle, textHot, s.HoverAmt or 0, textCol)
        s.PressAmt = Lerp(math.min(FrameTime() * 20, 1), s.PressAmt or 0, (hot and s:IsDown()) and 1 or 0)
    end

    card.DoClick = Choose

    return card
end

function PANEL:GoHome()
    local main = UI.Main(self)
    if IsValid(main) then main:SetPanel("JobCreator:MainPanel") end
end

function PANEL:Choose(jobType)
    JobCreator.CurrentJob = JobCreator.CurrentJob or {}

    Prune(jobType)
    JobCreator.CurrentJob.JobType = jobType

    local main = UI.Main(self)
    if IsValid(main) then main:SetPanel("JobCreator:CreateJob") end
end

vgui.Register("JobCreator:TypeSelector", PANEL, "EditablePanel")

