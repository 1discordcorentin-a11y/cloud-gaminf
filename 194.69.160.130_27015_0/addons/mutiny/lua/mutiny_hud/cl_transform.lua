-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_transform.lua
MutinyHUD = MutinyHUD or {}

local stack = {}
local depth = 0

local blurMaterial = Material("pp/blurscreen")
local lastBlurFrame = -1

local scratchMatrix = Matrix()
local scratchScale = Vector(1, 1, 1)
local scratchOffset = Vector(0, 0, 0)

local function PushTransform(scale, tx, ty)
	scratchMatrix:Identity()
	scratchScale:SetUnpacked(scale, scale, 1)
	scratchOffset:SetUnpacked(tx, ty, 0)
	scratchMatrix:SetScale(scratchScale)
	scratchMatrix:SetTranslation(scratchOffset)
	cam.PushModelMatrix(scratchMatrix)
end

local function Active()
	if depth < 1 then return nil end
	return stack[depth].state
end

function MutinyHUD.Begin(id, opacityOnly)
	local state = MutinyHUD.Resolved and MutinyHUD.Resolved[id]
	if state and state.hidden then return false end
	local transformed = not opacityOnly and state and (state.scale ~= 1 or state.tx ~= 0 or state.ty ~= 0)
	if transformed then PushTransform(state.scale, state.tx, state.ty) end
	local alpha = surface.GetAlphaMultiplier()
	surface.SetAlphaMultiplier(alpha * (state and state.opacity or 1))
	depth = depth + 1
	stack[depth] = {state = transformed and state or nil, transformed = transformed, alpha = alpha}
	return true
end

function MutinyHUD.BeginOpacity(id)
	return MutinyHUD.Begin(id, true)
end

function MutinyHUD.End()
	if depth < 1 then return end
	local frame = stack[depth]
	if frame.transformed then cam.PopModelMatrix() end
	surface.SetAlphaMultiplier(frame.alpha)
	stack[depth] = nil
	depth = depth - 1
end

function MutinyHUD.Transform()
	local state = Active()
	if not state then return 0, 0, 1 end
	return state.tx, state.ty, state.scale
end

function MutinyHUD.ToScreen(x, y)
	local state = Active()
	if not state then return x, y end
	return x * state.scale + state.tx, y * state.scale + state.ty
end

function MutinyHUD.ToScreenRect(x, y, w, h)
	local state = Active()
	if not state then return x, y, w, h end
	return x * state.scale + state.tx, y * state.scale + state.ty, w * state.scale, h * state.scale
end

function MutinyHUD.ScaleVal(value)
	local state = Active()
	if not state then return value end
	return value * state.scale
end

function MutinyHUD.ScissorRect(x1, y1, x2, y2, enable)
	if enable == false then
		render.SetScissorRect(0, 0, 0, 0, false)
		return
	end

	local state = Active()

	if state then
		x1 = x1 * state.scale + state.tx
		y1 = y1 * state.scale + state.ty
		x2 = x2 * state.scale + state.tx
		y2 = y2 * state.scale + state.ty
	end

	render.SetScissorRect(math.floor(x1), math.floor(y1), math.ceil(x2), math.ceil(y2), true)
end

function MutinyHUD.Blur(x, y, w, h, amount)
	amount = amount or 1

	local state = Active()

	if state then
		cam.PopModelMatrix()
	end

	local scale = state and state.scale or 1
	local sx = state and (x * scale + state.tx) or x
	local sy = state and (y * scale + state.ty) or y
	local sw, sh = w * scale, h * scale

	surface.SetDrawColor(255, 255, 255)
	surface.SetMaterial(blurMaterial)

	local scrw, scrh = ScrW(), ScrH()

	for i = 1, amount do
		local strength = (i / amount) * 3
		if blurMaterial:GetFloat("$blur") ~= strength then
			blurMaterial:SetFloat("$blur", strength)
			blurMaterial:Recompute()
		end

		if i > 1 or lastBlurFrame ~= FrameNumber() then
			render.UpdateScreenEffectTexture()
			lastBlurFrame = FrameNumber()
		end

		render.SetScissorRect(math.floor(sx), math.floor(sy), math.ceil(sx + sw), math.ceil(sy + sh), true)
		surface.DrawTexturedRect(0, 0, scrw, scrh)
		render.SetScissorRect(0, 0, 0, 0, false)
	end

	if state then
		PushTransform(state.scale, state.tx, state.ty)
	end
end

function MutinyHUD.PaintScaled(panel, x, y, scale)
	if not IsValid(panel) then return end

	scale = scale or 1

	panel:SetPos(x, y)

	if scale == 1 then
		panel:PaintManual()
		return
	end

	PushTransform(scale, x * (1 - scale), y * (1 - scale))
	panel:PaintManual(scale > 1)
	cam.PopModelMatrix()
end

MutinyHUD.ManualPanels = MutinyHUD.ManualPanels or {}

function MutinyHUD.BindManual(id, panel, offset, native)
	if not IsValid(panel) then return end

	panel:SetPaintedManually(true)

	MutinyHUD.ManualPanels[id] = {
		panel = panel,
		offset = offset,
		native = native,
	}
end

hook.Add("HUDPaint", "MutinyHUD.ManualPanels", function()
	for id, data in pairs(MutinyHUD.ManualPanels) do
		local panel = data.panel

		if not IsValid(panel) then
			MutinyHUD.ManualPanels[id] = nil
		elseif panel:IsVisible() and not MutinyHUD.Hidden(id) then
			local x, y, scale = MutinyHUD.Origin(id)
			local ox, oy = 0, 0

			panel.MutinyScale = data.native and scale or nil

			if data.offset then
				ox, oy = data.offset(panel:GetWide(), panel:GetTall())
			end

			if MutinyHUD.BeginOpacity(id) then
				if data.native then
					panel:SetPos(x - ox, y - oy)
					panel:PaintManual()
				else
					MutinyHUD.PaintScaled(panel, x - ox * scale, y - oy * scale, scale)
				end
				MutinyHUD.End()
			end
		end
	end
end)

local function Unwind()
	while depth > 0 do
		MutinyHUD.End()
	end
end

hook.Add("PreDrawHUD", "MutinyHUD.TransformSafety", Unwind)
hook.Add("PostRenderVGUI", "MutinyHUD.TransformSafety", Unwind)

