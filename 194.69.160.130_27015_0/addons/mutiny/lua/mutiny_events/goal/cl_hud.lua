-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/goal/cl_hud.lua
MutinyGoal = MutinyGoal or {}
MutinyGoal.Client = MutinyGoal.Client or { mine = 0, shown = 0, scale = 0 }

local S = MutinyGoal.Client

S.mine = S.mine or 0
S.shown = S.shown or 0
S.scale = S.scale or 0

if IsValid(S.panel) then
    S.panel:Remove()
    S.panel = nil
end

local ID = "goal.progress"
local WIDTH = 420
local HEIGHT = 58
local MUTED = Color(166, 171, 176)
local GREEN = Color(46, 204, 113)
local RED = Color(230, 58, 64)

local function Register()
    if not MutinyHUD or not MutinyHUD.Register then return false end

    MutinyHUD.Register(ID, {
        label = "Community goal",
        group = "Events",
        ax = 1, ay = 1,
        x = -440, y = -206,
        w = WIDTH, h = HEIGHT,
    })

    return true
end

if not Register() then
    hook.Add("InitPostEntity", "MutinyGoal.Register", Register)
end

net.Receive("MutinyGoal.Mine", function()
    S.mine = net.ReadUInt(32)
end)

local function Suppressed()
    return MutinyGoal.Config.HideInBackrooms and MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

local function Icon(preset)
    if not preset.Icon or not MutinyHUD.Icon then return nil end

    return MutinyHUD.Icon(preset.Icon)
end

local function Paint(self, w, h)
    local preset = MutinyGoal.Preset()
    if preset == nil then return end

    local s = (ScrH() / 1080) * (self.MutinyScale or 1)
    local accent = preset.Accent
    local state = MutinyGoal.State()
    local target = MutinyGoal.Target()
    local total = MutinyGoal.Total()
    local now = os.time()
    local frac = target > 0 and math.Clamp(S.shown / target, 0, 1) or 0
    local reached = target > 0 and total >= target

    MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })

    local pad = math.Round(14 * s)
    local topY = h * 0.30
    local lowY = h * 0.64
    local x = pad

    local icon = Icon(preset)
    if icon then
        local size = math.Round(16 * s)
        surface.SetMaterial(icon)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(x, math.Round(topY - size * 0.5), size, size)
        x = x + size + math.Round(8 * s)
    end

    local labelFont = MutinyHUD.Font(13, s)
    draw.SimpleText(string.upper(preset.Short) .. " (!goal)", labelFont, x, topY, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local numFont = MutinyHUD.Font(20, s)
    local count = string.Comma(math.floor(S.shown + 0.5)) .. " / " .. string.Comma(target)
    draw.SimpleText(count, numFont, pad, lowY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    surface.SetFont(numFont)
    local countW = surface.GetTextSize(count)
    draw.SimpleText(preset.Noun, MutinyHUD.Font(14, s), pad + countW + math.Round(6 * s), lowY + math.Round(2 * s), MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local rewardText = string.upper(preset.Reward.Title)
    local prefix, rewardCol, lowRight, lowCol

    if state == MutinyGoal.STATE_ACTIVE then
        prefix, rewardCol = "REWARD", accent
        if reached then
            lowRight, lowCol = "starts in " .. MutinyGoal.Span(MutinyGoal.RewardStart() - now), accent
        else
            lowRight, lowCol = MutinyGoal.Span(MutinyGoal.Deadline() - now) .. " left", MUTED
        end
    elseif state == MutinyGoal.STATE_WON then
        prefix, rewardCol = "REWARD", GREEN
        if now < MutinyGoal.RewardUntil() then
            lowRight, lowCol = "on until " .. MutinyGoal.ShortClock(MutinyGoal.RewardUntil()), GREEN
        else
            lowRight, lowCol = "ended", MUTED
        end
    else
        prefix, rewardCol = "NO", RED
        lowRight, lowCol = "short by " .. string.Comma(math.max(target - total, 0)), MUTED
    end

    surface.SetFont(labelFont)
    local rewardW = surface.GetTextSize(rewardText)
    draw.SimpleText(rewardText, labelFont, w - pad, topY, rewardCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    draw.SimpleText(prefix, labelFont, w - pad - rewardW - math.Round(5 * s), topY, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    draw.SimpleText(lowRight, MutinyHUD.Font(14, s), w - pad, lowY, lowCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

local function Create()
    if IsValid(S.panel) then return end

    local panel = vgui.Create("DPanel")
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.4)
    panel.Paint = Paint

    S.scale = 0
    S.panel = panel

    MutinyHUD.BindManual(ID, panel, nil, true)
end

local function Drop()
    local panel = S.panel
    if not IsValid(panel) then return end

    S.panel = nil

    panel:AlphaTo(0, 0.4, 0, function()
        if IsValid(panel) then
            panel:Remove()
        end
    end)
end

hook.Add("Think", "MutinyGoal.HUD", function()
    if not MutinyHUD or not MutinyHUD.EventPlate or not MutinyHUD.BindManual then return end

    if not MutinyGoal.Showing() or Suppressed() or MutinyGoal.Preset() == nil then
        if IsValid(S.panel) then
            Drop()
        end

        return
    end

    local total = MutinyGoal.Total()

    if not IsValid(S.panel) then
        S.shown = total
        Create()
    end

    local panel = S.panel
    local scale = (ScrH() / 1080) * (panel.MutinyScale or 1)

    if scale ~= S.scale then
        S.scale = scale
        panel:SetSize(math.Round(WIDTH * scale), math.Round(HEIGHT * scale))
    end

    if math.abs(total - S.shown) < 1 then
        S.shown = total
    else
        S.shown = Lerp(math.min(FrameTime() * 6, 1), S.shown, total)
    end
end)

local BOOST_CHIP = "fishing2x"
local BOOST_COLOR = Color(45, 200, 210)

local function BoostIcon()
    if MutinyEvent and MutinyEvent.HQPath then
        local ok, path = pcall(MutinyEvent.HQPath, "icon16/money_dollar.png")
        if ok and isstring(path) then return path end
    end

    return "icon16/money_dollar.png"
end

timer.Create("MutinyGoal.BoostChip", 1, 0, function()
    if not MutinyEvent or not MutinyEvent.SetChip or not MutinyEvent.CustomChips then return end

    local on = GetGlobalBool("MutinyFishingBoost", false)
    local chip = MutinyEvent.CustomChips[BOOST_CHIP]

    if not on then
        if chip ~= nil then
            MutinyEvent.RemoveChip(BOOST_CHIP)
        end

        return
    end

    local text = GetGlobalInt("MutinyFishingBoostMult", 2) .. "x Fishing Boost"
    if chip ~= nil and chip.text == text then return end

    MutinyEvent.SetChip(BOOST_CHIP, {
        text = text,
        color = BOOST_COLOR,
        pulse = true,
        pulseSpeed = 2.5,
        icon = BoostIcon(),
    })
end)

