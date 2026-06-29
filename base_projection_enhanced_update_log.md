# Base Projection Enhanced 更新日志

> 本文档是增强版模组唯一的维护日志，记录每次更新、涉及文件、代码改动、验证和交付状态。维护文档只放工作区，不放游戏 `mods` 目录，避免和游戏加载内容混在一起。

## 2026-06-30

### 新增：投影点材料状态、单点施工、撤回施工
- 目标：
  - 材料概览按单项材料独立染色，够材料显示绿色，不够显示红色。
  - 投影物本身也按当前可施工状态染色，当前材料够施工的投影为绿色，不够为红色。
  - 点击单个投影物即可只施工这一项，材料不够时只提示，不影响其他投影点。
  - 一键施工按顺序提示的施工顺序依次施工，材料不足时保留断点并停止。
  - 管理员直放模式下，施工前自动清理目标位置附近阻碍。
  - 新增撤回施工，施工完成或中断后都可按本轮历史倒序拆除并返还普通模式消耗的材料。
- 涉及文件：
  - `base_projection_enhanced/modmain.lua`
  - `base_projection_enhanced/scripts/utils/auto_construction.lua`
  - `base_projection_enhanced/scripts/prefabs/base_projection.lua`
  - `base_projection_enhanced/scripts/widgets/BSPJPanel.lua`
  - `base_projection_enhanced/languages/Chinese.lua`
  - `base_projection_enhanced/languages/English.lua`
  - `verify_base_projection_enhanced.ps1`
  - `verify_missing_material_details.ps1`
- 代码改动：
  - `base_anchor` 新增 `SetConstructionAvailable(available)`，同步控制锚点和代理投影颜色。
  - `BSPJPlayPanel` 的材料概览改为多个文本片段，每项材料按 `have/need` 独立设置红绿颜色。
  - `AutoConstruction.GetRequiredMaterialsForItem(record_item)` 支持按单个投影项计算材料需求。
  - `BSPJRefreshProjectionAvailability()` 根据当前材料数量和施工顺序，逐个判断投影点是否可施工。
  - `BSPJConstructSingleAnchor(anchor)` 支持点击单个投影点施工。
  - `GetOrderedRecordAnchors()` 在开启顺序提示时优先按 `record_spacing` 从大到小施工，再按录入序号兜底。
  - 管理员直放的 `DirectSpawnRecordItem()` 会先清理目标附近可移除阻碍，再生成目标实体。
  - 服务端新增施工历史：
    - `ClearConstructionHistory(player)`
    - `RollbackConstruction(player)`
  - 新增 RPC：
    - `BSPJ_CLEAR_CONSTRUCT_HISTORY`
    - `BSPJ_ROLLBACK_CONSTRUCT`
  - 投影面板新增 `撤回施工` 按钮。
- 验证：
  - `verify_base_projection_enhanced.ps1: OK`
  - `verify_missing_material_details.ps1: OK`
- Git：
  - 本次修改会提交并推送到 `ninhua/dst-mods`。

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
