# Sincroniza el SQL canónico de docs/specs/sql hacia supabase/migrations.
# Uso (desde la raíz del proyecto):
#   .\supabase\sync-migrations.ps1
#
# La fuente de verdad es docs/specs/sql. No edites supabase/migrations a mano:
# vuelve a ejecutar este script después de cambiar el SQL canónico.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'docs\specs\sql'
$target = Join-Path $PSScriptRoot 'migrations'

$map = [ordered]@{
  '0001_extensions_enums.sql'          = '20261106000001_extensions_enums.sql'
  '0002_tables.sql'                    = '20261106000002_tables.sql'
  '0003_functions_triggers_views.sql'  = '20261106000003_functions_triggers_views.sql'
  '0004_rls.sql'                       = '20261106000004_rls.sql'
  '0005_rpcs_core.sql'                 = '20261106000005_rpcs_core.sql'
  '0006_rpcs_admin.sql'                = '20261106000006_rpcs_admin.sql'
  '0007_seed.sql'                      = '20261106000007_seed.sql'
  '0008_get_my_profile.sql'            = '20261106000008_get_my_profile.sql'
  '0009_fix_exercises_returning.sql'    = '20261120000009_fix_exercises_returning.sql'
  '0010_redesign_core.sql'              = '20261128000010_redesign_core.sql'
  '0011_progress.sql'                   = '20261129000011_progress.sql'
  '0012_popular_exercises.sql'          = '20261202000012_popular_exercises.sql'
}

if (-not (Test-Path $source)) {
  throw "No existe la carpeta canónica: $source"
}

New-Item -ItemType Directory -Force -Path $target | Out-Null

foreach ($src in $map.Keys) {
  $srcPath = Join-Path $source $src
  if (-not (Test-Path $srcPath)) {
    throw "Falta el archivo canónico: $srcPath"
  }
  $dstPath = Join-Path $target $map[$src]
  Copy-Item -LiteralPath $srcPath -Destination $dstPath -Force
  Write-Host "Copiado: $src -> $(Split-Path -Leaf $dstPath)"
}

Write-Host "`nMigraciones sincronizadas en $target" -ForegroundColor Green
