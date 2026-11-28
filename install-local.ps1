# Install jsdraw as a local Typst package, usable as  #import "@local/jsdraw:<version>": *
#
#   powershell -ExecutionPolicy Bypass -File install-local.ps1
#   powershell -ExecutionPolicy Bypass -File install-local.ps1 -PackagePath D:\my-typst-packages
#
# Default destination: %APPDATA%\typst\packages\local\jsdraw\<version>  (Typst's local package directory
# on Windows; on Linux it is ~/.local/share/typst/packages/local, on macOS ~/Library/Application Support/typst/packages/local).
# With -PackagePath, compile with  typst compile --package-path <PackagePath> ...
param(
  [string]$PackagePath = (Join-Path $env:APPDATA "typst\packages")
)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$toml = Get-Content (Join-Path $root "typst.toml") -Raw
$version = [regex]::Match($toml, 'version\s*=\s*"([^"]+)"').Groups[1].Value
$dest = Join-Path $PackagePath "local\jsdraw\$version"

# Copy into a staging folder first, then swap it in with two renames: an editor that compiles while
# the script runs (e.g. a live preview) never sees a missing or half-copied package.
$stage = "$dest.new"
$old = "$dest.old"
foreach ($p in @($stage, $old)) { if (Test-Path $p) { Remove-Item -Recurse -Force -Confirm:$false $p } }
New-Item -ItemType Directory -Force $stage | Out-Null

# Only what the package needs at compile time (+ docs and licenses).
$items = @("typst.toml", "lib.typ", "src", "js", "plugin", "LICENSE", "LICENSES", "README.md", "AI_GUIDE.md")
foreach ($it in $items) {
  $src = Join-Path $root $it
  if (Test-Path $src) { Copy-Item -Recurse -Force $src $stage }
}
if (Test-Path $dest) { Rename-Item $dest $old }
Rename-Item $stage $dest
if (Test-Path $old) { Remove-Item -Recurse -Force -Confirm:$false $old }
Write-Host "jsdraw $version installed in $dest"
Write-Host "Use it with:  #import `"@local/jsdraw:$version`": jsdraw, jsdraw-show"
