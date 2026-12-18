-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_collision.lua
local G = MutinyXmas.Giant
if SERVER then
    include("mutiny_xmas/cl_giant_pose.lua")
    include("mutiny_xmas/cl_giant_tracks.lua")
end

local abs, min, max = math.abs, math.min, math.max

local function makeCache(ent,pose)
    local cache = {shape=G.HitShapes, bones={}}
    for index, bind in ipairs(pose.Bones) do
        local shapes = G.HitShapes[bind[1]]
        if shapes then
            local id = ent:LookupBone(bind[1])
            if not id or id < 0 then return end
            local bone = {index=index,id=id,inverse={},volumes={}}
            cache.bones[#cache.bones+1] = bone
            for _, planes in ipairs(shapes) do
                local volume = {
                    planes=planes,
                    center=Vector(planes[4]-planes[16],planes[8]-planes[20],planes[12]-planes[24])*.5,
                    radius=Vector(planes[4]+planes[16],planes[8]+planes[20],planes[12]+planes[24])*.5
                }
                bone.volumes[#bone.volumes+1] = volume
            end
        end
    end
    ent.MutinyGiantShotPose = cache
    return cache
end

local function cachePose(ent)
    local pose = G.Pose
    if not pose or not pose.Bones or not G.HitShapes then return end
    local cache = ent.MutinyGiantShotPose
    if not cache or cache.shape ~= G.HitShapes then cache = makeCache(ent,pose) end
    if not cache then return end
    local now, origin, angles, scale = CurTime(), ent:GetPos(), ent:GetAngles(), ent:GetModelScale()
    local action, elapsed, strength = pose.Performance(ent)
    if cache.time == now and cache.origin == origin and cache.angles == angles and cache.scale == scale and cache.action == action and cache.elapsed == elapsed and cache.strength == strength then return cache end
    local matrices = action and pose.Matrices(ent,action,elapsed,strength)
    if CLIENT and not matrices then ent:SetupBones() end
    for _, bone in ipairs(cache.bones) do
        local matrix = matrices and matrices[bone.index] or ent:GetBoneMatrix(bone.id)
        if not matrix then return end
        local inverse = matrix:GetInverse()
        for row=1,3 do
            for col=1,4 do bone.inverse[(row-1)*4+col] = inverse:GetField(row,col) end
        end
        local x1,x2,x3 = abs(matrix:GetField(1,1)),abs(matrix:GetField(1,2)),abs(matrix:GetField(1,3))
        local y1,y2,y3 = abs(matrix:GetField(2,1)),abs(matrix:GetField(2,2)),abs(matrix:GetField(2,3))
        local z1,z2,z3 = abs(matrix:GetField(3,1)),abs(matrix:GetField(3,2)),abs(matrix:GetField(3,3))
        local xMin,xMax,yMin,yMax,zMin,zMax = math.huge,-math.huge,math.huge,-math.huge,math.huge,-math.huge
        for _,volume in ipairs(bone.volumes) do
            local center = matrix*volume.center
            local rx,ry,rz = volume.radius:Unpack()
            local x,y,z = center:Unpack()
            local hx,hy,hz = x1*rx+x2*ry+x3*rz,y1*rx+y2*ry+y3*rz,z1*rx+z2*ry+z3*rz
            volume[1],volume[2],volume[3],volume[4],volume[5],volume[6] = x-hx,x+hx,y-hy,y+hy,z-hz,z+hz
            xMin,xMax,yMin,yMax,zMin,zMax = min(xMin,volume[1]),max(xMax,volume[2]),min(yMin,volume[3]),max(yMax,volume[4]),min(zMin,volume[5]),max(zMax,volume[6])
        end
        bone[1],bone[2],bone[3],bone[4],bone[5],bone[6] = xMin,xMax,yMin,yMax,zMin,zMax
    end
    cache.time,cache.origin,cache.angles,cache.scale = now,origin,angles,scale
    cache.action,cache.elapsed,cache.strength = action,elapsed,strength
    return cache
end

local function intersect(planes,b,box,ex,ey,ez,limit)
    local entry,exit,face = 0,limit,0
    local sx,sy,sz,dx,dy,dz = b.sx,b.sy,b.sz,b.dx,b.dy,b.dz
    local m = b.inverse
    for i=1,#planes,4 do
        local x,y,z = planes[i],planes[i+1],planes[i+2]
        local room = planes[i+3]-x*sx-y*sy-z*sz
        if box then
            room = room + abs(m[1]*x+m[5]*y+m[9]*z)*ex + abs(m[2]*x+m[6]*y+m[10]*z)*ey + abs(m[3]*x+m[7]*y+m[11]*z)*ez
        end
        local speed = x*dx+y*dy+z*dz
        if abs(speed) < .000001 then
            if room < 0 then return end
        elseif speed < 0 then
            local t = room/speed
            if t > entry then entry,face = t,i end
        else
            exit = min(exit,room/speed)
        end
        if entry > exit then return end
    end
    return entry,face
end

local function reciprocal(n)
    if abs(n) > .00000001 then return 1/n end
    return n < 0 and -1e12 or 1e12
end

function G.TraceGiantBody(ent,start,delta,extents)
    local cache = cachePose(ent)
    if not cache then return end
    local sx,sy,sz = start:Unpack()
    local dx,dy,dz = delta:Unpack()
    local ix,iy,iz = reciprocal(dx),reciprocal(dy),reciprocal(dz)
    local ex,ey,ez = 0,0,0
    if extents then ex,ey,ez = extents:Unpack() end
    local function crosses(v,limit)
        local a,b = (v[1]-ex-sx)*ix,(v[2]+ex-sx)*ix
        local c,d = (v[3]-ey-sy)*iy,(v[4]+ey-sy)*iy
        local entry,exit = max(0,min(a,b),min(c,d)),min(limit,max(a,b),max(c,d))
        if entry > exit then return false end
        local lo,hi = (v[5]-ez-sz)*iz,(v[6]+ez-sz)*iz
        return max(entry,min(lo,hi)) <= min(exit,max(lo,hi))
    end
    local fraction,shape,face,transform = 1
    for _,bone in ipairs(cache.bones) do
        if crosses(bone,fraction) then
            local m = bone.inverse
            bone.sx,bone.sy,bone.sz = m[1]*sx+m[2]*sy+m[3]*sz+m[4],m[5]*sx+m[6]*sy+m[7]*sz+m[8],m[9]*sx+m[10]*sy+m[11]*sz+m[12]
            bone.dx,bone.dy,bone.dz = m[1]*dx+m[2]*dy+m[3]*dz,m[5]*dx+m[6]*dy+m[7]*dz,m[9]*dx+m[10]*dy+m[11]*dz
            for _,v in ipairs(bone.volumes) do
                if #bone.volumes==1 or crosses(v,fraction) then
                    local hit,index = intersect(v.planes,bone,extents,ex,ey,ez,fraction)
                    if hit and hit < fraction then
                        fraction,shape,face,transform = hit,v,index,m
                        if hit == 0 then break end
                    end
                end
            end
            if fraction == 0 then break end
        end
    end
    if not shape then return end
    local normal
    if face > 0 then
        local planes,m = shape.planes,transform
        local x,y,z = planes[face],planes[face+1],planes[face+2]
        normal = Vector(m[1]*x+m[5]*y+m[9]*z,m[2]*x+m[6]*y+m[10]*z,m[3]*x+m[7]*y+m[11]*z):GetNormalized()
    else
        normal = -delta:GetNormalized()
    end
    return {HitPos=start+delta*fraction,Fraction=fraction,Normal=normal}
end

