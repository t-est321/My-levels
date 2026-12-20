meshes = {}
local function iso(x,y,z)
  return {(x-y)*22,(x+y)*11+z*22,z*2}
end
local function shape(points,segments)
  local vertices = {}
  for j = 1,#points do
    local p = points[j]
    local v = iso(p[1],p[2],p[3] or 0)
    if v[3] == 0 then
      v[3] = nil
    end
    vertices[j] = v
  end
  return {vertexes = vertices,segments = segments}
end
local box = {{0,1,2,3,0},{4,5,6,7,4},{0,4},{1,5},{2,6},{3,7}}
local function block(bottom,bevel)
  local p = {{-0.48,-0.48},{0.48,-0.48},{0.48,0.48},{-0.48,0.48},{-0.48,-0.48,bottom},{0.48,-0.48,bottom},{0.48,0.48,bottom},{-0.48,0.48,bottom},{-bevel,-bevel,0.04},{bevel,-bevel,0.04},{bevel,bevel,0.04},{-bevel,bevel,0.04}}
  local m = shape(p,{{0,1,2,3,0},{4,5,6,7,4},{0,4},{1,5},{2,6},{3,7},{8,9,10,11,8}})
  m.colors = {0xffffffff,0xffffffff,0xffffffff,0xffffffff,0x445566ff,0x445566ff,0x445566ff,0x445566ff,0xffffffff,0xffffffff,0xffffffff,0xffffffff}
  return m
end
meshes[1] = block(-1,0.4)
meshes[2] = block(-2,0.4)
meshes[3] = block(-0.2,0.35)
local crack = meshes[3]
crack.vertexes[13] = iso(-0.4,0.2,0.05)
crack.vertexes[14] = iso(0,-0.1,0.05)
crack.vertexes[15] = iso(0.12,0.3,0.05)
crack.vertexes[16] = iso(0.4,-0.3,0.05)
crack.segments[#crack.segments+1] = {12,13,14,15}
for j = 13,16 do
  crack.colors[j] = 0xffffffff
end
meshes[4] = block(-0.65,0.24)
meshes[5] = shape({{-0.4,-0.48},{0.4,-0.48},{0.48,-0.4},{0.48,0.4},{0.4,0.48},{-0.4,0.48},{-0.48,0.4},{-0.48,-0.4},{-0.4,-0.48,-0.6},{0.4,-0.48,-0.6},{0.48,0.4,-0.6},{-0.48,0.4,-0.6},{-0.2,-0.16,0.03},{0,0.12,0.03},{0.2,-0.16,0.03}},{{0,1,2,3,4,5,6,7,0},{8,9,10,11,8},{0,8},{1,9},{3,10},{6,11},{12,13,14}})
local coin = {vertexes = {},segments = {}}
for side = 0,1 do
  for j = 0,7 do
    local a = j*math.pi/4
    coin.vertexes[#coin.vertexes+1] = iso(math.cos(a)*0.24,(side-0.5)*0.1,0.35+math.sin(a)*0.24)
  end
end
coin.segments = {{0,1,2,3,4,5,6,7,0},{8,9,10,11,12,13,14,15,8},{0,8},{2,10},{4,12},{6,14},{16,17}}
coin.vertexes[17] = iso(0,-0.07,0.2)
coin.vertexes[18] = iso(0,-0.07,0.5)
meshes[6] = coin
meshes[7] = shape({{0,0,0.8},{-0.25,-0.25,0.35},{0.25,-0.25,0.35},{0.25,0.25,0.35},{-0.25,0.25,0.35},{0,0,0}},{{0,1,2,0,3,4,0},{1,5,2,3,5,4,1}})
local cube_points = {{-0.44,-0.44},{0.44,-0.44},{0.44,0.44},{-0.44,0.44},{-0.44,-0.44,0.88},{0.44,-0.44,0.88},{0.44,0.44,0.88},{-0.44,0.44,0.88}}
meshes[8] = shape(cube_points,box)
meshes[9] = shape({{0,0,0.65},{-0.2,-0.2,0.35},{0.2,-0.2,0.35},{0.2,0.2,0.35},{-0.2,0.2,0.35},{0,0,0.1}},{{0,1,2,0,3,4,0},{1,5,2,3,5,4,1}})
meshes[10] = shape({{-0.4,-0.4},{0.4,-0.4},{0.4,0.4},{-0.4,0.4}},{{0,1,2,3,0}})
local ring = {vertexes = {},segments = {{}}}
for j = 0,15 do
  ring.vertexes[j+1] = iso(math.cos(j*math.pi/8)*0.45,math.sin(j*math.pi/8)*0.45,0.03)
  ring.segments[1][j+1] = j
end
ring.segments[1][17] = 0
meshes[11] = ring
meshes[12] = shape({{0,0.4,0.2},{-0.13,-0.18},{0,-0.07,0.1},{0.13,-0.18}},{{0,1,2,3,0},{0,2}})
meshes[13] = shape(cube_points,{{0,1},{2,3},{4,5},{6,7},{0,4},{2,6}})
meshes[14] = {vertexes = {{-1,0},{1,0},{0,-1},{0,1}},segments = {{0,1},{2,3}}}
meshes[15] = shape({{-0.1,-0.1},{0.1,-0.1},{0,0.1},{0,0,0.2}},{{0,1,2,0},{0,3,1},{2,3}})
meshes[16] = ring
meshes[17] = shape({{-0.47,-0.47,0.02},{0.47,-0.47,0.02},{0.47,0.47,0.02},{-0.47,0.47,0.02}},{{0,1},{1,2},{2,3},{3,0}})
for direction = 1,4 do
  for frame = 0,12 do
    local t = frame/12
    local a = t*math.pi/2
    local sn,cs = math.sin(a),math.cos(a)
    local points = {}
    for j = 1,8 do
      local p = cube_points[j]
      local x,y,z = p[1],p[2],p[3] or 0
      local sign = 1
      if direction == 1 or direction == 2 then
        sign = direction == 1 and 1 or -1
        local q = x*sign-0.44
        x,z = (0.44+q*cs+z*sn-0.88*t)*sign,-q*sn+z*cs
      else
        sign = direction == 3 and 1 or -1
        local q = y*sign-0.44
        y,z = (0.44+q*cs+z*sn-0.88*t)*sign,-q*sn+z*cs
      end
      points[j] = {x,y,z}
    end
    meshes[#meshes+1] = shape(points,box)
  end
end

meshes[70] = {vertexes = {{-10,0},{-10,100},{10,100},{10,0},{0,0},{0,130}},segments = {{0,1},{2,3},{4,5}}}
local arc = {vertexes = {},segments = {{}}}
for j = 0,8 do
  local a = j*math.pi/8
  arc.vertexes[j+1] = iso(math.cos(a)*0.6,math.sin(a)*0.6,0.02)
  arc.segments[1][j+1] = j
end
meshes[71] = arc
