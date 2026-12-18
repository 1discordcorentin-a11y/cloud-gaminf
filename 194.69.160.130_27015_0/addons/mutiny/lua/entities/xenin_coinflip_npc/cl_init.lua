-- oink.industries
-- lua source: addons/mutiny/lua/entities/xenin_coinflip_npc/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
  hook.Add("PreDrawEffects", self, function(self)
    local ply = LocalPlayer()
    local pos = EntGetPos(self)
    local eyePos = EntGetPos(ply)
    local dist = pos:Distance(eyePos)
    local alpha = math.Clamp(2500 - dist * 2.7, 0, 255)

    if (alpha <= 0) then return end

	if (not (istable(XeninUI) and isfunction(XeninUI.DrawNPCOverhead))) then
		UnifiedNPCOverhead.DrawOverhead(self, Coinflip.Config.NPCTitle or "Coinflip", MutinyNPCIcons.Get("npc_coinflip"))
		return
	end

    local angle = EntGetAngles(self)
    local eyeAngle = EntEyeAngles(ply)

    angle:RotateAroundAxis(angle:Forward(), 90)
    angle:RotateAroundAxis(angle:Right(), - 90)

    cam.Start3D2D(pos + self:GetUp() * 95, Angle(0, eyeAngle.y - 90, 90), 0.04)
      XeninUI:DrawNPCOverhead(self, {
        alpha = alpha,
        text = Coinflip.Config.NPCTitle,
        icon = MutinyNPCIcons.Get("npc_coinflip"),
        sin = true,
        xOffset = 0,
        textOffset = 0,
        iconMargin = 0,
        color = Coinflip.Config.NPCOutlineColor
      })
    cam.End3D2D()
  end)
end

function ENT:Draw(flags)
  self:DrawModel(flags)
end
