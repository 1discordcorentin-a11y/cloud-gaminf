-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/util/player/cl_player.lua

zclib.Hook.Add("zclib_PlayerInitialized", "zgo2_zclib_PlayerInitialized", function()

	timer.Simple(1,function()

		zclib.Imgur.GetMaterial("7MWdbsI", function(result) end)
		zclib.Imgur.GetMaterial("a28XrS6", function(result) end)
		zclib.Imgur.GetMaterial("qlBMyAB", function(result) end)
		zclib.Imgur.GetMaterial("dD44NaU", function(result) end)
		zclib.Imgur.GetMaterial("SJNDvNB", function(result) end)
		zclib.Imgur.GetMaterial("8SXjP1Y", function(result) end)
		zclib.Imgur.GetMaterial("6QtEPYP", function(result) end)
		zclib.Imgur.GetMaterial("Xvd21ZO", function(result) end)
		zclib.Imgur.GetMaterial("TMbL3hA", function(result) end)
		zclib.Imgur.GetMaterial("9vesYIc", function(result) end)
		zclib.Imgur.GetMaterial("p8hx90B", function(result) end)
		zclib.Imgur.GetMaterial("7BKe2Tt", function(result) end)
		zclib.Imgur.GetMaterial("xizvhL7", function(result) end)
		zclib.Imgur.GetMaterial("kX4KPrQ", function(result) end)

		zgo2.Print("PreBuild Bong Skins")
		timer.Simple(0.2,function()
			for k, v in pairs(zgo2.config.Bongs) do
				local data = zgo2.Bong.VerifyData(v)
				zgo2.config.Bongs[k] = data

				zclib.Imgur.GetMaterial(tostring(data.style.url), function(result)
					zgo2.Bong.RebuildMaterial(data)
				end)
			end
		end)

		timer.Simple(0.4,function()

			for k, v in pairs(zgo2.Plant.GetAll()) do

				local data = zgo2.Plant.VerifyData(v)

				zgo2.Plant.RebuildMaterial(data)

				timer.Simple(0,function()

					zgo2.Plant.RebuildMaterial(data,false,true)
				end)

				zclib.Imgur.GetMaterial(tostring(data.screeneffect.basetexture_url), function()

					zclib.Imgur.GetMaterial(tostring(data.screeneffect.refract_url), function()

						zgo2.ScreenEffect.RebuildMaterial(data)
					end)
				end)

				if data.screeneffect.audio_music and data.screeneffect.audio_music ~= "" then
					zgo2.ScreenEffect.SetMusic(data,data.screeneffect.audio_music)
				end
			end
		end)

		timer.Simple(0.6,function()
			for k, v in pairs(zgo2.config.Pots) do

				local data = zgo2.Pot.VerifyData(v)

				zgo2.config.Pots[k] = data

				zclib.Imgur.GetMaterial(tostring(data.style.url), function(result)
					zgo2.Pot.RebuildMaterial(data)
				end)
			end
		end)

		timer.Simple(5,function()
			LocalPlayer().zgo2_Initialized = true
			zgo2.Print("Fully Initialized!")
		end)
	end)
end)

