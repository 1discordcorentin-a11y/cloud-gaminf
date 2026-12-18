-- oink.industries
-- lua source: addons/mutiny/lua/zrush/util/sh_util.lua

zrush = zrush or {}
zrush.util = zrush.util or {}

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos

function zrush.Print(msg)
	print("[Zero´s OilRush] " .. msg)
end

if CLIENT then
	function zrush.util.LoopedSound(ent, soundfile, shouldplay,pitch)
		if shouldplay and zclib.util.InDistance(EntGetPos(LocalPlayer()), ent:GetPos(), 2000) then
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] == nil then
				ent.Sounds[soundfile] = CreateSound(ent, soundfile)
			end

			if ent.Sounds[soundfile]:IsPlaying() == false or ent.UpdateSound then
				ent.Sounds[soundfile]:Play()
				ent.Sounds[soundfile]:ChangeVolume(1, 0)
				ent.Sounds[soundfile]:ChangePitch(pitch, 1)

				ent.UpdateSound = false
			end
		else
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] ~= nil and ent.Sounds[soundfile]:IsPlaying() == true then
				ent.Sounds[soundfile]:ChangeVolume(0, 0)
				ent.Sounds[soundfile]:Stop()
				ent.Sounds[soundfile] = nil
			end
		end
	end
end

