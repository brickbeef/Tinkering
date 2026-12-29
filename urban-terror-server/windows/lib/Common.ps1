# Shared helpers for the Urban Terror 4.3.4 local bot server (Windows).

Set-StrictMode -Version 3.0

$script:UrTVersion = '4.3.4'
$script:UrTArchiveName = 'UrbanTerror434_full.zip'
$script:UrTArchiveUrl = 'https://cdn.urbanterror.info/urt/43/releases/zips/UrbanTerror434_full.zip'
$script:UrTArchiveSize = 1472003870
$script:UrTArchiveMd5 = '9BF7F0092161391697D24F6B004A6C6B'
$script:UrTServerExe = 'Quake3-UrT-Ded.exe'
$script:UrTClientExe = 'Quake3-UrT.exe'
$script:UrTBotNames = @(
    'puma', 'cobra', 'mantis', 'scarab', 'scorpion', 'raven', 'widow', 'boa',
    'cougar', 'cheetah', 'tiger', 'python', 'goose', 'chicken', 'cockroach', 'penguin'
)
# Stock maps that ship with a maps/<map>.aas bot navigation file.
# Ordered with the maps the Urban Terror bot notes say work best for bots first.
$script:UrTBotMaps = @(
    'ut4_abbey', 'ut4_algiers', 'ut4_austria', 'ut4_dressingroom', 'ut4_firingrange',
    'ut4_riyadh', 'ut4_uptown', 'ut4_turnpike', 'ut4_casa', 'ut4_kingdom',
    'ut4_cascade', 'ut4_bohemia', 'ut4_paris', 'ut4_sanc', 'ut4_elgin',
    'ut4_oildepot', 'ut4_ghosttown', 'ut4_swim', 'ut4_prominence', 'ut4_ramelle',
    'ut4_raiders', 'ut4_mykonos_a17', 'ut4_eagle', 'ut4_suburbs', 'ut4_subway',
    'ut4_thingley', 'ut4_tombs', 'ut4_docks', 'ut4_ricochet', 'ut4_herring',
    'ut4_killroom', 'ut4_kingpin', 'ut4_prague', 'ut4_mandolin'
)
$script:UrTGameModes = @{
    'ffa' = 0; '0' = 0
    'lms' = 1; '1' = 1
    'tdm' = 3; '3' = 3
    'ts' = 4; '4' = 4
    'ftl' = 5; '5' = 5
    'cah' = 6; '6' = 6
    'ctf' = 7; '7' = 7
    'bomb' = 8; '8' = 8
}

function Get-UrTProjectRoot { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
function Get-UrTConfigDir { Join-Path (Get-UrTProjectRoot) 'config' }
function Get-UrTCacheDir { Join-Path (Get-UrTProjectRoot) 'cache' }
function Get-UrTGameDir { Join-Path (Get-UrTProjectRoot) 'game' }
function Get-UrTRuntimeDir { Join-Path (Get-UrTProjectRoot) 'runtime' }
function Get-UrTServerHome { Join-Path (Get-UrTRuntimeDir) 'server' }
function Get-UrTClientHome { Join-Path (Get-UrTRuntimeDir) 'client' }
function Get-UrTServerPidFile { Join-Path (Get-UrTRuntimeDir) 'server.pid' }
function Get-UrTKeeperPidFile { Join-Path (Get-UrTRuntimeDir) 'bot-keeper.pid' }

function Write-UrTLog {
    param([string]$Message)
    Write-Host $Message
}

function Write-UrTTextFile {
    param([string]$Path, [string]$Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding $false))
}

function Read-UrTServerConf {
    $conf = [ordered]@{
        SERVER_NAME      = 'J Urban Terror Bots'
        SERVER_PORT      = '27960'
        MAX_PLAYERS      = '16'
        GAME_MODE        = '3'
        BOT_MIN_PLAYERS  = '12'
        BOT_SKILL        = '4'
        FRIENDLY_FIRE    = '0'
        RANDOM_START_MAP = '1'
        LAN_ONLY         = '1'
        TIME_LIMIT       = '20'
        MAP_ROTATION     = ($script:UrTBotMaps -join ',')
    }
    $path = Join-Path (Get-UrTConfigDir) 'server.conf'
    if (Test-Path -LiteralPath $path) {
        foreach ($line in Get-Content -LiteralPath $path) {
            $t = $line.Trim()
            if (-not $t -or $t.StartsWith('#')) { continue }
            $i = $t.IndexOf('=')
            if ($i -lt 1) { continue }
            $k = $t.Substring(0, $i).Trim().ToUpperInvariant()
            $v = $t.Substring($i + 1).Trim()
            if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
            $conf[$k] = $v
        }
    }
    return $conf
}

function Test-UrTTrue {
    param([string]$Value)
    return @('1', 'true', 'yes', 'on') -contains ([string]$Value).Trim().ToLowerInvariant()
}

function Get-UrTInt {
    param([string]$Value, [int]$Default, [int]$Min, [int]$Max)
    $n = 0
    if (-not [int]::TryParse(([string]$Value).Trim(), [ref]$n)) { $n = $Default }
    if ($n -lt $Min) { $n = $Min }
    if ($n -gt $Max) { $n = $Max }
    return $n
}

function Get-UrTGameMode {
    param([string]$Value)
    $k = ([string]$Value).Trim().ToLowerInvariant()
    if ($script:UrTGameModes.ContainsKey($k)) { return [int]$script:UrTGameModes[$k] }
    throw "GAME_MODE '$Value' is not supported. Use 0 (FFA), 3 (TDM), 4 (Team Survivor), 6 (Capture and Hold), 7 (CTF) or 8 (Bomb)."
}

function Get-UrTInstalledMaps {
    # Returns the stock bot maps whose .bsp and .aas are both inside the installed pk3 files.
    param([string]$GameDir = (Get-UrTGameDir))
    $q = Join-Path $GameDir 'q3ut4'
    if (-not (Test-Path -LiteralPath $q)) { return @() }
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $bsp = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $aas = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($pk3 in Get-ChildItem -LiteralPath $q -Filter '*.pk3' -File) {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($pk3.FullName)
        try {
            foreach ($e in $zip.Entries) {
                $n = $e.FullName -replace '\\', '/'
                if ($n -match '^maps/([^/]+)\.bsp$') { [void]$bsp.Add($Matches[1]) }
                elseif ($n -match '^maps/([^/]+)\.aas$') { [void]$aas.Add($Matches[1]) }
            }
        }
        finally { $zip.Dispose() }
    }
    return @($script:UrTBotMaps | Where-Object { $bsp.Contains($_) -and $aas.Contains($_) })
}

function Get-UrTRotation {
    param($Conf, [string[]]$Installed)
    $wanted = @(([string]$Conf['MAP_ROTATION']) -split ',' | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ })
    if ($wanted.Count -eq 0) { $wanted = @($script:UrTBotMaps) }
    if ($Installed -and $Installed.Count -gt 0) {
        $ok = @($wanted | Where-Object { $Installed -contains $_ })
        if ($ok.Count -gt 0) { return $ok }
        return @($Installed)
    }
    return $wanted
}

function Get-UrTRconPassword {
    $dir = Get-UrTRuntimeDir
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $path = Join-Path $dir 'rcon.txt'
    if (Test-Path -LiteralPath $path) {
        $existing = (Get-Content -LiteralPath $path -TotalCount 1)
        if ($existing -and $existing.Trim()) { return $existing.Trim() }
    }
    $bytes = New-Object byte[] 12
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $pw = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    Write-UrTTextFile -Path $path -Text ($pw + [Environment]::NewLine)
    return $pw
}

function Write-UrTRenderedFiles {
    # Writes runtime\server\q3ut4\server.cfg, mapcycle.txt and runtime\launch.txt.
    param(
        [string[]]$Installed,
        [string]$StartMap,
        [switch]$NoShuffle
    )
    $conf = Read-UrTServerConf
    $rotation = @(Get-UrTRotation -Conf $conf -Installed $Installed)
    if ($rotation.Count -eq 0) { throw 'No maps available for the rotation.' }
    if ((Test-UrTTrue $conf['RANDOM_START_MAP']) -and -not $NoShuffle) {
        $rotation = @($rotation | Get-Random -Count $rotation.Count)
    }
    if ($StartMap) {
        $StartMap = $StartMap.Trim().ToLowerInvariant()
        if ($rotation -notcontains $StartMap) { throw "Start map $StartMap is not in the bot-map rotation." }
        $rotation = @($StartMap) + @($rotation | Where-Object { $_ -ne $StartMap })
    }
    $mode = Get-UrTGameMode $conf['GAME_MODE']
    $port = Get-UrTInt $conf['SERVER_PORT'] 27960 1024 65535
    $maxPlayers = Get-UrTInt $conf['MAX_PLAYERS'] 16 2 32
    $botMin = Get-UrTInt $conf['BOT_MIN_PLAYERS'] 12 0 31
    if ($botMin -gt ($maxPlayers - 1)) { $botMin = $maxPlayers - 1 }
    $skill = Get-UrTInt $conf['BOT_SKILL'] 4 1 5
    $timeLimit = Get-UrTInt $conf['TIME_LIMIT'] 20 0 999
    $ff = 0
    if ((Get-UrTInt $conf['FRIENDLY_FIRE'] 0 0 2) -ne 0) {
        Write-UrTLog 'FRIENDLY_FIRE is ignored: friendly fire stays off (g_friendlyfire 0).'
    }
    $name = ([string]$conf['SERVER_NAME']) -replace '"', ''
    $lan = Test-UrTTrue $conf['LAN_ONLY']
    $rcon = Get-UrTRconPassword

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('// Generated from config\server.conf by windows\start-server.ps1. Do not edit.')
    $lines.Add("set sv_hostname @@$name@@")
    $lines.Add("set sv_maxclients @@$maxPlayers@@")
    $lines.Add("set g_gametype @@$mode@@")
    $lines.Add("set g_friendlyfire @@$ff@@")
    $lines.Add("set timelimit @@$timeLimit@@")
    $lines.Add('set fraglimit "0"')
    $lines.Add('set g_mapcycle "mapcycle.txt"')
    $lines.Add('set bot_enable "1"')
    # bot_minplayers stops adding at about 7 bots in 4.3.4, so it stays 0 and
    # windows\bot-keeper.ps1 adds bots with "addbot <name> <skill>" instead.
    $lines.Add('set bot_minplayers "0"')
    $lines.Add("set g_spSkill @@$skill@@")
    $lines.Add('set bot_nochat "0"')
    $lines.Add('set g_teamautojoin "0"')
    $lines.Add('set sv_pure "0"')
    $lines.Add('set sv_lanForceRate "1"')
    $lines.Add("set rconpassword @@$rcon@@")
    $lines.Add('set g_password ""')
    $lines.Add('set logfile "2"')
    $lines.Add('set g_log "games.log"')
    $lines.Add('set g_logsync "1"')
    $lines.Add('set sv_allowdownload "0"')
    if ($lan) {
        $lines.Add('set sv_master1 ""')
        $lines.Add('set sv_master2 ""')
        $lines.Add('set sv_master3 ""')
        $lines.Add('set sv_master4 ""')
        $lines.Add('set sv_master5 ""')
    }
    $lines.Add("set net_port @@$port@@")
    $lines.Add("map $($rotation[0])")
    $home4 = Join-Path (Get-UrTServerHome) 'q3ut4'
    $cfgText = (($lines -join [Environment]::NewLine) + [Environment]::NewLine).Replace('@@', '"')
    Write-UrTTextFile -Path (Join-Path $home4 'server.cfg') -Text $cfgText
    # The cycle lists every rotation map; after the last one the engine wraps to the first.
    Write-UrTTextFile -Path (Join-Path $home4 'mapcycle.txt') -Text (($rotation -join [Environment]::NewLine) + [Environment]::NewLine)

    $launch = @(
        "PORT=$port"
        "MODE=$mode"
        "MAX_PLAYERS=$maxPlayers"
        "BOT_MIN_PLAYERS=$botMin"
        "BOT_SKILL=$skill"
        "START_MAP=$($rotation[0])"
        "LAN_ONLY=$([int]$lan)"
    )
    Write-UrTTextFile -Path (Join-Path (Get-UrTRuntimeDir) 'launch.txt') -Text (($launch -join [Environment]::NewLine) + [Environment]::NewLine)
    return [pscustomobject]@{
        StartMap   = $rotation[0]
        Rotation   = $rotation
        Port       = $port
        Mode       = $mode
        Bots       = $botMin
        Skill      = $skill
        MaxPlayers = $maxPlayers
        LanOnly    = $lan
    }
}

function Read-UrTLaunch {
    $info = @{}
    $path = Join-Path (Get-UrTRuntimeDir) 'launch.txt'
    if (Test-Path -LiteralPath $path) {
        foreach ($line in Get-Content -LiteralPath $path) {
            $i = $line.IndexOf('=')
            if ($i -gt 0) { $info[$line.Substring(0, $i)] = $line.Substring($i + 1).Trim() }
        }
    }
    return $info
}

function Test-UrTInstall {
    param([string]$GameDir = (Get-UrTGameDir))
    return (Test-Path -LiteralPath (Join-Path $GameDir $script:UrTServerExe)) -and
        (Test-Path -LiteralPath (Join-Path $GameDir $script:UrTClientExe)) -and
        (Test-Path -LiteralPath (Join-Path $GameDir 'q3ut4\zUrT43_qvm.pk3'))
}

function Get-UrTProcessFromPidFile {
    param([string]$PidFile, [string]$NameLike)
    if (-not (Test-Path -LiteralPath $PidFile)) { return $null }
    $raw = (Get-Content -LiteralPath $PidFile -TotalCount 1)
    if (-not $raw) { return $null }
    $procId = 0
    if (-not [int]::TryParse($raw.Trim(), [ref]$procId)) { return $null }
    $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
    if (-not $proc) { return $null }
    if ($proc.ProcessName -notlike $NameLike) { return $null }
    return $proc
}

function Get-UrTServerProcess {
    $proc = Get-UrTProcessFromPidFile -PidFile (Get-UrTServerPidFile) -NameLike 'Quake3-UrT-Ded*'
    if ($proc) { return $proc }
    $exe = Join-Path (Get-UrTGameDir) $script:UrTServerExe
    $found = Get-CimInstance Win32_Process -Filter "Name = '$($script:UrTServerExe)'" -ErrorAction SilentlyContinue |
        Where-Object { $_.ExecutablePath -and ($_.ExecutablePath -ieq $exe) } | Select-Object -First 1
    if ($found) { return Get-Process -Id $found.ProcessId -ErrorAction SilentlyContinue }
    return $null
}

function Get-UrTKeeperProcess {
    $proc = Get-UrTProcessFromPidFile -PidFile (Get-UrTKeeperPidFile) -NameLike 'powershell*'
    if (-not $proc) { $proc = Get-UrTProcessFromPidFile -PidFile (Get-UrTKeeperPidFile) -NameLike 'pwsh*' }
    return $proc
}

function Invoke-UrTRcon {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [int]$Port = 27960,
        [int]$TimeoutMs = 1200
    )
    $pw = Get-UrTRconPassword
    $udp = New-Object System.Net.Sockets.UdpClient
    $udp.Client.ReceiveTimeout = $TimeoutMs
    try {
        $udp.Connect('127.0.0.1', $Port)
        $payload = [System.Text.Encoding]::ASCII.GetBytes("rcon $pw $Command")
        $packet = [byte[]](0xFF, 0xFF, 0xFF, 0xFF) + $payload
        [void]$udp.Send($packet, $packet.Length)
        $out = ''
        $remote = New-Object System.Net.IPEndPoint ([System.Net.IPAddress]::Any), 0
        try {
            while ($true) {
                $data = $udp.Receive([ref]$remote)
                if ($data.Length -gt 4) { $out += [System.Text.Encoding]::ASCII.GetString($data, 4, $data.Length - 4) }
                $udp.Client.ReceiveTimeout = 250
            }
        }
        catch { }
        return $out
    }
    finally { $udp.Close() }
}

function Get-UrTStatusPlayers {
    # Parses rcon status into objects with Slot, Name, IsBot.
    param([string]$Status)
    $players = @()
    # Each rcon reply packet starts with "print"; drop those headers so a split line rejoins.
    $joined = $Status -replace 'print\r?\n', '' 
    foreach ($line in ($joined -split "\r?\n")) {
        $clean = $line -replace '\^\d', ''
        if ($clean -match '^\s*(\d+)\s+(-?\d+)\s+(\d+)\s+(.+?)\s+(\d+)\s+(\S+)\s') {
            $players += [pscustomobject]@{
                Slot  = [int]$Matches[1]
                Name  = $Matches[4].Trim()
                IsBot = ($Matches[6] -eq 'bot')
            }
        }
    }
    return $players
}

function New-UrTShortcut {
    param(
        [string]$Name,
        [string]$ScriptName,
        [string]$IconPath,
        [int]$WindowStyle = 1
    )
    $root = Get-UrTProjectRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $root "$Name.lnk"))
    $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $styleArg = 'Normal'
    if ($WindowStyle -eq 7) { $styleArg = 'Hidden' }
    $shortcut.TargetPath = $psExe
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle $styleArg -File @@$(Join-Path $PSScriptRoot $ScriptName)@@"
    $shortcut.Arguments = $shortcut.Arguments.Replace('@@', '"')
    $shortcut.WorkingDirectory = $root
    $shortcut.WindowStyle = $WindowStyle
    $shortcut.Description = $Name
    if ($IconPath -and (Test-Path -LiteralPath $IconPath)) { $shortcut.IconLocation = "$IconPath,0" }
    $shortcut.Save()
}
