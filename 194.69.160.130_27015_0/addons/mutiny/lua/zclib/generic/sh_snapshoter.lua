-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/sh_snapshoter.lua
zclib = zclib or {}
zclib.RenderData = zclib.RenderData or {}
zclib.Snapshoter = zclib.Snapshoter or {}

function zclib.RenderData.Add(class,data)
	zclib.RenderData[class] = data
end

function zclib.RenderData.Get(class)
	return zclib.RenderData[class]
end

zclib.Snapshoter.RenderQueu = zclib.Snapshoter.RenderQueu or {}
zclib.Snapshoter.Cache = {}
zclib.Snapshoter.Paths = zclib.Snapshoter.Paths or {}

local DIR = "zclib/img/c2"

function zclib.Snapshoter.SetPath(class,func)
	zclib.Snapshoter.Paths[class] = func
end

if CLIENT then
	file.CreateDir("zclib")
	file.CreateDir(DIR)

	function zclib.Snapshoter.GetPath(ItemData)
		local path
		local class = ItemData.Class or ItemData.class
		if zclib.Snapshoter.Paths[class] then
			path = zclib.Snapshoter.Paths[class](ItemData)
		else
			path = hook.Run("zclib_GetImagePath",ItemData)
		end
		return path or (ItemData.model .. "_" .. (ItemData.model_skin or 0))
	end

	local THUMBNAIL_IMAGE_CACHE_EXPIRES = 2592000

	function zclib.Snapshoter.Get(ItemData, Panel)
		if ItemData == nil then return end
		if ItemData.model == nil then return end

		local img_path = zclib.Snapshoter.GetPath(ItemData)

		img_path = string.Replace(img_path, ".mdl", "")

		if zclib.Snapshoter.Cache[img_path] then

			return "data/" .. zclib.Snapshoter.Cache[img_path]
		end

		if util.IsValidModel(ItemData.model) == false then
			zclib.Debug("[CustomRenderSystem] Model not precached! [" .. tostring(ItemData.model) .. "]")
			return "materials/zerochain/zerolib/ui/invalid.png"
		end

		if file.Exists(DIR .. "/" .. img_path .. ".png", "DATA") then

			if os.time() - file.Time(DIR .. "/" .. img_path .. ".png", "DATA") > THUMBNAIL_IMAGE_CACHE_EXPIRES then
				zclib.Snapshoter.DeleteFile(img_path)
			else
				zclib.Debug("[CustomRenderSystem] Image file already exists! [" .. tostring(img_path) .. "]")

				zclib.Snapshoter.Cache[img_path] = DIR .. "/" .. img_path .. ".png"

				return "data/" .. zclib.Snapshoter.Cache[img_path]
			end
		end

		zclib.Snapshoter.Add(img_path, ItemData, Panel)
	end

	function zclib.Snapshoter.Add(img_path, ItemData, Panel)

		if zclib.Snapshoter.RenderQueu[img_path] then

			table.insert(zclib.Snapshoter.RenderQueu[img_path].img_pnls, Panel)
			return
		end

		zclib.Snapshoter.RenderQueu[img_path] = {
			ItemData = ItemData,
			img_pnls = {Panel}
		}

		if zclib.Hook.Exist("PreDrawHUD", "zclib_RenderManager") then return end
		zclib.Snapshoter.Start()
	end

	function zclib.Snapshoter.AssignLastJob(LastJob)
		zclib.Debug("[CustomRenderSystem] [Finished Job] [" .. tostring(LastJob.img_path) .. "]")

		if LastJob.pnls and LastJob.img_path then
			for k, v in pairs(LastJob.pnls) do
				if IsValid(v) then
					v:SetImage("data/" .. DIR .. "/" .. LastJob.img_path .. ".png")

					timer.Simple(0, function()
						if IsValid(v) then
							v:SetMaterial(Material(v:GetImage(), "noclamp smooth"))
						end
					end)
				end
			end
		end

		zclib.Debug("[CustomRenderSystem] [Assigning Image] [" .. tostring(LastJob.img_path) .. "]")

		if LastJob.img_path then
			zclib.Snapshoter.Cache[LastJob.img_path] = DIR .. "/" .. LastJob.img_path .. ".png"
		end

		LastJob = {}
	end

	function zclib.Snapshoter.Start()
		zclib.Debug("[CustomRenderSystem] Started!")
		local nextRender = CurTime() + 0.1
		local LastJob = {}

		zclib.Hook.Add("PreDrawHUD", "zclib_RenderManager", function()
			cam.Start3D()
			if CurTime() > nextRender then
				if zclib.Snapshoter.RenderQueu == nil then
					zclib.Snapshoter.Stop()
				end

				if LastJob and table.Count(LastJob) > 0 then
					zclib.Snapshoter.AssignLastJob(LastJob)
				end

				if table.Count(zclib.Snapshoter.RenderQueu) <= 0 then
					zclib.Snapshoter.Stop()
				end

				for k, v in pairs(zclib.Snapshoter.RenderQueu) do

					LastJob.pnls = table.Copy(v.img_pnls)
					LastJob.img_path = k

					hook.Run("zclib_PreRenderStartProductImage",v.ItemData)

					zclib.Snapshoter.Render(k, v.ItemData)

					zclib.Snapshoter.RenderQueu[k] = nil

					zclib.Debug("[CustomRenderSystem] [Started Job] [" .. k .. "]")

					nextRender = CurTime() + 0.1
					break
				end
			end
			cam.End3D()
		end)
	end

	function zclib.Snapshoter.Stop()
		zclib.Debug("[CustomRenderSystem] Stopped!")
		zclib.Hook.Remove("PreDrawHUD", "zclib_RenderManager")
	end

	local TEX_SIZE = 256
	local FILL = 0.84
	local SCAN = 2
	local MaterialCache = {}
	local SnapMask = CreateMaterial("mty_zclib_snapmask", "UnlitGeneric", {
		["$basetexture"] = "color/white",
		["$model"] = 1,
	})

	function zclib.Snapshoter.DrawScene(TheEnt,ItemData,mask)

	    render.MaterialOverride(mask and SnapMask or nil)
	    render.SetColorModulation(1, 1, 1)
	    render.SetBlend(1)

	    local mul = 0.5

	    render.ResetModelLighting( 2 * mul, 2 * mul, 2 * mul )

	    render.SetModelLighting(0, 3 * mul, 3 * mul, 3 * mul)
	    render.SetModelLighting(1, 2 * mul, 2 * mul, 2 * mul)
	    render.SetModelLighting(2, 2 * mul, 2 * mul, 2 * mul)
	    render.SetModelLighting(3, 2 * mul, 2 * mul, 2 * mul)
	    render.SetModelLighting(4, 2 * mul, 2 * mul, 2 * mul)
	    render.SetModelLighting(5, 2 * mul, 2 * mul, 2 * mul)

	    hook.Run("zclib_RenderProductImage",TheEnt,ItemData)

	    if mask then
	        render.MaterialOverride(SnapMask)
	        render.SetColorModulation(1, 1, 1)
	    else
	        if ItemData.model_color then
	            render.SetColorModulation(ItemData.model_color.r / 255, ItemData.model_color.g / 255, ItemData.model_color.b / 255, 255)
	        end

			if ItemData.model_material and ItemData.model_material ~= "" and ItemData.model_material ~= " " then
				if MaterialCache[ItemData.model_material] == nil then
					MaterialCache[ItemData.model_material] = Material(ItemData.model_material)
				end
				render.MaterialOverride(MaterialCache[ItemData.model_material])
			end
	    end

	    if ItemData.model_skin then
	        TheEnt:SetSkin(ItemData.model_skin)
	    end

	    if ItemData.model_bg then
	        for k, v in pairs(ItemData.model_bg) do
	            TheEnt:SetBodygroup(k, v)
	        end
	    end

	    local renderdata = zclib.RenderData.Get(ItemData.Class or ItemData.class)
	    local apos = Vector(0, 0, 0) - TheEnt:LocalToWorld(TheEnt:OBBCenter())
	    local ang = Angle(0, 0, 0)

		if renderdata then
			if renderdata.pos then
				apos = renderdata.pos
			end

			if renderdata.ang then
				ang = renderdata.ang
			end
		end

	    render.Model({
	        model = TheEnt:GetModel(),
	        pos = apos,
	        angle = ang
	    }, TheEnt)

	    hook.Run("zclib_PostRenderProductImage",TheEnt,ItemData)
	end

	local function Measure(TheEnt, ItemData, view)
		render.Clear(0, 0, 0, 255, true, true)
		cam.Start(view)
		zclib.Snapshoter.DrawScene(TheEnt, ItemData, true)
		cam.End()
		render.MaterialOverride()
		render.CapturePixels()

		local ReadPixel = render.ReadPixel
		local x0, y0, x1, y1 = TEX_SIZE, TEX_SIZE, -1, -1
		for y = 0, TEX_SIZE - 1, SCAN do
			for x = 0, TEX_SIZE - 1, SCAN do
				if (ReadPixel(x, y) or 0) > 127 then
					if x < x0 then x0 = x end
					if x > x1 then x1 = x end
					if y < y0 then y0 = y end
					y1 = y
				end
			end
		end

		if x1 < 0 then return end
		return x0, y0, x1 + SCAN, y1 + SCAN
	end

	local function Frame(view, x0, y0, x1, y1)
		local o = view.ortho
		local px = (o.right - o.left) / TEX_SIZE
		local dx = ((x0 + x1) / 2 - TEX_SIZE / 2) * px
		local dy = (TEX_SIZE / 2 - (y0 + y1) / 2) * px
		view.origin = view.origin + view.angles:Right() * dx + view.angles:Up() * dy
		local half = math.max(x1 - x0, y1 - y0) * px / FILL / 2
		o.left, o.right, o.top, o.bottom = -half, half, -half, half
	end

	local PureBlack = Color(0,0,0,0)
	function zclib.Snapshoter.Render(img_path,ItemData)

		render.SuppressEngineLighting(true)

		render.SetWriteDepthToDestAlpha( false )

		local textureFlags = 0

		textureFlags = textureFlags + 2

		textureFlags = textureFlags + 8192

		textureFlags = textureFlags + 512

		textureFlags = textureFlags + 4

		textureFlags = textureFlags + 8

		textureFlags = textureFlags + 256

		textureFlags = textureFlags + 32768

	    local rt = GetRenderTargetEx("zclib_product_render", TEX_SIZE, TEX_SIZE, RT_SIZE_OFFSCREEN, MATERIAL_RT_DEPTH_SEPARATE, bit.bor(2,8192,512,4,8,256,32768), 0, IMAGE_FORMAT_RGBA8888)

	    render.ClearRenderTarget( rt,PureBlack)

	    local TheEnt = zclib.ClientModel.Add(ItemData.model, RENDERGROUP_BOTH)
		TheEnt:SetLOD( 0 )

	    local min, max = TheEnt:GetRenderBounds()
	    local Radius = math.max((max - min):Length() * 0.5, 1)
	    local EyeAng = Vector(-1, -1, -0.5):GetNormal():Angle()

		local renderdata = zclib.RenderData.Get(ItemData.Class or ItemData.class)
		local apos = Vector(0, 0, 0) - TheEnt:LocalToWorld(TheEnt:OBBCenter())
		local ang = Angle(0, 0, 0)
		if renderdata then
			if renderdata.EyeAngOverwrite then EyeAng = renderdata.EyeAngOverwrite end
			if renderdata.pos then apos = renderdata.pos end
			if renderdata.ang then ang = renderdata.ang end
		end

		local Aim = LocalToWorld(TheEnt:OBBCenter(), Angle(0, 0, 0), apos, ang)
		local Dist = Radius * 40 + 256
		local S = Radius * 1.6

	    local view = {
	        type = "3D",
	        origin = Aim - EyeAng:Forward() * Dist,
	        angles = EyeAng,
	        x = 0,
	        y = 0,
	        w = TEX_SIZE,
	        h = TEX_SIZE,
	        aspect = 1,
	        znear = 1,
	        zfar = Dist * 2,
	        ortho = { left = -S, right = S, top = -S, bottom = S }
	    }

	    render.PushRenderTarget( rt )

			local x0, y0, x1, y1
			for _ = 1, 4 do
				x0, y0, x1, y1 = Measure(TheEnt, ItemData, view)
				if not x0 or (x0 > 0 and y0 > 0 and x1 < TEX_SIZE and y1 < TEX_SIZE) then break end
				local o = view.ortho
				o.left, o.right, o.top, o.bottom = o.left * 2, o.right * 2, o.top * 2, o.bottom * 2
			end

			if x0 then
				Frame(view, x0, y0, x1, y1)
				x0, y0, x1, y1 = Measure(TheEnt, ItemData, view)
				if x0 then Frame(view, x0, y0, x1, y1) end
			end

			render.Clear( 0, 0, 0, 0, true, true )

	        render.OverrideAlphaWriteEnable( true, true )

	            render.UpdateRefractTexture()

	            cam.Start(view)
				zclib.Snapshoter.DrawScene(TheEnt,ItemData)
	            cam.End()

				render.ClearDepth()
				render.OverrideColorWriteEnable( true, false )
	            cam.Start(view)
				zclib.Snapshoter.DrawScene(TheEnt,ItemData,true)
	            cam.End()
				render.OverrideColorWriteEnable( false, false )

				render.UpdateRefractTexture()

	        render.OverrideAlphaWriteEnable( false )

		    local png_final = render.Capture({
		        format = "png",
		        x = 0,
		        y = 0,
		        w = TEX_SIZE,
		        h = TEX_SIZE,
		        alpha = true
		    })
		render.PopRenderTarget()

	    local segments = string.Explode( "/", img_path )
	    segments[#segments] = nil
	    segments = string.Implode("/",segments)

	    file.CreateDir(DIR .. "/" .. segments)
	    file.Write(DIR .. "/" .. img_path .. ".png", png_final )

	    render.SuppressEngineLighting(false)
	    render.SetWriteDepthToDestAlpha( true )
	    render.SetColorModulation(1, 1, 1, 1)
		render.MaterialOverride()
		render.MaterialOverrideByIndex()

	    TheEnt:Remove()
	end

	function zclib.Snapshoter.DeleteFile(path)
		file.Delete(DIR .. "/" .. path .. ".png")
		zclib.Snapshoter.Cache[path] = nil
	end

	function zclib.Snapshoter.DeleteAllFiles(path)
	    local files, directs = file.Find(path .. "/*", "DATA")

	    for k, v in pairs(files) do
	        if file.Exists(path .. "/" .. v, "DATA") then
	            file.Delete(path .. "/" .. v)
	        end
	    end

	    file.Delete(path)

	    for k, v in pairs(directs) do
	        zclib.Snapshoter.DeleteAllFiles(path .. "/" .. v)
	    end

		zclib.Snapshoter.RenderQueu = {}
		zclib.Snapshoter.Cache = {}
	end

	concommand.Add("zclib_delete_thumbnails", function(ply, cmd, args)

	    zclib.Snapshoter.DeleteAllFiles("zclib/img")

	    timer.Simple(1, function()
	        notification.AddLegacy("Thumbnails removed!", NOTIFY_GENERIC, 4)
	        surface.PlaySound("common/bugreporter_succeeded.wav")
	    end)
	end)
end

if SERVER then

	local F = MutinyNet.Field
	MutinyNet.Receive("zclib_snapshoter_Delete", { F.String(128) }, function(ply, path)
		if string.find(path, "..", 1, true) then
			MutinyNet.Reject(ply, "zclib_snapshoter_Delete", "path", string.sub(path, 1, 64))
			return
		end
		zclib.Snapshoter.Delete(path)
	end, { rate = 2, burst = 5, auth = function(p) return zclib.Player.IsAdmin(p) end })

	function zclib.Snapshoter.Delete(path)
		net.Start("zclib_snapshoter_Delete")
		net.WriteString(path)
		net.Broadcast()
	end
else

	local THUMBNAIL_IMAGE_CACHE_CLEANUP = 2678400
	zclib.Hook.Add("zclib_PlayerInitialized", "zclib_PlayerInitialized_filecleanup", function() zclib.Snapshoter.Cleanup("zclib/img") end)
	function zclib.Snapshoter.Cleanup(path)
		local files, directs = file.Find(path .. "/*", "DATA")

		for k, v in pairs(files) do
			if file.Exists(path .. "/" .. v, "DATA") and os.time() - file.Time(path .. "/" .. v, "DATA") > THUMBNAIL_IMAGE_CACHE_CLEANUP then
				file.Delete(path .. "/" .. v)
			end
		end

		for k, v in pairs(directs) do
			zclib.Snapshoter.Cleanup(path .. "/" .. v)
		end
	end

	net.Receive("zclib_snapshoter_Delete", function(len)
		zclib.Debug_Net("zclib_snapshoter_Delete", len)
		local path = net.ReadString()

		zclib.Snapshoter.Delete(path)
	end)

	function zclib.Snapshoter.Delete(path,SendToServer)

		if file.IsDir( DIR .. "/" .. path, "DATA" ) then

			for k, v in pairs(file.Find(DIR .. "/" .. path .. "/*", "DATA")) do
				local itm = string.sub(v, 1, string.len(v) - 4)
				zclib.Snapshoter.DeleteFile(path .. "/" .. itm)
			end
		else

			zclib.Snapshoter.DeleteFile(path)
		end

		if SendToServer then
			net.Start("zclib_snapshoter_Delete")
			net.WriteString(path)
			net.SendToServer()
		end
	end
end

