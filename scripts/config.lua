local json = require("json")

local ConfigModule = {}

ConfigModule.LANGUAGE_MODES = {
    { id = "auto", zh = "自动(跟随MCM)", en = "Auto (MCM)" },
    { id = "zh",   zh = "简体中文",      en = "简体中文" },
    { id = "en",   zh = "English",       en = "English" },
}

ConfigModule.INDICATOR_STYLES = {
    { id = "crown", zh = "王冠",       en = "Crown" },
    { id = "halo",  zh = "光环",       en = "Halo" },
    { id = "star",  zh = "星标",       en = "Star" },
    { id = "gem",   zh = "泰拉大宝石", en = "Large Gem" },
    { id = "lamp",  zh = "宠物灯",     en = "Pet Lamp" },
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

    -- ========== 单头模式（仅 #heads == 1 时生效）==========
    singleShowIndicator = true,    -- 显示身体中心指引
    singleIndicatorStyle = 1,      -- 1: 王冠, 2: 光环, 3: 星标
    singleDimHead = false,         -- 弱化旋转头部显示
    singleHeadAlpha = 50,          -- 20 ~ 100 (%)
    singleDimIndicator = false,    -- 弱化身体指引显示
    singleIndicatorAlpha = 50,     -- 20 ~ 100 (%)

    -- ========== 多头模式（仅 #heads >= 2 时生效）==========
    multiShowIndicator = false,    -- 默认关闭：多头围绕身体旋转本身能定位中心
    multiIndicatorStyle = 1,       -- 1: 王冠, 2: 光环, 3: 星标
    multiDimIndicator = false,     -- 弱化多头身体指引
    multiIndicatorAlpha = 50,      -- 20 ~ 100 (%)
    multiDimHeadMode = 1,          -- 1: 关闭, 2: 仅无用头, 3: 全部头
    multiHeadAlpha = 50,           -- 20 ~ 100 (%)
    coverUnusedEyes = true,        -- 盖住非发射眼泪的无用头眼睛
    blindfoldStyle = 1,            -- 1: 原版蒙眼布, 2: 简约眼罩, 3: 闭眼
    skipSpecialMode = 1,           -- 1: 智能跳过(莉莉丝/骨骸), 2: 含灵魂全部跳过, 3: 不跳过

    -- ========== 通用与修复 ==========
    fixTearOrigin = false,         -- 眼泪发射初始位置移回身体中心（不改数值）
    fixTaintedForgottenBug = true, -- 修复里骨被举起时头消失 Bug
}

-- 旧版存档字段迁移映射
local LEGACY_KEY_MAP = {
    showSingleIndicator = "singleShowIndicator",
    indicatorStyle = "singleIndicatorStyle",
    dimHeads = "singleDimHead",
    headAlpha = "singleHeadAlpha",
    dimIndicator = "singleDimIndicator",
    indicatorAlpha = "singleIndicatorAlpha",
    showMultiIndicator = "multiShowIndicator",
}

local LOCALES = {
    zh = {
        catName = "断头台优化",
        catInfo = "单头模式与多头模式完全独立生效，不改变原版射击数值与伤害。",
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
        singleNote = "单头旋转易迷失真实身体位置，推荐开启指引。",
        singleShowIndicator = "身体中心指引",
        singleShowIndicatorInfo = "单头模式下，在真实受击身体处显示指引标记。",
        singleIndicatorStyle = "单头指引样式",
        singleIndicatorStyleInfo = "王冠/泰拉大宝石/宠物灯：悬浮于身体上方；光环/星标：贴合受击中心。",
        singleDimHead = "弱化头部显示",
        singleDimHeadInfo = "仅单头模式下生效：降低旋转头部的透明度。",
        singleHeadAlpha = "单头透明度",
        singleHeadAlphaInfo = "需开启单头「弱化头部显示」才生效，范围 20%~100%。",
        singleDimIndicator = "弱化身体指引",
        singleDimIndicatorInfo = "仅单头模式下生效：降低身体指引的透明度。",
        singleIndicatorAlpha = "单头指引透明度",
        singleIndicatorAlphaInfo = "需开启单头「弱化身体指引」才生效，范围 20%~100%。",

        -- 多头模式
        titleMultiRule = "2 个及以上断头台时生效",
        multiNote = "多头围身旋转已可传达中心，本页设置独立于单头。",
        multiShowIndicator = "多头时显示指引",
        multiShowIndicatorInfo = "默认关闭。多头本身能定位身体中心，开启后独立于单头。",
        multiIndicatorStyle = "多头指引样式",
        multiIndicatorStyleInfo = "仅在开启「多头时显示指引」时生效。",
        multiDimIndicator = "弱化多头指引",
        multiDimIndicatorInfo = "仅多头模式下生效：降低身体指引透明度。",
        multiIndicatorAlpha = "多头指引透明度",
        multiIndicatorAlphaInfo = "需开启「弱化多头指引」才生效，范围 20%~100%。",
        coverUnusedEyes = "盖住无用头眼睛",
        coverUnusedEyesInfo = "多头时只有1个头发射眼泪，其余头覆盖眼罩/闭眼标记。",
        blindfoldStyle = "盖眼样式",
        blindfoldStyleInfo = "原版蒙眼布(n014)/简约眼罩/闭眼/科技1/科技X。",
        multiDimHeadMode = "弱化多头显示",
        multiDimHeadModeInfo = "仅无用头：保持发射头清晰，弱化非发射头；全部头：全部变淡。",
        multiHeadAlpha = "多头透明度",
        multiHeadAlphaInfo = "需将「弱化多头显示」设为非关闭才生效，范围 20%~100%。",
        skipSpecialMode = "特殊角色跳过盖眼",
        skipSpecialModeInfo = "智能：跳过表/里莉莉丝和表/里骨骸；含灵魂：连表/里灵魂也跳过；不跳过：全部盖眼。",

        -- 通用与修复
        titleTear = "额外优化（通用）",
        fixTearOrigin = "修正眼泪发射位置",
        fixTearOriginInfo = "将断头台普通眼泪的初始生成位置移回身体中心，不改变伤害/射速/射程等任何属性。",
        tearNote1 = "提示：默认关闭，按个人手感开启。",
        tearNote2 = "自动跳过：牵引光束/妈刀/魂剑/史诗胎儿/鲁多",
        titleBug = "Bug 修复",
        fixTaintedForgottenBug = "修复里骨头消失",
        fixTaintedForgottenBugInfo = "修复里骨哥被里灵魂举起时断头台头部消失的渲染Bug。",
        resetLabel = "恢复默认设置",
        resetInfo = "将本 Mod 所有选项重置为默认值。",
    },
    en = {
        catName = "Better Guillotine",
        catInfo = "Independent rules for single and multi-head Guillotine.$newlineDoes not alter stats or shooting.",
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
        singleNote = "Independent rules for 1 head.",
        singleShowIndicator = "Body Marker",
        singleShowIndicatorInfo = "Show a marker on your real body hitbox$newlinein single-head mode.",
        singleIndicatorStyle = "Marker Style",
        singleIndicatorStyleInfo = "Crown / Large Gem / Pet Lamp float above.$newlineHalo / Star mark the exact hitbox.",
        singleDimHead = "Dim Head",
        singleDimHeadInfo = "Single-head mode only:$newlineLower opacity of the orbiting head.",
        singleHeadAlpha = "Head Opacity",
        singleHeadAlphaInfo = "Requires Single-Head Dim Head (20% - 100%).",
        singleDimIndicator = "Dim Marker",
        singleDimIndicatorInfo = "Single-head mode only:$newlineLower opacity of the body marker.",
        singleIndicatorAlpha = "Marker Opacity",
        singleIndicatorAlphaInfo = "Requires Single-Head Dim Marker (20% - 100%).",

        -- Multi-Head
        titleMultiRule = "Multi-Head (2+)",
        multiNote = "Independent rules for 2+ heads.",
        multiShowIndicator = "Body Marker",
        multiShowIndicatorInfo = "Off by default since 2+ heads already$newlineframe your body center.",
        multiIndicatorStyle = "Marker Style",
        multiIndicatorStyleInfo = "Only applies when Multi-Head Body Marker is ON.",
        multiDimIndicator = "Dim Marker",
        multiDimIndicatorInfo = "Multi-head mode only:$newlineLower opacity of the body marker.",
        multiIndicatorAlpha = "Marker Opacity",
        multiIndicatorAlphaInfo = "Requires Multi-Head Dim Marker (20% - 100%).",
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
        titleTear = "Extra (Global)",
        fixTearOrigin = "Center Tear Spawn",
        fixTearOriginInfo = "Moves normal Guillotine tear spawn point$newlineback to body center. Stats unchanged.",
        tearNote1 = "Off by default. Enable if preferred.",
        tearNote2 = "Skips: Tractor/Knife/Sword/Fetus/Ludo",
        titleBug = "Bug Fixes",
        fixTaintedForgottenBug = "Fix T.Forgotten",
        fixTaintedForgottenBugInfo = "Fixes Tainted Forgotten's Guillotine head$newlinedisappearing while being held.",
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
        d.singleIndicatorStyle = clamp(math.floor(d.singleIndicatorStyle), 1, #ConfigModule.INDICATOR_STYLES)
        d.multiIndicatorStyle = clamp(math.floor(d.multiIndicatorStyle), 1, #ConfigModule.INDICATOR_STYLES)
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
                    -- 先迁移旧键名（不覆盖新键名）
                    for oldKey, newKey in pairs(LEGACY_KEY_MAP) do
                        if decoded[newKey] == nil and decoded[oldKey] ~= nil then
                            local def = ConfigModule.DEFAULT_CONFIG[newKey]
                            if type(decoded[oldKey]) == type(def) then
                                state.data[newKey] = decoded[oldKey]
                            end
                        end
                    end
                    -- 再读取新键名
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

    -- 按单/多头模式分别返回指引配置
    function state.GetIndicatorConfig(isMulti)
        local d = state.data
        if isMulti then
            local styleEntry = ConfigModule.INDICATOR_STYLES[d.multiIndicatorStyle]
            local alpha = d.multiDimIndicator and clamp(d.multiIndicatorAlpha / 100.0, 0.2, 1.0) or 1.0
            return d.multiShowIndicator, (styleEntry and styleEntry.id or "crown"), alpha
        else
            local styleEntry = ConfigModule.INDICATOR_STYLES[d.singleIndicatorStyle]
            local alpha = d.singleDimIndicator and clamp(d.singleIndicatorAlpha / 100.0, 0.2, 1.0) or 1.0
            return d.singleShowIndicator, (styleEntry and styleEntry.id or "crown"), alpha
        end
    end

    -- 按单/多头模式及是否发射头分别返回头部透明度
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

        -- 分页 1：单头模式（独立生效）
        addChoice(SUB_SINGLE_KEY, "language", ConfigModule.LANGUAGE_MODES, "langLabel", "langInfo", function()
            state.RefreshMCMTexts()
        end)
        ModConfigMenu.AddText(CAT_KEY, SUB_SINGLE_KEY, getStatusText)
        ModConfigMenu.AddSpace(CAT_KEY, SUB_SINGLE_KEY)

        ModConfigMenu.AddTitle(CAT_KEY, SUB_SINGLE_KEY, function() return state.T("titleSingleRule") end)
        ModConfigMenu.AddText(CAT_KEY, SUB_SINGLE_KEY, function() return state.T("singleNote") end)
        addBool(SUB_SINGLE_KEY, "singleShowIndicator", "singleShowIndicator", "singleShowIndicatorInfo")
        addChoice(SUB_SINGLE_KEY, "singleIndicatorStyle", ConfigModule.INDICATOR_STYLES, "singleIndicatorStyle", "singleIndicatorStyleInfo")
        addBool(SUB_SINGLE_KEY, "singleDimHead", "singleDimHead", "singleDimHeadInfo")
        addPercent(SUB_SINGLE_KEY, "singleHeadAlpha", "singleHeadAlpha", "singleHeadAlphaInfo")
        addBool(SUB_SINGLE_KEY, "singleDimIndicator", "singleDimIndicator", "singleDimIndicatorInfo")
        addPercent(SUB_SINGLE_KEY, "singleIndicatorAlpha", "singleIndicatorAlpha", "singleIndicatorAlphaInfo")

        -- 分页 2：多头模式（独立生效）
        ModConfigMenu.AddTitle(CAT_KEY, SUB_MULTI_KEY, function() return state.T("titleMultiRule") end)
        ModConfigMenu.AddText(CAT_KEY, SUB_MULTI_KEY, getStatusText)
        ModConfigMenu.AddText(CAT_KEY, SUB_MULTI_KEY, function() return state.T("multiNote") end)
        addBool(SUB_MULTI_KEY, "multiShowIndicator", "multiShowIndicator", "multiShowIndicatorInfo")
        addChoice(SUB_MULTI_KEY, "multiIndicatorStyle", ConfigModule.INDICATOR_STYLES, "multiIndicatorStyle", "multiIndicatorStyleInfo")
        addBool(SUB_MULTI_KEY, "multiDimIndicator", "multiDimIndicator", "multiDimIndicatorInfo")
        addPercent(SUB_MULTI_KEY, "multiIndicatorAlpha", "multiIndicatorAlpha", "multiIndicatorAlphaInfo")
        ModConfigMenu.AddSpace(CAT_KEY, SUB_MULTI_KEY)
        addBool(SUB_MULTI_KEY, "coverUnusedEyes", "coverUnusedEyes", "coverUnusedEyesInfo")
        addChoice(SUB_MULTI_KEY, "blindfoldStyle", ConfigModule.BLINDFOLD_STYLES, "blindfoldStyle", "blindfoldStyleInfo")
        addChoice(SUB_MULTI_KEY, "multiDimHeadMode", ConfigModule.MULTI_DIM_MODES, "multiDimHeadMode", "multiDimHeadModeInfo")
        addPercent(SUB_MULTI_KEY, "multiHeadAlpha", "multiHeadAlpha", "multiHeadAlphaInfo")
        addChoice(SUB_MULTI_KEY, "skipSpecialMode", ConfigModule.SKIP_SPECIAL_MODES, "skipSpecialMode", "skipSpecialModeInfo")

        -- 分页 3：通用与修复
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
