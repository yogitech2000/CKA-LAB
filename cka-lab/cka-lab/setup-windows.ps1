<#
 CKA local lab installer: builds an ISOLATED WSL2 distro named "cka-lab" (Docker + kind live only inside it).
   Install :  powershell -ExecutionPolicy Bypass -File .\setup-windows.ps1
   Remove  :  powershell -ExecutionPolicy Bypass -File .\setup-windows.ps1 -Uninstall   (deletes everything)
#>
param([string]$Name = "cka-lab", [string]$RootfsTar = "", [switch]$Uninstall)
$ErrorActionPreference = "Stop"; $ProgressPreference = "SilentlyContinue"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$base = Join-Path $env:LOCALAPPDATA "cka-lab"; $distroDir = Join-Path $base "distro"
function Say($m)  { Write-Host "==> $m" -ForegroundColor Cyan }
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }
function Get-Distros {
  $old = [Console]::OutputEncoding; [Console]::OutputEncoding = [System.Text.Encoding]::Unicode
  $r = & wsl.exe -l -q 2>$null; [Console]::OutputEncoding = $old
  $r | ForEach-Object { "$_".Trim() } | Where-Object { $_ }
}
function InLab { & wsl.exe -d $Name -u root -- @args }

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { Fail "WSL is not installed. Open PowerShell as Administrator, run: wsl --install --no-distribution  then reboot, then run this script again." }
if ($Uninstall) {
  if ((Get-Distros) -contains $Name) { Say "Removing distro $Name"; & wsl.exe --unregister $Name }
  if (Test-Path $base) { Remove-Item -Recurse -Force $base }
  Say "Everything removed."; exit 0
}
& wsl.exe --status *> $null
if ($LASTEXITCODE -ne 0) { Fail "WSL is not ready. Run (as Administrator): wsl --install --no-distribution  then reboot and re-run." }
if ((Get-Distros) -contains $Name) { Write-Host "Distro '$Name' already exists. Use it:  wsl -d $Name   (or run with -Uninstall first to rebuild)"; exit 0 }
$free = (Get-PSDrive -Name $env:LOCALAPPDATA.Substring(0,1)).Free / 1GB
if ($free -lt 25) { Fail ("Only {0:N0} GB free on the system drive; need ~25 GB." -f $free) }

$tar = $RootfsTar
if (-not $tar) {
  New-Item -ItemType Directory -Force -Path $base | Out-Null
  $tar = Join-Path $base "ubuntu-jammy-rootfs.tar.gz"
  if (-not (Test-Path $tar)) {
    $urls = @(
      "https://cloud-images.ubuntu.com/wsl/jammy/current/ubuntu-jammy-wsl-amd64-ubuntu22.04lts.rootfs.tar.gz",
      "https://cloud-images.ubuntu.com/wsl/jammy/current/ubuntu-jammy-wsl-amd64-wsl.rootfs.tar.gz",
      "https://cloud-images.ubuntu.com/releases/jammy/release/ubuntu-22.04-server-cloudimg-amd64-wsl.rootfs.tar.gz")
    $ok = $false
    foreach ($u in $urls) {
      try { Say "Downloading $u"; Invoke-WebRequest -Uri $u -OutFile $tar -UseBasicParsing; $ok = $true; break }
      catch { Write-Host "   not available, trying next..." -ForegroundColor Yellow; Remove-Item $tar -ErrorAction SilentlyContinue }
    }
    if (-not $ok) { Fail "Could not download an Ubuntu 22.04 WSL rootfs. Get one from https://cloud-images.ubuntu.com/wsl/jammy/current/ and re-run with -RootfsTar <path to .tar.gz>" }
  }
}
Say "Creating isolated WSL distro '$Name'"
New-Item -ItemType Directory -Force -Path $distroDir | Out-Null
& wsl.exe --import $Name $distroDir $tar --version 2
if ($LASTEXITCODE -ne 0) { Fail "wsl --import failed" }

# systemd on (needed for docker/kubelet-style tooling); Windows drives still mounted only during install
InLab bash -c "printf '[boot]\nsystemd=true\n' > /etc/wsl.conf"
& wsl.exe --terminate $Name; Start-Sleep -Seconds 3
$p = $here -replace '\\','/'; $linux = "/mnt/" + $p.Substring(0,1).ToLower() + $p.Substring(2)
Say "Copying lab files"
InLab bash -c "mkdir -p /opt/cka-lab && cp -r '$linux/linux/.' /opt/cka-lab/ && find /opt/cka-lab -type f -exec sed -i 's/\r`$//' {} + && chmod +x /opt/cka-lab/install.sh /opt/cka-lab/cka"
if ($LASTEXITCODE -ne 0) { Fail "could not copy lab files (is the folder path readable?)" }
Say "Installing Docker, kind, kubectl, helm, etcd tools inside the lab distro (5-10 min)"
InLab bash /opt/cka-lab/install.sh
if ($LASTEXITCODE -ne 0) { Fail "install failed. Re-run with -Uninstall to start clean, then try again." }

# Lock the distro away from Windows: no /mnt/c, no running Windows programs
InLab bash -c "printf '[boot]\nsystemd=true\n[automount]\nenabled=false\n[interop]\nenabled=false\nappendWindowsPath=false\n' > /etc/wsl.conf"
& wsl.exe --terminate $Name; Start-Sleep -Seconds 3
Say "Creating the 3-node Kubernetes cluster (first run pulls images, 5-10 min)"
InLab cka up
Write-Host ""
Write-Host "DONE.  Start practising:   wsl -d $Name" -ForegroundColor Green
Write-Host "Inside:  cka list | cka start 1 | cka check 1 | cka mock"
Write-Host "Remove everything any time:  .\setup-windows.ps1 -Uninstall"
