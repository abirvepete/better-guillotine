local mod = RegisterMod("Better Guillotine", 1)

local ConfigModule = include("scripts/config")
local Utils = include("scripts/utils")
local RenderModule = include("scripts/render")

local config = ConfigModule.Create(mod, Utils)
config.Load()
config.RegisterMCM()

local Render = RenderModule.Create(Utils)

local game = Game()

-- 存档读取 / 延迟注册 Mod Config Menu（兼容加载顺序差异）
mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, isContinued)
    Utils.ResetCache()
    config.Load()
    config.RegisterMCM()
end)

mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, function()
    config.Save()
end)

-- 断头台跟班更新：维护里骨头消失修复 & 弱化头部显示透明度
mod:AddCallback(ModCallbacks.MC_FAMILIAR_UPDATE, function(_, fam)
    Render.UpdateHeadVisualState(fam, config)
end, FamiliarVariant.GUILLOTINE)

-- 玩家更新兜底：里骨被举起时确保跟班状态正常
mod:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, function(_, player)
    if not config.data.fixTaintedForgottenBug then return end
    if not Utils.IsTaintedForgottenBody(player) then return end
    if not player:HasCollectible(CollectibleType.COLLECTIBLE_GUILLOTINE) then return end

    local heads = Utils.GetGuillotineHeads(player)
    for _, fam in ipairs(heads) do
        Render.UpdateHeadVisualState(fam, config)
    end
end)

-- 渲染：身体中心指引 & 里骨消失头兜底补画
mod:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER, function(_, player)
    Render.OnPostPlayerRender(player, config)
end)

-- 渲染：多个断头台时盖住无用头（非发射头）的眼睛
mod:AddCallback(ModCallbacks.MC_POST_FAMILIAR_RENDER, function(_, fam)
    Render.OnPostFamiliarRender(fam, config)
end, FamiliarVariant.GUILLOTINE)

-- 眼泪发射回调：
-- 1. 动态校准多个断头台中真正发射眼泪的头
-- 2. 当开启「修正眼泪发射位置」选项时，将普通眼泪初始位置平移回身体中心（不改任何伤害/射速/射程/弹道）
mod:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, function(_, tear)
    if not tear or not tear.SpawnerEntity then return end
    local player = tear.SpawnerEntity:ToPlayer()
    if not player or Utils.IsCoopGhost(player) then return end
    if not player:HasCollectible(CollectibleType.COLLECTIBLE_GUILLOTINE) then return end

    local heads = Utils.GetGuillotineHeads(player)
    if #heads == 0 then return end

    -- 1. 多头时实弹校准发射头
    local calibrated = nil
    if #heads >= 2 then
        calibrated = Utils.CalibrateFiringHeadFromTear(player, tear, heads)
    end
    local firingHead = calibrated or Utils.GetFiringHead(player, heads)

    -- 2. 额外优化点：修正眼泪发射初始位置（默认关闭）
    if not config.data.fixTearOrigin then return end
    if Utils.HasTearOriginOverrideItem(player) then return end
    if not Utils.IsPlayerHeadTear(player, tear, firingHead) then return end

    -- 整体平移 (身体中心 - 发射头中心)，完整保留双眼交替偏移与多重射击阵型，不修改速度与属性
    local shift = player.Position - firingHead.Position
    local targetPos = tear.Position + shift

    local room = game:GetRoom()
    if room and room.GetClampedPosition then
        targetPos = room:GetClampedPosition(targetPos, 6)
    end
    tear.Position = targetPos
end)

-- 若检测到 REPENTOGON，自动启用增强渲染钩子（无 REPENTOGON 不影响使用）
Render.RegisterOptionalRepentogon(mod, config)
