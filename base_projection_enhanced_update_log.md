# Base Projection Enhanced 更新日志

> 本文档是增强版模组唯一的维护日志，记录每次更新、涉及文件、代码改动、验证和交付状态。维护文档只放工作区，不放游戏 `mods` 目录，避免和游戏加载内容混在一起。

## 2026-06-30

### 新增：选择投影后显示材料概览
- 目标：
  - 在列表选择/应用投影后，直接显示整份蓝图需要哪些材料。
  - 材料显示为 `已有/需要`，不再等到施工失败后才知道缺什么。
- 涉及文件：
  - `base_projection_enhanced/scripts/utils/auto_construction.lua`
  - `base_projection_enhanced/modmain.lua`
  - `base_projection_enhanced/scripts/widgets/BSPJPanel.lua`
  - `base_projection_enhanced/languages/Chinese.lua`
  - `base_projection_enhanced/languages/English.lua`
  - `verify_missing_material_details.ps1`
- 代码改动：
  - `auto_construction.lua` 新增材料汇总能力：
    - `GetRequiredMaterialsForRecord(record)`
    - `GetMaterialSummary(player, record, range)`
    - `FormatMaterialSummary(materials, max_items)`
    - `HasMissingMaterials(materials)`
  - `CanClientConstruct` 失败时额外返回 `missing` 明细。
  - `modmain.lua` 在施工中断时优先显示 `MESSAGE_CONSTRUCT_MISSING_DETAIL` 缺料明细。
  - `BSPJPanel.lua` 新增 `GetAutoConstructMaterialSummary(record)`。
  - `BSPJPlayPanel` 新增 `material_summary_text` 和 `UpdateMaterialSummary(record)`。
  - 打开列表选择投影、应用上次投影、打开/关闭投影面板时都会刷新材料概览。
  - 中英文语言文件新增：
    - `MESSAGE_CONSTRUCT_MISSING_DETAIL`
    - `MATERIAL_SUMMARY_FORMAT`
    - `MATERIAL_SUMMARY_EMPTY`
    - `MATERIAL_SUMMARY_MORE`
- 验证：
  - `verify_base_projection_enhanced.ps1: OK`
  - `verify_missing_material_details.ps1: OK`
- Git：
  - 当前工作区执行 `git status --short` 返回 `not a git repository`，没有可用 Git 仓库可更新。
- 交付：
  - 已准备同步到 `E:\SteamLibrary\steamapps\common\Don't Starve Together\mods\base_projection_enhanced`。

### 新增：建立更新日志文档
- 新增 `base_projection_enhanced_update_log.md`。
- 约定后续每次修改增强版模组时，都在本文档追加一条记录。
- 文档记录内容包括：更新类型、涉及文件、核心改动、验证方式、交付状态。
- 删除旧的 `base_projection_enhanced_changes.md`，后续不再维护第二份变更记录。
- 清理游戏 `mods` 目录外层的维护 Markdown，维护文档只保留在工作区。
- 删除增强版 Mod 文件夹内原模组自带的 `README.md`，避免非加载文件混入 Mod 本体。

### 修复：`FindEntities` 参数顺序导致崩溃
- 问题：
  - 游戏报错：`bad argument #2 to 'FindEntities' (number expected, got table)`。
  - 位置：`modmain.lua` 的 `GetSurroundingContainers`。
- 涉及文件：
  - `base_projection_enhanced/modmain.lua`
  - `verify_base_projection_enhanced.ps1`
- 代码改动：
  - 将 `TheSim:FindEntities(inst.Transform:GetWorldPosition(), range, ...)` 改为先展开坐标。
  - 新写法：
    ```lua
    local x, y, z = inst.Transform:GetWorldPosition()
    TheSim:FindEntities(x, y, z, GLOBAL.BSPJ.DATA.AUTO_BUILD_RANGE, ...)
    ```
  - 验证脚本增加危险调用形态检查，避免再次出现 `FindEntities(GetWorldPosition(), ...)` 类问题。
  - 修正监听服场景下 `container_replica` 只走客户端分支、没有服务端箱子缓存更新的问题。
- 验证：
  - `verify_base_projection_enhanced.ps1: OK`
  - 交付目录检查：`delivered mod check: OK`
- 交付：
  - 已同步到 `E:\SteamLibrary\steamapps\common\Don't Starve Together\mods\base_projection_enhanced`。

### 修复：`modmain.lua` 多余 `end` 导致加载失败
- 问题：
  - 游戏报错：`<eof> expected near 'end'`。
  - 位置：`modmain.lua` 约 676-678 行。
- 涉及文件：
  - `base_projection_enhanced/modmain.lua`
- 代码改动：
  - 删除 `oldGetWorldPosition` 后面多出的 3 个孤立 `end`。
  - 修复后 `modmain.lua` 约 674 行直接进入 `GeoUtil` 和 `Image` 的客户端逻辑。
- 验证：
  - `verify_base_projection_enhanced.ps1: OK`
  - 人工确认交付目录中约 670-682 行不再有多余 `end`。
- 交付：
  - 已同步到 `E:\SteamLibrary\steamapps\common\Don't Starve Together\mods\base_projection_enhanced`。

### 新增：基地投影增强版初版
- 目标：
  - 基于 Workshop 模组 `2928652892` 复制独立本地增强版。
  - 保持原 Workshop 目录不变。
  - 新增投影阶段“一键施工”能力。
- 涉及文件：
  - `base_projection_enhanced/modinfo.lua`
  - `base_projection_enhanced/modmain.lua`
  - `base_projection_enhanced/scripts/utils/auto_construction.lua`
  - `base_projection_enhanced/scripts/widgets/BSPJPanel.lua`
  - `base_projection_enhanced/scripts/prefabs/base_projection.lua`
  - `base_projection_enhanced/languages/Chinese.lua`
  - `base_projection_enhanced/languages/English.lua`
  - `verify_base_projection_enhanced.ps1`
- 代码改动：
  - 新增 `scripts/utils/auto_construction.lua`，负责识别投影项、检查材料、执行服务端施工。
  - `modinfo.lua` 改为服务端参与模组：
    - `client_only_mod = false`
    - `all_clients_require_mod = true`
  - `modmain.lua` 新增：
    - `ADMIN_FREE_BUILD`
    - `AUTO_BUILD_RANGE`
    - `AUTO_BUILD_PROGRESS`
    - `BSPJ_CONSTRUCT` Mod RPC
    - `GLOBAL.BSPJStartAutoConstruction()`
    - 附近箱子材料统计与扣料逻辑
  - `BSPJPanel.lua` 新增：
    - `管理员直放` 开关
    - `一键施工` 按钮
  - `base_projection.lua` 在切换投影记录时清理旧施工断点。
  - 中英文语言文件新增按钮和施工提示文案。
- 验证：
  - `verify_base_projection_enhanced.ps1: OK`
  - 由于本机没有可用 `lua` / `luac`，未能执行 Lua 编译级检查。
- 交付：
  - 已同步到 `E:\SteamLibrary\steamapps\common\Don't Starve Together\mods\base_projection_enhanced`。
