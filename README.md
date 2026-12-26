# Better Guillotine / 断头台优化

A *The Binding of Isaac: Repentance / Repentance+* Lua mod that improves visual clarity, multi-head recognition, and edge-case compatibility for **Guillotine (ID: 206)** — **without altering its stats or shooting mechanics**.

专为《以撒的结合：忏悔 / 忏悔+》设计的 **断头台（Guillotine，ID: 206）** 视觉优化与兼容性 Mod，**不改变原版伤害、射速、射程、弹道与轨道机制**。

---

## Features / 功能特性

### 1. Independent Single-Head & Multi-Head Rules / 单头与多头完全独立生效
- **Single-Head Mode (`#heads == 1`) / 单头模式**：
  - Body center marker enabled by default so you never lose track of your real hitbox.
  - 默认开启身体中心指引，解决单头旋转带来的视觉眩晕与判定错位。
  - Independent style, head dimming, and marker dimming options.
  - 独立的指引样式、弱化头部显示、弱化身体指引设置。
- **Multi-Head Mode (`#heads >= 2`) / 多头模式**：
  - Body center marker **off by default** (multiple orbiting heads already frame your body center), toggleable independently.
  - 多头绕身旋转已能直观定位身体中心，因此指引默认**关闭**，可独立开启并自定义样式/透明度。
  - **Cover Unused Head Eyes / 盖住无用头眼睛**：Dynamically calibrates which head actually fires tears via `MC_POST_FIRE_TEAR` and covers the eyes of all non-firing heads.
  - 通过 `MC_POST_FIRE_TEAR` 实弹校准唯一发射眼泪的头，给其余无用头盖上眼睛。
  - **Dim Multi Heads / 弱化多头显示**：`Off` / **`Unused Only`** (keep firing head sharp while dimming extras) / `All Heads`.
  - 支持 `关闭` / **`仅无用头`**（保持发射头清晰，淡化其余头）/ `全部头`。

### 2. Custom Styles / 样式选择
- **Body Center Halo / 身体中心光环（标出真实受击中心）**：
  - Upgraded breathing golden-ivory precision hitbox halo (clean even with *Transcendence*).
  - 精修两帧呼吸鎏金准星光环，直接作用于身体中心（《超凡升天》下也清晰）。
- **Overhead / Head-Fill Markers / 头顶倒置指引与补空缺头（与光环自由搭配）**：
  - `None` / 无
  - `Inv. Crown` / 倒置黑王冠（原头顶向下指，模仿黑王冠倒置）
  - `Down Arrow` / 向下箭头（原头顶向下指）
  - `Gem Arrow` / 倒指大宝石（原头顶向下指，泰拉大红宝石风格）
  - `Ghost Head` / 空心虚线头（补空缺头部位置）
  - `Pet Lamp` / 宠物灯（补空缺头部位置，暖黄微光小提灯）
  - `Crystal Orb` / 水晶球（补空缺头部位置）
- **Unused Head Eye Covers / 盖眼样式（5 种）**：
  - `Vanilla` / 原版蒙眼布（直接调用游戏内置 `gfx/characters/n014_blindfold.anm2`）
  - `Custom` / 简约眼罩
  - `Closed` / 闭眼
  - `Tech 1` / 科技1（金属红光激光护目镜）
  - `Tech X` / 科技X（脉冲青蓝双能量环）

### 3. True Whole-Head Dimming / 真正的整头淡化
- Works on vanilla *Repentance / Repentance+* without requiring REPENTOGON: hides the native familiar render (collision, projectile blocking, and firing stay untouched) and redraws the head via `player:RenderHead` with temporary alpha, keeping the face and eye cover dimmed together smoothly.
- 无需 `REPENTOGON`，原版即可实现真正的整头 + 眼罩同步半透明（不影响接触伤害、挡弹与射击）。

### 4. Compatibility & Bug Fixes / 兼容性与 Bug 修复
- **Tainted Forgotten Held Head Fix / 里骨被举起头消失修复**：
  - Properly detects when Tainted Soul is holding Tainted Forgotten (`dist < 10`, not thrown in midair), syncs the vertical lift offset (`PositionOffset.Y`), and renders stably at 60fps without flickering or disappearing while paused.
- **Special Characters / 特殊角色跳过盖眼**：
  - `Smart` (default): skips Lilith, Tainted Lilith, Forgotten & Tainted Forgotten skeleton bodies (Souls still distinguish firing head).
  - `All+Souls`: skips both Souls as well.
  - `Never`: covers unused heads on all characters.
- **Split Head/Body Item Compatibility / 头体分离道具兼容**：
  - **Scissors (`c325`)**, **Pinking Shears (`c107`)**, **Decap Attack (`c729`)**: never counted as Guillotine heads, never covered with blindfolds, and their tears are never redirected by the optional tear-origin tweak. Includes a toggle (`Cover on Scissors`, default ON) to cover the orbiting Guillotine head when Scissors disables its firing.
  - **Transcendence (`c20`)**, **Isaac's Heart (`c276`)**, **Jacob & Esau**, **Co-op**, **BFFS!**.
- **Optional Tear Origin Tweak / 可选眼泪发射点修正（默认关闭）**：
  - Shifts normal Guillotine tears back to body center without altering velocity, damage, tears, range, or multi-shot spread; automatically skips Tractor Beam, Mom's Knife, Spirit Sword, Epic Fetus, and Ludovico Technique.

### 5. Bilingual Mod Config Menu / 双语设置菜单
- Automatically follows Mod Config Menu's default language (`mod_config_menu_cn` → 简体中文; standard English MCM → English; fallback → 简体中文).
- Manual override available (`Auto (MCM)` / `简体中文` / `English`).
- Works cleanly with default settings even without Mod Config Menu installed.

---

## Installation / 安装方法

1. Copy the `better_guillotine` folder into your Isaac `mods` directory:
   ```text
   ...\Steam\steamapps\common\The Binding of Isaac Rebirth\mods\better_guillotine
   ```
2. Launch the game and enable **Better Guillotine (断头台优化)** in the `MODS` menu.
3. (Optional) Open **Mod Config Menu** (`L` by default) to customize options.

## License

MIT License — see [LICENSE](LICENSE).
