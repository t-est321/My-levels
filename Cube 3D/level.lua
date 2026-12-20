local path = "/dynamic/graphics.lua"
local tau = fmath.tau()
local half = fmath.from_fraction(1,2)
local themes = {0x22d3eeff,0x34d399ff,0xfbbf24ff,0xe879f9ff,0xfacc15ff}
local rainbow = {0xff5577ff,0xffaa44ff,0xfacc15ff,0x34d399ff,0x38bdf8ff,0xc084fcff}
local titles = {"FIRST STEPS","SMALL WONDERS","COLOR CIRCUIT","WARP TRANSIT","MASTER EDGE"}
local maps = {
  {"..............",".S###.........","....####......",".......###....",".........###..","...........E.."},
  {"...............",".S#mPQQnnr#c#E.","...##..........","..............."},
  {"................",".S#bBgg#oOgc#E..","...###..###.....","................"},
  {"................",".S##v.#w........","...............","....W##c###E...","................"},
  {"..................",".S#mPQnnr#bBgg....","...##........o....",".............O....",".............c....",".............f....",".............w....","..................",".W##v.##c####E...."}
}
local coin_positions = {
  {3,2,5,2,7,3,10,4,12,5},
  {3,2,4,3,5,2,7,2,9,2,12,2},
  {3,2,5,2,7,2,9,2,10,3,12,2,13,2},
  {3,2,4,2,5,2,8,2,5,4,7,4,9,4,11,4},
  {3,2,4,3,5,2,7,2,10,2,12,2,14,4,3,9,5,9,11,9}
}
local prism_positions = {
  {5,2,8,3,11,5},
  {6,2,9,2,12,2},
  {6,2,9,2,13,2},
  {5,2,8,2,8,4},
  {6,2,11,2,14,3,4,9,10,9}
}
local stages,tiles,coins,prisms,dust = {},{},{},{},{}
local best,best_length,best_time,ranks = {},{},{},{}
local record = {}
local stage,tick,stage_tick,falls,total_falls = 1,0,0,0,0
local total_coins,total_prisms = 0,0
local coin_count,prism_count,combo,combo_until = 0,0,0,0
local mini,blue,orange = false,false,false
local x,y,z,from_x,from_y,from_z = 2fx,2fx,0fx,2fx,2fx,0fx
local target_x,target_y,target_z = 2fx,2fx,0fx
local checkpoint_x,checkpoint_y,checkpoint_z = 2fx,2fx,0fx
local moving,rolling,falling,outro,intro,lock = false,0,0,0,35,10
local checkpoint_mini = false
local restart_latch = false
local direction,queued,restart_charge,warp_lock = 0,0,0,0
local shrink,squash,shake = 1fx,0fx,0fx
local cam_x,cam_y,cam_vx,cam_vy = 650fx,450fx,0fx,0fx
local look_x,look_y = 0fx,0fx
local record_length,record_clock = 0,0
local stage_score = 0
local final,finished = false,false
local goal_x,goal_y = 0,0
local dt_x = {1,-1,0,0}
local dt_y = {0,0,1,-1}
local camera = {camera_x_override = 650fx,camera_y_override = 450fx,camera_distance = -140fx}
local hud = {top_left_line = ""}
local message = {scale = 1fx,dz = 1fx,ticks_before_fade = 36,is_optional = false}
local test_mode = false

local function clamp(a,b,c)
  if a < b then
    return b
  elseif a > c then
    return c
  end
  return a
end

local function screen(gx,gy,gz)
  return 650fx+(gx-gy)*22fx,280fx+(gx+gy)*11fx+gz*22fx
end

local function entity(mesh,color)
  local id = pewpew.new_customizable_entity(650fx,400fx)
  pewpew.customizable_entity_set_mesh(id,path,mesh)
  pewpew.customizable_entity_set_mesh_color(id,color)
  pewpew.customizable_entity_set_mesh_scale(id,0fx)
  return id
end

local function place(id,gx,gy,gz,scale)
  local sx,sy = screen(gx,gy,gz)
  pewpew.entity_set_position(id,sx,sy)
  pewpew.customizable_entity_set_mesh_scale(id,scale)
end

local function say(text,gx,gy,gz)
  local sx,sy = screen(gx,gy,gz)
  pewpew.new_floating_message(sx,sy+30fx,text,message)
end

local function sound(index)
  local sx,sy = screen(x,y,z)
  pewpew.play_sound("/dynamic/sounds.lua",index,sx,sy)
end

local function score(points)
  stage_score = stage_score+points
  pewpew.increase_score_of_player(0,points)
end

local function sparks(color,count)
  local sx,sy = screen(x,y,z)
  for j = 1,count do
    local sn,cs = fmath.sincos(fmath.to_fixedpoint(j)*tau/fmath.to_fixedpoint(count))
    pewpew.add_particle(sx,sy,3fx,cs*2fx,sn*2fx,1fx,color,18)
  end
end

-- Stage data is allocated only during initialization.
for k = 1,5 do
  local data = {}
  for row = 1,#maps[k] do
    local line = maps[k][row]
    for col = 1,#line do
      local code = string.sub(line,col,col)
      if code ~= "." then
        local kind,height = 1,0
        if code == "P" then
          kind,height = 2,1
        elseif code == "Q" then
          kind,height = 2,k == 5 and 2 or 3
        elseif code == "n" or code == "r" then
          height = k == 2 and 3 or 2
        elseif code == "f" then
          kind = 3
        elseif code == "b" or code == "o" or code == "B" or code == "O" then
          kind = 4
        elseif code == "m" or code == "r" or code == "w" or code == "W" or code == "v" or code == "E" or code == "c" then
          kind = 5
        end
        if code == "r" then
          kind = 5
        end
        data[#data+1] = {gx = col,gy = row,height = height,kind = kind,code = code}
      end
    end
  end
  stages[k] = data
  best[k],best_length[k],best_time[k],ranks[k] = {},0,999999,"-"
  for j = 1,1024 do
    best[k][j] = 0
  end
end
for j = 1,1024 do
  record[j] = 0
end
pewpew.set_level_size(1400fx,1100fx)
pewpew.configure_player(0,{shield = 0,camera_x_override = 650fx,camera_y_override = 450fx,camera_distance = -140fx})
local cube = entity(7,themes[1])
local core = entity(8,0xffffffff)
local shadow = entity(9,0x164e6380)
local ripple = entity(10,0x22d3eeff)
local pointer = entity(11,0xffffffff)
local silhouette = entity(12,0xffffff88)
local ghost = entity(7,0x66889966)
local beacon = entity(10,0xffffffff)
local charge = entity(15,0xff7788ff)
local balance = entity(70,0xfbbf24ff)
local beam = entity(69,0xffffff88)
local decorations = {}
for j = 1,6 do
  decorations[j] = entity(1,0x203040ff)
end
for j = 1,64 do
  tiles[j] = {id = entity(0,0xffffffff),trim = entity(16,0x995522ff),glyph = entity(10,0xffffffff),edge = false,gx = 0,gy = 0,height = 0,kind = 1,code = ".",active = false,visible = 0fx,fragile = 0,checkpoint = false,mx = 0fx,my = 0fx}
end
for j = 1,10 do
  coins[j] = {id = entity(5,0xfacc15ff),gx = 0,gy = 0,gz = 0,got = false,active = false,tile = 0}
end
for j = 1,5 do
  prisms[j] = {id = entity(6,0xffffffff),gx = 0,gy = 0,gz = 0,got = false,active = false}
end
for j = 1,24 do
  dust[j] = {id = entity(13,0x334155ff),x = fmath.random_fixedpoint(-320fx,320fx),y = fmath.random_fixedpoint(-230fx,230fx),phase = fmath.random_fixedpoint(0fx,tau)}
end

local function available(tile)
  if not tile.active or tile.fragile < 0 then
    return false
  end
  return (tile.code ~= "B" or blue) and (tile.code ~= "O" or orange)
end

local function tile_at(gx,gy)
  for j = 1,#tiles do
    local tile = tiles[j]
    if available(tile) and fmath.abs_fixedpoint(tile.mx-gx) < fmath.from_fraction(2,5) and fmath.abs_fixedpoint(tile.my-gy) < fmath.from_fraction(2,5) then
      return tile,j
    end
  end
  return nil,0
end

local function base_tile(gx,gy)
  for j = 1,#tiles do
    local tile = tiles[j]
    if tile.active and tile.gx == gx and tile.gy == gy then
      return tile,j
    end
  end
  return nil,0
end

local function refresh_hud()
  hud.top_left_line = "STAGE "..stage.." | "..(stage_tick//30).."s | Coins: "..coin_count.."/"..(#coin_positions[stage]//2).." | Prisms: "..prism_count.."/"..(#prism_positions[stage]//2).." | Falls: "..falls
  pewpew.configure_player_hud(0,hud)
end

local function load_stage(k)
  stage = k
  stage_score = 0
  stage_tick,falls,coin_count,prism_count,combo,combo_until = 0,0,0,0,0,0
  mini,blue,orange = false,false,false
  rolling,falling,outro,intro,lock = 0,0,0,35,10
  moving,queued,restart_charge,warp_lock = false,0,0,0
  record_length,record_clock = 0,0
  shrink,squash = 0fx,0fx
  local data = stages[k]
  for j = 1,#tiles do
    local tile = tiles[j]
    tile.active,tile.fragile,tile.visible,tile.checkpoint = j <= #data,0,0fx,false
    if tile.active then
      local source = data[j]
      tile.gx,tile.gy,tile.height,tile.kind,tile.code = source.gx,source.gy,source.height,source.kind,source.code
      tile.mx,tile.my = fmath.to_fixedpoint(tile.gx),fmath.to_fixedpoint(tile.gy)
      pewpew.customizable_entity_set_mesh(tile.id,path,tile.kind-1)
      pewpew.customizable_entity_set_mesh_scale(tile.id,0fx)
      pewpew.customizable_entity_set_mesh_scale(tile.trim,0fx)
      pewpew.customizable_entity_set_mesh_scale(tile.glyph,0fx)
      if tile.code == "S" then
        x,y,z = tile.mx,tile.my,fmath.to_fixedpoint(tile.height)
      elseif tile.code == "E" then
        goal_x,goal_y = tile.gx,tile.gy
      end
    else
      pewpew.customizable_entity_set_mesh_scale(tile.id,0fx)
      pewpew.customizable_entity_set_mesh_scale(tile.trim,0fx)
      pewpew.customizable_entity_set_mesh_scale(tile.glyph,0fx)
    end
  end
  checkpoint_mini = false
  for j = 1,#tiles do
    local tile = tiles[j]
    tile.edge = false
    if tile.active then
      for d = 1,4 do
        if not base_tile(tile.gx+dt_x[d],tile.gy+dt_y[d]) then
          tile.edge = true
        end
      end
    end
  end
  checkpoint_x,checkpoint_y,checkpoint_z = x,y,z
  for j = 1,#coins do
    local item = coins[j]
    item.active,item.got = j <= #coin_positions[k]//2,false
    if item.active then
      item.gx,item.gy = coin_positions[k][j*2-1],coin_positions[k][j*2]
      local tile,index = base_tile(item.gx,item.gy)
      item.gz,item.tile = tile and tile.height or 0,index
    end
    pewpew.customizable_entity_set_mesh_scale(item.id,0fx)
  end
  for j = 1,#prisms do
    local item = prisms[j]
    item.active,item.got = j <= #prism_positions[k]//2,false
    if item.active then
      item.gx,item.gy = prism_positions[k][j*2-1],prism_positions[k][j*2]
      local tile = base_tile(item.gx,item.gy)
      item.gz = tile and tile.height or 0
    end
    pewpew.customizable_entity_set_mesh_scale(item.id,0fx)
  end
  pewpew.customizable_entity_set_mesh_color(cube,themes[k])
  pewpew.customizable_entity_set_mesh(cube,path,7)
  local sx,sy = screen(x,y,z)
  cam_x,cam_y,cam_vx,cam_vy = sx,sy,0fx,0fx
  say("STAGE "..k..": "..titles[k],x,y,z+2fx)
  refresh_hud()
end

local function begin_fall()
  if falling > 0 or outro > 0 then
    return
  end
  falling = 1
  moving = false
  falls,total_falls = falls+1,total_falls+1
  shake = 3fx
  sound(7)
  sparks(0x88ccffff,8)
end

local function complete()
  local perfect = falls == 0 and coin_count == #coin_positions[stage]//2 and prism_count == #prism_positions[stage]//2
  local rank = "C"
  if falls == 0 and perfect and stage_tick <= 1800 then
    rank = "S"
  elseif falls <= 1 and stage_tick <= 2700 then
    rank = "A"
  elseif falls <= 3 and stage_tick <= 4500 then
    rank = "B"
  end
  ranks[stage] = rank
  local bonus = 1800-stage_tick//3-falls*100
  if bonus < 0 then
    bonus = 0
  end
  if perfect then
    bonus = bonus+1000
    say("PERFECT!",x,y,z+2fx)
  end
  score(bonus)
  total_coins,total_prisms = total_coins+coin_count,total_prisms+prism_count
  if stage_tick < best_time[stage] then
    best_time[stage],best_length[stage] = stage_tick,record_length
    for j = 1,record_length do
      best[stage][j] = record[j]
    end
  end
  say("RANK "..rank.." / BONUS +"..bonus,x,y,z+3fx)
  outro = 1
  moving = false
  sound(2)
end

local function on_arrive()
  sound(target_z > from_z and 1 or 0)
  squash = fmath.from_fraction(1,5)
  local tile = tile_at(x,y)
  if not tile then
    begin_fall()
    return
  end
  local code = tile.code
  if code == "f" and tile.fragile == 0 then
    tile.fragile = 15
  elseif code == "m" then
    mini = true
    sound(8)
    say("MINI CUBE",x,y,z)
  elseif code == "r" then
    mini = false
    sound(8)
  elseif code == "b" or code == "o" then
    if code == "b" then
      blue = not blue
    else
      orange = not orange
    end
    sound(6)
  elseif code == "c" then
    checkpoint_x,checkpoint_y,checkpoint_z = x,y,z
    checkpoint_mini = mini
    if not tile.checkpoint then
      tile.checkpoint = true
      say("CHECKPOINT",x,y,z)
      sound(8)
    end
  elseif (code == "w" or code == "W") and tick > warp_lock then
    for j = 1,#tiles do
      local other = tiles[j]
      if other.active and ((code == "w" and other.code == "W") or (code == "W" and other.code == "w")) then
        sparks(themes[stage],12)
        x,y,z = other.mx,other.my,fmath.to_fixedpoint(other.height)
        warp_lock,lock = tick+24,10
        shake = 3fx
        sound(8)
        sparks(themes[stage],12)
        break
      end
    end
  elseif code == "E" then
    if prism_count == #prism_positions[stage]//2 then
      complete()
    else
      say("COLLECT ALL PRISMS",x,y,z)
    end
  end
  if target_z > from_z then
    shake = 1fx
  end
  local sx,sy = screen(x,y,z)
  pewpew.add_particle(sx,sy,1fx,0fx,0fx,1fx,themes[stage],12)
end

local function start_roll(dir)
  if dir == 0 then
    return
  end
  local nx,ny = x+fmath.to_fixedpoint(dt_x[dir]),y+fmath.to_fixedpoint(dt_y[dir])
  local tile = tile_at(nx,ny)
  if tile and tile.code == "n" and not mini then
    say("MINI CUBE REQUIRED",x,y,z)
    lock = 8
    return
  end
  local height = tile and fmath.to_fixedpoint(tile.height) or z
  if height-z > (mini and 2fx or 1fx) then
    lock = 6
    return
  end
  from_x,from_y,from_z = x,y,z
  target_x,target_y,target_z = nx,ny,height
  direction,rolling,moving = dir,1,true
end

local function collectibles()
  for group = 1,2 do
    local items = group == 1 and coins or prisms
    for j = 1,#items do
      local item = items[j]
      if item.active and not item.got then
        local gx,gy = fmath.to_fixedpoint(item.gx),fmath.to_fixedpoint(item.gy)
        if group == 1 and item.tile > 0 then
          gx,gy = tiles[item.tile].mx,tiles[item.tile].my
        end
        local bob = fmath.sincos(fmath.to_fixedpoint(tick+j*7)/15fx)/8fx
        place(item.id,gx,gy,fmath.to_fixedpoint(item.gz)+bob,1fx)
        pewpew.customizable_entity_set_mesh_angle(item.id,fmath.to_fixedpoint(tick)/12fx,1fx,1fx,1fx)
        if group == 2 then
          pewpew.customizable_entity_set_mesh_color(item.id,rainbow[(tick//6+j)%6+1])
        end
        if falling == 0 and fmath.abs_fixedpoint(x-gx) < half and fmath.abs_fixedpoint(y-gy) < half and fmath.abs_fixedpoint(z-fmath.to_fixedpoint(item.gz)) < half then
          item.got = true
          pewpew.customizable_entity_set_mesh_scale(item.id,0fx)
          if group == 1 then
            combo = tick <= combo_until and combo+1 or 1
            if combo > 4 then
              combo = 4
            end
            combo_until = tick+90
            coin_count = coin_count+1
            score(100*combo)
            sound(combo+1)
            say("+100 x"..combo,x,y,z)
            sparks(0xfacc15ff,8)
          else
            prism_count = prism_count+1
            score(500)
            sound(5)
            sparks(themes[stage],12)
            say("+500",x,y,z)
          end
          refresh_hud()
        end
      end
    end
  end
end

local function render_world()
  for j = 1,#tiles do
    local tile = tiles[j]
    if tile.active then
      local code = tile.code
      local gx,gy,gz = tile.mx,tile.my,fmath.to_fixedpoint(tile.height)
      local wanted = available(tile) and 1fx or 0fx
      if code == "g" and (fmath.abs_fixedpoint(x-gx)+fmath.abs_fixedpoint(y-gy) > 2fx) then
        wanted = 0fx
      end
      if intro > 0 then
        wanted = wanted*clamp(fmath.from_fraction(35-intro-j%8,12),0fx,1fx)
      end
      tile.visible = tile.visible+(wanted-tile.visible)/3fx
      local color = themes[stage]
      if tile.height > 0 then
        color = 0xcbd5e1ff
      elseif code == "b" or code == "B" then
        color = 0x3b82f6ff
      elseif code == "o" or code == "O" then
        color = 0xfb923cff
      elseif code == "g" then
        color = 0x6688bb88
      elseif code == "m" or code == "r" then
        color = 0xa78bfaff
      elseif code == "c" and tile.checkpoint then
        color = 0x4ade80ff
      elseif code == "w" or code == "W" then
        color = 0xf0abfcff
      elseif code == "E" then
        color = rainbow[(tick//5)%6+1]
      end
      if tile.fragile > 0 then
        gx = gx+fmath.from_fraction(tick%2 == 0 and 1 or -1,20)
      elseif tile.fragile < 0 then
        gz = gz-fmath.from_fraction(90+tile.fragile,8)
      end
      if (code == "b" or code == "o") and fmath.abs_fixedpoint(x-gx)+fmath.abs_fixedpoint(y-gy) < half then
        gz = gz-fmath.from_fraction(1,10)
      end
      place(tile.id,gx,gy,gz,tile.visible)
      pewpew.customizable_entity_set_mesh_color(tile.id,color)
      place(tile.trim,gx,gy,gz,tile.edge and tile.visible or 0fx)
      local special = code == "w" or code == "W" or code == "m" or code == "r" or code == "c" or code == "E"
      local pulse = fmath.sincos(fmath.to_fixedpoint(tick+j)/12fx)
      place(tile.glyph,gx,gy,gz+fmath.from_fraction(1,10),special and tile.visible*(1fx+pulse/8fx) or 0fx)
      pewpew.customizable_entity_set_mesh_angle(tile.glyph,fmath.to_fixedpoint(tick)/30fx,0fx,0fx,1fx)
      pewpew.customizable_entity_set_mesh_color(tile.glyph,color)
    end
  end
  local sn = fmath.sincos(fmath.to_fixedpoint(tick)/12fx)
  place(beacon,fmath.to_fixedpoint(goal_x),fmath.to_fixedpoint(goal_y),1fx+sn/4fx,prism_count == #prism_positions[stage]//2 and 1fx+sn/6fx or 0fx)
  pewpew.customizable_entity_set_mesh_color(beacon,rainbow[(tick//5)%6+1])
  for j = 1,#decorations do
    local bob = fmath.sincos(fmath.to_fixedpoint(tick+j*20)/40fx)/8fx
    place(decorations[j],fmath.to_fixedpoint(j*3),-2fx,bob,1fx)
  end
  place(beam,fmath.to_fixedpoint(goal_x),fmath.to_fixedpoint(goal_y),0fx,outro > 0 and 1fx or 0fx)
  for j = 1,#dust do
    local item = dust[j]
    local ds,dc = fmath.sincos(item.phase+fmath.to_fixedpoint(tick)/180fx)
    pewpew.entity_set_position(item.id,cam_x+item.x+ds*8fx,cam_y+item.y+dc*12fx)
    pewpew.customizable_entity_set_mesh_scale(item.id,half)
  end
end

local function render_cube()
  local wanted = mini and half or 1fx
  if lock > 0 and shrink < wanted then
    shrink = clamp(shrink+fmath.from_fraction(1,10),0fx,wanted)
  else
    shrink = shrink+(wanted-shrink)/4fx
  end
  squash = squash*3fx/4fx
  local cube_z = z
  if outro > 0 then
    cube_z = z+fmath.from_fraction(outro,8)
  end
  place(cube,x,y,cube_z,shrink)
  pewpew.customizable_entity_set_mesh_xyz_scale(cube,shrink*(1fx+squash),shrink*(1fx-squash),shrink)
  place(core,x,y,cube_z,shrink)
  pewpew.customizable_entity_set_mesh_angle(core,-fmath.to_fixedpoint(tick)/50fx,1fx,1fx,1fx)
  local underneath = tile_at(x,y)
  local shadow_scale = falling > 0 and clamp(1fx-fmath.from_fraction(falling,35),0fx,1fx) or shrink/(1fx+clamp(z,0fx,4fx)/6fx)
  pewpew.customizable_entity_set_mesh_color(shadow,z > 1fx and 0x164e6355 or 0x164e6388)
  place(shadow,x,y,underneath and fmath.to_fixedpoint(underneath.height) or 0fx,shadow_scale)
  place(ripple,x,y,z,not moving and falling == 0 and (1fx+fmath.sincos(fmath.to_fixedpoint(tick)/10fx)/10fx) or 0fx)
  local obscured = false
  for j = 1,#tiles do
    local tile = tiles[j]
    if tile.active and tile.kind == 2 and fmath.to_fixedpoint(tile.height) > z then
      local sx,sy = screen(tile.mx,tile.my,fmath.to_fixedpoint(tile.height))
      local cx,cy = screen(x,y,z)
      if fmath.abs_fixedpoint(sx-cx) < 25fx and sy < cy and cy-sy < 60fx then
        obscured = true
      end
    end
  end
  place(silhouette,x,y,z+1fx,obscured and shrink or 0fx)
  local tx,ty = fmath.to_fixedpoint(goal_x),fmath.to_fixedpoint(goal_y)
  local nearest = 999fx
  for j = 1,#prisms do
    local item = prisms[j]
    if item.active and not item.got then
      local dx,dy = fmath.to_fixedpoint(item.gx)-x,fmath.to_fixedpoint(item.gy)-y
      local distance = fmath.abs_fixedpoint(dx)+fmath.abs_fixedpoint(dy)
      if distance < nearest then
        nearest,tx,ty = distance,fmath.to_fixedpoint(item.gx),fmath.to_fixedpoint(item.gy)
      end
    end
  end
  local ax,ay = (tx-x)-(ty-y),(tx-x)+(ty-y)
  place(pointer,x,y,z+2fx,half)
  pewpew.customizable_entity_set_mesh_angle(pointer,fmath.atan2(ay,ax)-tau/4fx,0fx,0fx,1fx)
  place(charge,x,y,z+1fx,fmath.from_fraction(restart_charge,30))
  place(balance,x,y,z,rolling > 0 and rolling <= 2 and 1fx or 0fx)
end

local function record_ghost()
  record_clock = record_clock+1
  if record_clock >= 6 and record_length < 1024 then
    record_clock = 0
    record_length = record_length+1
    local gx = clamp(fmath.to_int(x*16fx),0,511)
    local gy = clamp(fmath.to_int(y*16fx),0,511)
    local gz = clamp(fmath.to_int((z+8fx)*16fx),0,255)
    record[record_length] = gx+gy*512+gz*262144
  end
  local sample = stage_tick//6
  if sample >= 1 and sample <= best_length[stage] then
    local packed = best[stage][sample]
    local gx,gy,gz = packed%512,(packed//512)%512,packed//262144
    place(ghost,fmath.from_fraction(gx,16),fmath.from_fraction(gy,16),fmath.from_fraction(gz,16)-8fx,mini and half or 1fx)
  else
    pewpew.customizable_entity_set_mesh_scale(ghost,0fx)
  end
end

local function update()
  if finished then
    return
  end
  tick,stage_tick = tick+1,stage_tick+1
  local move_angle,move_distance,shoot_angle,shoot_distance = pewpew.get_player_inputs(0)
  if shoot_distance > half and not restart_latch then
    restart_charge = restart_charge+1
  else
    restart_charge = 0
    if shoot_distance <= half then
      restart_latch = false
    end
  end
  if restart_charge >= 30 then
    restart_latch = true
    pewpew.increase_score_of_player(0,-stage_score)
    if outro > 0 then
      total_coins,total_prisms = total_coins-coin_count,total_prisms-prism_count
    end
    load_stage(stage)
    return
  end
  local dir = 0
  if move_distance > fmath.from_fraction(1,4) then
    local sn,cs = fmath.sincos(move_angle)
    local gx,gy = cs+sn*2fx,-cs+sn*2fx
    if fmath.abs_fixedpoint(gx) > fmath.abs_fixedpoint(gy) then
      dir = gx > 0fx and 1 or 2
    else
      dir = gy > 0fx and 3 or 4
    end
    look_x,look_y = cs*14fx,sn*14fx
  else
    look_x,look_y = look_x*3fx/4fx,look_y*3fx/4fx
  end
  if intro > 0 then
    intro = intro-1
  end
  for j = 1,#tiles do
    local tile = tiles[j]
    if tile.active then
      local old_x,old_y = tile.mx,tile.my
      if tile.code == "v" then
        local sn = fmath.sincos(fmath.to_fixedpoint(stage_tick)/22fx-tau/4fx)
        tile.mx = fmath.to_fixedpoint(tile.gx)+1fx+sn
        tile.my = fmath.to_fixedpoint(tile.gy)
        if not moving and falling == 0 and fmath.abs_fixedpoint(x-old_x) < half and fmath.abs_fixedpoint(y-old_y) < half then
          x,y = tile.mx,tile.my
        end
      end
      if tile.fragile > 0 then
        tile.fragile = tile.fragile-1
        if tile.fragile == 0 then
          tile.fragile = -90
        end
      elseif tile.fragile < 0 then
        tile.fragile = tile.fragile+1
      end
    end
  end
  if outro > 0 then
    outro = outro+1
    if outro == 8 or outro == 16 or outro == 24 then
      sound(2+outro//8)
    end
    if outro >= 60 then
      if stage < 5 then
        load_stage(stage+1)
        return
      elseif not final then
        final = true
        say("VICTORY / COINS "..total_coins.." / PRISMS "..total_prisms,x,y,z+3fx)
        say("FALLS "..total_falls.." / RANKS "..table.concat(ranks," "),x,y,z+5fx)
        say("SCORE "..pewpew.get_score_of_player(0),x,y,z+7fx)
      elseif outro >= 180 then
        finished = true
        if not test_mode then
          pewpew.stop_game()
        end
      end
    end
  elseif falling > 0 then
    falling = falling+1
    z = z-fmath.from_fraction(falling,50)
    if falling >= 30 then
      x,y,z = checkpoint_x,checkpoint_y,checkpoint_z
      falling,lock,shrink,queued = 0,10,0fx,0
      mini = checkpoint_mini
      local tile = tile_at(x,y)
      if not tile then
        blue,orange = true,true
      end
      pewpew.customizable_entity_set_mesh(cube,path,7)
    end
  elseif intro == 0 then
    if lock > 0 then
      lock = lock-1
    elseif moving then
      rolling = rolling+1
      if rolling >= 12 and dir ~= 0 then
        queued = dir
      end
      local t = clamp(fmath.from_fraction(rolling-2,12),0fx,1fx)
      x,y,z = from_x+(target_x-from_x)*t,from_y+(target_y-from_y)*t,from_z+(target_z-from_z)*t
      local frame = clamp(rolling-2,0,12)
      pewpew.customizable_entity_set_mesh(cube,path,17+(direction-1)*13+frame)
      if rolling >= 14 then
        x,y,z = target_x,target_y,target_z
        moving,rolling = false,0
        pewpew.customizable_entity_set_mesh(cube,path,7)
        on_arrive()
      end
    else
      if not tile_at(x,y) then
        begin_fall()
      else
        local next_dir = queued ~= 0 and queued or dir
        queued = 0
        start_roll(next_dir)
      end
    end
    if falling == 0 and outro == 0 then
      collectibles()
    end
  end
  render_world()
  render_cube()
  record_ghost()
  local sx,sy = screen(x,y,falling > 0 and checkpoint_z or z)
  cam_vx = (cam_vx+(sx+look_x-cam_x)/12fx)*3fx/4fx
  cam_vy = (cam_vy+(sy+look_y-cam_y)/12fx)*3fx/4fx
  cam_vx,cam_vy = clamp(cam_vx,-18fx,18fx),clamp(cam_vy,-18fx,18fx)
  cam_x,cam_y = cam_x+cam_vx,cam_y+cam_vy
  shake = shake*3fx/4fx
  local impulse = tick%2 == 0 and shake or -shake
  camera.camera_x_override,camera.camera_y_override = cam_x+impulse,cam_y-impulse
  camera.camera_distance = -100fx-clamp(z,0fx,4fx)*12fx
  pewpew.configure_player(0,camera)
  if tick%15 == 0 then
    refresh_hud()
  end
end
load_stage(1)
pewpew.add_update_callback(update)
