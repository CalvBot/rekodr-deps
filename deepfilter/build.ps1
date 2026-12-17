# Builds the DeepFilterNet bundle <Tag>.zip in -Out: rekodr_df.dll (DeepFilterNet 3 with its default model built
# in, behind the C interface in src\lib.rs), the licences of DeepFilterNet and of every crate built in (licences\),
# crates.txt (each crate's name, version and licence) and source\ (this script, Cargo.toml and src\lib.rs). Prints
# the zip's sha256. Needs git and Rust (cargo, the x86_64-pc-windows-msvc target).
#   build.ps1 -Tag deepfilter-v0.5.6-r1 [-Work <folder>] [-Out dist]
param([Parameter(Mandatory)][string]$Tag, [string]$Work = (Join-Path $env:TEMP "rekodr-deepfilter"),
      [string]$Out = "dist")
$ErrorActionPreference = 'Stop'
# DeepFilterNet's release and its commit
$DfVersion = 'v0.5.6'
$DfCommit = '978576aa8400552a4ce9730838c635aa30db5e61'

if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
$src = Join-Path $Work 'DeepFilterNet'
$crate = Join-Path $Work 'crate'
$pack = Join-Path $Work 'pack'
New-Item -ItemType Directory -Force (Join-Path $crate 'src'), (Join-Path $pack 'bin'), (Join-Path $pack 'licences'),
    (Join-Path $pack 'source\src') | Out-Null
git clone --quiet --depth 1 --branch $DfVersion https://github.com/Rikorose/DeepFilterNet $src
if ($LASTEXITCODE) { throw "git clone failed" }
$have = git -C $src rev-parse HEAD
if ($have -ne $DfCommit) { throw "DeepFilterNet $DfVersion is $have, not $DfCommit" }

(Get-Content (Join-Path $PSScriptRoot 'Cargo.toml') -Raw) -replace 'DF_SRC', ($src -replace '\\', '/') |
    Set-Content (Join-Path $crate 'Cargo.toml')
Copy-Item (Join-Path $PSScriptRoot 'src\lib.rs') (Join-Path $crate 'src')
# DeepFilterNet's lock file keeps its own dependency versions
Copy-Item (Join-Path $src 'Cargo.lock') (Join-Path $crate 'Cargo.lock')
Push-Location $crate
try {
    # time before 0.3.35 doesn't build with Rust 1.80 and later
    cargo update -p time
    if ($LASTEXITCODE) { throw "cargo update failed" }
    $env:RUSTFLAGS = '-C target-feature=+crt-static'
    cargo build --release --target x86_64-pc-windows-msvc
    if ($LASTEXITCODE) { throw "cargo build failed" }
    Copy-Item 'target\x86_64-pc-windows-msvc\release\rekodr_df.dll' (Join-Path $pack 'bin')
    $meta = cargo metadata --format-version 1 --locked --filter-platform x86_64-pc-windows-msvc |
        ConvertFrom-Json -AsHashtable
} finally { Pop-Location }

# The crates the DLL is built from (the resolved graph's normal dependencies), their licences and licence files. An
# MIT crate that ships no licence file gets the MIT text with its authors; any other crate without one stops the build.
$mit = @'
MIT License

Copyright (c) {0}

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
'@
$byId = @{}
foreach ($p in $meta.packages) { $byId[$p.id] = $p }
$nodes = @{}
foreach ($n in $meta.resolve.nodes) { $nodes[$n.id] = $n }
$used = @{}
$todo = [Collections.Generic.Queue[string]]::new()
$todo.Enqueue($meta.resolve.root)
while ($todo.Count) {
    $id = $todo.Dequeue()
    if ($used[$id]) { continue }
    $used[$id] = $true
    foreach ($d in $nodes[$id].deps) {
        if (@($d.dep_kinds | Where-Object { -not $_.kind }).Count) { $todo.Enqueue($d.pkg) }
    }
}
$lines = @()
foreach ($id in $used.Keys) {
    $p = $byId[$id]
    if ($p.name -eq 'rekodr_df') { continue }
    $lines += "{0} {1}: {2}" -f $p.name, $p.version, $p.license
    $files = @(Get-ChildItem (Split-Path $p.manifest_path) -File |
        Where-Object { $_.Name -match '^(LICEN[CS]E|COPYING|NOTICE)' })
    foreach ($f in $files) { Copy-Item $f.FullName (Join-Path $pack "licences\$($p.name)-$($f.Name)") }
    if ($files.Count) { continue }
    if ($p.license -notmatch '\bMIT\b') { throw "$($p.name) $($p.version) ($($p.license)) ships no licence file" }
    $who = (@($p.authors) | ForEach-Object { $_ -replace '\s*<[^>]*>', '' }) -join ', '
    if (-not $who) { $who = "the $($p.name) authors" }
    $mit -f $who | Set-Content (Join-Path $pack "licences\$($p.name)-LICENSE-MIT")
}
$lines | Sort-Object | Set-Content (Join-Path $pack 'crates.txt')
foreach ($f in 'LICENSE', 'LICENSE-MIT', 'LICENSE-APACHE') {
    $l = Join-Path $src $f
    if (Test-Path $l) { Copy-Item $l (Join-Path $pack "licences\DeepFilterNet-$f") }
}
Copy-Item $PSCommandPath, (Join-Path $PSScriptRoot 'Cargo.toml') (Join-Path $pack 'source')
Copy-Item (Join-Path $PSScriptRoot 'src\lib.rs') (Join-Path $pack 'source\src')
"$Tag`r`nDeepFilterNet $DfVersion ($DfCommit), model DeepFilterNet3`r`n" |
    Set-Content -NoNewline (Join-Path $pack 'BUILD.txt')

New-Item -ItemType Directory -Force $Out | Out-Null
$zip = Join-Path (Resolve-Path $Out) "$Tag.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $pack '*') -DestinationPath $zip
Remove-Item -Recurse -Force $Work
"{0}  {1}" -f (Get-FileHash -Algorithm SHA256 $zip).Hash.ToLower(), (Split-Path $zip -Leaf)
