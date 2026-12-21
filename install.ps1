# =====================================================================
#  Aartiq — Windows installer (PowerShell)
#  Install (PowerShell 5.1+ / 7+):
#    Invoke-RestMethod "https://aartiq.ponsrischool.in/install.ps1" | Invoke-Expression
#  or from cmd.exe / a plain shell:
#    powershell -NoProfile -Command - < install.ps1
#  Repo:     https://github.com/Latestinssan/Aartiq
#  Palette:  cyan-400 #22D3EE → sky-400 #38BDF8 → blue-500 #3B82F6
# =====================================================================
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) } catch { }

$Repo    = 'Latestinssan/Aartiq'
$AppName = 'Aartiq'
$Api     = "https://api.github.com/repos/$Repo/releases/latest"
$Steps   = 5
$Step    = 0
$Tmp     = ''
$LatestTag = 'latest'
$ProcessorArch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
if ($ProcessorArch -match 'ARM64') { $ArchLabel = 'ARM64'; $ArchPattern = 'arm64|aarch64' }
else { $ArchLabel = 'x64'; $ArchPattern = 'x64|x86_64|amd64|intel' }

# ---------------------------------------------------------------- colours
$NoColor = $false
try { $NoColor = [bool][Console]::IsOutputRedirected } catch { $NoColor = $false }
if ($env:NO_COLOR) { $NoColor = $true }
# Simple, reliable colour map for Windows terminals
$Cyan = if ($NoColor) { '' } else { "`e[36m" }
$Blue = if ($NoColor) { '' } else { "`e[38;5;39m" }
$Green = if ($NoColor) { '' } else { "`e[32m" }
$Yellow = if ($NoColor) { '' } else { "`e[33m" }
$Red = if ($NoColor) { '' } else { "`e[31m" }
$Dim = if ($NoColor) { '' } else { "`e[2m" }
$Bold = if ($NoColor) { '' } else { "`e[1m" }
$Reset = if ($NoColor) { '' } else { "`e[0m" }

# ---------------------------------------------------------------- helpers
function Write-Step { $script:Step++; Write-Host "  ${Bold}${Blue}[$($script:Step)/$Steps]${Reset} ${Bold}$args${Reset}" }
function Write-Ok   { Write-Host "  ${Green}✓${Reset} $args" }
function Write-Info { Write-Host "  ${Dim}·${Reset} $args" }
function Write-Warn { Write-Host "  ${Yellow}!${Reset} $args" }
function Die {
  Write-Host "  ${Red}✗${Reset} $args" -ForegroundColor Red
  if ($script:Tmp -and (Test-Path $script:Tmp)) { Remove-Item -Recurse -Force $script:Tmp -ErrorAction SilentlyContinue }
  exit 1
}

function Show-Banner {
  Write-Host ''
  Write-Host '  ##      ##    #####   ######  ######   ####  '
  Write-Host ' #  #    #  #   #    #    ##      ##    #    # '
  Write-Host '######  ######  #####     ##      ##    #    # '
  Write-Host '#    #  #    #  #   #     ##      ##    #  # # '
  Write-Host '#    #  #    #  #    #    ##    ######   #### #'
  Write-Host '  ────────────────────────────────────────────'
  Write-Host '      for the questions that matter'
  Write-Host '   plan · explain · ask · execute'
  Write-Host ''
}

# ---------------------------------------------------------------- checks
if ($env:AARTIQ_NO_BANNER -ne '1') { Show-Banner }

$InstallDir = if ($env:AARTIQ_INSTALL_DIR) { $env:AARTIQ_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'Programs' }

# ------------------------------------------------------------- [1/5]
Write-Step 'Checking for the latest release…'
try {
  $Release = Invoke-RestMethod -Uri $Api -Headers @{ 'User-Agent' = 'aartiq-installer' } -TimeoutSec 20
} catch {
  Die "Could not reach the GitHub releases API. Check your connection."
}
$LatestTag = if ($Release.tag_name) { $Release.tag_name } else { 'latest' }
Write-Ok "Aartiq $LatestTag"

$Assets = @($Release.assets | Where-Object { $_.name -match '\.exe$' -and $_.name -match 'setup|installer|nsis' })
if ($Assets.Count -eq 0) { $Assets = @($Release.assets | Where-Object { $_.name -match '\.exe$' }) }
if ($Assets.Count -eq 0) { Die "No Windows .exe installer asset found in release $LatestTag." }

# Prefer this machine's architecture; untagged assets remain usable as a fallback.
$ExeAsset = $Assets | Where-Object { $_.name -match $ArchPattern } | Select-Object -First 1
if (-not $ExeAsset) { $ExeAsset = $Assets[0] }
$AssetName = $ExeAsset.name
$AssetUrl = $ExeAsset.browser_download_url
$SumUrl = "$AssetUrl.sha256"
Write-Info "selected $AssetName"

# ------------------------------------------------------------- [2/5]
Write-Step "Downloading $AssetName…"
$Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("aartiq-install-" + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $Tmp -Force | Out-Null
$ExePath = Join-Path $Tmp $AssetName
try {
  Invoke-WebRequest -Uri $AssetUrl -OutFile $ExePath -TimeoutSec 900 -UseBasicParsing
} catch {
  Die "Download failed: $($_.Exception.Message)"
}
$FileSize = (Get-Item $ExePath).Length
if ($FileSize -lt 1MB) { Die "Downloaded file looks corrupt ($FileSize bytes)." }
Write-Ok ("{0:N1} MB downloaded" -f ($FileSize / 1MB))

# ------------------------------------------------------------- [3/5]
Write-Step 'Verifying SHA-256…'
$Computed = (Get-FileHash -Algorithm SHA256 -Path $ExePath).Hash.ToLowerInvariant()
try {
  $SumResp = Invoke-WebRequest -Uri $SumUrl -TimeoutSec 15 -UseBasicParsing
  $Expected = (($SumResp.Content -split "`n" | Where-Object { $_.Trim() } | Select-Object -First 1) -replace '\s+.*$','').ToLowerInvariant()
  if ($Expected -and $Expected -eq $Computed) {
    $ShaNote = 'verified against the published checksum'
    Write-Ok 'SHA-256 matches the published checksum'
  } else {
    Die "SHA-256 mismatch — expected $Expected, got $Computed."
  }
} catch {
  $ShaNote = "computed · no published checksum for $LatestTag yet"
  Write-Warn "No published checksum for $LatestTag — could not verify authenticity."
  Write-Ok 'SHA-256 computed (integrity only, not authenticity)'
}
Write-Info $Computed

# ------------------------------------------------------------- [4/5]
Write-Step 'Running Aartiq Setup…'
if ($env:AARTIQ_INSTALL_DIR) {
  Write-Info "Installer destination: $InstallDir"
  if ($InstallDir -match '\s') { Write-Warn 'AARTIQ_INSTALL_DIR contains spaces; NSIS may need an unquoted path.' }
  $SetupArgs = @('/S', "/D=$InstallDir")
} else {
  Write-Info 'Using the default per-user install location.'
  $SetupArgs = @('/S')
}
try {
  $Proc = Start-Process -FilePath $ExePath -ArgumentList $SetupArgs -Wait -PassThru
} catch {
  Die "Could not launch the installer: $($_.Exception.Message)"
}
if ($Proc.ExitCode -ne 0) { Die "Installer exited with code $($Proc.ExitCode)." }
Write-Ok "$AppName installed"

# ------------------------------------------------------------- [5/5]
Write-Step 'Cleaning up…'
Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue
$Tmp = ''
Write-Ok 'Temporary files removed'

Write-Host ''
Write-Host "  ${Green}${Bold}✓ Aartiq installed${Reset}"
Write-Host "  ${Dim}  release $LatestTag · Windows · $ArchLabel${Reset}"
Write-Host "  ${Dim}  SHA-256 $ShaNote${Reset}"
Write-Host "  ${Dim}  → Launch it from the Start menu.${Reset}"
Write-Host "  ${Dim}  → Describe the goal. Aartiq plans, asks, then executes.${Reset}"
Write-Host ''
Write-Host "  ${Cyan}Built with ${Red}♥${Cyan} by ${Bold}Latestinssan${Reset}${Dim} (Ponsri School)${Reset}"
Write-Host "  ${Dim}github.com/Latestinssan/Aartiq · aartiq.ponsrischool.in${Reset}"
Write-Host ''
