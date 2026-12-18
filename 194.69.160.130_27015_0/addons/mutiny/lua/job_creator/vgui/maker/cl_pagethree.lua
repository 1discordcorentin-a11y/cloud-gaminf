-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pagethree.lua
local UI = JobCreator.UI

local function Picked()
    local n = 0

    for _, on in pairs(JobCreator.CurrentJob.Extras or {}) do
        if on then n = n + 1 end
    end

    return n
end

local function Mix(a, b, t)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b))
end

local function EaseOut(t)
    t = 1 - math.Clamp(t, 0, 1)

    return 1 - t * t * t
end

local function Settle(state, value)
    local now = RealTime()

    if state.Value ~= value then
        if state.Value ~= nil then state.At = now end
        state.Value = value
    end

    if not state.At then return 1 end

    return EaseOut((now - state.At) / 0.6)
end

local function Roll(state, target)
    local cur = state.Shown
    if cur == nil then cur = target end

    cur = Lerp(math.min(FrameTime() * 12, 1), cur, target)
    if math.abs(cur - target) < 0.5 then cur = target end
    state.Shown = cur

    return math.Round(cur)
end

local function FillView(scroll, pnl)
    local base = UI.S(140)

    pnl.Think = function(s)
        local want = math.max(base, scroll:GetTall() - s:GetY())
        if s:GetTall() ~= want then s:SetTall(want) end
    end
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local C = UI.C
    local job = JobCreator.CurrentJob
    job.Extras = job.Extras or {}

    local isPolice = job.JobType == "police"
    local plain, conflict = {}, {}
    local count, spend = {}, {}

    for _, extra in ipairs(JobCreator.ExtraButtons or {}) do
        if extra.BothJobs or ((extra.PoliceOnly or false) == isPolice) then
            if extra.EntityConflict then
                conflict[#conflict + 1] = extra
            else
                plain[#plain + 1] = extra
            end
        end
    end

    local card = UI.Card(self)
    card:Dock(FILL)

    local scroll = UI.Scroll(card)
    local first = true

    if #plain > 0 then
        UI.Section(scroll, "Abilities", function()
            local n = Picked()
            local text = n .. " picked"
            local cost = Roll(spend, JobCreator:CalculateExtrasPrice())
            if cost > 0 then text = text .. ", " .. JobCreator:FormatCurrency(cost) end

            return text, Mix(C.Text, C.Muted, Settle(count, n))
        end, first)

        first = false
        self:AddGrid(scroll, plain)
    end

    if #conflict > 0 then
        UI.Section(scroll, "Entity abilities", "One active at a time", first)

        first = false
        self:AddGrid(scroll, conflict)
    end

    if first then
        FillView(scroll, UI.Empty(scroll, "No abilities for this job type"))
    end
end

function PANEL:AddGrid(scroll, list)
    local grid = UI.Grid(scroll, UI.S(200), UI.S(56))

    for _, extra in ipairs(list) do
        local id = extra.ID

        UI.Tile(grid, {
            name = extra.Name,
            price = tonumber(extra.Price) or 0,
            selected = function()
                return JobCreator.CurrentJob.Extras[id] and true or false
            end,
            onClick = function()
                local extras = JobCreator.CurrentJob.Extras

                if extras[id] then
                    extras[id] = nil
                else
                    extras[id] = true
                end
            end,
        })
    end
end

vgui.Register("JobCreator:PageThree", PANEL, "EditablePanel")

