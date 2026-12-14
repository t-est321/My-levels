function RandomEnemy(width,height)
  local x = fmath.random_fixedpoint(0fx,width)
  local y = fmath.random_fixedpoint(0fx,height)
  local speed = fmath.random_fixedpoint(1fx,12fx)
  local speed1 = fmath.random_fixedpoint(1fx,5fx)
  local angle = fmath.random_fixedpoint(0fx,fmath.tau())
  local random = fmath.random_int(0,20)
  if random == 0 then
    return pewpew.new_baf(x,y,angle,speed,-1)
  elseif random == 1 then
    return pewpew.new_baf_red(x,y,angle,speed,-1)
  elseif random == 2 then
    return pewpew.new_baf_blue(x,y,angle,speed,-1)
  elseif random == 3 then
    return pewpew.new_crowder(x,y)
  elseif random == 4 then
    return pewpew.new_wary(x,y)
  elseif random == 5 then
    return pewpew.new_spiny(x,y,angle,speed1)
  elseif random == 6 then
    return pewpew.new_kamikaze(x,y,angle)
  elseif random == 7 then
    return pewpew.new_inertiac(x,y,speed1,angle)
  elseif random == 8 then
    return pewpew.new_ufo(x,y,speed1)
  elseif random == 9 then
    return pewpew.new_rolling_cube(x,y)
  elseif random == 10 then
    return pewpew.new_rolling_sphere(x,y,angle,speed)
  elseif random == 11 then
    return pewpew.new_mothership(x,y,fmath.random_int(0,4),angle)
  elseif random == 12 then
    return pewpew.new_super_mothership(x,y,fmath.random_int(0,4),angle)
  elseif random >= 13 and random <= 16 then
    return pewpew.new_asteroid_with_size(x,y,random-13)
  elseif random == 17 then
    return pewpew.new_pointonium(x,y,64)
  elseif random == 18 then
    return pewpew.new_pointonium(x,y,128)
  elseif random == 19 then
    return pewpew.new_pointonium(x,y,256)
  elseif random == 20 then
    return pewpew.new_pointonium(x,y,512)
  end
end
-- Example: RandomEnemy(1000,1000)