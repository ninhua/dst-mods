$ErrorActionPreference = "Stop"

$root = Join-Path $PSScriptRoot "base_projection_enhanced"
$auto = Get-Content -Raw -Encoding UTF8 "$root\scripts\utils\auto_construction.lua"
$modmain = Get-Content -Raw -Encoding UTF8 "$root\modmain.lua"
$panel = Get-Content -Raw -Encoding UTF8 "$root\scripts\widgets\BSPJPanel.lua"
$zh = Get-Content -Raw -Encoding UTF8 "$root\languages\Chinese.lua"
$en = Get-Content -Raw -Encoding UTF8 "$root\languages\English.lua"

$checks = @(
    @{ Text = $auto; Pattern = 'GetMissingForRecipeReplica'; Name = 'recipe missing material calculator' },
    @{ Text = $auto; Pattern = 'AutoConstruction\.FormatMissingDetails'; Name = 'missing detail formatter' },
    @{ Text = $auto; Pattern = 'return false,\s*action,\s*missing'; Name = 'CanClientConstruct returns missing details' },
    @{ Text = $panel; Pattern = 'GetAutoConstructMaterialSummary'; Name = 'panel material summary calculator' },
    @{ Text = $panel; Pattern = 'UpdateMaterialSummary'; Name = 'panel material summary updater' },
    @{ Text = $panel; Pattern = 'MATERIAL_SUMMARY'; Name = 'panel material summary localized text' },
    @{ Text = $modmain; Pattern = 'MESSAGE_CONSTRUCT_MISSING_DETAIL'; Name = 'modmain uses missing detail message' },
    @{ Text = $zh; Pattern = 'MESSAGE_CONSTRUCT_MISSING_DETAIL'; Name = 'Chinese missing detail string' },
    @{ Text = $en; Pattern = 'MESSAGE_CONSTRUCT_MISSING_DETAIL'; Name = 'English missing detail string' }
)

foreach ($check in $checks) {
    if ($check.Text -notmatch $check.Pattern) {
        throw "Missing expected implementation: $($check.Name)"
    }
}

Write-Output "verify_missing_material_details.ps1: OK"
