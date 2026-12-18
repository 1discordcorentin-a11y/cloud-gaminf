-- oink.industries
-- lua source: addons/mutiny/lua/simp_sit/core/cl_core.lua
hook.Add("PlayerButtonDown", "SIMPSit:KeyPress", function(ply, button)
	if (not game.SinglePlayer()) and (not IsFirstTimePredicted()) then return end

	if IsValid(LocalPlayer():GetVehicle()) then return end

	if not table.HasValue(SIMPSit.Config.ButtonsToSit, button) then return end

	for k, v in ipairs(SIMPSit.Config.ButtonsToSit) do
		if not input.IsButtonDown(v) then return end

		if SIMPSit.Config.Debug then
			print("[SIMPSIT]", v, "is currently pressed")
		end
	end

	RunConsoleCommand("sit")
end)
