-- oink.industries
-- lua source: addons/mutiny/lua/entities/pvault_door/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local math_Round = math.Round
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText

function ENT:Initialize()
	self.room = ClientsideModel("models/freeman/vault/vault_interior.mdl", RENDERGROUP_OPAQUE)
	self.room:SetPos(EntGetPos(self)+(self.room:GetUp()*-42.5))
	self.room:SetAngles(EntGetAngles(self))

	self.room:SetNoDraw(true)
	for i=0, self:GetMoneybags() do
		self.room:SetBodygroup(i, 1)
	end

	perfectVault.Walls[self:EntIndex()] = self
end
function ENT:PostData()
end

function ENT:Think()
	if not IsValid(self.room) then return end
	self.room:SetPos(EntGetPos(self)+(self.room:GetUp()*-42.5))
	self.room:SetAngles(EntGetAngles(self))
end

function ENT:OnRemove()
	if IsValid(self.room) then self.room:Remove() end
	perfectVault.Walls[self:EntIndex()] = nil
end

local stencilcolor = Color(255,255,255,1)
function ENT:Draw()
	self:DrawModel()
	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer())) > 250000 then return end

	if (not self.data) and (not perfectVault.Cooldown.Check(self:EntIndex(), 5)) then
		perfectVault.Core.RequestConfigData(self)
		return
	end

	if not self.data then return end

	local Pos = EntGetPos(self)
	local Ang = EntGetAngles(self)

	Ang:RotateAroundAxis(Ang:Up(), 90+30)
	Ang:RotateAroundAxis(Ang:Forward(), 90)
	local centerx, centery = -300, -300

	cam.Start3D2D(Pos + Ang:Up()*-11 + Ang:Forward()*-40, Ang, 0.07)
		draw.RoundedBox(0, centerx-300, centery, 600, 470, Color(0, 0, 0, 215))
		draw.RoundedBox(0, centerx-300, centery, 600, 20, Color(0, 0, 0, 215))
		draw.SimpleText(string.upper(perfectVault.Translation.Vault.Title), "_pvault120", centerx, centery+5, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(perfectVault.Icons[1].mat)
		surface.DrawTexturedRect(centerx-290, centery+105, 50, 50)
		draw.SimpleText(string.format(perfectVault.Translation.Vault.Bags..": %s/%s", self:GetMoneybags(), self.data.general.bagCount), "_pvault70", centerx-225, centery+95, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(perfectVault.Icons[2].mat)
		surface.DrawTexturedRect(centerx-290, centery+175, 50, 50)
		if self:GetLocked() then
			draw.SimpleText(string.format(perfectVault.Translation.Vault.Locked..": %s", perfectVault.Translation.Vault.LockedYes), "_pvault70", centerx-225, centery+165, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		else
			draw.SimpleText(string.format(perfectVault.Translation.Vault.Locked..": %s", perfectVault.Translation.Vault.LockedNo), "_pvault70", centerx-225, centery+165, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(perfectVault.Icons[4].mat)
		surface.DrawTexturedRect(centerx-290, centery+245, 50, 50)
		if self:GetAlarm() then
			draw.SimpleText(string.format(perfectVault.Translation.Vault.Alarm..": %s", perfectVault.Translation.Vault.AlarmOn), "_pvault70", centerx-225, centery+235, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		else
			draw.SimpleText(string.format(perfectVault.Translation.Vault.Alarm..": %s", perfectVault.Translation.Vault.AlarmOff), "_pvault70", centerx-225, centery+235, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		local panelX, panelY = centerx-280, centery+325
		local panelW, panelH = 560, 130

		draw.RoundedBox(12, panelX, panelY, panelW, panelH, Color(22, 22, 22, 240))

		local total = (UnifiedVault and UnifiedVault.GetBank and UnifiedVault.GetBank()) or 0
		local totalStr = (DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(total)) or ("$" .. total)
		draw.SimpleText("VAULT TOTAL", "_pvault40", panelX + panelW/2, panelY + 26, Color(170, 170, 175), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		draw.SimpleText(totalStr, "_pvault70", panelX + panelW/2, panelY + 80, Color(255, 215, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End3D2D()

	local Ang = EntGetAngles(self)
	Ang:RotateAroundAxis(Ang:Forward(), 90)
	Ang:RotateAroundAxis(Ang:Right(), -90)
	Ang:RotateAroundAxis(Ang:Forward(), 13)

	local centerx, centery = 0, -765

	cam.Start3D2D(Pos, Ang, 0.07)
		if self:GetCooldownEnd() > CurTime() then
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 100, Color(0, 0, 0, 200))
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 20, Color(0, 0, 0))
			draw.SimpleText(string.format(perfectVault.Translation.Vault.CooldownEnds, math.Round(self:GetCooldownEnd()- CurTime())), "_pvault70", centerx+25, centery+110, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif self:GetOpenTimeLeft() > CurTime() then
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 100, Color(0, 0, 0, 200))
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 20, Color(0, 0, 0))
			draw.SimpleText(string.format(perfectVault.Translation.Vault.VaultCloseTimer, math.Round(self:GetOpenTimeLeft()- CurTime())), "_pvault70", centerx+25, centery+110, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif self:GetAlarm() then
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 100, Color(0, 0, 0, 200))
			draw.RoundedBox(0, centerx-470, centery+50, 1000, 20, Color(0, 0, 0))
			draw.SimpleText(perfectVault.Translation.Vault.VaultAlarmActive, "_pvault70", centerx+25, centery+110, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	cam.End3D2D()
end
