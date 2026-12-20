local pointonium_disable_enabled = true

function DisablePointoniumDisable()
  pointonium_disable_enabled = false
end

function PointoniumDisable()
  if not pointonium_disable_enabled then return end

  if pewpew.get_entity_count(pewpew.EntityType.POINTONIUM) > 0 then
    local entities_list = pewpew.get_all_entities()
    for _,entity_id in ipairs(entities_list) do
      if pewpew.get_entity_type(entity_id) == pewpew.EntityType.POINTONIUM then
        pewpew.entity_destroy(entity_id)
      end
    end
  end
  if pewpew.get_score_streak_level(0) > 0 then
    pewpew.increase_score_streak_of_player(0,-999)
  end
end

-- Call DisablePointoniumDisable() to keep pointonium and score streaks.