local path = "/dynamic/graphics.lua"
local rings,targets,lasers,shots = {},{},{},{}
local tick,wave,multiplier,shield = 0,1,1,5
local speed = 8fx
local px,py,vx,vy = 0fx,0fx,0fx,0fx
local camera_x,camera_y = 500fx,400fx
local camera = {camera_x_override = 500fx,camera_y_override = 400fx}
local aim_x,aim_y = 0fx,0fx
local fire_clock,spawn_clock,repair_clock = 0,45,180
local immune,finished = 0,false
local tau = fmath.tau()
local stars,clouds,debris,rails = {},{},{},{}
local bank,pitch,reticle_x,reticle_y = 0fx,0fx,0fx,0fx
local combo,combo_until = 0,0
local fire_interval = 5
local test_mode = false
local configuration = {shield = 5}
local message = {scale = 1fx,dz = 1fx,ticks_before_fade = 25,is_optional = false}

local function sound(index)
  pewpew.play_sound("/dynamic/sounds.lua",index,500fx+px,400fx+py)
end

local function clamp(value,low,high)
  if value < low then
    return low
  elseif value > high then
    return high
  end
  return value
end

local function mesh(index,color)
  local id = pewpew.new_customizable_entity(500fx,400fx)
  pewpew.customizable_entity_set_mesh(id,path,index)
  pewpew.customizable_entity_set_mesh_color(id,color)
  pewpew.customizable_entity_set_mesh_scale(id,0fx)
  return id
end

local function hide(item)
  item.active = false
  item.age = 0
  pewpew.customizable_entity_set_mesh_scale(item.id,0fx)
  pewpew.customizable_entity_skip_mesh_attributes_interpolation(item.id)
end

local function project(id,x,y,z)
  local scale = 100fx/clamp(z,50fx,2400fx)
  pewpew.entity_set_position(id,500fx+x*scale,400fx+y*scale)
  pewpew.customizable_entity_set_mesh_scale(id,scale)
end

local function pool(count,index,color)
  local result = {}
  for j = 1,count do
    result[j] = {id = mesh(index,color),active = false,x = 0fx,y = 0fx,z = 0fx,dx = 0fx,dy = 0fx,base_x = 0fx,base_y = 0fx,phase = 0fx,angle = 0fx,kind = 1,age = 0,fired = false,old_x = 0fx,old_y = 0fx,old_z = 0fx,hp = 1,elite = false}
  end
  return result
end

local function free_slot(items)
  for j = 1,#items do
    if not items[j].active then
      return items[j]
    end
  end
  return nil
end

local function award(points)
  pewpew.increase_score_of_player(0,points*multiplier)
end

local function burst(item,color)
  local scale = 100fx/clamp(item.z,50fx,2400fx)
  pewpew.create_explosion(500fx+item.x*scale,400fx+item.y*scale,color,1fx,12)
end

local function spawn(kind)
  local item = free_slot(targets)
  if not item then
    return
  end
  item.active,item.kind,item.age,item.fired = true,kind,0,false
  item.base_x = fmath.random_fixedpoint(-260fx,260fx)
  item.base_y = fmath.random_fixedpoint(-165fx,165fx)
  item.x,item.y,item.z = item.base_x,item.base_y,2000fx
  item.phase = fmath.random_fixedpoint(0fx,tau)
  item.angle = 0fx
  item.old_x,item.old_y,item.old_z = item.x,item.y,item.z
  item.elite = kind == 1 and wave >= 3 and fmath.random_int(1,4) == 1
  item.hp = item.elite and 2 or 1
  if kind == 4 then
    item.base_x = clamp(px+fmath.random_fixedpoint(-100fx,100fx),-250fx,250fx)
    item.base_y = clamp(py+fmath.random_fixedpoint(-80fx,80fx),-160fx,160fx)
    item.x,item.y = item.base_x,item.base_y
  end
  local index,color = 2,0xff506dff
  if kind == 2 then
    index,color = 3,0xc084fcff
  elseif kind == 3 then
    index,color = 4,0xe879f9ff
  elseif kind == 4 then
    index,color = 8,0xfbbf24ff
  end
  if item.elite then
    color = 0xffb86bff
  end
  pewpew.customizable_entity_set_mesh(item.id,path,index)
  pewpew.customizable_entity_set_mesh_color(item.id,color)
  pewpew.customizable_entity_set_mesh_angle(item.id,0fx,0fx,0fx,1fx)
  project(item.id,item.x,item.y,item.z)
  pewpew.customizable_entity_skip_mesh_attributes_interpolation(item.id)
end

local function slab(origin,delta,extent,low,high)
  if fmath.abs_fixedpoint(delta) < fmath.from_fraction(1,4096) then
    return low,high,fmath.abs_fixedpoint(origin) <= extent
  end
  local a,b = (-extent-origin)/delta,(extent-origin)/delta
  if a > b then
    a,b = b,a
  end
  if a > low then
    low = a
  end
  if b < high then
    high = b
  end
  return low,high,low <= high
end

local function swept(item,x,y,z,old_x,old_y,old_z,padding)
  local ox,oy,oz = old_x-item.old_x,old_y-item.old_y,old_z-item.old_z
  local dx,dy,dz = x-item.x-ox,y-item.y-oy,z-item.z-oz
  local ex,ey,ez = 30fx+padding,25fx+padding,24fx+padding
  if item.kind == 2 then
    ey = 95fx+padding
  elseif item.kind == 3 then
    local sn,cs = fmath.sincos(item.angle)
    ox,oy = ox*cs+oy*sn,-ox*sn+oy*cs
    dx,dy = dx*cs+dy*sn,-dx*sn+dy*cs
    ex,ey = 110fx+padding,20fx+padding
  elseif item.kind == 4 then
    ex,ey,ez = 46fx,46fx,24fx
  elseif item.kind == 5 then
    ex,ey,ez = 7fx+padding,7fx+padding,9fx+padding
  end
  local low,high,ok = slab(ox,dx,ex,0fx,1fx)
  if not ok then
    return false
  end
  low,high,ok = slab(oy,dy,ey,low,high)
  if not ok then
    return false
  end
  low,high,ok = slab(oz,dz,ez,low,high)
  return ok,low
end

pewpew.set_level_size(1000fx,800fx)
-- Negative distance moves the camera away.
pewpew.configure_player(0,{shield = 5,camera_x_override = 500fx,camera_y_override = 400fx,camera_distance = -220fx})
local fighter = mesh(0,0x7dd3fcff)
local reticle = mesh(7,0x86efacff)
local exhaust_left = mesh(15,0x38bdf8ff)
local exhaust_right = mesh(15,0x38bdf8ff)
local shield_mesh = mesh(8,0x38bdf8ff)
local horizon = mesh(12,0x164e63ff)
local vanishing = mesh(13,0x226078ff)
local frame = mesh(16,0x164e63ff)
pewpew.customizable_entity_set_mesh_scale(horizon,1fx)
pewpew.customizable_entity_set_mesh_scale(vanishing,1fx)
pewpew.customizable_entity_set_mesh_scale(frame,1fx)
rails[1] = mesh(11,0x123b50ff)
pewpew.customizable_entity_set_mesh_scale(rails[1],1fx)
for j = 1,64 do
  stars[j] = {id = mesh(9,0x64748bff),x = fmath.random_fixedpoint(-3000fx,3000fx),y = fmath.random_fixedpoint(-2200fx,2200fx),z = fmath.random_fixedpoint(50fx,2000fx),streak = false}
end
for j = 1,8 do
  clouds[j] = {id = mesh(10,j%2 == 0 and 0x18152fff or 0x102b35ff),x = fmath.random_fixedpoint(-380fx,380fx),y = fmath.random_fixedpoint(-250fx,250fx),phase = fmath.to_fixedpoint(j)*tau/8fx}
end
for j = 1,12 do
  debris[j] = {id = mesh(17,0x334155ff),x = fmath.random_fixedpoint(-900fx,900fx),y = fmath.random_fixedpoint(-650fx,650fx),z = fmath.random_fixedpoint(100fx,2000fx),angle = fmath.random_fixedpoint(0fx,tau)}
end
targets = pool(32,2,0xff506dff)
lasers = pool(64,5,0x4ade80ff)
shots = pool(32,6,0xfb923cff)
for j = 1,16 do
  rings[j] = {id = mesh(1,0x164e63ff),z = 50fx+fmath.to_fixedpoint(j-1)*fmath.from_fraction(1950,16),marker = mesh(14,0x0e7490ff)}
end

local function hurt()
  if tick < immune or finished or tick < 90 then
    return
  end
  immune = tick+45
  sound(2)
  shield = shield-1
  multiplier = 1
  combo,combo_until = 0,0
  fire_interval = 5
  configuration.shield = shield
  pewpew.configure_player(0,configuration)
  pewpew.create_explosion(500fx+px,400fx+py,0xff506dff,1fx,18)
  if shield <= 0 then
    sound(5)
    finished = true
    pewpew.new_floating_message(500fx,400fx,"FLIGHT LOST",message)
    if not test_mode then
      pewpew.stop_game()
    end
  end
end

local function shoot()
  sound(0)
  for side = -1,1,2 do
    local bolt = free_slot(lasers)
    if bolt then
      bolt.active = true
      bolt.x,bolt.y,bolt.z = px+fmath.to_fixedpoint(side)*17fx,py,100fx
      bolt.old_x,bolt.old_y,bolt.old_z = bolt.x,bolt.y,bolt.z
      bolt.dx = (aim_x-bolt.x)*64fx/800fx
      bolt.dy = (aim_y-bolt.y)*64fx/800fx
      project(bolt.id,bolt.x,bolt.y,bolt.z)
      pewpew.customizable_entity_skip_mesh_attributes_interpolation(bolt.id)
    end
  end
end

local function enemy_fire(item)
  sound(7)
  local count = wave >= 4 and 3 or 1
  for j = 1,count do
    local shot = free_slot(shots)
    if shot then
      shot.active,shot.kind = true,5
      shot.x,shot.y,shot.z = item.x,item.y,item.z
      shot.old_x,shot.old_y,shot.old_z = shot.x,shot.y,shot.z
      local travel = clamp((item.z-100fx)/30fx,1fx,100fx)
      local spread = count == 1 and 0fx or fmath.to_fixedpoint(j-2)*38fx
      local target_x = clamp(px+vx*travel/3fx+spread,-320fx,320fx)
      local target_y = clamp(py+vy*travel/3fx,-220fx,220fx)
      shot.dx,shot.dy = (target_x-item.x)/travel,(target_y-item.y)/travel
      project(shot.id,shot.x,shot.y,shot.z)
      pewpew.customizable_entity_skip_mesh_attributes_interpolation(shot.id)
    end
  end
end

local function background()
  local pulse = fmath.sincos(fmath.to_fixedpoint(tick)/40fx)
  pewpew.customizable_entity_set_mesh_scale(horizon,1fx+pulse/12fx)
  pewpew.customizable_entity_set_mesh_angle(vanishing,fmath.to_fixedpoint(tick)/240fx,0fx,0fx,1fx)
  for j = 1,#stars do
    local star = stars[j]
    star.z = star.z-speed*2fx
    if star.z < 50fx then
      star.z = star.z+1950fx
      star.x,star.y = fmath.random_fixedpoint(-3000fx,3000fx),fmath.random_fixedpoint(-2200fx,2200fx)
    end
    local scale = 100fx/star.z
    local x,y = 500fx+(star.x-px/3fx)*scale,400fx+(star.y-py/3fx)*scale
    pewpew.entity_set_position(star.id,x,y)
    local streak = star.z < 350fx
    if streak ~= star.streak then
      pewpew.customizable_entity_set_mesh(star.id,path,streak and 18 or 9)
      star.streak = streak
    end
    pewpew.customizable_entity_set_mesh_angle(star.id,fmath.atan2(y-400fx,x-500fx),0fx,0fx,1fx)
    local twinkle = fmath.sincos(fmath.to_fixedpoint(tick+j*17)/20fx)
    local size = clamp(scale*3fx,1fx,3fx)*(1fx+twinkle/5fx)
    if x < 40fx or x > 960fx or y < 40fx or y > 760fx then
      size = 0fx
    end
    pewpew.customizable_entity_set_mesh_scale(star.id,size)
    pewpew.customizable_entity_skip_mesh_attributes_interpolation(star.id)
  end
  for j = 1,#clouds do
    local cloud = clouds[j]
    local sn,cs = fmath.sincos(fmath.to_fixedpoint(tick)/300fx+cloud.phase)
    pewpew.entity_set_position(cloud.id,500fx+cloud.x-px/20fx+sn*8fx,400fx+cloud.y-py/20fx)
    pewpew.customizable_entity_set_mesh_scale(cloud.id,1fx+cs/8fx)
  end
  for j = 1,#debris do
    local item = debris[j]
    item.z = item.z-speed
    if item.z < 50fx then
      item.z = item.z+1950fx
    end
    item.angle = (item.angle+tau/240fx)%tau
    project(item.id,item.x,item.y,item.z)
    pewpew.customizable_entity_set_mesh_angle(item.id,item.angle,0fx,0fx,1fx)
    pewpew.customizable_entity_skip_mesh_attributes_interpolation(item.id)
  end
end

local function update()
  if finished then
    return
  end
  tick = tick+1
  local old_px,old_py = px,py
  if combo > 0 and tick > combo_until then
    combo = 0
  end
  if tick%30 == 0 then
    award(5)
  end
  background()
  if tick%450 == 0 then
    wave = wave+1
    sound(4)
    speed = clamp(8fx+fmath.to_fixedpoint(wave-1)*2fx,8fx,26fx)
    award(100)
    pewpew.new_floating_message(500fx,670fx,"WAVE "..wave,message)
  end
  local move_angle,move_distance,shoot_angle,shoot_distance = pewpew.get_player_inputs(0)
  if move_distance < fmath.from_fraction(1,10) then
    move_distance = 0fx
  end
  local ms,mc = fmath.sincos(move_angle)
  vx = (vx*3fx+mc*move_distance*8fx)/4fx
  vy = (vy*3fx+ms*move_distance*8fx)/4fx
  if move_distance == 0fx then
    vx,vy = vx*3fx/4fx,vy*3fx/4fx
  end
  px,py = clamp(px+vx,-320fx,320fx),clamp(py+vy,-220fx,220fx)
  if px == -320fx or px == 320fx then
    vx = 0fx
  end
  if py == -220fx or py == 220fx then
    vy = 0fx
  end
  camera_x = camera_x+(500fx+px-camera_x)/8fx
  camera_y = camera_y+(400fx+py-camera_y)/8fx
  camera.camera_x_override,camera.camera_y_override = camera_x,camera_y
  pewpew.configure_player(0,camera)
  pewpew.entity_set_position(fighter,500fx+px,400fx+py)
  local size = 1fx
  if tick < immune and tick%6 < 3 then
    size = 0fx
  end
  pewpew.customizable_entity_set_mesh_scale(fighter,size)
  bank = (bank*5fx-vx/12fx)/6fx
  pitch = (pitch*5fx+vy/30fx)/6fx
  pewpew.customizable_entity_set_mesh_angle(fighter,bank,0fx,1fx,0fx)
  pewpew.customizable_entity_set_mesh_xyz_scale(fighter,size,size*(1fx+pitch),size)
  pewpew.customizable_entity_set_mesh_color(fighter,shield <= 2 and 0xfb923cff or 0x7dd3fcff)
  for side = -1,1,2 do
    local id = side == -1 and exhaust_left or exhaust_right
    pewpew.entity_set_position(id,500fx+px+fmath.to_fixedpoint(side)*10fx,380fx+py)
    local flicker = tick%3 == 0 and fmath.from_fraction(4,5) or 1fx
    pewpew.customizable_entity_set_mesh_scale(id,flicker*(1fx+move_distance/2fx))
  end
  pewpew.entity_set_position(shield_mesh,500fx+px,400fx+py)
  local bubble = tick < immune and fmath.from_fraction(3,5) or 0fx
  pewpew.customizable_entity_set_mesh_scale(shield_mesh,bubble)
  pewpew.customizable_entity_set_mesh_color(frame,tick < immune and 0x7f1d3dff or 0x164e63ff)
  local ss,sc = fmath.sincos(shoot_angle)
  aim_x,aim_y = sc*shoot_distance*300fx,ss*shoot_distance*210fx
  for j = 1,#targets do
    local enemy = targets[j]
    if enemy.active and enemy.kind == 1 and enemy.z > 300fx and enemy.z < 1600fx and fmath.abs_fixedpoint(enemy.x-aim_x) < 65fx and fmath.abs_fixedpoint(enemy.y-aim_y) < 55fx then
      aim_x,aim_y = (aim_x*3fx+enemy.x)/4fx,(aim_y*3fx+enemy.y)/4fx
      break
    end
  end
  reticle_x,reticle_y = (reticle_x*2fx+aim_x)/3fx,(reticle_y*2fx+aim_y)/3fx
  aim_x,aim_y = reticle_x,reticle_y
  project(reticle,aim_x,aim_y,900fx)
  pewpew.customizable_entity_set_mesh_color(reticle,shoot_distance > fmath.from_fraction(1,5) and 0x4ade80ff or 0x94a3b8ff)
  pewpew.customizable_entity_set_mesh_scale(reticle,1fx)
  fire_clock = fire_clock-1
  if shoot_distance > fmath.from_fraction(1,5) and fire_clock <= 0 then
    shoot()
    fire_clock = fire_interval
  end
  for j = 1,#rings do
    local ring = rings[j]
    ring.z = ring.z-speed
    if ring.z < 50fx then
      ring.z = ring.z+1950fx
    end
    project(ring.id,0fx,0fx,ring.z)
    local color = j%2 == 0 and 0x164e63ff or 0x29234aff
    if ring.z < 400fx then
      color = j%2 == 0 and 0x23738aff or 0x49336aff
    elseif ring.z > 1400fx then
      color = 0x102536ff
    end
    if tick%60 < 5 then
      color = 0x22556aff
    end
    pewpew.customizable_entity_set_mesh_color(ring.id,color)
    project(ring.marker,0fx,-230fx,ring.z)
    pewpew.customizable_entity_skip_mesh_attributes_interpolation(ring.marker)
    pewpew.customizable_entity_skip_mesh_attributes_interpolation(ring.id)
  end
  spawn_clock,repair_clock = spawn_clock-1,repair_clock-1
  if spawn_clock <= 0 then
    local kind = fmath.random_int(1,5)
    if kind > 3 then
      kind = 1
    end
    spawn(kind)
    spawn_clock = 65-wave*3
    if spawn_clock < 16 then
      spawn_clock = 16
    end
  end
  if repair_clock <= 0 then
    spawn(4)
    repair_clock = 270
  end
  for j = 1,#targets do
    local item = targets[j]
    if item.active then
      item.old_x,item.old_y,item.old_z = item.x,item.y,item.z
      item.z,item.age = item.z-speed,item.age+1
      if item.kind == 1 then
        local s,c = fmath.sincos(item.phase+fmath.to_fixedpoint(item.age)/18fx)
        item.x,item.y = item.base_x+s*42fx,item.base_y+c*25fx
        if not item.fired and item.z < 700fx then
          item.fired = true
          enemy_fire(item)
        end
      elseif item.kind == 3 then
        item.angle = (item.angle+tau/180fx)%tau
        pewpew.customizable_entity_set_mesh_angle(item.id,item.angle,0fx,0fx,1fx)
      end
      if item.kind == 4 and swept(item,px,py,100fx,old_px,old_py,100fx,0fx) and (px-item.x)*(px-item.x)+(py-item.y)*(py-item.y) < 46fx*46fx then
        sound(3)
        award(shield >= 8 and 200 or 100)
        multiplier = multiplier+1
        if multiplier > 8 then
          multiplier = 8
        end
        if shield < 8 then
          shield = shield+1
        end
        fire_interval = multiplier >= 4 and 4 or 5
        configuration.shield = shield
        pewpew.configure_player(0,configuration)
        pewpew.new_floating_message(500fx,670fx,"REPAIR / MULTIPLIER UP",message)
        hide(item)
      elseif item.kind ~= 4 and swept(item,px,py,100fx,old_px,old_py,100fx,12fx) then
        hurt()
        hide(item)
        if finished then
          return
        end
      elseif item.z < 50fx then
        hide(item)
      end
      if item.active then
        project(item.id,item.x,item.y,item.z)
      end
    end
  end
  for j = 1,#lasers do
    local bolt = lasers[j]
    if bolt.active then
      bolt.old_x,bolt.old_y,bolt.old_z = bolt.x,bolt.y,bolt.z
      bolt.x,bolt.y,bolt.z = bolt.x+bolt.dx,bolt.y+bolt.dy,bolt.z+64fx
      local hit,hit_time = nil,2fx
      for k = 1,#targets do
        local item = targets[k]
        if item.active and item.kind ~= 4 then
          local collision,time = swept(item,bolt.x,bolt.y,bolt.z,bolt.old_x,bolt.old_y,bolt.old_z,8fx)
          if collision and time < hit_time then
            hit,hit_time = item,time
          end
        end
      end
      if hit then
        hide(bolt)
        if hit.kind == 1 then
          hit.hp = hit.hp-1
          if hit.hp <= 0 then
            combo = combo+1
            if combo > 10 then
              combo = 10
            end
            combo_until = tick+90
            award((hit.elite and 180 or 100)+combo*10)
            sound(1)
            burst(hit,0xff506dff)
            hide(hit)
          else
            sound(8)
            burst(hit,0xffb86bff)
          end
        end
      end
      if bolt.z > 2000fx then
        hide(bolt)
      end
      if bolt.active then
        project(bolt.id,bolt.x,bolt.y,bolt.z)
      end
    end
  end
  for j = 1,#shots do
    local shot = shots[j]
    if shot.active then
      shot.old_x,shot.old_y,shot.old_z = shot.x,shot.y,shot.z
      shot.x,shot.y,shot.z = shot.x+shot.dx,shot.y+shot.dy,shot.z-30fx
      for k = 1,#lasers do
        local bolt = lasers[k]
        if bolt.active and swept(shot,bolt.x,bolt.y,bolt.z,bolt.old_x,bolt.old_y,bolt.old_z,2fx) then
          hide(shot)
          hide(bolt)
          sound(6)
          award(10)
          break
        end
      end
      if shot.active and swept(shot,px,py,100fx,old_px,old_py,100fx,12fx) then
        hurt()
        hide(shot)
        if finished then
          return
        end
      elseif shot.z < 50fx then
        hide(shot)
      end
      if shot.active then
        project(shot.id,shot.x,shot.y,shot.z)
      end
    end
  end
  if finished then
    return
  end
end
pewpew.configure_player_hud(0,{top_left_line = ""})
pewpew.new_floating_message(500fx,650fx,"MOVE TO FLY / AIM TO FIRE",message)
pewpew.add_update_callback(update)
