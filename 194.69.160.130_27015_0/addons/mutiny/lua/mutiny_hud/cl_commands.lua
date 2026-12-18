-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_commands.lua
MutinyHUD = MutinyHUD or {}

local commands = {
	["!hud"] = true,
	["/hud"] = true,
	["!hudeditor"] = true,
	["/hudeditor"] = true,
}

hook.Add("OnPlayerChat", "MutinyHUD.ChatCommand", function(ply, text)
	if ply ~= LocalPlayer() then return end

	if commands[string.lower(string.Trim(text or ""))] then
		timer.Simple(0, function()
			if isfunction(MutinyHUD.OpenEditor) then
				MutinyHUD.OpenEditor()
			end
		end)

		return true
	end
end)

concommand.Add("mutiny_hud", function()
	MutinyHUD.OpenEditor()
end, nil, "Open the MUTINY HUD layout editor.")

concommand.Add("mutiny_hud_reset", function()
	if IsValid(MutinyHUD.Overlay) then
		MutinyHUD.Overlay:Select(nil)
	end

	MutinyHUD.Reset()
	MutinyHUD.Save()
	chat.AddText(Color(88, 209, 187), "MUTINY HUD", color_white, " | Layout reset to defaults.")
end, nil, "Reset every HUD element back to its default position and size.")

concommand.Add("mutiny_hud_export", function()
	local code = MutinyHUD.Export()
	SetClipboardText(code)
	chat.AddText(Color(88, 209, 187), "MUTINY HUD", color_white, " | Layout code copied to your clipboard.")
end, nil, "Copy your HUD layout code to the clipboard.")

concommand.Add("mutiny_hud_import", function(_, _, args)
	local ok, err = MutinyHUD.Import(table.concat(args or {}, ""))

	if ok then
		chat.AddText(Color(88, 209, 187), "MUTINY HUD", color_white, " | Layout imported.")
	else
		chat.AddText(Color(230, 52, 52), "MUTINY HUD", color_white, " | " .. (err or "That layout code is corrupt."))
	end
end, nil, "Import a HUD layout code.")

