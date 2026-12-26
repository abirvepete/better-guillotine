local RenderModule = {}

local game = Game()

local BODY_HALO_ANM2 = "gfx/better_guillotine/body_halo.anm2"

local EXTRA_ANM2 = {
    inv_crown  = "gfx/better_guillotine/over_inv_crown.anm2",
    arrow_down = "gfx/better_guillotine/over_arrow.anm2",
    gem_down   = "gfx/better_guillotine/over_gem_down.anm2",
    ghost_head = "gfx/better_guillotine/head_ghost.anm2",
    pet_lamp   = "gfx/better_guillotine/body_lamp.anm2",
    orb        = "gfx/better_guillotine/head_orb.anm2",
}

local EYE_ANM2 = {
    vanilla   = "gfx/characters/n014_blindfold.anm2",
    blindfold = "gfx/better_guillotine/eye_blindfold.anm2",
    closed    = "gfx/better_guillotine/eye_closed.anm2",
    tech1     = "gfx/better_guillotine/eye_tech1.anm2",
    techx     = "gfx/better_guillotine/eye_techx.anm2",
}

function RenderModule.Create(Utils)
    local Render = {}

    -- 懒加载自定义 Sprite，避免反复 IO
    local sprites = {
        body = {},
        eye = {},
    }

    -- 记录上次打印单/多头状态变化、里骨举起状态及兼容道具状态，避免日志刷屏
    local lastLoggedMode = {}
    local lastTFHeldState = {}
    local lastCompatState = {}

    local function getHaloSprite()
        if not sprites.body.halo then
            local sp = Sprite()
            sp:Load(BODY_HALO_ANM2, true)
            sp:Play("Idle", true)
            sprites.body.halo = sp
        end
        return sprites.body.halo
    end

    local function getExtraSprite(styleId)
        if not styleId or styleId == "none" then return nil end
        local path = EXTRA_ANM2[styleId]
        if not path then return nil end
        if not sprites.body[styleId] then
            local sp = Sprite()
            sp:Load(path, true)
            sp:Play("Idle", true)
            sprites.body[styleId] = sp
        end
        return sprites.body[styleId]
    end

    local function getEyeSprite(styleId)
        if not sprites.eye[styleId] then
            local sp = Sprite()
            local path = EYE_ANM2[styleId] or EYE_ANM2.vanilla
            sp:Load(path, true)
            if styleId == "vanilla" then
                sp:Play("HeadDown", true)
                -- 若原版动画未成功加载出有效动画名，自动回退到 Mod 内置眼罩
                if not sp:IsLoaded() or sp:GetAnimation() ~= "HeadDown" then
                    Isaac.DebugString("[BetterGuillotine] vanilla blindfold fallback triggered, path=" .. tostring(path))
                    sp:Load(EYE_ANM2.blindfold, true)
                    sp:Play("Down", true)
                    sprites.eye[styleId] = sp
                    sprites.eye[styleId .. "_fallback"] = true
                    return sp
                end
            else
                sp:Play("Down", true)
            end
            sprites.eye[styleId] = sp
        end
        return sprites.eye[styleId]
    end

    -- 根据玩家当前头部朝向设置盖眼贴图动画与水平翻转
    local function applyEyeDirection(sprite, player, styleId)
        local dir = Direction.DOWN
        if player.GetHeadDirection then
            dir = player:GetHeadDirection()
        end

        if styleId == "vanilla" then
            -- 以撒原版 n014_blindfold.anm2 动画名：HeadDown / HeadUp / HeadLeft / HeadRight
            local anim = "HeadDown"
            local flipX = false
            if dir == Direction.UP then
                anim = "HeadUp"
            elseif dir == Direction.LEFT then
                anim = "HeadLeft"
            elseif dir == Direction.RIGHT then
                anim = "HeadRight"
            end
            if sprite:GetAnimation() ~= anim then
                sprite:Play(anim, true)
            end
            -- 若某套皮肤/版本缺少 HeadLeft，回退使用 HeadRight 并水平翻转
            if anim == "HeadLeft" and sprite:GetAnimation() ~= "HeadLeft" then
                sprite:Play("HeadRight", true)
                flipX = true
            end
            sprite.FlipX = flipX
        else
            if dir == Direction.UP then
                sprite:Play("Up", true)
                sprite.FlipX = false
            elseif dir == Direction.LEFT then
                sprite:Play("Right", true)
                sprite.FlipX = true
            elseif dir == Direction.RIGHT then
                sprite:Play("Right", true)
                sprite.FlipX = false
            else
                sprite:Play("Down", true)
                sprite.FlipX = false
            end
        end
    end

    -- 动态更新有动画帧的精灵（如泰拉大宝石闪光、宠物灯微光、科技X能量环）
    local lastSpriteUpdateFrame = -1
    local function updateAnimatedSprites()
        local f = game:GetFrameCount()
        if f == lastSpriteUpdateFrame then return end
        lastSpriteUpdateFrame = f
        for _, sp in pairs(sprites.body) do
            if sp and sp:IsLoaded() then
                sp:Update()
            end
        end
        for k, sp in pairs(sprites.eye) do
            if type(sp) ~= "boolean" and sp and sp:IsLoaded() and k ~= "vanilla" then
                sp:Update()
            end
        end
    end

    -- 判断某颗断头台头当前是否应该被盖眼
    -- 1. 若使用了「剪刀」(Scissors c325) 且开启了 scissorsCoverGuillotine，则所有断头台头都不再射泪，全部盖眼
    -- 2. 否则，多头模式下且开启 coverUnusedEyes，盖住非发射头
    local function shouldCoverHead(fam, player, config, isMulti, isFiringHead, compat)
        if Utils.ShouldSkipBlindfold(player, config.data.skipSpecialMode) then
            return false
        end
        compat = compat or Utils.GetSplitCompatState(player)
        if compat.hasScissorsFam and config.data.scissorsCoverGuillotine then
            return true
        end
        if isMulti and not isFiringHead and config.data.coverUnusedEyes then
            return true
        end
        return false
    end

    -- 统一绘制某个无用断头台头的盖眼覆盖物
    local function renderEyeCoverForHead(fam, player, config, alphaOverride)
        local styleId = config.GetBlindfoldStyleId()
        local sprite = getEyeSprite(styleId)
        local useVanilla = (styleId == "vanilla" and not sprites.eye["vanilla_fallback"])
        applyEyeDirection(sprite, player, useVanilla and "vanilla" or "custom")

        local alpha = alphaOverride or config.GetHeadAlpha(true, false)
        local fScale = fam.SpriteScale or Vector(1, 1)
        local pScale = player.SpriteScale or Vector(1, 1)
        local scaleX = (fScale.X or 1) * (pScale.X or 1)
        local scaleY = (fScale.Y or 1) * (pScale.Y or 1)

        sprite.Scale = Vector(math.max(0.6, math.min(1.6, scaleX)), math.max(0.6, math.min(1.6, scaleY)))
        sprite.Color = Color(1, 1, 1, alpha, 0, 0, 0)

        local worldPos = getHeadWorldPos(player, fam)
        local screenPos = Isaac.WorldToScreen(worldPos)

        if useVanilla then
            -- 实机像素校验：原版 n014_blindfold.anm2 直接渲染在 fam.Position+PositionOffset 即可严丝合缝盖住双眼
            screenPos = screenPos + Vector(0, 0)
        else
            -- 自定义贴图实测精确覆盖双眼（相对于 fam.Position，约 -18 逻辑像素）
            local eyeOffsetY = -18 * scaleY
            screenPos = screenPos + Vector(0, eyeOffsetY)

            local dir = player.GetHeadDirection and player:GetHeadDirection() or Direction.DOWN
            if dir == Direction.RIGHT then
                screenPos = screenPos + Vector(2 * scaleX, 0)
            elseif dir == Direction.LEFT then
                screenPos = screenPos + Vector(-2 * scaleX, 0)
            end
        end

        sprite:Render(screenPos, Vector.Zero, Vector.Zero)
    end

    -- 计算断头台头在屏幕上的精确渲染位置（兼容里骨被举起时 body 被抬升而 fam.PositionOffset 未同步的问题）
    local function getHeadWorldPos(player, fam)
        local fOff = fam.PositionOffset or Vector.Zero
        if Utils.IsTaintedForgottenBody(player) and Utils.IsTaintedForgottenHeld(player) then
            local bOff = player.PositionOffset or Vector.Zero
            -- 若断头台跟班自身的垂直偏移未跟随骨骸抬起，补齐骨骸抬起偏移
            if fOff.Y > bOff.Y + 2 then
                return fam.Position + Vector(fOff.X, bOff.Y)
            end
        end
        return fam.Position + fOff
    end

    -- 真正的整头淡化渲染：临时修改 player Sprite 与 Color 的透明度后调用 RenderHead，再立刻还原
    local function renderHeadWithAlpha(player, fam, alpha)
        if not player or not player.RenderHead then return end
        local pSprite = player:GetSprite()
        local savedSpColor = pSprite and pSprite.Color or nil
        local savedEntColor = player.Color

        if savedSpColor then
            pSprite.Color = Color(
                savedSpColor.R, savedSpColor.G, savedSpColor.B,
                alpha,
                savedSpColor.RO, savedSpColor.GO, savedSpColor.BO
            )
        end
        if savedEntColor then
            player.Color = Color(
                savedEntColor.R, savedEntColor.G, savedEntColor.B,
                alpha,
                savedEntColor.RO, savedEntColor.GO, savedEntColor.BO
            )
        end

        local fWorld = getHeadWorldPos(player, fam)
        local fScreen = Isaac.WorldToScreen(fWorld)
        player:RenderHead(fScreen)

        if savedSpColor and pSprite then
            pSprite.Color = Color(
                savedSpColor.R, savedSpColor.G, savedSpColor.B,
                savedSpColor.A,
                savedSpColor.RO, savedSpColor.GO, savedSpColor.BO
            )
        end
        if savedEntColor then
            player.Color = Color(
                savedEntColor.R, savedEntColor.G, savedEntColor.B,
                savedEntColor.A,
                savedEntColor.RO, savedEntColor.GO, savedEntColor.BO
            )
        end
    end

    -- 获取头顶倒置指引 / 补空缺头部 相对于 player.Position 的偏移量
    local function getExtraMarkerOffset(styleId, player)
        local bob = math.sin(game:GetFrameCount() * 0.1) * 1.4
        local scale = 1.0
        if player and player.SpriteScale then
            scale = (player.SpriteScale.Y or 1.0)
        end
        if styleId == "inv_crown" or styleId == "arrow_down" or styleId == "gem_down" then
            -- 位于正常情况下头顶的位置，像倒置箭头一样指向真实身体中心
            return Vector(0, -34 * scale + bob)
        elseif styleId == "ghost_head" then
            -- 填补空缺的头部轮廓
            return Vector(0, -14 * scale)
        elseif styleId == "pet_lamp" then
            -- 宠物灯填补空缺头部并轻柔摇曳
            local sway = math.cos(game:GetFrameCount() * 0.08) * 1.0
            return Vector(sway, -18 * scale + bob * 0.9)
        elseif styleId == "orb" then
            -- 水晶球填补空缺头部并微微浮动
            return Vector(0, -18 * scale + bob * 0.9)
        end
        return Vector(0, -24 * scale)
    end

    -- 应用头部透明度（单头 / 多头独立规则）及里骨可见性修复
    function Render.UpdateHeadVisualState(fam, config)
        local player = fam.Player
        if not player then return end

        -- 1. 里骨哥 / 里灵魂断头台可见性修复
        local data = fam:GetData()
        local shouldRescue = false
        if config.data.fixTaintedForgottenBug then
            local isTF = Utils.IsTaintedForgottenBody(player)
            local isTS = Utils.IsTaintedSoul(player)
            if isTF or isTS then
                local body = isTF and player or Utils.GetOtherTwinSafe(player)
                local isHeld = body and Utils.IsTaintedForgottenHeld(body) or false
                if not fam.Visible and not data.BG_HiddenForDim then
                    fam.Visible = true
                    shouldRescue = true
                end
                if isHeld then
                    shouldRescue = true
                end
            end
        end

        -- 2. 判断当前是单头模式还是多头模式，以及该头是否为发射头
        local heads = Utils.GetGuillotineHeads(player)
        local isMulti = (#heads >= 2)
        local isFiringHead = true
        if isMulti then
            local firingHead = Utils.GetFiringHead(player, heads)
            isFiringHead = (firingHead and GetPtrHash(fam) == GetPtrHash(firingHead)) or false
        end

        local targetAlpha = config.GetHeadAlpha(isMulti, isFiringHead)

        if targetAlpha < 0.999 then
            -- 实机验证：原版 Repentance+ 会忽略 fam.Color.A，故隐藏原跟班渲染并改由 OnPostPlayerRender 整头淡化绘制
            -- （Entity.Visible = false 仅影响显示，不影响断头台碰撞伤害、挡子弹或发射眼泪）
            fam.Visible = false
            data.BG_HiddenForDim = true
            data.BG_TargetAlpha = targetAlpha
        elseif data.BG_HiddenForDim or data.BG_DimApplied or shouldRescue then
            fam.Visible = true
            data.BG_HiddenForDim = false
            data.BG_TargetAlpha = 1.0
            data.BG_DimApplied = false
            local curColor = fam.Color
            if curColor and curColor.A < 0.99 then
                local restoreColor = Color(
                    curColor.R, curColor.G, curColor.B,
                    1.0,
                    curColor.RO, curColor.GO, curColor.BO
                )
                fam:SetColor(restoreColor, 2, 0, false, false)
                fam.Color = restoreColor
            end
        end
    end

    -- 在 MC_POST_PLAYER_RENDER 中绘制身体指引（单头 / 多头完全独立）& 必要时执行里骨消失头兜底补画
    function Render.OnPostPlayerRender(player, config)
        if not player or Utils.IsCoopGhost(player) then return end
        if not Utils.IsNormalRenderMode() then return end
        if not player:HasCollectible(CollectibleType.COLLECTIBLE_GUILLOTINE) then return end

        local heads = Utils.GetGuillotineHeads(player)
        local headCount = #heads
        if headCount == 0 then
            -- 兜底：若里骨被举起期间连断头台跟班都暂时未查到，直接在里骨位置补画头部
            if config.data.fixTaintedForgottenBug and Utils.IsTaintedForgottenBody(player) and Utils.IsTaintedForgottenHeld(player) then
                local pHash = GetPtrHash(player)
                if lastTFHeldState[pHash] ~= "held_no_fam" then
                    lastTFHeldState[pHash] = "held_no_fam"
                    Isaac.DebugString("[BetterGuillotine][TF] held with 0 heads found on body, rendering fallback head")
                end
                if player.RenderHead then
                    local bWorld = player.Position + (player.PositionOffset or Vector.Zero)
                    player:RenderHead(Isaac.WorldToScreen(bWorld))
                end
            end
            return
        end

        local isMulti = (headCount >= 2)
        local mode = isMulti and "multi" or "single"

        -- 单头 / 多头模式变化时打印一行调试日志
        local pHash = GetPtrHash(player)
        local modeKey = tostring(Utils.GetPlayerType(player)) .. ":" .. mode .. ":" .. tostring(headCount)
        if lastLoggedMode[pHash] ~= modeKey then
            lastLoggedMode[pHash] = modeKey
            Isaac.DebugString("[BetterGuillotine] mode=" .. mode .. " heads=" .. tostring(headCount) .. " playerType=" .. tostring(Utils.GetPlayerType(player)))
        end

        -- 检测头/体分离类道具共存（剪刀/粉色剪刀/扔头/以撒的心脏/超凡升天）并记录一次日志
        local compat = Utils.GetSplitCompatState(player)
        local hasTranscendence = player:HasCollectible(CollectibleType.COLLECTIBLE_TRANSCENDENCE)
        local compatKey = string.format(
            "sc=%s,dc=%s,pk=%s,ih=%s,tr=%s",
            tostring(compat.hasScissorsFam),
            tostring(compat.hasDecapFam),
            tostring(compat.hasPinkingBody),
            tostring(compat.hasIsaacsHeart),
            tostring(hasTranscendence)
        )
        if lastCompatState[pHash] ~= compatKey then
            lastCompatState[pHash] = compatKey
            if compat.hasScissorsFam or compat.hasDecapFam or compat.hasPinkingBody or compat.hasIsaacsHeart or hasTranscendence then
                Isaac.DebugString("[BetterGuillotine][Compat] " .. compatKey)
            end
        end

        updateAnimatedSprites()

        -- A0. 自绘被“弱化头部显示”隐藏的断头台头（确保整个头+眼罩同步半透明）
        local firingHead = isMulti and Utils.GetFiringHead(player, heads) or heads[1]
        for _, fam in ipairs(heads) do
            local fData = fam:GetData()
            local isFiringHead = (not isMulti) or (firingHead and GetPtrHash(fam) == GetPtrHash(firingHead)) or false
            local targetAlpha = config.GetHeadAlpha(isMulti, isFiringHead)
            if fData.BG_HiddenForDim and targetAlpha < 0.999 then
                renderHeadWithAlpha(player, fam, targetAlpha)
                if shouldCoverHead(fam, player, config, isMulti, isFiringHead, compat) then
                    renderEyeCoverForHead(fam, player, config, targetAlpha)
                end
            end
        end

        -- A. 双层指引渲染（身体中心光环 + 头顶倒置指引/补空缺头，单头/多头完全独立）
        local showHalo, extraStyleId, alpha = config.GetMarkerConfig(isMulti)
        local pScale = player.SpriteScale or Vector(1, 1)
        local clampSX = math.max(0.6, math.min(1.5, pScale.X))
        local clampSY = math.max(0.6, math.min(1.5, pScale.Y))
        local worldPos = player.Position + (player.PositionOffset or Vector.Zero)
        local baseScreen = Isaac.WorldToScreen(worldPos)

        if showHalo then
            local haloSp = getHaloSprite()
            haloSp.Color = Color(1, 1, 1, alpha, 0, 0, 0)
            haloSp.Scale = Vector(clampSX, clampSY)
            haloSp:Render(baseScreen + Vector(0, -8 * (pScale.Y or 1.0)), Vector.Zero, Vector.Zero)
        end

        if extraStyleId and extraStyleId ~= "none" then
            local extraSp = getExtraSprite(extraStyleId)
            if extraSp then
                extraSp.Color = Color(1, 1, 1, alpha, 0, 0, 0)
                extraSp.Scale = Vector(clampSX, clampSY)
                extraSp:Render(baseScreen + getExtraMarkerOffset(extraStyleId, player), Vector.Zero, Vector.Zero)
            end
        end

        -- B. 里骨被举起时头部消失修复（直接补画，不再依赖 skippedFrames）
        -- 注：RenderHead 的基准原点是玩家脚底地面位置（与 RenderBody 同原点），
        -- 加上 PositionOffset 后即可准确落在断头台跟班/被举起骨骸头上，不额外乱加 -18。
        if config.data.fixTaintedForgottenBug and Utils.IsTaintedForgottenBody(player) then
            local isHeld = Utils.IsTaintedForgottenHeld(player)
            local prevHeld = lastTFHeldState[pHash]
            if prevHeld ~= isHeld then
                lastTFHeldState[pHash] = isHeld
                local soul = Utils.GetOtherTwinSafe(player)
                local dist = soul and player.Position:Distance(soul.Position) or -1
                local f0 = heads[1]
                Isaac.DebugString(string.format(
                    "[BetterGuillotine][TF] held=%s dist=%.1f bVis=%s bOffY=%.1f bSpY=%.1f heads=%d fVis=%s fOffY=%.1f fA=%.2f",
                    tostring(isHeld), dist,
                    tostring(player.Visible),
                    player.PositionOffset and player.PositionOffset.Y or 0,
                    player.SpriteOffset and player.SpriteOffset.Y or 0,
                    #heads,
                    f0 and tostring(f0.Visible) or "nil",
                    f0 and f0.PositionOffset and f0.PositionOffset.Y or 0,
                    f0 and f0.Color and f0.Color.A or -1
                ))
            end

            -- 关键修复：不再使用基于 game:GetFrameCount() 的 fallbackRenderedThisFrame 去重！
            -- 并通过 getHeadWorldPos 同步里骨被举起时的垂直抬升偏移，避免头沉在里灵魂身体下方/内部。
            if isHeld then
                for _, fam in ipairs(heads) do
                    local fData = fam:GetData()
                    if not fData.BG_HiddenForDim then
                        fam.Visible = true
                        if player.RenderHead then
                            local fWorld = getHeadWorldPos(player, fam)
                            local fScreen = Isaac.WorldToScreen(fWorld)
                            player:RenderHead(fScreen)
                        end
                    end
                end
            else
                -- 非举起态但仍被错误隐藏时同样兜底补画（排除本 Mod 主动隐藏的淡化头）
                for _, fam in ipairs(heads) do
                    local fData = fam:GetData()
                    local sp = fam:GetSprite()
                    local isInvisible = (not fam.Visible and not fData.BG_HiddenForDim)
                        or (fam.Color and fam.Color.A <= 0.05)
                        or (sp and sp.Color and sp.Color.A <= 0.05)
                    if isInvisible then
                        fam.Visible = true
                        if player.RenderHead then
                            local fWorld = getHeadWorldPos(player, fam)
                            local fScreen = Isaac.WorldToScreen(fWorld)
                            player:RenderHead(fScreen)
                        end
                    end
                end
            end
        end
    end

    -- 在 MC_POST_FAMILIAR_RENDER 中绘制无用头或被剪刀接管头的盖眼覆盖物
    function Render.OnPostFamiliarRender(fam, config)
        if not fam or fam.Variant ~= FamiliarVariant.GUILLOTINE then return end
        local fData = fam:GetData()
        fData.BG_LastRenderedFrame = game:GetFrameCount()

        if fData.BG_HiddenForDim then return end
        if not Utils.IsNormalRenderMode() then return end
        if not fam.Visible then return end

        local player = fam.Player
        if not player or Utils.IsCoopGhost(player) then return end

        local heads = Utils.GetGuillotineHeads(player)
        if #heads == 0 then return end

        local isMulti = (#heads >= 2)
        local firingHead = isMulti and Utils.GetFiringHead(player, heads) or heads[1]
        local isFiringHead = (not isMulti) or (firingHead and GetPtrHash(fam) == GetPtrHash(firingHead)) or false

        if not shouldCoverHead(fam, player, config, isMulti, isFiringHead) then
            return
        end

        updateAnimatedSprites()
        renderEyeCoverForHead(fam, player, config, 1.0)
    end

    function Render.RegisterOptionalRepentogon(mod, config)
        if not REPENTOGON then return end
        if not ModCallbacks.MC_PRE_FAMILIAR_RENDER then return end

        mod:AddCallback(ModCallbacks.MC_PRE_FAMILIAR_RENDER, function(_, fam)
            if not fam or fam.Variant ~= FamiliarVariant.GUILLOTINE then return end
            Render.UpdateHeadVisualState(fam, config)
        end, FamiliarVariant.GUILLOTINE)
    end

    return Render
end

return RenderModule
