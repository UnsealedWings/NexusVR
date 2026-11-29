param(
    [Parameter(Mandatory=$true)][string]$Base,
    [Parameter(Mandatory=$true)][string]$Instance,
    [Parameter(Mandatory=$true)][string]$Temp,
    [Parameter(Mandatory=$true)][string]$Version
)

$manifest = Get-Content (Join-Path $Temp 'manifest.json') -Raw | ConvertFrom-Json

$changed = @()
foreach ($f in $manifest.files) {
    $rel = $f.path
    $dst = Join-Path $Instance $rel
    if (-not (Test-Path $dst)) {
        $changed += $rel
    } else {
        $h = (Get-FileHash -Path $dst -Algorithm SHA1).Hash.ToLower()
        if ($h -ne $f.sha1) { $changed += $rel }
    }
}

Write-Host "Changed files: $($changed.Count)"

foreach ($c in $changed) {
    $url = "$Base/$($c.Replace('\','/'))"
    $out = Join-Path $Temp $c
    New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
    try {
        Invoke-WebRequest -Uri $url -OutFile $out -UseBasicParsing
    } catch {
        Write-Host "  FAILED: $c"
    }
}

foreach ($c in $changed) {
    $src = Join-Path $Temp $c
    $dst = Join-Path $Instance $c
    if (Test-Path $src) { Copy-Item -Force $src $dst }
}

# Remove stale mods: JARs in mods/ that are no longer in the manifest.
$manifestMods = @($manifest.files | Where-Object { $_.path -like 'mods/*' } | ForEach-Object { $_.path })
$modDir = Join-Path $Instance 'mods'
if (Test-Path $modDir) {
    foreach ($f in Get-ChildItem $modDir -Filter '*.jar') {
        if ($manifestMods -notcontains ('mods/' + $f.Name)) {
            Remove-Item $f.FullName -Force
            Write-Host "  Removed stale mod: $($f.Name)"
        }
    }
}

$Version | Set-Content (Join-Path $Instance 'NexusVR-version.txt') -NoNewline
Write-Host "Done. Version $Version"
