-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_money_prefix.lua
local moneyChars = "0123456789.,kKmMbBtT"

local function patchXeninTextEntry()
	local meta = vgui.GetControlTable("XeninUI.TextEntry")
	if not meta or meta._brsMoneyPatched then return false end
	meta._brsMoneyPatched = true

	local origSetNumeric = meta.SetNumeric
	meta.SetNumeric = function(self, bool)
		if bool then
			if self.textentry then
				self.textentry:SetNumeric(false)
				self.textentry.AllowInput = function(pnl, str)
					return string.find(moneyChars, str, 1, true) == nil
				end
			end
		else
			if self.textentry then
				self.textentry:SetNumeric(false)
				self.textentry.AllowInput = nil
			end
		end
	end

	return true
end

local function patchDTextEntry()
	local meta = vgui.GetControlTable("DTextEntry")
	if not meta or meta._brsMoneyPatched then return false end
	meta._brsMoneyPatched = true

	local origCheck = meta.CheckNumeric
	meta.CheckNumeric = function(self, str)
		if not self:GetNumeric() then return false end
		if string.find(moneyChars, str, 1, true) then return false end
		return true
	end

	return true
end

hook.Add("Think", "BRS.MoneyPrefix.PatchTextEntry", function()
	patchDTextEntry()
	if patchXeninTextEntry() then
		hook.Remove("Think", "BRS.MoneyPrefix.PatchTextEntry")
	end
end)

