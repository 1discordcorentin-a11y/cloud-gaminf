-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_screen.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function Eradication.PurgeNew()
  if IsValid(Eradication.Banner) then return Eradication.Banner end
  local col_red = Color(255,81,81)
  local localplayer = LocalPlayer
  local purgeNew = vgui.Create("DPanel")
  Eradication.Banner = purgeNew
  purgeNew:SetSize(ScrW()*0.28, 60)
  MutinyHUD.BannerSlot(purgeNew, 20)

  local red_flash = Color(255, 50, 50, 255)
  local col_bg = Color(39, 42, 49, 220)
  local mat_grad = Material("purgegrad/purgegradient.png", "smooth")

  function purgeNew:Paint(w,h)
      local ss = ScrH() / 1080
      local purgeFont = "JobCreator:" .. math.Round(25 * ss)

      red_flash.r = 255 * math.abs(math.sin(CurTime() * 2))

      surface.SetDrawColor(Eradication.Status == Eradication.States.ACTIVE and col_red or red_flash)
      surface.SetMaterial(mat_grad)
      surface.DrawTexturedRectRotated(w*0.5,h*0.5,h,w-1,90)

      draw.RoundedBox(0,0,0,w,h,col_bg)
      draw.RoundedBox(0,0,h-3,w,3,Eradication.Status == Eradication.States.ACTIVE and col_red or red_flash)

      surface.SetDrawColor(red_flash)
      surface.SetMaterial(Eradication.Materials.SKULL)
      surface.DrawTexturedRect(10, 8, 40, 40)
      surface.DrawTexturedRect(w - 50, 8, 40, 40)

      if Eradication.Status == Eradication.States.ACTIVE then
          local time = math.Round(Eradication.Purge_Length - math.abs(Eradication.Purge_Start - CurTime()))
          draw.SimpleText("Purge Active", purgeFont, w*0.5, h*0.25, col_red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
          draw.SimpleText(Eradication.SecondsToClock(time), purgeFont, w*0.5, h*0.68, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
      elseif Eradication.Status == Eradication.States.WAITING then
          local time = math.Round(Eradication.Wait_Length - math.abs(Eradication.Wait_Start - CurTime()))

          if Eradication.InitiatorName and Eradication.InitiatorName ~= "" then
              draw.SimpleText(Eradication.InitiatorName .. " started The Purge!", purgeFont, w*0.5, h*0.25, col_red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
          else
              draw.SimpleText("Initializing Purge", purgeFont, w*0.5, h*0.25, col_red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
          end

          draw.SimpleText(Eradication.SecondsToClock(time), purgeFont, w*0.5, h*0.68, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
      end

      if Eradication.Status == Eradication.States.IDLE then
          purgeNew:Remove()
      end
  end

  function purgeNew:Think()
      if Eradication.Status == Eradication.States.IDLE then
          self:Remove()
      end
  end

  return purgeNew
end
