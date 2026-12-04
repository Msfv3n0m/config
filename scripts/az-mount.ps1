param(
    [Parameter(Position = 0)]
    [string]$Action,

    [Parameter(Position = 1)]
    [string]$Arg2,

    [Parameter(Position = 2)]
    [string]$Arg3
)

$MountBase = "$env:USERPROFILE\AzureBlob"
$VfsCacheMode = "full"

function Show-Usage {
    Write-Output @"
Usage:
  az-mount <account> <container>     Mount a blob container
  az-mount list                      List active mounts
  az-mount unmount <drive-or-path>   Unmount a container
  az-mount help                      Show this help

Mounts an Azure Blob Storage container as a local folder via rclone + WinFsp.
Containers mount to ~/AzureBlob/<account>/<container>/.

Authentication:
  On first use for an account, you will be prompted for the storage account key.
  Keys are stored in rclone's config (run 'rclone config file' to find it).

Examples:
  az-mount mystorageacct mycontainer
  az-mount list
  az-mount unmount ~/AzureBlob/mystorageacct/mycontainer
"@
    exit 0
}

function Assert-Dependencies {
    if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
        Write-Error "rclone is not installed. Install from https://rclone.org/downloads/"
        exit 1
    }
    $winfsp = Test-Path "C:\Program Files (x86)\WinFsp"
    if (-not $winfsp) {
        $winfsp = Test-Path "C:\Program Files\WinFsp"
    }
    if (-not $winfsp) {
        Write-Error "WinFsp is not installed. Install from https://winfsp.dev/rel/"
        exit 1
    }
}

function Get-ActiveMounts {
    $found = $false
    $procs = Get-Process -Name "rclone" -ErrorAction SilentlyContinue
    if (-not $procs) {
        Write-Output "No active Azure Blob mounts."
        return
    }
    foreach ($proc in $procs) {
        try {
            $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($proc.Id)" -ErrorAction Stop).CommandLine
        } catch {
            continue
        }
        if ($cmd -match "mount\s+azblob-(\S+):(\S*)\s+(\S+)") {
            $found = $true
            $remote = $Matches[1]
            $container = $Matches[2]
            $mountPoint = $Matches[3]
            Write-Output ("  {0,-30} {1}" -f "azblob-$remote`:$container", $mountPoint)
        }
    }
    if (-not $found) {
        Write-Output "No active Azure Blob mounts."
    }
}

function Get-OrCreateRemote {
    param([string]$Account)

    $remoteName = "azblob-$Account"
    $existing = rclone listremotes 2>$null | Where-Object { $_ -eq "${remoteName}:" }

    if ($existing) {
        # Verify it works
        $result = rclone lsd "${remoteName}:" 2>&1
        if ($LASTEXITCODE -eq 0) {
            return $remoteName
        }
        Write-Output "  Existing remote failed. Re-configuring..."
        rclone config delete $remoteName 2>$null
    }

    Write-Output "  Configuring rclone remote for storage account: $Account"
    $key = Read-Host -Prompt "  Enter storage account key for '$Account'"

    rclone config create $remoteName azureblob account $Account key $key 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to create rclone remote."
        exit 1
    }

    # Verify
    $result = rclone lsd "${remoteName}:" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Could not connect to storage account. Check the key."
        rclone config delete $remoteName 2>$null
        exit 1
    }

    return $remoteName
}

function Mount-Container {
    param(
        [string]$Account,
        [string]$Container
    )

    Assert-Dependencies

    $remoteName = Get-OrCreateRemote -Account $Account
    $mountPoint = Join-Path $MountBase "$Account\$Container"
    $logFile = Join-Path $MountBase "$Account\$Container.log"

    # Check if already mounted
    $procs = Get-Process -Name "rclone" -ErrorAction SilentlyContinue
    foreach ($proc in $procs) {
        try {
            $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($proc.Id)" -ErrorAction Stop).CommandLine
        } catch {
            continue
        }
        if ($cmd -match [regex]::Escape($mountPoint)) {
            Write-Output "  Already mounted at $mountPoint"
            return
        }
    }

    # Verify container exists
    Write-Output "==> Verifying container '$Container'..."
    $listing = rclone lsd "${remoteName}:${Container}" 2>&1
    if ($LASTEXITCODE -ne 0) {
        # Container might be empty (no subdirs) — try listing files
        $fileListing = rclone ls "${remoteName}:${Container}" --max-depth 1 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Container '$Container' not found or not accessible."
            exit 1
        }
    }

    if (-not (Test-Path $mountPoint)) {
        New-Item -ItemType Directory -Path $mountPoint -Force | Out-Null
    }

    $parentDir = Split-Path $logFile -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    Write-Output "==> Mounting ${remoteName}:${Container} -> $mountPoint"
    Start-Process -FilePath "rclone" -ArgumentList @(
        "mount", "${remoteName}:${Container}", $mountPoint,
        "--vfs-cache-mode", $VfsCacheMode,
        "--log-file", $logFile,
        "--log-level", "INFO",
        "--volname", "$Account-$Container"
    ) -WindowStyle Hidden

    Start-Sleep -Seconds 3

    if (Test-Path $mountPoint) {
        $items = Get-ChildItem $mountPoint -ErrorAction SilentlyContinue
        Write-Output "==> Mounted successfully at $mountPoint"
    } else {
        Write-Output "==> Mount may still be starting. Check $logFile"
    }
}

function Dismount-Container {
    param([string]$Target)

    $Target = $Target -replace '~', $env:USERPROFILE
    $Target = [System.IO.Path]::GetFullPath($Target)

    $found = $false
    $procs = Get-Process -Name "rclone" -ErrorAction SilentlyContinue
    if (-not $procs) {
        Write-Output "No active mounts found."
        return
    }

    foreach ($proc in $procs) {
        try {
            $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($proc.Id)" -ErrorAction Stop).CommandLine
        } catch {
            continue
        }
        if ($cmd -match [regex]::Escape($Target)) {
            $found = $true
            Write-Output "==> Stopping rclone mount (PID $($proc.Id))..."
            Stop-Process -Id $proc.Id -Force -Confirm:$false
            Start-Sleep -Seconds 2
            Write-Output "  Unmounted."

            $logFile = "$Target.log"
            if (Test-Path $logFile) {
                Remove-Item $logFile -Force
                Write-Output "  Removed $logFile"
            }
            if (Test-Path $Target) {
                Remove-Item $Target -Recurse -Force -ErrorAction SilentlyContinue
                Write-Output "  Removed $Target"
            }

            # Remove parent if empty
            $parent = Split-Path $Target -Parent
            if ((Test-Path $parent) -and -not (Get-ChildItem $parent -ErrorAction SilentlyContinue)) {
                Remove-Item $parent -Force
                Write-Output "  Removed $parent"
            }
        }
    }

    if (-not $found) {
        Write-Output "No mount found for $Target"
    } else {
        Write-Output "==> Done."
    }
}

# --- Main ---

switch ($Action) {
    { $_ -in "help", "-h", "--help", $null, "" } { Show-Usage }
    { $_ -in "list", "-l", "--list" } { Get-ActiveMounts }
    { $_ -in "unmount", "-u", "--unmount" } {
        if (-not $Arg2) {
            Write-Error "unmount requires a path."
            Show-Usage
        }
        Dismount-Container -Target $Arg2
    }
    default {
        if (-not $Arg2) {
            Write-Error "Usage: az-mount <account> <container>"
            exit 1
        }
        Mount-Container -Account $Action -Container $Arg2
    }
}
