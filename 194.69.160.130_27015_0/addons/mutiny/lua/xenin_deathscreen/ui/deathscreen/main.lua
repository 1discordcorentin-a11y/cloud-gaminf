-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/ui/deathscreen/main.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local PlyAlive = EntMeta.Alive
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs
local CurTime = CurTime
local LocalPlayer = LocalPlayer
local ScrW, ScrH = ScrW, ScrH
local math_Round = math.Round
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect

local PANEL = {}

local i18n = XeninDS.i18n

XeninUI:CreateFont("XeninDS.Deathscreen.Respawn", 16)
XeninUI:CreateFont("XeninDS.Deathscreen.Message", 20)
XeninUI:CreateFont("XeninDS.Breakdown.Title", 16)
XeninUI:CreateFont("XeninDS.Breakdown", 14)

local LEDGER_ROWS = 10
local LEDGER_ORDER = { [2] = 1, [3] = 2, [4] = 3, [5] = 4, [6] = 5, [10] = 6, [7] = 7, [8] = 8, [9] = 9, [11] = 10, [13] = 11 }
local LEDGER_GREY = Color(182, 182, 182)
local LEDGER_FAINT = Color(130, 130, 130)

local LEDGER_LABELS = {
  [1] = { "Base damage", "Base damage" },
  [2] = { "Stat roll", "Stat roll" },
  [3] = { "Range and crystal", "Range and crystal" },
  [4] = { "Headshots", "Headshots" },
  [5] = { "Limb hits", "Limb hits" },
  [6] = { "Their perks", "Your perks" },
  [7] = { "Your perks", "Their perks" },
  [8] = { "Your pet", "Their pet" },
  [9] = { "Your knife shield", "Their knife shield" },
  [10] = { "Buffs", "Buffs" },
  [11] = { "New player cover", "New player cover" },
  [12] = { "Other", "Other" }
}

local function LedgerWeapon(class)
  local wep = weapons.GetStored(class)
  local name = wep and wep.PrintName
  if not name then
    local ent = scripted_ents.GetStored(class)
    name = ent and ent.t and ent.t.PrintName
  end
  name = name and language.GetPhrase(name) or class
  if #name > 18 then name = string.sub(name, 1, 17) .. "." end
  return name
end

local function LedgerRows(side, mine)
  local rows, base, other = {}, nil, 0
  for _, row in ipairs(side.r or {}) do
    local cat, amount = row[1], row[2]
    if cat == 1 then
      base = amount
    elseif cat == 12 then
      other = other + amount
    elseif cat == 13 then
      rows[#rows + 1] = { label = (mine and "Their " or "Your ") .. (side.cheat or "Last Stand"), amount = amount, order = LEDGER_ORDER[13] }
    elseif LEDGER_LABELS[cat] then
      rows[#rows + 1] = { label = LEDGER_LABELS[cat][mine and 2 or 1], amount = amount, order = LEDGER_ORDER[cat] or 12 }
    end
  end
  if #rows > LEDGER_ROWS - 2 then
    table.sort(rows, function(a, b) return math.abs(a.amount) > math.abs(b.amount) end)
    for i = #rows, LEDGER_ROWS - 1, -1 do
      other = other + rows[i].amount
      rows[i] = nil
    end
  end
  table.sort(rows, function(a, b) return a.order < b.order end)
  if other ~= 0 then rows[#rows + 1] = { label = "Other", amount = other } end
  table.insert(rows, 1, { label = "Base damage", amount = base or 0, base = true })
  return rows
end

local function LedgerColumn(parent, side, mine, others)
  local col = parent:Add("DPanel")
  col.Title = mine and "Your damage to them" or "Their damage to you"

  if side then
    col.Rows = LedgerRows(side, mine)
    col.Total = string.Comma(side.t or 0)
    local heads = (side.hs or 0) > 0 and (", " .. side.hs .. (side.hs == 1 and " headshot" or " headshots")) or ""
    col.Sub = (side.h or 0) .. ((side.h or 0) == 1 and " hit" or " hits") .. heads

    local names = {}
    for _, w in ipairs(side.w or {}) do names[#names + 1] = LedgerWeapon(w[1]) end
    col.Weapons = table.concat(names, ", ")

    local foot = { "Armour " .. string.Comma(side.ar or 0), "health " .. string.Comma(side.hp or 0) }
    if side.ov and side.ov > 0 then foot[#foot + 1] = "overkill " .. string.Comma(side.ov) end
    if mine and (side.heal or 0) > 0 then foot[#foot + 1] = "they healed " .. string.Comma(side.heal) end
    col.Foot = table.concat(foot, ", ")
  else
    col.Rows = {}
    col.Total = "0"
    col.Sub = mine and "You never hit them" or "No hits recorded"
  end
  if not mine and others and others > 0 then
    col.Extra = "Others hit you for " .. string.Comma(others)
  end

  col.Height = 8 + 18 + 16 + (col.Weapons and col.Weapons ~= "" and 16 or 0) + 6 + #col.Rows * 17 + 6 + (col.Foot and 16 or 0) + (col.Extra and 16 or 0) + 6

  col.Paint = function(pnl, w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)

    local x, y = 10, 8
    draw.SimpleText(pnl.Title, "XeninDS.Breakdown.Title", x, y, color_white)
    draw.SimpleText(pnl.Total, "XeninDS.Breakdown.Title", w - 10, y, color_white, TEXT_ALIGN_RIGHT)
    y = y + 18
    draw.SimpleText(pnl.Sub, "XeninDS.Breakdown", x, y, LEDGER_GREY)
    y = y + 16
    if pnl.Weapons and pnl.Weapons ~= "" then
      draw.SimpleText(pnl.Weapons, "XeninDS.Breakdown", x, y, LEDGER_FAINT)
      y = y + 16
    end

    y = y + 3
    if #pnl.Rows > 0 then
      surface.SetDrawColor(XeninUI.Theme.Background)
      surface.DrawRect(x, y, w - 20, 1)
    end
    y = y + 3

    for _, row in ipairs(pnl.Rows) do
      draw.SimpleText(row.label, "XeninDS.Breakdown", x, y + 1, LEDGER_GREY)
      local value, tint = string.Comma(math.abs(row.amount)), color_white
      if not row.base then
        local good = (row.amount > 0) == mine
        tint = row.amount == 0 and LEDGER_GREY or (good and XeninUI.Theme.Green or XeninUI.Theme.Red)
        value = (row.amount < 0 and "-" or "+") .. value
      end
      draw.SimpleText(value, "XeninDS.Breakdown", w - 10, y + 1, tint, TEXT_ALIGN_RIGHT)
      y = y + 17
    end

    if pnl.Foot then
      y = y + 6
      draw.SimpleText(pnl.Foot, "XeninDS.Breakdown", x, y, LEDGER_FAINT)
      y = y + 16
    end
    if pnl.Extra then
      if not pnl.Foot then y = y + 6 end
      draw.SimpleText(pnl.Extra, "XeninDS.Breakdown", x, y, LEDGER_FAINT)
    end
  end

  return col
end

PANEL.Hide = {
  ["DarkRP_HUD"] = true,
  ["DarkRP_EntityDisplay"] = true,
  ["DarkRP_LocalPlayerHUD"] = true,
  ["DarkRP_Hungermod"] = true,
  ["DarkRP_Agenda"] = true,
  ["DarkRP_LockdownHUD"] = true,
  ["DarkRP_ArrestedHUD"] = true,
  ["DarkRP_ChatReceivers"] = true,
  ["CHudHealth"] = true,
  ["CHudBattery"] = true,
  ["CHudAmmo"] = true,
  ["CHudSecondaryAmmo"] = true,
  ["CHudDamageIndicator"] = true
}

function PANEL:Init()
  XeninDS.Frame = self

  self:SetSize(ScrW(), ScrH())

  self.Colour = 0
  self.ScreenspaceEffects = {
    ["$pp_colour_addr"] = 0,
    ["$pp_colour_addg"] = 0,
    ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0,
    ["$pp_colour_contrast"] = 1,
    ["$pp_colour_colour"] = self.Colour,
    ["$pp_colour_mulr"] = 0,
    ["$pp_colour_mulg"] = 0,
    ["$pp_colour_mulb"] = 0
  }

  self.BlackAlpha = 255
  self:Lerp("BlackAlpha", 0, 1, nil, XeninUI.Ease2)

  if XeninDS.Config:get("grey_filter") then
    self:AddHook("RenderScreenspaceEffects", "XeninDS", function(self)
      DrawColorModify(self.ScreenspaceEffects)
    end)
  end

  self:AddHook("HUDShouldDraw", "XeninDS", function(self, name)
    if self.Hide[name] then return false end
  end)

  self.Created = CurTime()

  if (!XeninDS.Config:get("respawn_timer_enabled")) then return end

  self.CloseAt = CurTime() + XeninDS.Config:getRespawnTime(LocalPlayer())
end

function PANEL:DoRemove()
  if (self.IsRemoving) then return end
  self.IsRemoving = true

  local smoothCam = XeninDS.Config:get("smooth_respawn_cam") and self.Card.Data.tag == XENINDS_TAG_PLAYER
  local time = smoothCam and 2 or 0.8

  self:Lerp("Colour", 1, time)
  self.Think = function()
    self.ScreenspaceEffects["$pp_colour_colour"] = self.Colour end
  self.Alpha = 255
  self:LerpAlpha(0, time, function()
    self:Remove()
  end)

  local hooks = self.Card.hooks or {}
  for i, v in pairs(hooks) do
    if (v.name != "CalcView") then continue end

    hook.Remove(v.name, i)
  end

  if (self.Card.Data.tag != XENINDS_TAG_PLAYER) then return end
  if (!XeninDS.Config:get("smooth_respawn_cam")) then return end
  if (!istable(self.Card.cw)) then return end

  self.pos = self.Card.cw.lastPos
  self.fov = self.Card.cw.lastFov
  self.ang = self.Card.cw.lastAng

  self:AddHook("CalcView", "XeninDS.Transition", function(self, ply, pos, angles, fov)
    if (!self.InitialLerp) then
      self:Lerp("fov", fov, time)
      self:LerpVector("pos", pos, time)
      self:LerpAngle("ang", angles, time)

      self.InitialLerp = true
    end

    local view = {}
    view.origin = self.pos
    view.angles = self.ang
    view.fov = self.fov

    return view
  end)
end

function PANEL:Think()
  if (self.CloseAt and self.CloseAt < CurTime()) then
    self:DoRemove()
  end

  if (self.Created + 1 < CurTime()) then
    local lp = LocalPlayer()
    if PlyAlive(lp) then
      if ((MedConfig and MedConfig.XeninDS) and lp.IsKnocked and lp:IsKnocked()) then return end

      self:DoRemove()
    end
  end
end

function PANEL:SetData(data)
  self.Start = CurTime()
  self.End = self.Start + data.respawnTime
  self.Container = self:Add("Panel")

  self.Message = self.Container:Add("DPanel")
  self.Message:Dock(TOP)
  self.Message:DockMargin(0, 0, 0, 8)
  self.Message.Paint = function(pnl, w, h)
    XeninUI:DrawShadowText(data.msg, "XeninDS.Deathscreen.Message", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, 180)
  end

  self.Card = self.Container:Add("XeninDS.Card")
  self.Card:Dock(TOP)
  self.Card:DockMargin(0, 0, 0, 8)
  self.Card:SetData(data)

  local dmg = data.damage
  if dmg then
    dmg.victim.dmg = dmg.victim.dmg or 0
    dmg.victim.hits = dmg.victim.hits or 0

    dmg.attacker.dmg = dmg.attacker.dmg or 0
    dmg.attacker.hits = dmg.attacker.hits or 0

    self.Damage = self.Container:Add("DPanel")
    self.Damage:Dock(TOP)
    self.Damage:DockMargin(0, 0, 0, 8)
    local g, w, e = "<color=182, 182, 182>", "<color=255,255,255>", "</color>"
    local dealtPlural = dmg.victim.hits != 1 and i18n:get("card.hits.plural", nil, "hits") or i18n:get("card.hits.singular", nil, "hit")
    local receivedPlural = dmg.attacker.hits != 1 and i18n:get("card.hits.plural", nil, "hits") or i18n:get("card.hits.singular", nil, "hit")
    local phrase = i18n:get("card.dmg", {
      dealtDmg = tostring(e) .. tostring(w) .. tostring(dmg.victim.dmg) .. tostring(e) .. tostring(g),
      dealtHits = tostring(e) .. tostring(w) .. tostring(dmg.victim.hits) .. tostring(e) .. tostring(g) .. " " .. tostring(dealtPlural) .. tostring(e) .. tostring(g),
      receivedDmg = tostring(e) .. tostring(w) .. tostring(dmg.attacker.dmg) .. tostring(e) .. tostring(g),
      receivedHits = tostring(e) .. tostring(w) .. tostring(dmg.attacker.hits) .. tostring(e) .. tostring(g) .. " " .. tostring(receivedPlural)
    }, "You dealt :dealtDmg: damage in :dealtHits: and received :receivedDmg: damage in :receivedHits:.")
    self.Damage.Parse = markup.Parse("<font=XeninDS.Deathscreen.Respawn>" .. tostring(g) .. tostring(phrase) .. tostring(e) .. "</font>")
    self.Damage.Paint = function(pnl, w, h)
      XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)

      pnl.Parse:Draw(w / 2, h / 2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
  end

  local ledger = data.ledger
  if istable(ledger) and ledger.v == 1 then
    self.Breakdown = self.Container:Add("Panel")
    self.Breakdown:Dock(TOP)
    self.Breakdown:DockMargin(0, 0, 0, 8)
    self.Breakdown.Left = LedgerColumn(self.Breakdown, ledger.a, false, ledger.o)
    self.Breakdown.Right = LedgerColumn(self.Breakdown, ledger.b, true)
    self.Breakdown.Height = math.max(self.Breakdown.Left.Height, self.Breakdown.Right.Height)
    self.Breakdown.PerformLayout = function(pnl, w, h)
      local half = math.floor((w - 8) / 2)
      pnl.Left:SetPos(0, 0)
      pnl.Left:SetSize(half, h)
      pnl.Right:SetPos(w - half, 0)
      pnl.Right:SetSize(half, h)
    end
  end

  if (!XeninDS.Config:get("respawn_ui_enabled") or XeninDS.Config:get("respawn_timer_enabled")) then return end

  self.Respawn = self.Container:Add("DPanel")
  self.Respawn:Dock(BOTTOM)
  self.Respawn.Parse = function(pnl)
    local g, w, e = "<color=182, 182, 182>", "<color=255,255,255>", "</color>"
    local seconds = math.Round(self.End - CurTime())
    if (seconds == 0) then
      local key = i18n:get("card.respawn.skip.key", nil, "SPACE")
      local skip = i18n:get("card.respawn.skip.msg", {
      key = tostring(e) .. tostring(w) .. tostring(key) .. tostring(e) .. tostring(g)
      }, "Press :key: to respawn")

      pnl.Parsed = markup.Parse("<font=XeninDS.Deathscreen.Respawn>" .. tostring(g) .. tostring(skip) .. tostring(e) .. "</font>")

      return
    end

    local secondType = seconds != 1 and "plural" or "singular"
    local secondsStr = i18n:get("card.respawn." .. tostring(secondType), nil, "second(s)")
    local str = i18n:get("card.respawn.msg", {
    time = tostring(e) .. tostring(w) .. tostring(seconds) .. " " .. tostring(secondsStr) .. tostring(e)
    }, "Respawning in :time:")
    pnl.Parsed = markup.Parse("<font=XeninDS.Deathscreen.Respawn>" .. tostring(g) .. tostring(str) .. tostring(e) .. "</font>")
  end
  if (data.respawnTime > 0) then
    self.Respawn:AddTimer("Deathscreen.Parse", 1, data.respawnTime, function(self)
      self:Parse()
    end)
  end
  self.Respawn:Parse()
  self.Respawn.Paint = function(pnl, w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)

    local barHeight = 6
    XeninUI:DrawRoundedBoxEx(6, 0, h - barHeight, w, barHeight, XeninUI.Theme.Background, false, false, true, true)
    local frac = math.TimeFraction(self.Start, self.End, CurTime())
    local width = frac * w
    if (data.respawnTime <= 0) then
      width = w
    end
    local aX, aY = pnl:LocalToScreen()
    render.SetScissorRect(aX, aY, aX + width, aY + h, true)
    XeninUI:DrawRoundedBoxEx(6, 0, h - barHeight, w, barHeight, XeninUI.Theme.Green, false, false, true, true)
    render.SetScissorRect(0, 0, ScrW(), ScrH(), false)

    pnl.Parsed:Draw(w / 2, h / 2 - barHeight / 2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
  end
end

function PANEL:PaintOver(w, h)
  surface.SetDrawColor(0, 0, 0, self.BlackAlpha)
  surface.DrawRect(0, 0, w, h)
end

function PANEL:PerformLayout(w, h)
  self.Container:SetWide(517)

  self.Message:SetTall(24)
  self.Card:SetTall(129)
  if IsValid(self.Damage) then
    self.Damage:SetTall(32)
  end
  if IsValid(self.Breakdown) then
    self.Breakdown:SetTall(self.Breakdown.Height)
  end
  if IsValid(self.Respawn) then
    self.Respawn:SetTall(32)
  end

  local height = 0
  for i, v in ipairs(self.Container:GetChildren()) do
    height = height + v:GetTall()
    local l, t, r, b = v:GetDockMargin()

    height = height + (t + b)
  end

  local pos = XeninDS.Config:get("card_position", "bottom")
  local margin = XeninDS.Config:get("card_margin", 32)

  self.Container:SetTall(height)
  self.Container:CenterHorizontal()
  if (pos == "top") then
    self.Container:AlignTop(margin)
  elseif (pos == "middle") then
    self.Container:CenterVertical()
  else
    self.Container:AlignBottom(margin)
  end
end

vgui.Register("XeninDS.Frame", PANEL)

function XeninDS:Deathscreen(tbl)
  if (!tbl) then return end
  if IsValid(XeninDS.Frame) then
    XeninDS.Frame:Remove()
  end

  vgui.Create("XeninDS.Frame"):SetData(tbl)
end

