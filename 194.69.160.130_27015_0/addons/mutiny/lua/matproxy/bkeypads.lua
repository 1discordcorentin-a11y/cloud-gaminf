-- oink.industries
-- lua source: addons/mutiny/lua/matproxy/bkeypads.lua
local IsValid = IsValid
local vec_black = Vector(0, 0, 0)
local screenColorVec = Vector()
local keycardColorVec = Vector()
local ledColorVec = Vector()

matproxy.Add({
	name = "KeycardColor",
	init = function(self, mat, values)
		self.ResultTo = values.resultvar
	end,
	bind = function(self, mat, ent)
		if IsValid(ent) and (ent.bKeypad or ent.bKeycard) then
			local col = ent.KeycardColor or (ent.GetKeycardColor and ent:GetKeycardColor())
			if col then
				keycardColorVec:SetUnpacked(col.r / 255, col.g / 255, col.b / 255)
				mat:SetVector(self.ResultTo, keycardColorVec)
			end
		end
	end
})

matproxy.Add({
	name = "LEDColor",
	init = function(self, mat, values)
		self.ResultTo = values.resultvar
	end,
	bind = function(self, mat, ent)
		if IsValid(ent) and ent.bKeypad then
			local col = ent.GetLEDColor and ent:GetLEDColor()
			if col then
				ledColorVec:SetUnpacked(col.r / 255, col.g / 255, col.b / 255)
				mat:SetVector(self.ResultTo, ledColorVec)
			else
				mat:SetVector(self.ResultTo, vec_black)
			end
		end
	end
})

matproxy.Add({
	name = "ScreenColor",
	init = function(self, mat, values)
		self.ResultTo = values.resultvar
	end,
	bind = function(self, mat, ent)
		if IsValid(ent) and (ent.bKeypad or ent.bKeypadOff) then
			local col = ent.GetScreenColor and ent:GetScreenColor()
			if col and not ent.m_bTVAnimation then
				screenColorVec:SetUnpacked(col.r / 255, col.g / 255, col.b / 255)
				mat:SetVector(self.ResultTo, screenColorVec)
			else
				mat:SetVector(self.ResultTo, vec_black)
			end
		end
	end
})
