local RenderModule = {}

local game = Game()

local BODY_HALO_ANM2 = "gfx/better_guillotine/body_halo.anm2"
local HEAD_SHADOW_ANM2 = "gfx/better_guillotine/head_shadow.anm2"
local DARK_PRINCES_CROWN_PNG = "gfx/items/collectibles/collectibles_442_darkprincescrown.png"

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

    local sprites = {
        body = {},
        eye = {},
        shadow = nil,
    }

    local lastLoggedMode = {}
    local lastTFHeldState = {}
    local lastCompatState = {}
    local lastSpriteUpdateFrame = -1

    -- =========================================================
    -- 1. 精灵懒加载与更新工具函数（全部前置定义，避免 nil 前向调用）
    -- =========================================================
    local function getShadowSprite()
        if not sprites.shadow then
            local sp = Sprite()
            sp:Load(HEAD_SHADOW_ANM2, true)
            sp:Play("Idle", true)
            sprites.shadow = sp
        end
        return sprites.shadow
    end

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
            if styleId == "inv_crown" then
                -- 直接加载恶魔房原版道具「黑王冠」(Dark Prince's Crown, #442) 贴图并倒置
                sp:ReplaceSpritesheet(0, DARK_PRINCES_CROWN_PNG)
                sp:LoadGraphics()
            end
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

    local function applyEyeDirection(sprite, player, styleId)
        local dir = Direction.DOWN
        if player.GetHeadDirection then
            dir = player:GetHeadDirection()
        end

        if styleId == "vanilla" then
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

    -- 计算断头台头在世界空间中的精确渲染位置（兼容里骨被举起时 body 抬升而 fam.PositionOffset 未同步）
    local function getHeadWorldPos(player, fam)
        local fOff = fam.PositionOffset or Vector.Zero
        if Utils.IsTaintedForgottenBody(player) and Utils.IsTaintedForgottenHeld(player) then
            local bOff = player.PositionOffset or Vector.Zero
            if fOff.Y > bOff.Y + 2 then
                return fam.Position + Vector(fOff.X, bOff.Y)
            end
        end
        return fam.Position + fOff
    end

    -- 判断特殊角色在多头“仅无用头”模式下是否跳过发射头区分（均等对待所有环绕头）
    local function resolveTargetHeadAlpha(player, config, isMulti, isFiringHead)
        if isMulti and config.data.multiDimHeadMode == 2 then
            if Utils.ShouldSkipBlindfold(player, config.data.skipSpecialMode) then
                return 1.0
            end
        end
        return config.GetHeadAlpha(isMulti, isFiringHead)
    end

    -- 判断某颗断头台头当前是否应该被盖眼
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

    -- 绘制贴地柔和椭圆影子（用于被 BG_HiddenForDim 隐藏原版渲染的自绘断头台头）
    local function renderHeadShadow(fam, player, alpha)
        local sp = getShadowSprite()
        local fScale = fam.SpriteScale or Vector(1, 1)
        local pScale = player.SpriteScale or Vector(1, 1)
        local sx = math.max(0.5, math.min(1.6, (fScale.X or 1) * (pScale.X or 1)))
        local sy = math.max(0.5, math.min(1.6, (fScale.Y or 1) * (pScale.Y or 1)))
        sp.Scale = Vector(sx, sy)
        sp.Color = Color(1, 1, 1, alpha, 0, 0, 0)
        -- 影子始终贴在地面 fam.Position，不加抬升偏移 bOffY
        sp:Render(Isaac.WorldToScreen(fam.Position), Vector.Zero, Vector.Zero)
    end

    -- 绘制盖眼覆盖物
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
            -- 实机像素校验：原版 n014_blindfold.anm2 直接渲染在 head worldPos 即可严丝合缝盖住双眼
            screenPos = screenPos + Vector(0, 0)
        else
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

    -- 真正的整头淡化渲染（含地面影子同步绘制）
    local function renderHeadWithAlpha(player, fam, alpha)
        if not player or not player.RenderHead then return end

        -- 先画贴地影子（每个头都有对应影子！）
        renderHeadShadow(fam, player, alpha)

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
        if styleId == "inv_crown" then
            -- 恶魔房原版黑王冠倒置，位于正常头顶高度向下指向身体
            return Vector(0, -35 * scale + bob)
        elseif styleId == "arrow_down" or styleId == "gem_down" then
            return Vector(0, -34 * scale + bob)
        elseif styleId == "ghost_head" then
            return Vector(0, -14 * scale)
        elseif styleId == "pet_lamp" then
            local sway = math.cos(game:GetFrameCount() * 0.08) * 1.0
            return Vector(sway, -18 * scale + bob * 0.9)
        elseif styleId == "orb" then
            return Vector(0, -18 * scale + bob * 0.9)
        end
        return Vector(0, -24 * scale)
    end

    -- =========================================================
    -- 2. 对外回调接口
    -- =========================================================
    function Render.UpdateHeadVisualState(fam, config)
        local player = fam.Player
        if not player then return end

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

        local heads = Utils.GetGuillotineHeads(player)
        local isMulti = (#heads >= 2)
        local isFiringHead = true
        if isMulti then
            local firingHead = Utils.GetFiringHead(player, heads)
            isFiringHead = (firingHead and GetPtrHash(fam) == GetPtrHash(firingHead)) or false
        end

        local targetAlpha = resolveTargetHeadAlpha(player, config, isMulti, isFiringHead)

        if targetAlpha < 0.999 then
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

    function Render.OnPostPlayerRender(player, config)
        if not player or Utils.IsCoopGhost(player) then return end
        if not Utils.IsNormalRenderMode() then return end
        if not player:HasCollectible(CollectibleType.COLLECTIBLE_GUILLOTINE) then return end

        local heads = Utils.GetGuillotineHeads(player)
        local headCount = #heads
        if headCount == 0 then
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

        local pHash = GetPtrHash(player)
        local modeKey = tostring(Utils.GetPlayerType(player)) .. ":" .. mode .. ":" .. tostring(headCount)
        if lastLoggedMode[pHash] ~= modeKey then
            lastLoggedMode[pHash] = modeKey
            Isaac.DebugString("[BetterGuillotine] mode=" .. mode .. " heads=" .. tostring(headCount) .. " playerType=" .. tostring(Utils.GetPlayerType(player)))
        end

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

        -- A0. 自绘被“弱化头部显示”隐藏的断头台头（含地面影子 + 盖眼贴图同步半透明）
        local firingHead = isMulti and Utils.GetFiringHead(player, heads) or heads[1]
        for _, fam in ipairs(heads) do
            local fData = fam:GetData()
            local isFiringHead = (not isMulti) or (firingHead and GetPtrHash(fam) == GetPtrHash(firingHead)) or false
            local targetAlpha = resolveTargetHeadAlpha(player, config, isMulti, isFiringHead)
            if fData.BG_HiddenForDim and targetAlpha < 0.999 then
                renderHeadWithAlpha(player, fam, targetAlpha)
                if shouldCoverHead(fam, player, config, isMulti, isFiringHead, compat) then
                    renderEyeCoverForHead(fam, player, config, targetAlpha)
                end
            end
        end

        -- A. 双层指引渲染（身体中心光环 + 头顶倒置指引/补空缺头）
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

        -- B. 里骨被举起时头部消失修复（含地面影子同步 + 抬升偏移同步，无频闪、暂停常显）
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

            if isHeld then
                for _, fam in ipairs(heads) do
                    local fData = fam:GetData()
                    if not fData.BG_HiddenForDim then
                        fam.Visible = true
                        if player.RenderHead then
                            local fWorld = getHeadWorldPos(player, fam)
                            player:RenderHead(Isaac.WorldToScreen(fWorld))
                        end
                    end
                end
            else
                for _, fam in ipairs(heads) do
                    local fData = fam:GetData()
                    local sp = fam:GetSprite()
                    local isInvisible = (not fam.Visible and not fData.BG_HiddenForDim)
                        or (fam.Color and fam.Color.A <= 0.05)
                        or (sp and sp.Color and sp.Color.A <= 0.05)
                    if isInvisible then
                        fam.Visible = true
                        renderHeadShadow(fam, player, 1.0)
                        if player.RenderHead then
                            local fWorld = getHeadWorldPos(player, fam)
                            player:RenderHead(Isaac.WorldToScreen(fWorld))
                        end
                    end
                end
            end
        end
    end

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
