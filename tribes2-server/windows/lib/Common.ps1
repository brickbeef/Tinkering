# Shared helpers for the Tribes 2 home server on Windows.
# Dot-source this file. It does not download or start anything on its own.

Set-StrictMode -Version 3.0

# Freeware installer linked from https://www.tribesnext.com/ ("Download TRIBES 2").
# Size and MD5 match the file the TribesNEXT Linux-server thread has quoted
# since 2010. SHA-256 was computed from that URL on 5 December 2026.
$script:T2GameUrl = 'https://depot.tribes2.net/legacy/tribes2gsi.exe'
$script:T2GameSize = [int64]564721416
$script:T2GameSha256 = 'fe054cc0263a5a97e54d793a898ce9a471a8a5c76ad9920a64810e614b9ad58d'
$script:T2GameMd5 = '93460541ddd3bdff9b30829ba04f2186'
$script:T2GameName = 'tribes2gsi.exe'
# Tribes2.exe after a correct GameData layout, before the TribesNEXT patch.
$script:T2ExeSize = [int64]4354048
$script:T2ExeSha256 = '7ad1d40a6aa74a25d089af6bd6f34fcc20a172fd5932ded82c69fca673e7f8f9'

# Latest TribesNEXT patch on 5 December 2026. File version 2025.9.22.1.
$script:T2PreviewUrl = 'https://www.tribesnext.com/files/TribesNEXT_20250922_preview.exe'
$script:T2PreviewSize = [int64]6428104
$script:T2PreviewSha256 = '8ddeffa98416ee82e607b044e39209524f380a9aaf5065d37d9566b49759d86d'
$script:T2PreviewMd5 = '28c9a242c26e08124553941b6a758d3e'
$script:T2PreviewName = 'TribesNEXT_20250922_preview.exe'
$script:T2PreviewId = '20250922'

# The patch tribesnext.com labels "RC2a [stable]". The file served on
# 5 December 2026 replaced the 2009 binary (last-modified 25 September 2024).
$script:T2Rc2aUrl = 'https://www.tribesnext.com/files/TribesNext_rc2a.exe'
$script:T2Rc2aSize = [int64]771296
$script:T2Rc2aSha256 = '1425a61a31b521322766c14ad0f8a17b846405f75a5bcdd631e8d9adfe4bb7d5'
$script:T2Rc2aMd5 = '6ab4600aa0ea70861f7fe86fae63cf71'
$script:T2Rc2aName = 'TribesNext_rc2a.exe'
$script:T2Rc2aId = 'rc2a'

# Roboto's Advanced Bot Maps for Base, v1.2, attached to the TribesNEXT
# thread. Size and SHA-256 computed from that attachment on 24 December 2026.
$script:T2AdvBotsUrl = 'https://www.tribesnext.com/forum/uploads/6C135S6IUBWW/advancedbotmapsforbasemod-v1-2.zip'
$script:T2AdvBotsSize = [int64]40682210
$script:T2AdvBotsSha256 = 'c5d6f2fea23a205c79ab62972196f17f46ece5902c3de321f255c51d473d3f49'
$script:T2AdvBotsName = 'advancedbotmapsforbasemod-v1-2.zip'
$script:T2AdvBotsMarker = 'advbasebots-v1.2'

$script:ServerConf = @{}
$script:LocalConf = @{}

function Get-T2ProjectRoot {
    if ($env:T2_PROJECT_ROOT) { return $env:T2_PROJECT_ROOT }
    $here = Split-Path -Parent $PSScriptRoot
    if (Test-Path (Join-Path $here 'config\server.conf')) { return $here }
    $parent = Split-Path -Parent $here
    if (Test-Path (Join-Path $parent 'config\server.conf')) { return $parent }
    return $here
}

function Get-T2ConfigDir {
    if ($env:T2_CONFIG_DIR) { return $env:T2_CONFIG_DIR }
    return (Join-Path (Get-T2ProjectRoot) 'config')
}

function Write-T2Log {
    param([string]$Message)
    Write-Host $Message
}

function Read-T2ConfFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][hashtable]$Target
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw "Missing $Path" }
    foreach ($line in Get-Content -LiteralPath $Path) {
        $trimmed = $line.TrimEnd("`r")
        if ($trimmed -match '^\s*#' -or $trimmed -match '^\s*$') { continue }
        $eq = $trimmed.IndexOf('=')
        if ($eq -lt 1) { continue }
        $key = $trimmed.Substring(0, $eq).Trim()
        $val = $trimmed.Substring($eq + 1)
        $Target[$key] = $val
    }
}

function Get-T2ServerValue {
    param([string]$Key, [string]$Default = '')
    if ($script:ServerConf.ContainsKey($Key)) { return [string]$script:ServerConf[$Key] }
    return $Default
}

function Get-T2LocalValue {
    param([string]$Key, [string]$Default = '')
    if ($script:LocalConf.ContainsKey($Key)) { return [string]$script:LocalConf[$Key] }
    return $Default
}

function Test-T2True {
    param([string]$Value)
    return $Value -match '^(1|true|yes|on)$'
}

function Get-T2PatchChoice {
    $raw = 'preview'
    if ($env:T2_PATCH) { $raw = $env:T2_PATCH }
    switch ($raw.ToLowerInvariant()) {
        'preview' { return 'preview' }
        '20250922' { return 'preview' }
        'qol' { return 'preview' }
        'rc2a' { return 'rc2a' }
        'stable' { return 'rc2a' }
        default { throw 'T2_PATCH must be preview or rc2a (stable).' }
    }
}

function Get-T2PatchSpec {
    $choice = Get-T2PatchChoice
    if ($choice -eq 'preview') {
        return [pscustomobject]@{
            Choice = 'preview'
            Url    = $script:T2PreviewUrl
            Size   = $script:T2PreviewSize
            Sha256 = $script:T2PreviewSha256
            Md5    = $script:T2PreviewMd5
            Name   = $script:T2PreviewName
            Id     = $script:T2PreviewId
        }
    }
    return [pscustomobject]@{
        Choice = 'rc2a'
        Url    = $script:T2Rc2aUrl
        Size   = $script:T2Rc2aSize
        Sha256 = $script:T2Rc2aSha256
        Md5    = $script:T2Rc2aMd5
        Name   = $script:T2Rc2aName
        Id     = $script:T2Rc2aId
    }
}

function New-T2Password {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'.ToCharArray()
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $bytes = New-Object byte[] 20
        $rng.GetBytes($bytes)
        $builder = New-Object System.Text.StringBuilder
        foreach ($byte in $bytes) {
            [void]$builder.Append($chars[$byte % $chars.Length])
        }
        return $builder.ToString()
    }
    finally {
        $rng.Dispose()
    }
}

function Write-T2LocalEnv {
    param([Parameter(Mandatory = $true)][string]$Path)
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    $lines = @(
        '# Generated by tribes2-server setup. Do not commit this file.'
        ('T2_INSTALL={0}' -f (Get-T2LocalValue 'T2_INSTALL'))
        ('T2_PATCH={0}' -f (Get-T2LocalValue 'T2_PATCH' 'preview'))
        ('ADMIN_PASSWORD={0}' -f (Get-T2LocalValue 'ADMIN_PASSWORD'))
        ('GAME_PASSWORD={0}' -f (Get-T2LocalValue 'GAME_PASSWORD'))
        ('PASSWORDS_SHOWN={0}' -f (Get-T2LocalValue 'PASSWORDS_SHOWN' '0'))
    )
    Set-Content -LiteralPath $Path -Value $lines -Encoding ascii
}

function Initialize-T2Passwords {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (Test-Path -LiteralPath $Path) {
        Read-T2ConfFile -Path $Path -Target $script:LocalConf
    }
    $changed = $false
    $admin = Get-T2LocalValue 'ADMIN_PASSWORD'
    if (-not $admin -or $admin -eq 'generate-me') {
        $script:LocalConf['ADMIN_PASSWORD'] = New-T2Password
        $changed = $true
    }
    $game = Get-T2LocalValue 'GAME_PASSWORD'
    if (-not $game -or $game -eq 'generate-me') {
        $script:LocalConf['GAME_PASSWORD'] = New-T2Password
        $changed = $true
    }
    if (-not (Get-T2LocalValue 'T2_PATCH')) {
        $script:LocalConf['T2_PATCH'] = Get-T2PatchChoice
        $changed = $true
    }
    if (-not (Get-T2LocalValue 'PASSWORDS_SHOWN')) {
        $script:LocalConf['PASSWORDS_SHOWN'] = '0'
        $changed = $true
    }
    if ($changed) { Write-T2LocalEnv -Path $Path }
}

function Write-T2PasswordBanner {
    param([string]$Where)
    Write-Host ''
    Write-Host '============================================================'
    Write-Host 'Save these passwords. They will not be shown again.'
    Write-Host ('Admin password (in the game console, SAD): {0}' -f (Get-T2LocalValue 'ADMIN_PASSWORD'))
    Write-Host ('Game password (needed to join): {0}' -f (Get-T2LocalValue 'GAME_PASSWORD'))
    Write-Host "Saved in: $Where"
    Write-Host '============================================================'
    Write-Host ''
}

function Get-T2FirstMap {
    param([string]$Maps)
    $first = ($Maps -split ',')[0].Trim()
    if ($first.EndsWith('.mis')) { $first = $first.Substring(0, $first.Length - 4) }
    return $first
}

function Get-T2MapLines {
    param([string]$Maps)
    $lines = New-Object System.Collections.Generic.List[string]
    $index = 0
    foreach ($raw in ($Maps -split ',')) {
        $name = $raw.Trim()
        if ($name.EndsWith('.mis')) { $name = $name.Substring(0, $name.Length - 4) }
        if (-not $name) { continue }
        $lines.Add(('$HomeServer::Map[{0}] = "{1}";' -f $index, $name))
        $index++
    }
    return ($lines -join "`n")
}

function Get-T2MapCount {
    param([string]$Maps)
    $count = 0
    foreach ($raw in ($Maps -split ',')) {
        $name = $raw.Trim()
        if ($name.EndsWith('.mis')) { $name = $name.Substring(0, $name.Length - 4) }
        if ($name) { $count++ }
    }
    return $count
}

function Get-T2BotDifficulty {
    param([int]$Skill)
    $num = [Math]::Floor(($Skill * 99 + 3) / 7)
    $whole = [Math]::Floor($num / 100)
    $frac = [int]($num % 100)
    return ('{0}.{1:00}' -f [int]$whole, $frac)
}

function Get-T2BotPack {
    $raw = (Get-T2ServerValue 'bot_pack' 'advbasebots').ToLowerInvariant()
    if ($raw -eq 'stock' -or $raw -eq 'base') { return 'stock' }
    if ($raw -eq 'advbasebots' -or $raw -eq 'advanced') { return 'advbasebots' }
    throw 'bot_pack must be advbasebots or stock.'
}

function Get-T2ModName {
    if ((Get-T2BotPack) -eq 'advbasebots') { return 'advbasebots' }
    return 'base'
}

function Get-T2BotDifficultyMin {
    $skill = [int](Get-T2ServerValue 'bot_skill' '5')
    $low = $skill - 2
    if ($low -lt 0) { $low = 0 }
    return (Get-T2BotDifficulty $low)
}

function Get-T2BotDifficultyMax {
    $skill = [int](Get-T2ServerValue 'bot_skill' '5')
    $high = $skill + 1
    if ($high -gt 7) { $high = 7 }
    return (Get-T2BotDifficulty $high)
}

function Get-T2BotProfiles {
    $names = @(
        'Storm', 'Havoc', 'Razor', 'Viper', 'Ghost', 'Frost', 'Blitz', 'Hawk',
        'Wolf', 'Ridge', 'SkiSun', 'FlagRun', 'GenCamp', 'Mortar', 'Shrike', 'Tailgun',
        'Repair', 'Sensor', 'Capper', 'Chase', 'Turtle', 'Llama', 'Heavy', 'Scout'
    )
    $voices = @('Male1', 'Male2', 'Female1', 'Female2', 'Bioderm')
    $lines = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $names.Count; $i++) {
        $skill = 0.48 + (($i % 8) * 0.06)
        $offense = 0.25 + (($i % 6) * 0.12)
        $voice = $voices[$i % $voices.Count]
        $pitch = ('{0:0.00}' -f (0.90 + (($i % 5) * 0.05)))
        $lines.Add(('$BotProfile[{0}, name] = "{1}";' -f $i, $names[$i]))
        $lines.Add(('$BotProfile[{0}, skill] = {1:0.00};' -f $i, $skill))
        $lines.Add(('$BotProfile[{0}, offense] = {1:0.00};' -f $i, $offense))
        $lines.Add(('$BotProfile[{0}, voice] = "{1}";' -f $i, $voice))
        $lines.Add(('$BotProfile[{0}, voicePitch] = {1};' -f $i, $pitch))
    }
    return ($lines -join "`n")
}

function Test-T2TorqueText {
    param([string]$Label, [string]$Value)
    if (-not $Value) { throw "$Label is empty." }
    if ($Value.Contains('"') -or $Value.Contains('\') -or $Value.Contains('$') -or $Value.Contains('%') -or $Value.Contains('@') -or $Value.Contains(';') -or $Value.Contains('__') -or $Value.Contains("`n") -or $Value.Contains("`r")) {
        throw "$Label cannot contain quotes, a backslash, a dollar sign, or a semicolon."
    }
}

function Test-T2ServerConf {
    $port = [int](Get-T2ServerValue 'port' '28000')
    $skill = Get-T2ServerValue 'bot_skill' '5'
    $bots = [int](Get-T2ServerValue 'bot_count' '20')
    $maxPlayers = [int](Get-T2ServerValue 'max_players' '24')
    $pack = Get-T2ServerValue 'bot_pack' 'advbasebots'
    $chatter = Get-T2ServerValue 'bot_chatter' 'true'
    $name = Get-T2ServerValue 'server_name' 'Home CTF'
    $mtype = Get-T2ServerValue 'mission_type' 'CTF'
    $timeLimit = [int](Get-T2ServerValue 'time_limit' '30')
    $damage = Get-T2ServerValue 'team_damage' '0'
    if ($port -lt 1 -or $port -gt 65535) { throw 'port must be a number from 1 to 65535.' }
    if ($skill -notmatch '^[0-7]$') { throw 'bot_skill must be a whole number from 0 to 7.' }
    if ($bots -lt 0 -or $bots -gt 64) { throw 'bot_count must be a whole number from 0 to 64.' }
    if ($maxPlayers -lt 1 -or $maxPlayers -gt 64) { throw 'max_players must be from 1 to 64.' }
    if ($timeLimit -lt 0 -or $timeLimit -gt 999) { throw 'time_limit must be a whole number of minutes.' }
    if ($damage -ne '0' -and $damage -ne '1') { throw 'team_damage must be 0 or 1.' }
    if ($pack -notmatch '^(advbasebots|advanced|stock|base)$') { throw 'bot_pack must be advbasebots or stock.' }
    if ($chatter -notmatch '^(1|0|true|false|yes|no|on|off)$') { throw 'bot_chatter must be true or false.' }
    Test-T2TorqueText 'server_name' $name
    if ($mtype -notmatch '^[A-Za-z0-9_]+$') { throw 'mission_type must be letters, numbers, or underscores.' }
    if (-not (Get-T2FirstMap (Get-T2ServerValue 'maps' ''))) { throw 'maps is empty.' }
    foreach ($raw in ((Get-T2ServerValue 'maps' '') -split ',')) {
        $one = $raw.Trim()
        if ($one.EndsWith('.mis')) { $one = $one.Substring(0, $one.Length - 4) }
        if (-not $one) { continue }
        if ($one -notmatch '^[A-Za-z0-9_]+$') { throw "Map '$one' is not a mission name. Use letters, numbers, and underscores." }
    }
    if ($bots -gt 0 -and $maxPlayers -le $bots) {
        throw "max_players ($maxPlayers) is not above bot_count ($bots). Leave a spare slot so a person can join."
    }
}

function Get-T2FilledTemplate {
    param([Parameter(Mandatory = $true)][string]$TemplatePath)
    Test-T2ServerConf
    $text = Get-Content -Raw -LiteralPath $TemplatePath
    $maps = Get-T2ServerValue 'maps' ''
    $bots = [int](Get-T2ServerValue 'bot_count' '20')
    $enabled = '0'
    if ($bots -gt 0) { $enabled = '1' }
    $advertise = 'false'
    $master = 'master.invalid'
    $beat = '1440'
    $online = 'false'
    if (Test-T2True (Get-T2ServerValue 'advertise' 'false')) {
        $advertise = 'true'
        $master = 'master.tribesnext.com'
        $beat = '5'
        $online = 'true'
    }
    $chatter = 'true'
    $disableChat = '0'
    if (-not (Test-T2True (Get-T2ServerValue 'bot_chatter' 'true'))) {
        $chatter = 'false'
        $disableChat = '1'
    }
    $replacements = @{
        '__SERVER_NAME__'         = (Get-T2ServerValue 'server_name' 'Home CTF')
        '__PORT__'                = (Get-T2ServerValue 'port' '28000')
        '__MAX_PLAYERS__'         = (Get-T2ServerValue 'max_players' '24')
        '__BOT_COUNT__'           = "$bots"
        '__BOTS_ENABLED__'        = $enabled
        '__BOT_DIFFICULTY_MIN__'  = (Get-T2BotDifficultyMin)
        '__BOT_DIFFICULTY_MAX__'  = (Get-T2BotDifficultyMax)
        '__AI_DISABLE_CHAT__'     = $disableChat
        '__BOT_CHATTER__'         = $chatter
        '__BOT_PROFILES__'        = (Get-T2BotProfiles)
        '__START_MAP__'           = (Get-T2FirstMap $maps)
        '__MISSION_TYPE__'        = (Get-T2ServerValue 'mission_type' 'CTF')
        '__TIME_LIMIT__'          = (Get-T2ServerValue 'time_limit' '30')
        '__TEAM_DAMAGE__'         = (Get-T2ServerValue 'team_damage' '0')
        '__ADMIN_PASSWORD__'      = (Get-T2LocalValue 'ADMIN_PASSWORD')
        '__GAME_PASSWORD__'       = (Get-T2LocalValue 'GAME_PASSWORD')
        '__TN_MASTER__'           = $master
        '__TN_BEAT__'             = $beat
        '__PLAYING_ONLINE__'      = $online
        '__ADVERTISE__'           = $advertise
        '__MAP_COUNT__'           = "$(Get-T2MapCount $maps)"
        '__MAP_LINES__'           = (Get-T2MapLines $maps)
    }
    foreach ($key in $replacements.Keys) {
        $text = $text.Replace($key, [string]$replacements[$key])
    }
    if ($text.Contains('__')) { throw 'A generated script still has an unfilled placeholder.' }
    return $text
}

function Get-T2BaseDir {
    param([string]$GameDir)
    $base = Join-Path $GameDir 'base'
    if (Test-Path -LiteralPath $base) { return $base }
    $alt = Join-Path $GameDir 'Base'
    if (Test-Path -LiteralPath $alt) { return $alt }
    return $base
}

function Get-T2ModDir {
    param([string]$GameDir)
    if ((Get-T2BotPack) -eq 'advbasebots') {
        return (Join-Path $GameDir 'advbasebots')
    }
    return (Get-T2BaseDir $GameDir)
}

function Write-T2RenderedFiles {
    param([Parameter(Mandatory = $true)][string]$GameDir)
    if (-not (Get-T2LocalValue 'ADMIN_PASSWORD') -or -not (Get-T2LocalValue 'GAME_PASSWORD')) {
        throw 'Passwords are missing. Run setup first.'
    }
    $configDir = Get-T2ConfigDir
    $root = Get-T2ProjectRoot
    $prefsTemplate = Join-Path $configDir 'ServerPrefs.cs.template'
    $autoTemplate = Join-Path $configDir 'autoexec.cs.template'
    if (-not (Test-Path -LiteralPath $prefsTemplate)) {
        $prefsTemplate = Join-Path $root 'config\ServerPrefs.cs.template'
        $autoTemplate = Join-Path $root 'config\autoexec.cs.template'
    }
    $base = Get-T2ModDir $GameDir
    $prefsDir = Join-Path $base 'prefs'
    $autoDir = Join-Path $base 'scripts\autoexec'
    New-Item -ItemType Directory -Force -Path $prefsDir, $autoDir | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText((Join-Path $prefsDir 'ServerPrefs.cs'), (Get-T2FilledTemplate $prefsTemplate), $utf8)
    [System.IO.File]::WriteAllText((Join-Path $autoDir 'zz-home-server.cs'), (Get-T2FilledTemplate $autoTemplate), $utf8)
    $join = Join-Path $autoDir 'zz-join-local.cs'
    if (Test-Path -LiteralPath $join) { Remove-Item -LiteralPath $join -Force }
    return (Get-T2FirstMap (Get-T2ServerValue 'maps' ''))
}

function Get-T2LaunchArgs {
    $map = Get-T2FirstMap (Get-T2ServerValue 'maps' '')
    $type = Get-T2ServerValue 'mission_type' 'CTF'
    $bots = Get-T2ServerValue 'bot_count' '20'
    $mod = Get-T2ModName
    $launch = "-dedicated -mod $mod -mission $map $type -bot $bots"
    if (Test-T2True (Get-T2ServerValue 'advertise' 'false')) {
        $launch = "-online $launch"
    }
    return $launch
}

function Write-T2JoinScript {
    param([Parameter(Mandatory = $true)][string]$GameDir)
    $pass = Get-T2LocalValue 'GAME_PASSWORD'
    Test-T2TorqueText 'game password' $pass
    $address = '127.0.0.1:{0}' -f (Get-T2ServerValue 'port' '28000')
    $base = Get-T2ModDir $GameDir
    $autoDir = Join-Path $base 'scripts\autoexec'
    New-Item -ItemType Directory -Force -Path $autoDir | Out-Null
    $file = Join-Path $autoDir 'zz-join-local.cs'
    $text = @"
// One-shot local join. A dedicated server ignores this file.
// JoinGame is defined later in GameGui.cs, so this waits until the LAN shell is up.
// JoinGame reads `$JoinGamePassword.
if (`$LaunchMode `$= "DedicatedServer")
   return;
deleteFile("scripts/autoexec/zz-join-local.cs");
`$HomeJoinAddress = "$address";
`$JoinGamePassword = "$pass";
`$PlayingOnline = false;
function HomeJoinAttempt()
{
   JoinGame(`$HomeJoinAddress);
}
schedule(8000, 0, "HomeJoinAttempt");
"@
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($file, $text, $utf8)
}

function Test-T2Install {
    param([string]$Root)
    if (-not $Root -or -not (Test-Path -LiteralPath $Root)) { return $false }
    $exe = Join-Path $Root 'Tribes2.exe'
    if (-not (Test-Path -LiteralPath $exe)) { return $false }
    $base = Join-Path $Root 'base'
    if (-not (Test-Path -LiteralPath $base)) {
        $base = Join-Path $Root 'Base'
        if (-not (Test-Path -LiteralPath $base)) { return $false }
    }
    return $true
}

function Get-T2FileHashHex {
    param([string]$Path, [string]$Algorithm)
    return (Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash.ToLowerInvariant()
}

function Test-T2Download {
    param(
        [string]$Path,
        [int64]$Size,
        [string]$Sha256,
        [string]$Md5 = ''
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    if ((Get-Item -LiteralPath $Path).Length -ne $Size) { return $false }
    if ((Get-T2FileHashHex -Path $Path -Algorithm SHA256) -ne $Sha256.ToLowerInvariant()) { return $false }
    if ($Md5 -and (Get-T2FileHashHex -Path $Path -Algorithm MD5) -ne $Md5.ToLowerInvariant()) { return $false }
    return $true
}

function Invoke-T2Download {
    param([string]$Url, [string]$Destination)
    $dir = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    $partial = "$Destination.partial"
    Write-T2Log "Downloading $Url"
    & curl.exe -fL --retry 4 --retry-delay 2 -A 'tribes2-server' -o $partial $Url
    if ($LASTEXITCODE -ne 0) {
        if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial -Force }
        throw "Download failed: $Url"
    }
    Move-Item -LiteralPath $partial -Destination $Destination -Force
}

function Get-T2VerifiedFile {
    param(
        [string]$Destination,
        [int64]$Size,
        [string]$Sha256,
        [string]$Md5,
        [string]$Url
    )
    if (Test-T2Download -Path $Destination -Size $Size -Sha256 $Sha256 -Md5 $Md5) {
        Write-T2Log "Using cached $(Split-Path -Leaf $Destination)"
        return
    }
    if (Test-Path -LiteralPath $Destination) { Remove-Item -LiteralPath $Destination -Force }
    try {
        Invoke-T2Download -Url $Url -Destination $Destination
        if (Test-T2Download -Path $Destination -Size $Size -Sha256 $Sha256 -Md5 $Md5) { return }
        Write-T2Log 'That copy failed the checksum. Not using it.'
    }
    catch {
        Write-T2Log $_.Exception.Message
    }
    if (Test-Path -LiteralPath $Destination) { Remove-Item -LiteralPath $Destination -Force }
    throw "Could not download $(Split-Path -Leaf $Destination) from $Url."
}

function Get-T2AdvBotsMarkerPath {
    param([string]$Root)
    return (Join-Path $Root 'advbasebots\tribes2-server-botpack.txt')
}

function Test-T2AdvBotsPresent {
    param([string]$Root)
    $marker = Get-T2AdvBotsMarkerPath $Root
    if (-not (Test-Path -LiteralPath $marker)) { return $false }
    $id = (Get-Content -LiteralPath $marker -TotalCount 1).Trim()
    if ($id -ne $script:T2AdvBotsMarker) { return $false }
    return (Test-Path -LiteralPath (Join-Path $Root 'advbasebots\morebots.vl2'))
}

function Install-T2AdvBotPack {
    param([Parameter(Mandatory = $true)][string]$GameDir)
    if ((Get-T2BotPack) -ne 'advbasebots') {
        Write-T2Log 'bot_pack=stock. Leaving the original Base bots in place.'
        return
    }
    if (Test-T2AdvBotsPresent $GameDir) {
        Write-T2Log 'Advanced Bot Maps v1.2 is already installed.'
        return
    }
    $cache = Join-Path (Get-T2ProjectRoot) 'cache'
    if ($env:T2_CACHE_DIR) { $cache = $env:T2_CACHE_DIR }
    $archive = Join-Path $cache $script:T2AdvBotsName
    Write-T2Log 'Downloading Advanced Bot Maps for Base v1.2 from the TribesNEXT attachment.'
    Get-T2VerifiedFile -Destination $archive -Size $script:T2AdvBotsSize -Sha256 $script:T2AdvBotsSha256 -Url $script:T2AdvBotsUrl
    $stage = Join-Path ([System.IO.Path]::GetTempPath()) ("t2-advbots-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    try {
        Expand-Archive -LiteralPath $archive -DestinationPath $stage -Force
        $src = Join-Path $stage 'Tribes2InstallFolder\GameData\advbasebots'
        if (-not (Test-Path -LiteralPath $src)) {
            throw 'The bot pack zip did not contain GameData\advbasebots.'
        }
        $dest = Join-Path $GameDir 'advbasebots'
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Copy-Item -Path (Join-Path $src '*') -Destination $dest -Recurse -Force
        # The pack ships a full ClientPrefs dump and its own ServerPrefs.
        # Keep the maps and AI scripts. This setup writes ServerPrefs itself.
        $prefs = Join-Path $dest 'prefs'
        if (Test-Path -LiteralPath (Join-Path $prefs 'ClientPrefs.cs')) {
            Remove-Item -LiteralPath (Join-Path $prefs 'ClientPrefs.cs') -Force
        }
        Set-Content -LiteralPath (Get-T2AdvBotsMarkerPath $GameDir) -Value $script:T2AdvBotsMarker -Encoding ascii
        Write-T2Log "Installed Advanced Bot Maps into $dest"
    }
    finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}

function Get-T2PatchMarkerPath {
    param([string]$Root)
    return (Join-Path $Root 'tribes2-server-patch.txt')
}

function Test-T2PatchPresent {
    param([string]$Root, [string]$Choice)
    if ($Choice -eq 'preview') {
        return (Test-Path -LiteralPath (Join-Path $Root 'IFC22.dll'))
    }
    return (Test-Path -LiteralPath (Join-Path $Root 't2dll.dll'))
}

function Get-T2DefaultGameDir {
    if ($env:T2_GAME_DIR) { return $env:T2_GAME_DIR }
    return (Join-Path (Get-T2ProjectRoot) 'game')
}

function Get-T2WiseLayout {
    $configDir = Get-T2ConfigDir
    $path = Join-Path $configDir 'wise-layout.txt'
    if (-not (Test-Path -LiteralPath $path)) {
        $path = Join-Path (Get-T2ProjectRoot) 'config\wise-layout.txt'
    }
    if (-not (Test-Path -LiteralPath $path)) { throw "Missing $path" }
    $map = @{}
    foreach ($line in (Get-Content -LiteralPath $path)) {
        $trimmed = $line.TrimEnd("`r")
        if ($trimmed -match '^\s*#' -or $trimmed -match '^\s*$') { continue }
        $tab = $trimmed.IndexOf("`t")
        if ($tab -lt 1) { throw "Bad layout line: $trimmed" }
        $base = $trimmed.Substring(0, $tab)
        $rel = $trimmed.Substring($tab + 1)
        if ($rel.Contains('..') -or $rel.StartsWith('/') -or $rel.StartsWith('\')) {
            throw "Layout path escapes the game folder: $rel"
        }
        $map[$base.ToLowerInvariant()] = $rel
    }
    if ($map.Count -lt 1) { throw 'The layout file is empty.' }
    return $map
}

function Copy-T2WiseLayout {
    param(
        [Parameter(Mandatory = $true)][string]$FlatDir,
        [Parameter(Mandatory = $true)][string]$GameDir
    )
    $map = Get-T2WiseLayout
    if (-not (Test-Path -LiteralPath $FlatDir)) { throw "Missing extract folder $FlatDir" }
    New-Item -ItemType Directory -Force -Path $GameDir | Out-Null
    $copied = 0
    foreach ($file in (Get-ChildItem -LiteralPath $FlatDir -File)) {
        $key = $file.Name.ToLowerInvariant()
        if (-not $map.ContainsKey($key)) { continue }
        $rel = $map[$key] -replace '/', '\'
        $dest = Join-Path $GameDir $rel
        $parent = Split-Path -Parent $dest
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Force -Path $parent | Out-Null
        }
        Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
        $copied++
    }
    if ($copied -ne $map.Count) {
        throw "The extract is missing files. Copied $copied of $($map.Count)."
    }
    $exe = Join-Path $GameDir 'Tribes2.exe'
    if (-not (Test-Path -LiteralPath $exe)) { throw 'Tribes2.exe was not laid out.' }
    $size = (Get-Item -LiteralPath $exe).Length
    if ($size -ne $script:T2ExeSize) { throw "Tribes2.exe size was $size, expected $($script:T2ExeSize)." }
    $sha = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($sha -ne $script:T2ExeSha256) { throw 'Tribes2.exe did not match the expected hash.' }
}

function Read-T2ServerConfig {
    Read-T2ConfFile -Path (Join-Path (Get-T2ConfigDir) 'server.conf') -Target $script:ServerConf
    $envFile = Join-Path (Get-T2ConfigDir) 'local.env'
    if (-not (Test-Path -LiteralPath $envFile)) {
        throw 'No local.env yet. Run windows\setup.ps1 first.'
    }
    Read-T2ConfFile -Path $envFile -Target $script:LocalConf
}
