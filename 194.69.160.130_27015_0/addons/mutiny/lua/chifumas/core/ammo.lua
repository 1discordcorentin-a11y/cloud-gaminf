-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/ammo.lua
local function BuildAmmoHud()

  for _, id in ipairs({ "chifumas.ammo", "chifumas.weaponselector" }) do
    local bound = MutinyHUD.ManualPanels and MutinyHUD.ManualPanels[id]
    local old = bound and bound.panel
    if IsValid(old) then
      local parent = old:GetParent()
      if IsValid(parent) and parent ~= vgui.GetWorldPanel() then
        parent:Remove()
      else
        old:Remove()
      end
    end
  end

  local function AmmoGetTextSize(txt, font)
    surface.SetFont(font)
    local x, y = surface.GetTextSize(txt)
    return { w = x, h = y }
  end

  local function ShadowText(text, font, x, y, col, xAlign, yAlign, amt)
    text = tostring(text)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local dx = xAlign == TEXT_ALIGN_RIGHT and tw or xAlign == TEXT_ALIGN_CENTER and tw / 2 or 0
    local dy = yAlign == TEXT_ALIGN_BOTTOM and th or yAlign == TEXT_ALIGN_CENTER and th / 2 or 0
    for i = 1, amt do
      surface.SetTextPos(math.ceil(x + i - dx), math.ceil(y + i - dy))
      surface.SetTextColor(0, 0, 0, math.min(i * 200, 255))
      surface.DrawText(text)
    end
    surface.SetTextPos(math.ceil(x - dx), math.ceil(y - dy))
    if col then
      surface.SetTextColor(col.r, col.g, col.b, col.a)
    else
      surface.SetTextColor(255, 255, 255, 255)
    end
    surface.DrawText(text)
  end

  local selColour = Color(36, 36, 36, 200)
  local sellEColor = Color(40, 40, 40)

  local clr = {}
  clr.ammo = {
    bg = Color(0,0,55,200),
    normal = Color(255, 255, 255),
    medium = Color(255, 121, 0),
    low    = Color(252, 56, 79),
    text   = Color(255,255,255),
  }
  clr.main = {
    bg         = Color(39, 42, 49,220),
    accent     = Color(252, 56, 79),
    health     = Color(255, 210, 210),
    armor      = Color(210, 210, 255),
    hunger     = Color(255, 255, 210),
    text       = Color(235,235,255),
    text_gray  = Color(190,190,200),
    money_text = Color(180, 255, 230),
  }
  clr.default = {
    white = Color(255,255,255),
    black = Color(0,0,0),
  }

  local gradient_material = Material("gui/gradient_up")

  local function Wash(x, y, w, h)
    surface.SetMaterial(gradient_material)
    surface.DrawTexturedRectUV(math.Round(x), math.Round(y), math.Round(w), math.Round(h), 0, 0.004, 1, 0.996)
  end

  local ply = LocalPlayer()
  local hudPanel = vgui.Create("DPanel")
  hudPanel:SetSize(ScrW(), ScrH())
  hudPanel:SetPos(0, 0)
  hudPanel:SetPaintBackground(false)
  hudPanel:SetMouseInputEnabled(false)
  hudPanel:SetKeyboardInputEnabled(false)

  local right_bot = vgui.Create("EditablePanel", hudPanel)
  right_bot:SetSize(ScrW() * 0.5, ScrH() * 0.5)
  right_bot:SetPos(ScrW() * 0.5, ScrH() * 0.5)
  right_bot:SetMouseInputEnabled(false)

  local bars_maxw = right_bot:GetWide() * 0.6
  local bar_spacing = 3
  local old_ammo = 0
  local old_weapon
  local font_ss, fontBig, fontName, fontSmall, fontTiny, fontSecond

  local EJECT_TIME, FILL_TIME, KICK_TIME = 0.34, 0.12, 0.16
  local ejects = {}
  for i = 1, 8 do ejects[i] = { t0 = -10, index = 0 } end
  local ejectHead = 0
  local fillFrom, fillT0, fillStep = 0, -10, 0
  local kickT0 = -10
  local ammoInk = Color(255, 255, 255)
  local ammoInkPrimed = false

  local function OutQuart(t)
    t = 1 - t
    return 1 - t * t * t * t
  end

  local function Progress(now, t0, d)
    local p = (now - t0) / d
    if p <= 0 then return 0 end
    if p >= 1 then return 1 end
    return p
  end

  local function draw_gun_hud(w, h)
    if ply:InVehicle() then
      if ply.GetAllowWeaponsInVehicle and not ply:GetAllowWeaponsInVehicle() then
        return
      end
    end

    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) then return end

    local ammo1 = weapon:Clip1()
    local no_clip = false
    local secondary_is_primary = false

    if not ammo1 or ammo1 < 0 then
      ammo1 = ply:GetAmmoCount(weapon:GetPrimaryAmmoType())
      if not ammo1 or (ammo1 < 0 and weapon:HasAmmo()) then
        return
      end
      no_clip = true
    end

    local max1 = weapon:GetMaxClip1()
    if no_clip then
      max1 = ammo1
      ammo1 = max1
    end
    if secondary_is_primary then
      max1 = 1
    end
    if max1 == 0 then return end

    local ammocount1 = ply:GetAmmoCount(weapon:GetPrimaryAmmoType())
    local ratio = (max1 == 0) and 1 or (ammo1 / max1)

    local target_clr = clr.ammo.normal
    if ratio <= 0.5 and ratio > 0.18 then
      target_clr = clr.ammo.medium
    elseif ratio <= 0.18 then
      target_clr = clr.ammo.low
    end

    local now = RealTime()

    if ammoInkPrimed then
      local k = 1 - math.exp(-12 * FrameTime())
      ammoInk.r = ammoInk.r + (target_clr.r - ammoInk.r) * k
      ammoInk.g = ammoInk.g + (target_clr.g - ammoInk.g) * k
      ammoInk.b = ammoInk.b + (target_clr.b - ammoInk.b) * k
    else
      ammoInk.r, ammoInk.g, ammoInk.b = target_clr.r, target_clr.g, target_clr.b
      ammoInkPrimed = true
    end
    local ammo_clr = ammoInk

    if weapon ~= old_weapon then
      old_weapon = weapon
      fillFrom, fillT0 = 0, now
      fillStep = math.min(0.018, 0.22 / math.max(1, math.min(ammo1, max1)))
    elseif ammo1 < old_ammo then
      for i = ammo1 + 1, math.min(old_ammo, max1, ammo1 + 8) do
        ejectHead = ejectHead % #ejects + 1
        ejects[ejectHead].t0 = now
        ejects[ejectHead].index = i
      end
      kickT0 = now
      if fillFrom > ammo1 then fillFrom = ammo1 end
    elseif ammo1 > old_ammo then
      fillFrom, fillT0 = old_ammo, now
      fillStep = math.min(0.018, 0.22 / math.max(1, ammo1 - old_ammo))
    end
    old_ammo = ammo1

    local ss = (ScrH() / 1080) * (right_bot.MutinyScale or 1)
    if ss ~= font_ss then
      font_ss = ss
      fontBig = "JobCreator:" .. math.Clamp(math.Round(36 * ss), 6, 100)
      fontName = "JobCreator:" .. math.Clamp(math.Round(24 * ss), 6, 100)
      fontSmall = "JobCreator:" .. math.Clamp(math.Round(20 * ss), 6, 100)
      fontTiny = "JobCreator:" .. math.Clamp(math.Round(16 * ss), 6, 100)
      fontSecond = "JobCreator:" .. math.Clamp(math.Round(30 * ss), 6, 100)
    end
    local shadow = math.max(math.Round(1 * ss), 1)

    local margin = math.Round(20 * ss)
    local baseline = math.Round(25 * ss)
    local barH = math.max(math.Round(5 * ss), 1)
    local spacing = math.max(math.Round(bar_spacing * ss), 1)

    local weap_name = weapon:GetPrintName() or weapon.PrintName or "..."
    local weapColor = clr.ammo.text
    if playerHUDRarity and playerHUDRarity[weapon:GetClass()] then
      weap_name = playerHUDRarity[weapon:GetClass()].rarity .. " " .. weap_name
      weapColor = playerHUDRarity[weapon:GetClass()].color
    end
    local crystalKey = BRICKS_SERVER_GetActiveCrystal and BRS_CRYSTALS and BRICKS_SERVER_GetActiveCrystal(weapon:GetClass()) or nil
    local crystalPrefix = crystalKey and BRS_CRYSTALS.GetPrefix(crystalKey) or ""
    if crystalPrefix ~= "" then
      weap_name = string.Replace(weap_name, crystalPrefix .. " ", "")
    end
    local nameSize = AmmoGetTextSize((crystalPrefix ~= "" and crystalPrefix .. " " or "") .. weap_name, fontName)

    local crystalIcon = crystalKey and BRS_CRYSTALS.GetArt(crystalKey) or nil
    local iconSize = crystalIcon and math.Round(nameSize.h * 1.15) or 0
    local iconGap = crystalIcon and math.Round(6 * ss) or 0
    nameSize.w = nameSize.w + iconSize + iconGap

    local defaultBarW = math.ceil((w * 0.35) / math.max(max1, 1))
    local barw = defaultBarW
    local totalBarWidth = (barw + spacing) * max1
    local nameMargin = math.Round(50 * ss)

    if totalBarWidth < (nameSize.w + nameMargin) then
      totalBarWidth = nameSize.w + nameMargin
      barw = (totalBarWidth / max1) - spacing
      if barw < 1 then barw = 1 end
    end

    if totalBarWidth > bars_maxw then
      totalBarWidth = bars_maxw
      barw = (bars_maxw / max1) - spacing
      if barw < 1 then barw = 1 end
    end

    local barY = h - margin
    local lift = math.Round(2 * ss)

    surface.SetDrawColor(0, 0, 0, 255)
    for i = 1, max1 do
      surface.DrawRect(w - margin - (barw + spacing) * i, barY, barw, barH)
    end

    local shown = math.min(ammo1, max1)
    local drop = math.Round(5 * ss)
    surface.SetDrawColor(ammo_clr.r, ammo_clr.g, ammo_clr.b, 255)
    for i = 1, shown do
      local bx = w - margin - (barw + spacing) * i - lift
      if i <= fillFrom then
        surface.DrawRect(bx, barY - lift, barw, barH)
      else
        local p = Progress(now, fillT0 + (i - fillFrom - 1) * fillStep, FILL_TIME)
        if p > 0 then
          surface.SetDrawColor(ammo_clr.r, ammo_clr.g, ammo_clr.b, 255 * p)
          surface.DrawRect(bx, barY - lift - math.Round((1 - OutQuart(p)) * drop), barw, barH)
          surface.SetDrawColor(ammo_clr.r, ammo_clr.g, ammo_clr.b, 255)
        end
      end
    end
    if shown > fillFrom and now > fillT0 + (shown - fillFrom - 1) * fillStep + FILL_TIME then
      fillFrom = shown
    end

    local untextured = false
    for i = 1, #ejects do
      local e = ejects[i]
      local p = (now - e.t0) / EJECT_TIME
      if p >= 0 and p < 1 and e.index <= max1 then
        if not untextured then
          draw.NoTexture()
          untextured = true
        end
        local ex = w - margin - (barw + spacing) * e.index + barw * 0.5 - margin * 1.3 * OutQuart(p)
        local ey = barY + barH * 0.5 + (p * p * 26 - p * 10) * ss
        surface.SetDrawColor(ammo_clr.r, ammo_clr.g, ammo_clr.b, 255 * (1 - p * p))
        surface.DrawTexturedRectRotated(ex, ey, barw, barH, p * 160)
      end
    end

    local kick = (1 - OutQuart(Progress(now, kickT0, KICK_TIME))) * 3 * ss

    if no_clip or secondary_is_primary then
      ShadowText(
        ammocount1,
        fontBig,
        w - math.Round(24 * ss),
        h - baseline,
        ammo_clr,
        TEXT_ALIGN_RIGHT,
        TEXT_ALIGN_BOTTOM,
        shadow
      )
    else
      local slashSize = AmmoGetTextSize("/" .. ammocount1, fontSmall)
      ShadowText(
        ammo1,
        fontBig,
        w - slashSize.w - margin,
        h - baseline - kick,
        ammo_clr,
        TEXT_ALIGN_RIGHT,
        TEXT_ALIGN_BOTTOM,
        shadow
      )
      ShadowText(
        "/" .. ammocount1,
        fontSmall,
        w - margin,
        h - baseline,
        (ammocount1 < 1) and clr.ammo.low or clr.ammo.text,
        TEXT_ALIGN_RIGHT,
        TEXT_ALIGN_BOTTOM,
        shadow
      )
    end

    local nameX = w - math.Round(22 * ss) - totalBarWidth
    if crystalIcon then
      surface.SetMaterial(crystalIcon)
      surface.SetDrawColor(0, 0, 0, 160)
      surface.DrawTexturedRect(nameX + shadow, h - baseline - iconSize + shadow + math.Round(2 * ss), iconSize, iconSize)
      surface.SetDrawColor(255, 255, 255, 255)
      surface.DrawTexturedRect(nameX, h - baseline - iconSize + math.Round(2 * ss), iconSize, iconSize)
      nameX = nameX + iconSize + iconGap
    end

    if crystalPrefix ~= "" then
      ShadowText(
        crystalPrefix,
        fontName,
        nameX,
        h - baseline,
        BRS_CRYSTALS.GetTint(crystalKey),
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_BOTTOM,
        shadow * 2
      )
      nameX = nameX + AmmoGetTextSize(crystalPrefix .. " ", fontName).w
    end

    ShadowText(
      weap_name,
      fontName,
      nameX,
      h - baseline,
      weapColor,
      TEXT_ALIGN_LEFT,
      TEXT_ALIGN_BOTTOM,
      shadow * 2
    )

    local ammotype2 = weapon:GetSecondaryAmmoType()
    if ammotype2 >= 0 then
      local ammo2 = ply:GetAmmoCount(ammotype2)
      if ammo2 and ammo2 >= 0 then
        ShadowText(
          "[Secondary]",
          fontTiny,
          w - math.Round(50 * ss),
          h - math.Round(5 * ss),
          clr.ammo.text,
          TEXT_ALIGN_RIGHT,
          TEXT_ALIGN_BOTTOM,
          shadow
        )
        ShadowText(
          ammo2,
          fontSecond,
          w - math.Round(100 * ss),
          h - math.Round(35 * ss),
          clr.ammo.text,
          TEXT_ALIGN_CENTER,
          TEXT_ALIGN_BOTTOM,
          shadow
        )
      end
    end
  end

  function right_bot:Paint(w, h)
    draw_gun_hud(w, h)
  end

  MutinyHUD.BindManual("chifumas.ammo", right_bot, function(w, h)
    local ss = MutinyHUD.DesignScale() * (right_bot.MutinyScale or 1)
    return w - 440 * ss, h - 130 * ss
  end, true)

  local weapon_chache = {}
  local slots_count = 0
  local next_time = 0
  local change_breakout_time = 0
  local selected_weapon = nil
  local selected_slot = nil
  local selected_slot_pos = nil
  local cycled = true
  local show_time = 1.5

  local function gm_GetWeaponSlot(weapon)
    return ((IsValid(weapon) and weapon.GetSlot and weapon:GetSlot()) or 3) + 1
  end

  local function gm_GetWeaponSlotPos(weapon)
    return ((IsValid(weapon) and weapon.GetSlotPos and weapon:GetSlotPos()) or 100) + 1
  end

  function SelTextSize(txt, font)
    surface.SetFont(font)
    return surface.GetTextSize(txt)
  end

  local function SelTextCut(text, font, maxw, add_symbol)
    if not text then return end
    add_symbol = add_symbol or ""
    local textw, texth = SelTextSize(text, font)
    if textw <= maxw then return text end
    local len = string.len(text)
    local to_cut = math.Clamp(math.ceil((textw - maxw) / (textw / len)), 0, len)
    return string.sub(text, 1, len - to_cut) .. add_symbol
  end

  local function SlotCrystal(item)
    if not (BRICKS_SERVER_GetActiveCrystal and BRS_CRYSTALS and BRS_CRYSTALS.DrawArtCropped) then return nil end
    local key = BRICKS_SERVER_GetActiveCrystal(item:GetClass())
    if key and BRS_CRYSTALS.GetType(key) then return key end
    return nil
  end

  local function DrawSlotName(name, crystal, font, x, y, maxw, color, alignY)
    if crystal then
      local prefix = BRS_CRYSTALS.GetPrefix(crystal)
      name = string.Replace(name, prefix .. " ", "")
      surface.SetFont(font)
      local pw, th = surface.GetTextSize(prefix .. " ")
      local markW = BRS_CRYSTALS.MarkWidth(th)
      BRS_CRYSTALS.DrawArtCropped(crystal, x, alignY == TEXT_ALIGN_CENTER and y - th * 0.5 or y, markW, th)
      x = x + markW + 4
      draw.SimpleText(prefix, font, x, y, BRS_CRYSTALS.GetTint(crystal), TEXT_ALIGN_LEFT, alignY)
      x = x + pw
      maxw = maxw - markW - 4 - pw
    end
    draw.SimpleText(SelTextCut(name, font, math.max(maxw, 10), "..."), font, x, y, color, TEXT_ALIGN_LEFT, alignY)
  end

  local function internal_GetWeaponsSlotPos(weapon)
    if table.IsEmpty(weapon_chache) then return 0 end
    local slot = gm_GetWeaponSlot(weapon)
    if not weapon_chache[slot] then return end
    for k,v in pairs(weapon_chache[slot]) do
      if v == weapon then
        return k
      end
    end
  end

  local function internal_WeaponSort(a,b)
    return gm_GetWeaponSlotPos(a) < gm_GetWeaponSlotPos(b)
  end

  local function InvalidateWeapons()
    local weps = ply:GetWeapons()
    if not istable(weps) then return end
    if #weps <= 1 then return end
    table.Empty(weapon_chache)
    slots_count = 0
    for k,weapon in ipairs(weps) do
      local slot = gm_GetWeaponSlot(weapon)
      if not weapon_chache[slot] then
        weapon_chache[slot] = {}
        slots_count = slots_count + 1
      end
      table.insert(weapon_chache[slot], weapon)
      table.sort(weapon_chache[slot], internal_WeaponSort)
    end
  end

  local function internal_GetCycledSlot(slot,gain)
    local n = 1
    local table_keys = {}
    local current_slot = 1
    for k,_ in pairs(weapon_chache) do
      table_keys[n] = k
      if k == slot then current_slot = n end
      n = n + 1
    end
    local gained_slot = current_slot + gain
    if gained_slot < 1 then
      gained_slot = #table_keys
    elseif gained_slot > #table_keys then
      gained_slot = 1
    end
    return table_keys[gained_slot]
  end

  local function CycleWeapons(weapon, gain, disable_invalidate, slot_cycled, tab_cycled)
    if not disable_invalidate then InvalidateWeapons() end
    local ct = CurTime()
    local next_pos = (internal_GetWeaponsSlotPos(weapon) or 1) + gain
    local slot = gm_GetWeaponSlot(weapon) or 1
    if not weapon_chache[slot] then weapon_chache[slot] = {} end

    if slot_cycled then
      if next_pos > #weapon_chache[slot] then
        if tab_cycled then slot = internal_GetCycledSlot(slot, 1) end
        next_pos = 1
      elseif next_pos < 1 then
        if tab_cycled then slot = internal_GetCycledSlot(slot, -1) end
        next_pos = #weapon_chache[slot]
      end
    end

    local weap = weapon_chache[slot][next_pos]
    if not IsValid(weap) then return end

    selected_weapon = weap
    selected_slot = slot
    selected_slot_pos = next_pos
    next_time = ct + show_time
    surface.PlaySound("ambient/water/rain_drip1.wav")
  end

  local function OnKeybind(ply, bind, pressed)
    if not pressed then return end
    if not ply:Alive() then return end
    if #(ply:GetWeapons() or {}) <= 1 then return end
    if ply:InVehicle() then
      if ply.GetAllowWeaponsInVehicle and not ply:GetAllowWeaponsInVehicle() then
        return
      end
    end

    if next_time < CurTime() and (input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT)) then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then wep = ply:GetWeapon("keys") end
    if IsValid(selected_weapon) and wep.SWBWeapon and wep.dt and wep.dt.State == SWB_AIMING and wep.AdjustableZoom then return end
    if IsValid(selected_weapon) then
      wep = selected_weapon
    end

    if bind == "invnext" then
      CycleWeapons(wep, 1, false, true, cycled)
    elseif bind == "invprev" then
      CycleWeapons(wep, -1, false, true, cycled)
    elseif bind == "lastinv" then
      if not IsValid(ply) or not IsValid(ply:GetPreviousWeapon()) then return end
      input.SelectWeapon(ply:GetPreviousWeapon())
    elseif string.sub(bind, 1, 4) == "slot" then
      local slot = tonumber(string.sub(bind, -1))
      local current_slot = gm_GetWeaponSlot(wep)
      InvalidateWeapons()
      if not weapon_chache[slot] then
        next_time = CurTime() + show_time
        return
      end
      if current_slot ~= slot then
        CycleWeapons(weapon_chache[slot][1], 0, true)
      else
        if next_time < CurTime() then
          CycleWeapons(weapon_chache[slot][1], 0, true)
        else
          CycleWeapons(wep, 1, true, true)
        end
      end
    elseif bind == "+attack" then
      if IsValid(selected_weapon) then
        input.SelectWeapon(selected_weapon)
        next_time = 0
        return true
      end
    end
  end

  if IsValid(hudPanel.selector) then
    hudPanel.selector:Remove()
  end

  local hudPanel = vgui.Create("DPanel")
  hudPanel:SetSize(ScrW(), ScrH())
  hudPanel:SetZPos(32767)
  hudPanel:SetPaintBackground(false)
  hudPanel:SetMouseInputEnabled(false)
  hudPanel:SetKeyboardInputEnabled(false)

  local panel = hudPanel:Add("DPanel")
  panel:SetSize(hudPanel:GetWide(), hudPanel:GetTall())
  panel:SetZPos(10)
  panel:NoClipping(true)
  panel:SetMouseInputEnabled(false)
  hudPanel.selector = panel

  MutinyHUD.BindManual("chifumas.weaponselector", panel, function(w, h)
    local ss = MutinyHUD.DesignScale()
    return w * 0.5 - 672 * ss, 15 * ss
  end)

  local max_count = 6
  local scw_ratio = 0.7
  local offset_x = (panel:GetWide() - panel:GetWide() * scw_ratio) * 0.5
  local offset_y = 15
  local tab_height = 30
  local opened_tab_height = tab_height * 2
  local lerp_posx = 0
  local lerp_posy = 0

  local blur = Material("pp/blurscreen")
  local function DrawBlur(x, y, w, h, amount)
    amount = amount or 3

    local px, py = panel:LocalToScreen(0, 0)
    local _, _, scale = MutinyHUD.Origin("chifumas.weaponselector")
    if not scale or scale <= 0 then scale = 1 end

    local quadX, quadY = -px / scale, -py / scale
    local quadW, quadH = ScrW() / scale, ScrH() / scale
    local sx, sy = px + x * scale, py + y * scale
    local sw, sh = w * scale, h * scale

    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blur)

    for i = 1, amount do
      blur:SetFloat("$blur", (i / amount) * 3)
      blur:Recompute()
      render.UpdateScreenEffectTexture()

      render.SetScissorRect(sx, sy, sx + sw, sy + sh, true)
      surface.DrawTexturedRect(quadX, quadY, quadW, quadH)
      render.SetScissorRect(0, 0, 0, 0, false)
    end
  end

  function panel:Paint(w, h)
    if not ply:Alive() then return end
    if next_time >= CurTime() then
      for tab_id = 1, max_count do
        local tab_width = (panel:GetWide() * scw_ratio) / max_count
        local tab = weapon_chache[tab_id]
        local posx = offset_x + (tab_width + 5) * (tab_id - 1)

        if tab then
          local current_tab_height = offset_y - 5
          for slot_pos, item in ipairs(tab) do
            if not IsValid(item) then continue end

            local name = item:GetPrintName() or item.PrintName or "..."
            local color = clr.main.text
            local rarityColor = nil
            local crystal = SlotCrystal(item)

            if playerHUDRarity and playerHUDRarity[item:GetClass()] then
              name = playerHUDRarity[item:GetClass()].rarity .. " " .. name
              color = playerHUDRarity[item:GetClass()].color
              rarityColor = playerHUDRarity[item:GetClass()].color
            end

            local posy = current_tab_height + 5
            if selected_slot_pos == slot_pos and selected_slot == tab_id then
              local k = 1 - math.exp(-22 * FrameTime())
              lerp_posx = Lerp(k, lerp_posx, posx)
              lerp_posy = Lerp(k, lerp_posy, posy)

              DrawBlur(lerp_posx, lerp_posy, tab_width, opened_tab_height)

              if rarityColor then
                surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, rarityColor.a * 0.3)
                Wash(lerp_posx, lerp_posy, tab_width, opened_tab_height)
              end

              draw.RoundedBox(0, lerp_posx, lerp_posy, tab_width, opened_tab_height, sellEColor)

              if rarityColor then
                draw.RoundedBox(0, lerp_posx, lerp_posy + opened_tab_height - 2, tab_width, 2, rarityColor)
              end

              DrawSlotName(name or "", crystal, "JobCreator:20", lerp_posx + 20, lerp_posy + 20, tab_width - 40, color, TEXT_ALIGN_TOP)
              current_tab_height = current_tab_height + opened_tab_height + 5
            else
              DrawBlur(posx, posy, tab_width, tab_height)

              if rarityColor then
                surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, rarityColor.a * 0.2)
                Wash(posx, posy, tab_width, tab_height)
              end

              draw.RoundedBox(0, posx, posy, tab_width, tab_height, selColour)

              if rarityColor then
                draw.RoundedBox(0, posx, posy + tab_height - 2, tab_width, 2, rarityColor)
              end

              DrawSlotName(name or "", crystal, "JobCreator:18", posx + 30, posy + tab_height * 0.5, tab_width - 40, color, TEXT_ALIGN_CENTER)
              current_tab_height = current_tab_height + tab_height + 5
            end
          end
        end

        XeninUI:DrawShadowText(
          tab_id,
          "JobCreator:20",
          posx + 5,
          offset_y + 26,
          clr.main.text,
          TEXT_ALIGN_LEFT,
          TEXT_ALIGN_BOTTOM,
          1,
          200
        )
      end
    else
      if selected_weapon ~= nil then
        selected_weapon = nil
        selected_slot = nil
        selected_slot_pos = nil
      end
    end
  end

  hook.Add("PlayerBindPress", "SelectorBind", OnKeybind)
  hook.Add("HUDShouldDraw", "DisableDefaultSelector", function(name)
    if name == "CHudWeaponSelection" then return false end
  end)

end

hook.Add("InitPostEntity", "Chifumas_DrawAmmo", BuildAmmoHud)

if IsValid(LocalPlayer()) and MutinyHUD and MutinyHUD.ManualPanels and MutinyHUD.ManualPanels["chifumas.ammo"] then
  BuildAmmoHud()
end

