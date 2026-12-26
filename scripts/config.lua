local json = require("json")

local ConfigModule = {}

ConfigModule.LANGUAGE_MODES = {
    { id = "auto", zh = "自动(跟随MCM)", en = "Auto (MCM)" },
    { id = "zh",   zh = "简体中文",      en = "简体中文" },
    { id = "en",   zh = "English",       en = "English" },
}

-- 头顶倒置指引 / 补空缺头部 样式（可与身体中心光环自由组合）
ConfigModule.EXTRA_MARKER_STYLES = {
    { id = "none",       zh = "无",           en = "None" },
    { id = "inv_crown",  zh = "倒置黑王冠",   en = "Inv. Crown" },
    { id = "arrow_down", zh = "向下箭头",     en = "Down Arrow" },
    { id = "gem_down",   zh = "倒指大宝石",   en = "Gem Arrow" },
    { id = "ghost_head", zh = "空心虚线头",   en = "Ghost Head" },
    { id = "pet_lamp",   zh = "宠物灯(补头)", en = "Pet Lamp" },
    { id = "orb",        zh = "水晶球(补头)", en = "Crystal Orb" },
}

ConfigModule.BLINDFOLD_STYLES = {
    { id = "vanilla",   zh = "原版蒙眼布", en = "Vanilla" },
    { id = "blindfold", zh = "简约眼罩",   en = "Custom" },
    { id = "closed",    zh = "闭眼",       en = "Closed" },
    { id = "tech1",     zh = "科技1",      en = "Tech 1" },
    { id = "techx",     zh = "科技X",      en = "Tech X" },
}

ConfigModule.MULTI_DIM_MODES = {
    { id = "off",    zh = "关闭",     en = "Off" },
    { id = "unused", zh = "仅无用头", en = "Unused Only" },
    { id = "all",    zh = "全部头",   en = "All Heads" },
}

ConfigModule.SKIP_SPECIAL_MODES = {
    { id = "smart", zh = "智能(莉莉丝/骨骸)", en = "Smart" },
    { id = "all",   zh = "含灵魂全部跳过",     en = "All+Souls" },
    { id = "none",  zh = "不跳过",             en = "Never" },
}

ConfigModule.DEFAULT_CONFIG = {
    language = 1,                  -- 1: 自动(跟随MCM，默认中文), 2: 中文, 3: 英文

    -- ========== 单头模式（仅 #heads == 1 且未被剪刀接管时生效）==========
    singleShowHalo = true,         -- 显示精修身体中心光环
    singleExtraMarker = 2,         -- 1:无, 2:倒置黑王冠, 3:向下箭头, 4:倒指大宝石, 5:空心虚线头, 6:宠物灯, 7:水晶球
    singleDimHead = false,         -- 弱化旋转头部显示
    singleHeadAlpha = 50,          -- 20 ~ 100 (%)
    singleDimIndicator = false,    -- 弱化单头指引（光环+头顶/补头标）
    singleIndicatorAlpha = 50,     -- 20 ~ 100 (%)

    -- ========== 多头模式（#heads >= 2 时生效）==========
    multiShowHalo = false,         -- 默认关闭：多头围绕身体旋转已能定位中心
    multiExtraMarker = 1,          -- 默认无
    multiDimIndicator = false,     -- 弱化多头指引
    multiIndicatorAlpha = 50,      -- 20 ~ 100 (%)
    multiDimHeadMode = 1,          -- 1: 关闭, 2: 仅无用头, 3: 全部头
    multiHeadAlpha = 50,           -- 20 ~ 100 (%)
    coverUnusedEyes = true,        -- 盖住非发射眼泪的无用头眼睛
    blindfoldStyle = 1,            -- 1: 原版蒙眼布, 2: 简约眼罩, 3: 闭眼, 4: 科技1, 5: 科技X
    skipSpecialMode = 1,           -- 1: 智能跳过(莉莉丝/骨骸), 2: 含灵魂全部跳过, 3: 不跳过

    -- ========== 通用与修复 ==========
    scissorsCoverGuillotine = true,-- 使用「剪刀」后断头台头不再射泪，是否给其盖眼
    fixTearOrigin = false,         -- 眼泪发射初始位置移回身体中心（不改数值）
    fixTaintedForgottenBug = true, -- 修复里骨被举起时头消失 Bug
}

-- 旧版存档字段平滑迁移
local LEGACY_KEY_MAP = {
    showSingleIndicator = "singleShowHalo",
    singleShowIndicator = "singleShowHalo",
    showMultiIndicator = "multiShowHalo",
    multiShowIndicator = "multiShowHalo",
    dimHeads = "singleDimHead",
    headAlpha = "singleHeadAlpha",
    dimIndicator = "singleDimIndicator",
    indicatorAlpha = "singleIndicatorAlpha",
}

local LOCALES = {
    zh = {
        catName = "断头台优化",
        catInfo = "单头与多头模式独立生效；身体光环与头顶/补头标记可自由搭配。",
        subSingle = "单头模式",
        subMulti = "多头模式",
        subExtra = "通用与修复",
        on = "开启",
        off = "关闭",

        langLabel = "语言 / Language",
        langInfo = "默认跟随 Mod Config Menu 的默认语言；无法识别时默认为简体中文。",

        statusPrefix = "当前检测: ",
        statusNone = "未持有断头台",
        statusSingle = "单头模式 (1个)",
        statusMulti = "多头模式 (%d个)",

        -- 单头模式
        titleSingleRule = "仅 1 个断头台时生效",
        singleNote = "光环标身体中心；头顶/补头可自由搭配。",
        singleShowHalo = "身体中心光环",
        singleShowHaloInfo = "精修鎏金准星光环直接作用于身体中心，超凡升天下也清晰。",
        singleExtraMarker = "头顶/补头样式",
        singleExtraMarkerInfo = "头顶：倒置黑王冠/向下箭头/倒指大宝石；补头：空心虚线头/宠物灯/水晶球。",
        singleDimHead = "弱化头部显示",
        singleDimHeadInfo = "仅单头模式下生效：真正将整个旋转头部淡化。",
        singleHeadAlpha = "单头透明度",
        singleHeadAlphaInfo = "需开启单头「弱化头部显示」才生效，范围 20%~100%。",
        singleDimIndicator = "弱化身体指引",
        singleDimIndicatorInfo = "仅单头模式下生效：同时降低光环与头顶/补头透明度。",
        singleIndicatorAlpha = "单头指引透明度",
        singleIndicatorAlphaInfo = "需开启单头「弱化身体指引」才生效，范围 20%~100%。",

        -- 多头模式
        titleMultiRule = "2 个及以上断头台时生效",
        multiNote = "多头围身旋转已可传达中心，本页独立于单头。",
        multiShowHalo = "多头身体光环",
        multiShowHaloInfo = "默认关闭。多头本身能定位身体中心，开启后独立于单头。",
        multiExtraMarker = "多头头顶/补头",
        multiExtraMarkerInfo = "独立于单头模式的头顶倒置指引或补头样式。",
        multiDimIndicator = "弱化多头指引",
        multiDimIndicatorInfo = "仅多头模式下生效：降低多头光环与头顶/补头透明度。",
        multiIndicatorAlpha = "多头指引透明度",
        multiIndicatorAlphaInfo = "需开启「弱化多头指引」才生效，范围 20%~100%。",
        coverUnusedEyes = "盖住无用头眼睛",
        coverUnusedEyesInfo = "多头时只有1个头发射眼泪，其余头覆盖眼罩/科技镜。",
        blindfoldStyle = "盖眼样式",
        blindfoldStyleInfo = "原版蒙眼布(n014)/简约眼罩/闭眼/科技1/科技X。",
        multiDimHeadMode = "弱化多头显示",
        multiDimHeadModeInfo = "仅无用头：保持发射头清晰，整头淡化非发射头；全部头：全部淡化。",
        multiHeadAlpha = "多头透明度",
        multiHeadAlphaInfo = "需将「弱化多头显示」设为非关闭才生效，范围 20%~100%。",
        skipSpecialMode = "特殊角色跳过盖眼",
        skipSpecialModeInfo = "智能：跳过表/里莉莉丝和表/里骨骸；含灵魂：连表/里灵魂也跳过；不跳过：全部盖眼。",

        -- 通用与修复
        titleCompat = "道具兼容",
        scissorsCoverGuillotine = "剪刀时盖住断头台",
        scissorsCoverGuillotineInfo = "使用「剪刀」(c325)后围绕身体的断头台头无法射泪，开启后盖住其眼睛。",
        titleTear = "额外优化（通用）",
        fixTearOrigin = "修正眼泪发射位置",
        fixTearOriginInfo = "将断头台普通眼泪的初始生成位置移回身体中心，不改变伤害/射速/射程等属性。",
        tearNote1 = "提示：默认关闭，按个人手感开启。",
        tearNote2 = "自动跳过：剪刀/扔头/牵引/妈刀/魂剑/史诗胎儿/鲁多",
        titleBug = "Bug 修复",
        fixTaintedForgottenBug = "修复里骨头消失",
        fixTaintedForgottenBugInfo = "修复里骨哥被里灵魂举起时断头台头部消失与偏移问题。",
        resetLabel = "恢复默认设置",
        resetInfo = "将本 Mod 所有选项重置为默认值。",
    },
    en = {
        catName = "Better Guillotine",
        catInfo = "Independent single/multi rules.$newlineBody halo pairs with overhead or head-fill.",
        subSingle = "Single Head",
        subMulti = "Multi-Head",
        subExtra = "Extra & Fixes",
        on = "ON",
        off = "OFF",

        langLabel = "Language",
        langInfo = "Follows Mod Config Menu default language.$newlineFalls back to Simplified Chinese if unavailable.",

        statusPrefix = "Status: ",
        statusNone = "None",
        statusSingle = "Single (1)",
        statusMulti = "Multi (%d)",

        -- Single Head
        titleSingleRule = "Single Head (1)",
        singleNote = "Halo marks body; extra sits above/head.",
        singleShowHalo = "Body Halo",
        singleShowHaloInfo = "Refined golden hitbox halo on the body center.$newlineWorks cleanly even with Transcendence.",
        singleExtraMarker = "Head / Top Marker",
        singleExtraMarkerInfo = "Overhead: Inv. Crown, Down Arrow, Gem Arrow.$newlineHead-fill: Ghost Head, Pet Lamp, Crystal Orb.",
        singleDimHead = "Dim Head",
        singleDimHeadInfo = "Single-head mode only:$newlineTruly dims the whole orbiting head.",
        singleHeadAlpha = "Head Opacity",
        singleHeadAlphaInfo = "Requires Single-Head Dim Head (20% - 100%).",
        singleDimIndicator = "Dim Markers",
        singleDimIndicatorInfo = "Single-head mode only:$newlineDims halo and head/top marker.",
        singleIndicatorAlpha = "Marker Opacity",
        singleIndicatorAlphaInfo = "Requires Single-Head Dim Markers (20% - 100%).",

        -- Multi-Head
        titleMultiRule = "Multi-Head (2+)",
        multiNote = "Independent rules for 2+ heads.",
        multiShowHalo = "Body Halo",
        multiShowHaloInfo = "Off by default since 2+ heads already$newlineframe your body center.",
        multiExtraMarker = "Head / Top Marker",
        multiExtraMarkerInfo = "Independent overhead or head-fill marker$newlinefor multi-head mode.",
        multiDimIndicator = "Dim Markers",
        multiDimIndicatorInfo = "Multi-head mode only:$newlineDims halo and head/top marker.",
        multiIndicatorAlpha = "Marker Opacity",
        multiIndicatorAlphaInfo = "Requires Multi-Head Dim Markers (20% - 100%).",
        coverUnusedEyes = "Cover Unused Eyes",
        coverUnusedEyesInfo = "Only 1 head fires tears.$newlineCover eyes on extra non-firing heads.",
        blindfoldStyle = "Eye Cover",
        blindfoldStyleInfo = "Vanilla / Custom / Closed / Tech 1 / Tech X.",
        multiDimHeadMode = "Dim Heads",
        multiDimHeadModeInfo = "Unused Only keeps the firing head clear$newlinewhile dimming extra heads.",
        multiHeadAlpha = "Head Opacity",
        multiHeadAlphaInfo = "Applies when Dim Heads is not Off (20% - 100%).",
        skipSpecialMode = "Skip Special",
        skipSpecialModeInfo = "Smart: Lilith/T.Lilith & Skeleton bodies.$newlineAll+Souls: also skips both Souls.",

        -- Extra & Fixes
        titleCompat = "Item Compat",
        scissorsCoverGuillotine = "Cover on Scissors",
        scissorsCoverGuillotineInfo = "After using Scissors (c325), orbiting Guillotine$newlinehead stops shooting. Cover its eyes.",
        titleTear = "Extra (Global)",
        fixTearOrigin = "Center Tear Spawn",
        fixTearOriginInfo = "Moves normal Guillotine tear spawn point$newlineback to body center. Stats unchanged.",
        tearNote1 = "Off by default. Enable if preferred.",
        tearNote2 = "Skips: Scissors/Decap/Beam/Knife/Sword/Ludo",
        titleBug = "Bug Fixes",
        fixTaintedForgottenBug = "Fix T.Forgotten",
        fixTaintedForgottenBugInfo = "Fixes Tainted Forgotten's Guillotine head$newlinedisappearing or desyncing while held.",
        resetLabel = "Reset Defaults",
        resetInfo = "Reset all mod options to default values.",
    },
}

local function cloneTable(src)
    local dst = {}
    for k, v in pairs(src) do
        dst[k] = v
    end
    return dst
end

local function clamp(val, minV, maxV)
    if val < minV then return minV end
    if val > maxV then return maxV end
    return val
end

local function detectMCMLanguage()
    if ModConfigMenu then
        if type(ModConfigMenu.SetCategoryNameTranslate) == "function" then
            return "zh"
        end
        local mcmCfg = ModConfigMenu.Config and ModConfigMenu.Config["Mod Config Menu"]
        if type(mcmCfg) == "table" then
            local lang = mcmCfg.Language or mcmCfg.SelectedLanguage
            if type(lang) == "string" then
                local low = lang:lower()
                if low:find("zh") or low:find("cn") or low:find("chinese") then
                    return "zh"
                elseif low:find("en") or low:find("english") then
                    return "en"
                end
            end
        end
        return "en"
    end
    return "zh"
end

function ConfigModule.Create(mod, Utils)
    local state = {
        data = cloneTable(ConfigModule.DEFAULT_CONFIG),
        mcmInitialized = false,
        infoBindings = {},
    }

    local function getStatusText()
        if not Utils or not Game then return state.T("statusPrefix") .. state.T("statusNone") end
        local ok, text = pcall(function()
            local g = Game()
            if not g or g:GetNumPlayers() == 0 then
                return state.T("statusPrefix") .. state.T("statusNone")
            end
            local p = Isaac.GetPlayer(0)
            if not p then
                return state.T("statusPrefix") .. state.T("statusNone")
            end
            local count, mode = Utils.GetHeadMode(p)
            if mode == "single" then
                return state.T("statusPrefix") .. state.T("statusSingle")
            elseif mode == "multi" then
                return state.T("statusPrefix") .. string.format(state.T("statusMulti"), count)
            else
                return state.T("statusPrefix") .. state.T("statusNone")
            end
        end)
        if ok and text then return text end
        return state.T("statusPrefix") .. state.T("statusNone")
    end

    local function sanitize()
        local d = state.data
        for k, def in pairs(ConfigModule.DEFAULT_CONFIG) do
            if type(d[k]) ~= type(def) then
                d[k] = def
            end
        end
        d.language = clamp(math.floor(d.language), 1, #ConfigModule.LANGUAGE_MODES)
        d.singleExtraMarker = clamp(math.floor(d.singleExtraMarker), 1, #ConfigModule.EXTRA_MARKER_STYLES)
        d.multiExtraMarker = clamp(math.floor(d.multiExtraMarker), 1, #ConfigModule.EXTRA_MARKER_STYLES)
        d.blindfoldStyle = clamp(math.floor(d.blindfoldStyle), 1, #ConfigModule.BLINDFOLD_STYLES)
        d.multiDimHeadMode = clamp(math.floor(d.multiDimHeadMode), 1, #ConfigModule.MULTI_DIM_MODES)
        d.skipSpecialMode = clamp(math.floor(d.skipSpecialMode), 1, #ConfigModule.SKIP_SPECIAL_MODES)
        d.singleHeadAlpha = clamp(math.floor(d.singleHeadAlpha / 10 + 0.5) * 10, 20, 100)
        d.singleIndicatorAlpha = clamp(math.floor(d.singleIndicatorAlpha / 10 + 0.5) * 10, 20, 100)
        d.multiHeadAlpha = clamp(math.floor(d.multiHeadAlpha / 10 + 0.5) * 10, 20, 100)
        d.multiIndicatorAlpha = clamp(math.floor(d.multiIndicatorAlpha / 10 + 0.5) * 10, 20, 100)
    end

    function state.GetActiveLang()
        if state.data.language == 2 then
            return "zh"
        elseif state.data.language == 3 then
            return "en"
        end
        return detectMCMLanguage()
    end

    function state.T(key)
        local lang = state.GetActiveLang()
        local tbl = LOCALES[lang] or LOCALES.zh
        return tbl[key] or LOCALES.zh[key] or key
    end

    function state.Load()
        state.data = cloneTable(ConfigModule.DEFAULT_CONFIG)
        if mod:HasData() then
            local ok, raw = pcall(function() return mod:LoadData() end)
            if ok and type(raw) == "string" and raw ~= "" then
                local dok, decoded = pcall(json.decode, raw)
                if dok and type(decoded) == "table" then
                    for oldKey, newKey in pairs(LEGACY_KEY_MAP) do
                        if decoded[newKey] == nil and decoded[oldKey] ~= nil then
                            local def = ConfigModule.DEFAULT_CONFIG[newKey]
                            if type(decoded[oldKey]) == type(def) then
                                state.data[newKey] = decoded[oldKey]
                            end
                        end
                    end
                    for k, def in pairs(ConfigModule.DEFAULT_CONFIG) do
                        if type(decoded[k]) == type(def) then
                            state.data[k] = decoded[k]
                        end
                    end
                end
            end
        end
        sanitize()
    end

    function state.Save()
        sanitize()
        local ok, encoded = pcall(json.encode, state.data)
        if ok and type(encoded) == "string" then
            pcall(function() mod:SaveData(encoded) end)
        end
    end

    function state.Reset()
        state.data = cloneTable(ConfigModule.DEFAULT_CONFIG)
        state.Save()
        state.RefreshMCMTexts()
    end

    -- 返回: showHalo (bool), extraStyleId (string), indicatorAlpha (float)
    function state.GetMarkerConfig(isMulti)
        local d = state.data
        if isMulti then
            local entry = ConfigModule.EXTRA_MARKER_STYLES[d.multiExtraMarker]
            local alpha = d.multiDimIndicator and clamp(d.multiIndicatorAlpha / 100.0, 0.2, 1.0) or 1.0
            return d.multiShowHalo, (entry and entry.id or "none"), alpha
        else
            local entry = ConfigModule.EXTRA_MARKER_STYLES[d.singleExtraMarker]
            local alpha = d.singleDimIndicator and clamp(d.singleIndicatorAlpha / 100.0, 0.2, 1.0) or 1.0
            return d.singleShowHalo, (entry and entry.id or "inv_crown"), alpha
        end
    end

    function state.GetHeadAlpha(isMulti, isFiringHead)
        local d = state.data
        if isMulti then
            if d.multiDimHeadMode == 1 then
                return 1.0
            elseif d.multiDimHeadMode == 2 then
                if isFiringHead then
                    return 1.0
                end
                return clamp(d.multiHeadAlpha / 100.0, 0.2, 1.0)
            else
                return clamp(d.multiHeadAlpha / 100.0, 0.2, 1.0)
            end
        else
            if not d.singleDimHead then return 1.0 end
            return clamp(d.singleHeadAlpha / 100.0, 0.2, 1.0)
        end
    end

    function state.GetBlindfoldStyleId()
        local entry = ConfigModule.BLINDFOLD_STYLES[state.data.blindfoldStyle]
        return entry and entry.id or "vanilla"
    end

    local CAT_KEY = "Better Guillotine"
    local SUB_SINGLE_KEY = "Single Head"
    local SUB_MULTI_KEY = "Multi-Head"
    local SUB_EXTRA_KEY = "Extra"

    function state.RefreshMCMTexts()
        if not ModConfigMenu or not state.mcmInitialized then return end
        local lang = state.GetActiveLang()
        local hasTranslateAPI = type(ModConfigMenu.SetCategoryNameTranslate) == "function"

        if hasTranslateAPI then
            if lang == "zh" then
                ModConfigMenu.SetCategoryNameTranslate(CAT_KEY, LOCALES.zh.catName)
                ModConfigMenu.SetCategoryInfoTranslate(CAT_KEY, LOCALES.zh.catInfo)
                ModConfigMenu.SetSubcategoryNameTranslate(CAT_KEY, SUB_SINGLE_KEY, LOCALES.zh.subSingle)
                ModConfigMenu.SetSubcategoryNameTranslate(CAT_KEY, SUB_MULTI_KEY, LOCALES.zh.subMulti)
                ModConfigMenu.SetSubcategoryNameTranslate(CAT_KEY, SUB_EXTRA_KEY, LOCALES.zh.subExtra)
            else
                ModConfigMenu.UpdateCategory(CAT_KEY, {
                    NameTranslate = nil,
                    InfoTranslate = nil,
                    Info = { LOCALES.en.catInfo },
                })
                local catId = ModConfigMenu.GetCategoryIDByName and ModConfigMenu.GetCategoryIDByName(CAT_KEY)
                local catData = catId and ModConfigMenu.MenuData and ModConfigMenu.MenuData[catId]
                if catData then
                    catData.NameTranslate = nil
                    catData.InfoTranslate = nil
                    if catData.Subcategories then
                        local map = {
                            [SUB_SINGLE_KEY] = LOCALES.en.subSingle,
                            [SUB_MULTI_KEY] = LOCALES.en.subMulti,
                            [SUB_EXTRA_KEY] = LOCALES.en.subExtra,
                        }
                        for _, subData in ipairs(catData.Subcategories) do
                            if map[subData.Name] then
                                subData.NameTranslate = map[subData.Name]
                            end
                        end
                    end
                end
            end
        elseif ModConfigMenu.UpdateCategory then
            ModConfigMenu.UpdateCategory(CAT_KEY, {
                Info = { state.T("catInfo") },
            })
        end

        for _, bind in ipairs(state.infoBindings) do
            bind.option.Info = { state.T(bind.infoKey) }
            bind.option.InfoTranslate = nil
        end
    end

    function state.RegisterMCM()
        if state.mcmInitialized or not ModConfigMenu then
            return
        end
        state.mcmInitialized = true

        if ModConfigMenu.UpdateCategory then
            ModConfigMenu.UpdateCategory(CAT_KEY, {
                Info = { state.T("catInfo") },
            })
        end

        local function bindInfo(opt, infoKey)
            table.insert(state.infoBindings, { option = opt, infoKey = infoKey })
        end

        local function addBool(sub, key, labelKey, infoKey)
            local opt = ModConfigMenu.AddSetting(CAT_KEY, sub, {
                Type = ModConfigMenu.OptionType.BOOLEAN,
                CurrentSetting = function()
                    return state.data[key]
                end,
                Display = function()
                    return state.T(labelKey) .. ": " .. (state.data[key] and state.T("on") or state.T("off"))
                end,
                OnChange = function(val)
                    state.data[key] = val
                    state.Save()
                end,
                Info = { state.T(infoKey) },
            })
            if opt then bindInfo(opt, infoKey) end
        end

        local function addPercent(sub, key, labelKey, infoKey)
            local opt = ModConfigMenu.AddSetting(CAT_KEY, sub, {
                Type = ModConfigMenu.OptionType.NUMBER,
                CurrentSetting = function()
                    return state.data[key]
                end,
                Minimum = 20,
                Maximum = 100,
                ModifyBy = 10,
                Display = function()
                    return state.T(labelKey) .. ": " .. tostring(state.data[key]) .. "%"
                end,
                OnChange = function(val)
                    state.data[key] = val
                    state.Save()
                end,
                Info = { state.T(infoKey) },
            })
            if opt then bindInfo(opt, infoKey) end
        end

        local function addChoice(sub, key, list, labelKey, infoKey, onChanged)
            local opt = ModConfigMenu.AddSetting(CAT_KEY, sub, {
                Type = ModConfigMenu.OptionType.NUMBER,
                CurrentSetting = function()
                    return state.data[key]
                end,
                Minimum = 1,
                Maximum = #list,
                ModifyBy = 1,
                Display = function()
                    local lang = state.GetActiveLang()
                    local item = list[state.data[key]]
                    local text = item and (item[lang] or item.zh) or "?"
                    return state.T(labelKey) .. ": " .. text
                end,
                OnChange = function(val)
                    state.data[key] = val
                    state.Save()
                    if onChanged then onChanged(val) end
                end,
                Info = { state.T(infoKey) },
            })
            if opt then bindInfo(opt, infoKey) end
        end

        -- 分页 1：单头模式
        addChoice(SUB_SINGLE_KEY, "language", ConfigModule.LANGUAGE_MODES, "langLabel", "langInfo", function()
            state.RefreshMCMTexts()
        end)
        ModConfigMenu.AddText(CAT_KEY, SUB_SINGLE_KEY, getStatusText)
        ModConfigMenu.AddSpace(CAT_KEY, SUB_SINGLE_KEY)

        ModConfigMenu.AddTitle(CAT_KEY, SUB_SINGLE_KEY, function() return state.T("titleSingleRule") end)
        ModConfigMenu.AddText(CAT_KEY, SUB_SINGLE_KEY, function() return state.T("singleNote") end)
        addBool(SUB_SINGLE_KEY, "singleShowHalo", "singleShowHalo", "singleShowHaloInfo")
        addChoice(SUB_SINGLE_KEY, "singleExtraMarker", ConfigModule.EXTRA_MARKER_STYLES, "singleExtraMarker", "singleExtraMarkerInfo")
        addBool(SUB_SINGLE_KEY, "singleDimHead", "singleDimHead", "singleDimHeadInfo")
        addPercent(SUB_SINGLE_KEY, "singleHeadAlpha", "singleHeadAlpha", "singleHeadAlphaInfo")
        addBool(SUB_SINGLE_KEY, "singleDimIndicator", "singleDimIndicator", "singleDimIndicatorInfo")
        addPercent(SUB_SINGLE_KEY, "singleIndicatorAlpha", "singleIndicatorAlpha", "singleIndicatorAlphaInfo")

        -- 分页 2：多头模式
        ModConfigMenu.AddTitle(CAT_KEY, SUB_MULTI_KEY, function() return state.T("titleMultiRule") end)
        ModConfigMenu.AddText(CAT_KEY, SUB_MULTI_KEY, getStatusText)
        ModConfigMenu.AddText(CAT_KEY, SUB_MULTI_KEY, function() return state.T("multiNote") end)
        addBool(SUB_MULTI_KEY, "multiShowHalo", "multiShowHalo", "multiShowHaloInfo")
        addChoice(SUB_MULTI_KEY, "multiExtraMarker", ConfigModule.EXTRA_MARKER_STYLES, "multiExtraMarker", "multiExtraMarkerInfo")
        addBool(SUB_MULTI_KEY, "multiDimIndicator", "multiDimIndicator", "multiDimIndicatorInfo")
        addPercent(SUB_MULTI_KEY, "multiIndicatorAlpha", "multiIndicatorAlpha", "multiIndicatorAlphaInfo")
        ModConfigMenu.AddSpace(CAT_KEY, SUB_MULTI_KEY)
        addBool(SUB_MULTI_KEY, "coverUnusedEyes", "coverUnusedEyes", "coverUnusedEyesInfo")
        addChoice(SUB_MULTI_KEY, "blindfoldStyle", ConfigModule.BLINDFOLD_STYLES, "blindfoldStyle", "blindfoldStyleInfo")
        addChoice(SUB_MULTI_KEY, "multiDimHeadMode", ConfigModule.MULTI_DIM_MODES, "multiDimHeadMode", "multiDimHeadModeInfo")
        addPercent(SUB_MULTI_KEY, "multiHeadAlpha", "multiHeadAlpha", "multiHeadAlphaInfo")
        addChoice(SUB_MULTI_KEY, "skipSpecialMode", ConfigModule.SKIP_SPECIAL_MODES, "skipSpecialMode", "skipSpecialModeInfo")

        -- 分页 3：通用与修复
        ModConfigMenu.AddTitle(CAT_KEY, SUB_EXTRA_KEY, function() return state.T("titleCompat") end)
        addBool(SUB_EXTRA_KEY, "scissorsCoverGuillotine", "scissorsCoverGuillotine", "scissorsCoverGuillotineInfo")
        ModConfigMenu.AddSpace(CAT_KEY, SUB_EXTRA_KEY)

        ModConfigMenu.AddTitle(CAT_KEY, SUB_EXTRA_KEY, function() return state.T("titleTear") end)
        addBool(SUB_EXTRA_KEY, "fixTearOrigin", "fixTearOrigin", "fixTearOriginInfo")
        ModConfigMenu.AddText(CAT_KEY, SUB_EXTRA_KEY, function() return state.T("tearNote1") end)
        ModConfigMenu.AddText(CAT_KEY, SUB_EXTRA_KEY, function() return state.T("tearNote2") end)

        ModConfigMenu.AddSpace(CAT_KEY, SUB_EXTRA_KEY)
        ModConfigMenu.AddTitle(CAT_KEY, SUB_EXTRA_KEY, function() return state.T("titleBug") end)
        addBool(SUB_EXTRA_KEY, "fixTaintedForgottenBug", "fixTaintedForgottenBug", "fixTaintedForgottenBugInfo")

        ModConfigMenu.AddSpace(CAT_KEY, SUB_EXTRA_KEY)
        local resetOpt = ModConfigMenu.AddSetting(CAT_KEY, SUB_EXTRA_KEY, {
            Type = ModConfigMenu.OptionType.BOOLEAN,
            CurrentSetting = function() return false end,
            Display = function() return state.T("resetLabel") end,
            OnChange = function()
                state.Reset()
            end,
            Info = { state.T("resetInfo") },
        })
        if resetOpt then bindInfo(resetOpt, "resetInfo") end

        state.RefreshMCMTexts()
    end

    return state
end

return ConfigModule
