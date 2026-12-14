function MoveJoystickColor(color)
  pewpew.configure_player(0,{move_joystick_color = color})
end
-- Example: MoveJoystickColor(0xff0000df)

function ShootJoystickColor(color)
  pewpew.configure_player(0,{shoot_joystick_color = color})
end
-- Example: ShootJoystickColor(0xff0000df)