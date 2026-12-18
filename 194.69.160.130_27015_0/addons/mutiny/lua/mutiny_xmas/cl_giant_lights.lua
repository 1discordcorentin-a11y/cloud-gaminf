-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_lights.lua
local G=MutinyXmas.Giant
local bulbs={}
local lens=Material("sprites/light_glow02_add")
local cyan=Color(141,238,250)
local white=Color(219,249,255)
local ready=false

local function add(pos,size)
    bulbs[#bulbs+1]={pos=pos,size=size,handle=util.GetPixelVisibleHandle(),phase=pos.x*.0037+pos.y*.0042}
end

local function fixtures()
    local map=game.GetMapRealName and game.GetMapRealName() or game.GetMap()
    if map~="rp_downtown_mutiny_xmas_v1" and game.GetWorld():GetModel()~="maps/rp_downtown_mutiny_xmas_v1.bsp" then return end
    local posts={
        {-2963,-6672,270},{-2963,-5562,270},{355,-5621,90},{355,-4511,90},{308,-1092,90},
        {2942.8,-2175.9,90},{2942.8,-1551.9,90},{2942.8,-927.9,90},{3080,-2944,120},{3448,-3720,120}
    }
    for _,p in ipairs(posts) do
        local at=LocalToWorld(Vector(0,95,443),angle_zero,Vector(p[1],p[2],-196),Angle(0,p[3],0))
        add(at,37)
    end
    local strings={
        {Vector(-3968,3391,180),Angle(59.481,90.323,90.287)}, {Vector(-3969,3391,180),Angle(63.018,269.639,-90.312)},
        {Vector(-3533,3456,240),Angle(82.009,1.182,81.178)}, {Vector(-3691,2649,288),Angle(87.484,176.255,-103.733)},
        {Vector(2370.3,7996.7,37.5),Angle(90,0,0)}, {Vector(-1439,297,325),Angle(90,0,0)}
    }
    local glass={{-3.1,-413.1},{9.4,-350.6},{8.6,-290},{.8,-231.4},{6.3,-186.5},{-15.6,-120.1},
        {-15.6,-67.4},{-3,-10.7},{4.7,36.1},{3.1,81.1},{7,139.6},{.8,186.5},{12.8,241.2},{14.8,301.8},{9.4,354.5},{-3.9,393.6}}
    for _,wire in ipairs(strings) do
        for _,bulb in ipairs(glass) do
            local at=LocalToWorld(Vector(bulb[1],bulb[2],.5),angle_zero,wire[1],wire[2])
            add(at,21)
        end
    end
end

local function light(t)
    if t<0 or t>=1.75 then return 0 end
    return math.min(t*7,1)*(1-t/1.75)^2
end

function G.DrawArrivalLights(scene,eye)
    local a=G.Cfg().Arrival
    local t=scene.t
    if t<a.Aurora or t>a.Ends then return end
    if not ready then fixtures() ready=true end
    if #bulbs==0 then return end
    local strike=a.Fracture
    for _,at in ipairs(a.Pulses) do
        if t<at then break end
        strike=at
    end
    local outward=t>=a.Plant
    local elapsed=t-(outward and a.Plant or strike)
    local glaze=.23*scene.ribbon+.17*scene.fold*(1-scene.hush)
    render.SetMaterial(lens)
    for i,b in ipairs(bulbs) do
        local dist=b.pos:DistToSqr(eye)
        if dist>3300^2 then continue end
        if b.site~=scene.site then
            b.distance=b.pos:Distance(scene.site)
            b.site=scene.site
        end
        local delay=outward and math.min(5,b.distance/1750) or 3-math.min(3,b.distance/2000)
        local kick=light(elapsed-delay)*scene.reveal
        kick=math.max(kick,(scene.preludeBeat or 0)*(.72+.24*math.cos(b.phase)^2))
        local power=(kick+glaze*(.81+.19*math.cos(b.phase-t*.91)))*(1-math.Clamp((math.sqrt(dist)-2350)/950,0,1))
        if power<=.01 then continue end
        local visible=util.PixelVisible(b.pos,4,b.handle)
        if visible and visible>.01 then
            white.a=230*power*visible
            render.DrawSprite(b.pos,b.size*(.34+.14*power),b.size*(.34+.14*power),white)
        end
        if b.size==37 and dist<760^2 then
            local dl=DynamicLight(733100+i)
            if dl then
                local near=1-math.Clamp((math.sqrt(dist)-480)/280,0,1)
                dl.pos=b.pos
                dl.r,dl.g,dl.b=133,208,234
                dl.brightness=1.6*power*near
                dl.size=175*power+50
                dl.decay=650
                dl.dietime=CurTime()+.12
            end
        end
    end
end


