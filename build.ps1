param([switch]$Test)
$ErrorActionPreference = 'Stop'
$revision = '011079bd18afcb4de4653a8fa8d372a8f54bab47'
$source = Join-Path $PSScriptRoot ('build\source-' + [guid]::NewGuid().ToString('N'))
$patch = Join-Path $PSScriptRoot 'localplus.patch'
$out = Join-Path $PSScriptRoot 'dist'
$null = New-Item -ItemType Directory -Force $out
git -c core.autocrlf=false clone --quiet --depth 1 --branch v0.4.2 https://github.com/nobodyttk/VIse-Manager.git $source
if ($LASTEXITCODE -ne 0) {throw 'Could not clone upstream'}
Push-Location $source
try {
    if ((git rev-parse HEAD) -ne $revision) {throw 'Unexpected upstream commit'}
    git -c core.autocrlf=false apply --check $patch
    if ($LASTEXITCODE -ne 0) {throw 'Patch check failed'}
    git -c core.autocrlf=false apply $patch
    if ($LASTEXITCODE -ne 0) {throw 'Patch failed'}
    $target = if ($env:CARGO_TARGET_DIR) { [IO.Path]::GetFullPath($env:CARGO_TARGET_DIR) } else { Join-Path $PSScriptRoot 'build\target' }
    if ($Test) {
        cargo test --release --locked --target-dir $target --config 'profile.release.lto=false' --config 'profile.release.opt-level=1' -- --test-threads=1
        if ($LASTEXITCODE -ne 0) {throw 'Tests failed'}
    }
    cargo build --release --locked --target-dir $target --config 'profile.release.lto=false' --config 'profile.release.opt-level=1'
    if ($LASTEXITCODE -ne 0) {throw 'Build failed'}
    $exe = Join-Path $out 'VIse Manager LocalPlus RU.exe'
    Copy-Item -LiteralPath (Join-Path $target 'release\VIse-Manager.exe') -Destination $exe
    Get-FileHash -LiteralPath $exe -Algorithm SHA256
} finally {
    Pop-Location
}
