#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$GameDir,
    [Parameter(Mandatory)][string]$Package,
    [string]$WorkshopDir
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$game = (Resolve-Path -LiteralPath $GameDir).Path
if (!$WorkshopDir) {
    $WorkshopDir = Join-Path $game '../../workshop/content/2868840'
}
$workshop = (Resolve-Path -LiteralPath $WorkshopDir).Path
$archive = (Resolve-Path -LiteralPath $Package).Path
$expected = (Get-Content -LiteralPath "$PSScriptRoot/docs/SHA256SUMS.txt" -TotalCount 1).Split(' ')[0]
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash -ne $expected) {
    throw 'Expected the unmodified AstraRegent-0.6.1.zip from the v0.6.1 release.'
}
foreach ($dll in @(
    "$game/data_sts2_windows_x86_64/sts2.dll",
    "$game/data_sts2_windows_x86_64/0Harmony.dll",
    "$game/data_sts2_windows_x86_64/GodotSharp.dll",
    "$workshop/3737335127/BaseLib/BaseLib.dll",
    "$workshop/3747602295/shared/STS2-RitsuLib.Settings.dll",
    "$workshop/3747602295/shared/STS2-RitsuLib.Shared.dll"
)) {
    if (!(Test-Path -LiteralPath $dll -PathType Leaf)) { throw "Missing build reference $dll" }
}

$modules = 'AstraRegent','AstraRegentCards','AstraRegentIcons','AstraRegentText'
$out = Join-Path $PSScriptRoot 'build'
$base = [IO.Directory]::CreateDirectory("$out/base").FullName
$zip = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    # The original DLL is only a source of binary artwork, rigs and recorded audio.
    $carrier = Join-Path $base 'resource-input.dll'
    [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry('mods/AstraRegent/AstraRegent.dll'), $carrier, $true)
    foreach ($id in $modules) {
        $dir = [IO.Directory]::CreateDirectory("$out/mods/$id").FullName
        $manifest = "$PSScriptRoot/manifests/$id.json"
        if ((Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json).id -cne $id) {
            throw "Unexpected module id in $manifest"
        }
        Copy-Item -LiteralPath $manifest -Destination "$dir/$id.json"
        # Use only the release artwork, sound and other packaged resources as inputs.
        [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("mods/$id/$id.pck"), "$base/$id.pck", $true)
        [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("mods/$id/mod_image.png"), "$dir/mod_image.png", $true)
    }
} finally {
    $zip.Dispose()
}

& dotnet run --project "$PSScriptRoot/tools/ResourceInput" -c Release --no-launch-profile -- $carrier "$PSScriptRoot/tools/embedded.sha256" "$base/embedded"
& node "$PSScriptRoot/tools/repack.mjs"
foreach ($id in $modules) {
    $project = "$PSScriptRoot/src/$id"
    & dotnet build "$project/$id.csproj" -c Release --nologo -v:q "-p:GameDir=$game" "-p:WorkshopDir=$workshop"
    Copy-Item -LiteralPath "$project/bin/Release/net9.0/$id.dll" -Destination "$out/mods/$id/$id.dll"
}
Write-Output "Built four modules in $out/mods"
