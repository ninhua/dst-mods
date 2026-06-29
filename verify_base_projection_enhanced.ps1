$ErrorActionPreference = "Stop"

$root = Join-Path $PSScriptRoot "base_projection_enhanced"
$files = @(
    "$root\modinfo.lua",
    "$root\modmain.lua",
    "$root\scripts\utils\auto_construction.lua",
    "$root\scripts\widgets\BSPJPanel.lua",
    "$root\languages\Chinese.lua",
    "$root\languages\English.lua"
)

foreach ($file in $files) {
    if (-not (Test-Path -LiteralPath $file)) {
        throw "Missing required file: $file"
    }
}

$modmain = Get-Content -Raw -Encoding UTF8 "$root\modmain.lua"
$panel = Get-Content -Raw -Encoding UTF8 "$root\scripts\widgets\BSPJPanel.lua"
$zh = Get-Content -Raw -Encoding UTF8 "$root\languages\Chinese.lua"
$en = Get-Content -Raw -Encoding UTF8 "$root\languages\English.lua"
$modinfo = Get-Content -Raw -Encoding UTF8 "$root\modinfo.lua"

$requiredPatterns = @(
    @{ Text = $modmain; Pattern = 'AddModRPCHandler\(MOD_RPC_NAMESPACE,\s*"BSPJ_CONSTRUCT"'; Name = 'construct RPC' },
    @{ Text = $modmain; Pattern = 'GLOBAL\.BSPJStartAutoConstruction'; Name = 'auto construction entry' },
    @{ Text = $modmain; Pattern = 'GLOBAL\.BSPJConstructSingleAnchor'; Name = 'single anchor construction entry' },
    @{ Text = $modmain; Pattern = 'BSPJ_ROLLBACK_CONSTRUCT'; Name = 'rollback construction RPC' },
    @{ Text = $modmain; Pattern = 'ADMIN_FREE_BUILD'; Name = 'admin free build data' },
    @{ Text = $modmain; Pattern = 'AUTO_BUILD_PROGRESS'; Name = 'progress persistence' },
    @{ Text = $panel; Pattern = 'BUTTON_TEXT_AUTO_CONSTRUCT'; Name = 'panel auto construct button' },
    @{ Text = $panel; Pattern = 'BUTTON_TEXT_ROLLBACK_CONSTRUCT'; Name = 'panel rollback button' },
    @{ Text = $panel; Pattern = 'BUTTON_TEXT_ADMIN_FREE_BUILD'; Name = 'panel admin toggle' },
    @{ Text = $zh; Pattern = 'MESSAGE_CONSTRUCT_DONE'; Name = 'Chinese construction strings' },
    @{ Text = $zh; Pattern = 'MESSAGE_ROLLBACK_DONE'; Name = 'Chinese rollback strings' },
    @{ Text = $en; Pattern = 'MESSAGE_CONSTRUCT_DONE'; Name = 'English construction strings' },
    @{ Text = $en; Pattern = 'MESSAGE_ROLLBACK_DONE'; Name = 'English rollback strings' },
    @{ Text = $modinfo; Pattern = 'client_only_mod = false'; Name = 'server-enabled modinfo' },
    @{ Text = $modinfo; Pattern = 'all_clients_require_mod = true'; Name = 'all-clients modinfo' }
)

foreach ($check in $requiredPatterns) {
    if ($check.Text -notmatch $check.Pattern) {
        throw "Missing expected change: $($check.Name)"
    }
}

$badPatterns = @(
    @{ Text = $modmain; Pattern = 'FindEntities\s*\(\s*[^,\r\n]+\.Transform:GetWorldPosition\(\)\s*,'; Name = 'expanded Transform:GetWorldPosition in FindEntities' },
    @{ Text = $modmain; Pattern = 'TheSim:FindEntities\s*\(\s*[^,\r\n]+:GetWorldPosition\(\)\s*,'; Name = 'expanded GetWorldPosition in FindEntities' }
)

foreach ($check in $badPatterns) {
    if ($check.Text -match $check.Pattern) {
        throw "Dangerous Lua call shape found: $($check.Name)"
    }
}

Write-Output "verify_base_projection_enhanced.ps1: OK"
