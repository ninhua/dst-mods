local DEPLOY_DICT = require("utils/deploys")
local SPACING_DICT = require("utils/spacing")

local AutoConstruction = {}
local CONSTRUCTION_HISTORY = setmetatable({}, { __mode = "k" })

local TARGET_TO_ITEM = {}
for item_prefab, target_prefab in pairs(DEPLOY_DICT) do
    if item_prefab ~= "bspj_cmd" then
        TARGET_TO_ITEM[target_prefab] = item_prefab
    end
end

local function IsRecipeBuildable(recipe)
    return recipe ~= nil and recipe.name ~= nil and recipe.placer ~= nil
end

local function CountStack(inst)
    if inst == nil then
        return 0
    end
    if inst.components ~= nil and inst.components.stackable ~= nil then
        return inst.components.stackable:StackSize() or 1
    end
    if inst.replica ~= nil and inst.replica.stackable ~= nil then
        return inst.replica.stackable:StackSize() or 1
    end
    return 1
end

local function GetNearbyContainers(inst, range)
    if inst == nil or inst.Transform == nil then
        return {}
    end

    local x, y, z = inst.Transform:GetWorldPosition()
    local found = TheSim:FindEntities(x, y, z, range, { "_container" }, { "NOBLOCK", "player", "FX" })
    local containers = {}

    for _, entity in ipairs(found) do
        if entity:IsValid() and entity.entity:IsVisible() then
            if entity.components ~= nil and entity.components.container ~= nil then
                table.insert(containers, entity)
            elseif entity.replica ~= nil and entity.replica.container ~= nil then
                table.insert(containers, entity)
            end
        end
    end

    return containers
end

local function GetRecipe(prefab)
    return AllRecipes ~= nil and AllRecipes[prefab] or nil
end

local function CountInContainerReplica(container, prefab)
    if container == nil then
        return 0
    end
    local has, count = container:Has(prefab, 9999, true)
    return has and count or count or 0
end

local function CountPrefabReplica(player, prefab, range)
    if player == nil or player.replica == nil or player.replica.inventory == nil then
        return 0
    end

    local _, count = player.replica.inventory:Has(prefab, 9999, true)
    return count or 0
end

local function CountPrefabServer(player, prefab, range)
    local total = 0
    if player == nil or player.components == nil or player.components.inventory == nil then
        return total
    end

    local inventory = player.components.inventory
    for _, item in pairs(inventory.itemslots) do
        if item ~= nil and item.prefab == prefab then
            total = total + CountStack(item)
        end
    end

    local overflow = inventory:GetOverflowContainer()
    if overflow ~= nil and overflow.slots ~= nil then
        for _, item in pairs(overflow.slots) do
            if item ~= nil and item.prefab == prefab then
                total = total + CountStack(item)
            end
        end
    end

    for _, chest in ipairs(GetNearbyContainers(player, range)) do
        local container = chest.components ~= nil and chest.components.container or nil
        if container ~= nil and container ~= overflow and not container.excludefromcrafting and not container.readonlycontainer then
            for _, item in pairs(container.slots) do
                if item ~= nil and item.prefab == prefab then
                    total = total + CountStack(item)
                end
            end
        end
    end

    return total
end

local function RemoveFromStack(item, amount)
    if item == nil then
        return nil
    end

    if item.components ~= nil and item.components.stackable ~= nil then
        local size = item.components.stackable:StackSize() or 1
        if size > amount then
            return item.components.stackable:Get(amount)
        end
    end

    local owner = item.components ~= nil and item.components.inventoryitem ~= nil and item.components.inventoryitem:GetGrandOwner() or nil
    if owner ~= nil and owner.components ~= nil then
        if owner.components.inventory ~= nil then
            return owner.components.inventory:RemoveItem(item, false)
        elseif owner.components.container ~= nil then
            return owner.components.container:RemoveItem(item, false)
        end
    end

    return item
end

local function RemoveOnePrefabServer(player, prefab, range)
    if player == nil or player.components == nil or player.components.inventory == nil then
        return nil
    end

    local inventory = player.components.inventory
    for _, item in pairs(inventory.itemslots) do
        if item ~= nil and item.prefab == prefab then
            return RemoveFromStack(item, 1)
        end
    end

    local overflow = inventory:GetOverflowContainer()
    if overflow ~= nil and overflow.slots ~= nil then
        for _, item in pairs(overflow.slots) do
            if item ~= nil and item.prefab == prefab then
                return RemoveFromStack(item, 1)
            end
        end
    end

    for _, chest in ipairs(GetNearbyContainers(player, range)) do
        local container = chest.components ~= nil and chest.components.container or nil
        if container ~= nil and container ~= overflow and not container.excludefromcrafting and not container.readonlycontainer then
            for _, item in pairs(container.slots) do
                if item ~= nil and item.prefab == prefab then
                    return RemoveFromStack(item, 1)
                end
            end
        end
    end

    return nil
end

local function CanAffordRecipeReplica(player, recipe_name)
    local recipe = GetRecipe(recipe_name)
    local inventory = player ~= nil and player.replica ~= nil and player.replica.inventory or nil
    if recipe == nil or inventory == nil then
        return false
    end

    for _, ingredient in pairs(recipe.ingredients or {}) do
        local enough = inventory:Has(ingredient.type, ingredient.amount, true)
        if not enough then
            return false
        end
    end

    return true
end

local function GetDisplayName(prefab)
    return STRINGS.NAMES[prefab:upper()] or prefab
end

local function AddRequiredMaterial(required, prefab, amount)
    if prefab == nil or amount == nil or amount <= 0 then
        return
    end
    if required[prefab] == nil then
        required[prefab] = {
            prefab = prefab,
            name = GetDisplayName(prefab),
            need = 0,
        }
    end
    required[prefab].need = required[prefab].need + amount
end

local function GetMissingForRecipeReplica(player, recipe_name, range)
    local recipe = GetRecipe(recipe_name)
    if recipe == nil then
        return { { prefab = recipe_name, name = GetDisplayName(recipe_name), need = 1, have = 0 } }
    end

    local missing = {}
    for _, ingredient in pairs(recipe.ingredients or {}) do
        local need = ingredient.amount or 0
        local have = CountPrefabReplica(player, ingredient.type, range)
        if have < need then
            table.insert(missing, {
                prefab = ingredient.type,
                name = GetDisplayName(ingredient.type),
                need = need,
                have = have,
            })
        end
    end
    return missing
end

local function GetMissingForDeployItemReplica(player, item_prefab, range)
    local have = CountPrefabReplica(player, item_prefab, range)
    if have >= 1 then
        return {}
    end
    return { {
        prefab = item_prefab,
        name = GetDisplayName(item_prefab),
        need = 1,
        have = have,
    } }
end

function AutoConstruction.GetActionForRecordItem(record_item)
    if record_item == nil or record_item.prefab == nil then
        return { kind = "unsupported", reason = "invalid" }
    end

    local build_recipe = GetRecipe(record_item.prefab)
    if IsRecipeBuildable(build_recipe) then
        return { kind = "build_recipe", recipe_name = build_recipe.name, target_prefab = record_item.prefab }
    end

    local item_prefab = TARGET_TO_ITEM[record_item.prefab]
    if item_prefab ~= nil then
        local item_recipe = GetRecipe(item_prefab)
        if IsRecipeBuildable(item_recipe) then
            return {
                kind = "build_recipe",
                recipe_name = item_recipe.name,
                item_prefab = item_prefab,
                target_prefab = record_item.prefab,
            }
        end

        return { kind = "deploy_item", item_prefab = item_prefab, target_prefab = record_item.prefab }
    end

    return { kind = "unsupported", reason = "unsupported" }
end

function AutoConstruction.CanClientConstruct(player, record_item, range)
    local action = AutoConstruction.GetActionForRecordItem(record_item)
    if action.kind == "build_recipe" then
        local missing = GetMissingForRecipeReplica(player, action.recipe_name, range)
        if #missing > 0 then
            return false, action, missing
        end
        return true, action, missing
    end
    if action.kind == "deploy_item" then
        local missing = GetMissingForDeployItemReplica(player, action.item_prefab, range)
        if #missing > 0 then
            return false, action, missing
        end
        return true, action, missing
    end
    return false, action
end

function AutoConstruction.FormatMissingDetails(missing)
    if missing == nil or #missing == 0 then
        return ""
    end

    local parts = {}
    for _, item in ipairs(missing) do
        table.insert(parts, string.format("%s %s/%s", item.name or item.prefab, tostring(item.have or 0), tostring(item.need or 0)))
    end
    return table.concat(parts, STRINGS.BSPJ.TITLE_TEXT_COMMA or ", ")
end

function AutoConstruction.GetRequiredMaterialsForRecord(record)
    local required = {}
    if record == nil or record.data == nil then
        return {}
    end

    for _, record_item in ipairs(record.data) do
        local action = AutoConstruction.GetActionForRecordItem(record_item)
        if action.kind == "build_recipe" then
            local recipe = GetRecipe(action.recipe_name)
            for _, ingredient in pairs(recipe and recipe.ingredients or {}) do
                AddRequiredMaterial(required, ingredient.type, ingredient.amount or 0)
            end
        elseif action.kind == "deploy_item" then
            AddRequiredMaterial(required, action.item_prefab, 1)
        else
            AddRequiredMaterial(required, record_item.prefab, 1)
        end
    end

    local materials = {}
    for _, material in pairs(required) do
        table.insert(materials, material)
    end
    table.sort(materials, function(a, b)
        return a.name < b.name
    end)
    return materials
end

function AutoConstruction.GetRequiredMaterialsForItem(record_item)
    local required = {}
    local action = AutoConstruction.GetActionForRecordItem(record_item)
    if action.kind == "build_recipe" then
        local recipe = GetRecipe(action.recipe_name)
        for _, ingredient in pairs(recipe and recipe.ingredients or {}) do
            AddRequiredMaterial(required, ingredient.type, ingredient.amount or 0)
        end
    elseif action.kind == "deploy_item" then
        AddRequiredMaterial(required, action.item_prefab, 1)
    else
        return nil, action
    end

    local materials = {}
    for _, material in pairs(required) do
        table.insert(materials, material)
    end
    return materials, action
end

function AutoConstruction.GetMaterialSummary(player, record, range)
    local materials = AutoConstruction.GetRequiredMaterialsForRecord(record)
    for _, material in ipairs(materials) do
        material.have = CountPrefabReplica(player, material.prefab, range)
        material.missing = math.max((material.need or 0) - (material.have or 0), 0)
    end
    return materials
end

function AutoConstruction.FormatMaterialSummary(materials, max_items)
    if materials == nil or #materials == 0 then
        return STRINGS.BSPJ.MATERIAL_SUMMARY_EMPTY
    end

    max_items = max_items or 6
    local parts = {}
    for idx, material in ipairs(materials) do
        if idx > max_items then
            table.insert(parts, string.format(STRINGS.BSPJ.MATERIAL_SUMMARY_MORE, #materials - max_items))
            break
        end
        table.insert(parts, string.format("%s %s/%s", material.name or material.prefab, tostring(material.have or 0), tostring(material.need or 0)))
    end
    return table.concat(parts, STRINGS.BSPJ.TITLE_TEXT_COMMA or ", ")
end

function AutoConstruction.HasMissingMaterials(materials)
    for _, material in ipairs(materials or {}) do
        if (material.missing or 0) > 0 then
            return true
        end
    end
    return false
end

function AutoConstruction.GetReasonTextKey(action)
    if action == nil or action.kind == "unsupported" then
        return "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end
    if action.kind == "deploy_item" then
        return "MESSAGE_CONSTRUCT_ITEM_LACK"
    end
    return "MESSAGE_CONSTRUCT_MATERIAL_LACK"
end

local function IsAdminPlayer(player)
    return player ~= nil and player.Network ~= nil and player.Network:IsServerAdmin()
end

local function GetHistory(player)
    if CONSTRUCTION_HISTORY[player] == nil then
        CONSTRUCTION_HISTORY[player] = {}
    end
    return CONSTRUCTION_HISTORY[player]
end

local function GivePrefabToPlayer(player, prefab, amount)
    if player == nil or player.components == nil or player.components.inventory == nil then
        return
    end

    for _ = 1, amount or 1 do
        local item = SpawnPrefab(prefab)
        if item ~= nil and not player.components.inventory:GiveItem(item) then
            local x, y, z = player.Transform:GetWorldPosition()
            item.Transform:SetPosition(x, y, z)
        end
    end
end

local function RemoveConstructedEntity(entry)
    local clear_range = math.max((entry.spacing or 1) * 0.55, 0.75)
    for _, ent in ipairs(TheSim:FindEntities(entry.x, entry.y or 0, entry.z, clear_range, nil, { "player", "INLIMBO", "FX", "NOCLICK", "DECOR", "CLASSIFIED" })) do
        if ent ~= nil and ent:IsValid() and ent.prefab == entry.prefab then
            ent:Remove()
            return true
        end
    end
    return false
end

local function RefundMaterials(player, materials)
    for _, material in ipairs(materials or {}) do
        GivePrefabToPlayer(player, material.prefab, material.need or 0)
    end
end

local function RecordConstruction(player, record_item, x, y, z, admin_enabled)
    local materials = {}
    if not admin_enabled then
        materials = AutoConstruction.GetRequiredMaterialsForItem(record_item) or {}
    end
    table.insert(GetHistory(player), {
        prefab = record_item.prefab,
        x = x,
        y = y or 0,
        z = z,
        spacing = SPACING_DICT[record_item.prefab] or 1,
        materials = materials,
        admin_enabled = admin_enabled == true,
    })
end

local function DirectSpawnRecordItem(player, record_item, x, y, z, rotation)
    local spacing = SPACING_DICT[record_item.prefab] or 1
    local clear_range = math.max(spacing * 0.55, 0.75)
    for _, ent in ipairs(TheSim:FindEntities(x, y, z, clear_range, nil, { "player", "INLIMBO", "FX", "NOCLICK", "DECOR", "CLASSIFIED" })) do
        if ent ~= nil and ent:IsValid() and ent.Transform ~= nil and ent.persists ~= false then
            ent:Remove()
        end
    end

    local inst = SpawnPrefab(record_item.prefab)
    if inst == nil then
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    inst.Transform:SetPosition(x, y, z)
    if rotation ~= nil then
        inst.Transform:SetRotation(rotation)
    end
    return true
end

local function BuildRecipeAtPoint(player, recipe_name, x, y, z, rotation)
    if player == nil or player.components == nil or player.components.builder == nil then
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    local recipe = GetRecipe(recipe_name)
    if recipe == nil then
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    if not player.components.builder:CanBuild(recipe.name) then
        return false, "MESSAGE_CONSTRUCT_MATERIAL_LACK"
    end

    player.components.builder:MakeRecipeAtPoint(recipe, Vector3(x, y, z), rotation or 0, nil)
    return true
end

local function DeployItemAtPoint(player, item_prefab, x, y, z, rotation, range)
    if player == nil or player.components == nil or player.components.inventory == nil or player.components.playercontroller == nil then
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    local item = RemoveOnePrefabServer(player, item_prefab, range)
    if item == nil then
        return false, "MESSAGE_CONSTRUCT_ITEM_LACK"
    end

    player.components.inventory:SetActiveItem(item)
    local action = BufferedAction(player, nil, ACTIONS.DEPLOY, item, Vector3(x, y, z), nil, 1, nil, rotation or 0)
    player.components.combat:SetTarget(nil)
    player.components.playercontroller:DoAction(action)
    return true
end

function AutoConstruction.ServerConstruct(player, payload, range, admin_enabled)
    local record_item = payload ~= nil and payload.record_item or nil
    if player == nil or record_item == nil then
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    local x = payload.x
    local y = payload.y or 0
    local z = payload.z
    local rotation = payload.rotation or (record_item.rotation or 0)

    if admin_enabled then
        if not IsAdminPlayer(player) then
            return false, "MESSAGE_CONSTRUCT_ADMIN_ONLY"
        end
        local success, reason = DirectSpawnRecordItem(player, record_item, x, y, z, rotation)
        if success then
            RecordConstruction(player, record_item, x, y, z, true)
        end
        return success, reason
    end

    local action = AutoConstruction.GetActionForRecordItem(record_item)
    local success, reason
    if action.kind == "build_recipe" then
        success, reason = BuildRecipeAtPoint(player, action.recipe_name, x, y, z, rotation)
    elseif action.kind == "deploy_item" then
        success, reason = DeployItemAtPoint(player, action.item_prefab, x, y, z, rotation, range)
    else
        return false, "MESSAGE_CONSTRUCT_UNSUPPORTED"
    end

    if success then
        RecordConstruction(player, record_item, x, y, z, false)
    end
    return success, reason
end

function AutoConstruction.ClearConstructionHistory(player)
    CONSTRUCTION_HISTORY[player] = {}
end

function AutoConstruction.RollbackConstruction(player)
    local history = GetHistory(player)
    if #history == 0 then
        return false, "MESSAGE_ROLLBACK_EMPTY", 0
    end

    local rolled_back = 0
    for idx = #history, 1, -1 do
        local entry = history[idx]
        RemoveConstructedEntity(entry)
        if not entry.admin_enabled then
            RefundMaterials(player, entry.materials)
        end
        history[idx] = nil
        rolled_back = rolled_back + 1
    end

    return true, "MESSAGE_ROLLBACK_DONE", rolled_back
end

function AutoConstruction.CountPrefabServer(player, prefab, range)
    return CountPrefabServer(player, prefab, range)
end

return AutoConstruction
