local Utils = {}

local game = Game()

-- 记录每个玩家当前确认的实际发射头 InitSeed（key = GetPtrHash(player)）
Utils.firingHeadSeed = {}

-- 安全获取玩家类型
function Utils.GetPlayerType(player)
    if not player or not player.GetPlayerType then return -1 end
    return player:GetPlayerType()
end

-- 是否是幽灵合作玩家（死亡等待复活）
function Utils.IsCoopGhost(player)
    if player and player.IsCoopGhost then
        local ok, res = pcall(function() return player:IsCoopGhost() end)
        if ok then return res end
    end
    return false
end

-- 安全获取双子/另一半（例如里骨哥 <-> 里灵魂，雅各 <-> 以扫）
function Utils.GetOtherTwinSafe(player)
    if player and player.GetOtherTwin then
        local ok, twin = pcall(function() return player:GetOtherTwin() end)
        if ok then return twin end
    end
    return nil
end

-- 跳过盖眼模式：
-- 1 = 智能跳过（跳过表/里莉莉丝、表/里骨哥骨骸形态；灵魂形态正常射泪故仍区分）
-- 2 = 全部跳过（连同表/里灵魂也跳过）
-- 3 = 不跳过（所有角色均区分）
function Utils.ShouldSkipBlindfold(player, mode)
    mode = mode or 1
    if mode == 3 then return false end
    local pType = Utils.GetPlayerType(player)
    if pType == PlayerType.PLAYER_LILITH
        or pType == PlayerType.PLAYER_LILITH_B
        or pType == PlayerType.PLAYER_THEFORGOTTEN
        or pType == PlayerType.PLAYER_THEFORGOTTEN_B then
        return true
    end
    if mode == 2 then
        if pType == PlayerType.PLAYER_THESOUL
            or pType == PlayerType.PLAYER_THESOUL_B then
            return true
        end
    end
    return false
end

-- 是否是里骨哥本体（骨骸形态）
function Utils.IsTaintedForgottenBody(player)
    return Utils.GetPlayerType(player) == PlayerType.PLAYER_THEFORGOTTEN_B
end

-- 判断里骨哥是否正在被里灵魂举起/携带
-- 实机日志校准：真正被举起时 dist=0.0~0.2、bOffY=-15.4；扔出飞行时 dist=29~43、bOffY=-2~-33
function Utils.IsTaintedForgottenHeld(player)
    if not Utils.IsTaintedForgottenBody(player) then
        return false
    end
    local soul = Utils.GetOtherTwinSafe(player)
    if not soul then
        return false
    end
    -- 1. REPENTOGON 原生接口（若可用）
    if soul.GetHeldEntity then
        local ok, held = pcall(function() return soul:GetHeldEntity() end)
        if ok and held and GetPtrHash(held) == GetPtrHash(player) then
            return true
        end
    end
    -- 2. 原版 Parent 挂载判定
    if player.Parent and GetPtrHash(player.Parent) == GetPtrHash(soul) then
        return true
    end
    -- 3. 精确距离判定（排除空中扔出的飞行骨头！）
    local dist = player.Position:Distance(soul.Position)
    if dist < 10 then
        return true
    end
    if not player.Visible and dist < 18 then
        return true
    end
    return false
end

-- 是否是里灵魂
function Utils.IsTaintedSoul(player)
    return Utils.GetPlayerType(player) == PlayerType.PLAYER_THESOUL_B
end

-- 查找属于某个玩家的指定变种跟班列表（兼容剪刀、粉色剪刀身体、扔头等）
function Utils.GetPlayerFamiliarsByVariant(player, variant)
    if not player or not variant then return {} end
    local targetHash = GetPtrHash(player)
    local out = {}
    local all = Isaac.FindByType(EntityType.ENTITY_FAMILIAR, variant, -1, false, false)
    for _, ent in ipairs(all) do
        local fam = ent:ToFamiliar()
        if fam and fam.Player and GetPtrHash(fam.Player) == targetHash then
            table.insert(out, fam)
        end
    end
    return out
end

-- 检查头/体分离类特殊跟班共存状态（剪刀 / 粉色剪刀 / 扔头 / 以撒的心脏）
function Utils.GetSplitCompatState(player)
    local state = {
        hasScissorsFam = false,
        scissorsFams = {},
        hasDecapFam = false,
        decapFams = {},
        hasPinkingBody = false,
        hasIsaacsHeart = false,
    }
    if not player then return state end

    if FamiliarVariant.SCISSORS then
        local list = Utils.GetPlayerFamiliarsByVariant(player, FamiliarVariant.SCISSORS)
        if #list > 0 then
            state.hasScissorsFam = true
            state.scissorsFams = list
        end
    end
    if FamiliarVariant.DECAP_ATTACK then
        local list = Utils.GetPlayerFamiliarsByVariant(player, FamiliarVariant.DECAP_ATTACK)
        if #list > 0 then
            state.hasDecapFam = true
            state.decapFams = list
        end
    end
    if FamiliarVariant.ISAACS_BODY then
        local list = Utils.GetPlayerFamiliarsByVariant(player, FamiliarVariant.ISAACS_BODY)
        if #list > 0 then
            state.hasPinkingBody = true
        end
    end
    if FamiliarVariant.ISAACS_HEART then
        local list = Utils.GetPlayerFamiliarsByVariant(player, FamiliarVariant.ISAACS_HEART)
        if #list > 0 then
            state.hasIsaacsHeart = true
        end
    end

    return state
end

-- 检查玩家是否拥有会覆盖断头台眼泪发射点的道具
function Utils.HasTearOriginOverrideItem(player)
    return player:HasCollectible(CollectibleType.COLLECTIBLE_TRACTOR_BEAM)
        or player:HasCollectible(CollectibleType.COLLECTIBLE_MOMS_KNIFE)
        or player:HasCollectible(CollectibleType.COLLECTIBLE_SPIRIT_SWORD)
        or player:HasCollectible(CollectibleType.COLLECTIBLE_EPIC_FETUS)
        or player:HasCollectible(CollectibleType.COLLECTIBLE_LUDOVICO_TECHNIQUE)
end

-- 安全判断玩家当前渲染模式是否为常规模式（跳过水面反射等二次渲染）
function Utils.IsNormalRenderMode()
    local room = game:GetRoom()
    if not room or not room.GetRenderMode or not RenderMode then
        return true
    end
    local ok, mode = pcall(function() return room:GetRenderMode() end)
    if not ok then
        return true
    end
    if RenderMode.RENDER_WATER_REFLECT and mode == RenderMode.RENDER_WATER_REFLECT then
        return false
    end
    return true
end

-- 安全获取表骨哥 <-> 表灵魂共用切换形态的 SubPlayer
local function getForgottenSubPlayer(player)
    local pType = Utils.GetPlayerType(player)
    if pType == PlayerType.PLAYER_THEFORGOTTEN or pType == PlayerType.PLAYER_THESOUL then
        if player.GetSubPlayer then
            local ok, sub = pcall(function() return player:GetSubPlayer() end)
            if ok and sub then return sub end
        end
    end
    return nil
end

-- 收集属于某个玩家的全部断头台跟班（按最早出现排序）
-- 兼容表骨哥 <-> 表灵魂切换时 fam.Player 可能仍指向另一形态的情况
function Utils.GetGuillotineHeads(player)
    if not player then return {} end
    local targetHash = GetPtrHash(player)
    local subPlayer = getForgottenSubPlayer(player)
    local subHash = subPlayer and GetPtrHash(subPlayer) or nil

    local all = Isaac.FindByType(EntityType.ENTITY_FAMILIAR, FamiliarVariant.GUILLOTINE, -1, false, false)
    local heads = {}

    for _, ent in ipairs(all) do
        local fam = ent:ToFamiliar()
        if fam and fam.Player then
            local fHash = GetPtrHash(fam.Player)
            if fHash == targetHash or (subHash and fHash == subHash) then
                table.insert(heads, fam)
            end
        end
    end

    -- 最老的头（FrameCount 更大；相同时用 InitSeed 保证确定顺序）排在前面
    table.sort(heads, function(a, b)
        if a.FrameCount ~= b.FrameCount then
            return a.FrameCount > b.FrameCount
        end
        return a.InitSeed < b.InitSeed
    end)

    return heads
end

-- 获取玩家当前断头台状态摘要（供日志与 MCM 显示）
-- 返回 count, mode ("none" | "single" | "multi")
function Utils.GetHeadMode(player)
    local heads = Utils.GetGuillotineHeads(player)
    local count = #heads
    if count == 0 then
        return 0, "none"
    elseif count == 1 then
        return 1, "single"
    else
        return count, "multi"
    end
end

-- 获取某个玩家的“实际发射眼泪的头”
-- 返回: firingHead (EntityFamiliar or nil), heads (table)
function Utils.GetFiringHead(player, heads)
    heads = heads or Utils.GetGuillotineHeads(player)
    if #heads == 0 then
        return nil, heads
    end
    if #heads == 1 then
        local hash = GetPtrHash(player)
        Utils.firingHeadSeed[hash] = heads[1].InitSeed
        return heads[1], heads
    end

    local hash = GetPtrHash(player)
    local recordedSeed = Utils.firingHeadSeed[hash]
    if recordedSeed then
        for _, fam in ipairs(heads) do
            if fam.InitSeed == recordedSeed then
                return fam, heads
            end
        end
    end

    -- 若记录失效（例如换房/朋友盒结束），回退到最老的头
    Utils.firingHeadSeed[hash] = heads[1].InitSeed
    return heads[1], heads
end

-- 发射眼泪瞬间，动态校验哪个断头台头离眼泪出生点最近，锁定真正的发射头
function Utils.CalibrateFiringHeadFromTear(player, tear, heads)
    if not player or not tear or not heads or #heads < 2 then
        return nil
    end

    local bestFam = nil
    local bestDist = math.huge
    local secondDist = math.huge

    for _, fam in ipairs(heads) do
        local d = tear.Position:Distance(fam.Position)
        if d < bestDist then
            secondDist = bestDist
            bestDist = d
            bestFam = fam
        elseif d < secondDist then
            secondDist = d
        end
    end

    -- 只有当最近头明显接近眼泪出生点（区别于身体或其他跟班/重叠头）时更新锁定
    if bestFam and bestDist < 42 and (secondDist - bestDist > 6 or bestDist < 22) then
        local hash = GetPtrHash(player)
        Utils.firingHeadSeed[hash] = bestFam.InitSeed
        return bestFam
    end

    return nil
end

-- 计算眼泪是否确实由“玩家本人直接从断头台头”发出
-- 排除跟班眼泪、剪刀(Scissors 3.78)站桩头眼泪、扔头(Decap Attack 3.243)飞头眼泪
function Utils.IsPlayerHeadTear(player, tear, firingHead)
    if not player or not tear or not firingHead then
        return false
    end
    -- 如果眼泪有明确的父实体且不是玩家本人，说明可能是跟班（如梦魇/双子魔婴等）发射
    if tear.Parent and GetPtrHash(tear.Parent) ~= GetPtrHash(player) then
        return false
    end

    local distToHead = tear.Position:Distance(firingHead.Position)
    local distToBody = tear.Position:Distance(player.Position)

    -- 兼容剪刀(Scissors)与扔头(Decap Attack)：若眼泪离剪刀头/扔出去的头更近，绝不拉回身体！
    local compat = Utils.GetSplitCompatState(player)
    if compat.hasScissorsFam then
        for _, sf in ipairs(compat.scissorsFams) do
            if tear.Position:Distance(sf.Position) <= distToHead + 6 then
                return false
            end
        end
    end
    if compat.hasDecapFam then
        for _, df in ipairs(compat.decapFams) do
            if tear.Position:Distance(df.Position) <= distToHead + 8 then
                return false
            end
        end
    end

    -- 若发射点更接近身体中心（或远超断头台轨道范围），跳过避免误伤
    if distToHead > 48 then
        return false
    end
    if distToBody <= 12 or distToBody <= distToHead + 2 then
        return false
    end
    return true
end

-- 清理玩家缓存（每局开始/重开）
function Utils.ResetCache()
    Utils.firingHeadSeed = {}
end

return Utils
