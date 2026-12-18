-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/profile/cl_profile.lua
if MutinyPerformanceProfileUI and MutinyPerformanceProfileUI.Hide then
    MutinyPerformanceProfileUI.Hide()
end

MutinyPerformanceProfileUI = { Version = 2 }
local UI = MutinyPerformanceProfileUI
local white = Color(255, 255, 255)
local body = Color(210, 210, 210)
local accent = Color(88, 209, 187)
local green = Color(30, 215, 96)
local phases = { countdown = true, profiling = true, complete = true, cancelled = true }

local function Text(text, size, scale, x, y, color, align)
    draw.SimpleText(text, MutinyHUD.Font(size, scale), x, y, color, align or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function Clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

function UI.Hide()
    if IsValid(UI.Panel) then UI.Panel:Remove() end
    UI.Panel = nil
    UI.State = nil
end

local function Layout(panel)
    panel.Scale = ScrH() / 1080
    panel.ScreenW, panel.ScreenH = ScrW(), ScrH()
    panel:SetSize(math.Round(560 * panel.Scale), math.Round(168 * panel.Scale))
    panel:SetPos(math.Round((ScrW() - panel:GetWide()) / 2), math.Round(38 * panel.Scale))
end

function UI.Show(state)
    if not istable(state) or not phases[state.phase] then return end
    state = table.Copy(state)
    state.remaining = math.Clamp(tonumber(state.remaining) or 0, 0, 3600)
    state.duration = math.Clamp(tonumber(state.duration) or (state.phase == "countdown" and 300 or 60), 1, 3600)
    state.receivedAt = RealTime()
    if state.phase == "complete" or state.phase == "cancelled" then
        state.expiresAt = RealTime() + 20
    end
    UI.State = state
    if IsValid(UI.Panel) then return end

    local panel = vgui.Create("DPanel")
    UI.Panel = panel
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)
    panel:SetDrawOnTop(true)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.3)
    Layout(panel)

    panel.Think = function(self)
        local current = UI.State
        if not current or (current.expiresAt and RealTime() >= current.expiresAt) then
            UI.Hide()
            return
        end
        if self.ScreenW ~= ScrW() or self.ScreenH ~= ScrH() then Layout(self) end
    end

    panel.Paint = function(self, w, h)
        local current = UI.State
        if not current then return end
        local s = self.Scale
        local phase = current.phase
        local remaining = math.max(0, current.remaining - (RealTime() - current.receivedAt))
        local active = phase == "countdown" or phase == "profiling"
        local col = phase == "complete" and green or accent
        local pad = math.Round(22 * s)
        MutinyHUD.EventPlate(self, w, h, col, {
            ss = s, frac = active and math.Clamp(remaining / current.duration, 0, 1) or 1
        })

        Text("Performance Profile", 22, s, pad, 29 * s, white)
        Text(active and Clock(remaining) or (phase == "complete" and "Complete" or "Cancelled"),
            active and 28 or 18, s, w - pad, 29 * s, white, TEXT_ALIGN_RIGHT)

        local first, second, reward
        if phase == "countdown" then
            local minutes = math.max(1, math.ceil(remaining / 60))
            first = "A one-minute server performance profile will begin"
            second = "in " .. minutes .. (minutes == 1 and " minute." or " minutes.") .. " The server will lag during recording."
            if remaining < 60 then
                first = "A one-minute server performance profile will begin shortly."
                second = "The server will lag during recording."
            end
            reward = "Everyone will receive 1 Spooky Case afterwards."
        elseif phase == "profiling" then
            first = "A one-minute server performance profile is in progress."
            second = "The server will lag until recording is complete."
            reward = "Everyone will receive 1 Spooky Case afterwards."
        elseif phase == "complete" then
            first = "The server performance profile is complete."
            second = "Recording has stopped."
            reward = current.rewardGranted == true and "Your Spooky Case has been added to your inventory."
                or "Your Spooky Case is being delivered to your inventory."
        else
            first = "The scheduled server performance profile was cancelled."
            second = "No recording will take place."
        end

        Text(first, 19, s, pad, 68 * s, body)
        Text(second, 19, s, pad, 93 * s, body)
        if reward then Text(reward, 18, s, pad, 136 * s, col) end
        return true
    end
end

net.Receive("Mutiny.PerformanceProfile.State", function()
    local state = util.JSONToTable(net.ReadString())
    if not istable(state) then return end
    if state.phase == "hide" then UI.Hide() return end
    UI.Show(state)
end)

hook.Add("InitPostEntity", "Mutiny.PerformanceProfile.Ready", function()
    net.Start("Mutiny.PerformanceProfile.Ready")
    net.SendToServer()
end)

