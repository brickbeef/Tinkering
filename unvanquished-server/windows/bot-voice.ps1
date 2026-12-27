# Bot mumble speech for the Unvanquished home server.
# Tails home-server/game/games.log. When a bot's chat line (Say / SayTeam) shows up,
# it plays a short mumble in that bot's voice: a deeper marine radio voice with
# squelch clicks for Humans, a higher chittering bio voice for Aliens.
# Each bot name gets its own pitch, and longer messages get more syllables.
# Started hidden by start-server.ps1 and join-server.ps1. Exits when the server stops.
# Uses only Windows PowerShell and .NET (System.Media.SoundPlayer).
[CmdletBinding()]
param(
    # Build the syllable banks, then exit.
    [switch]$GenerateOnly,
    # Render one mumble WAV per demo line and play each one. For testing.
    [switch]$Demo,
    # With -Demo, write the WAVs but do not play them.
    [switch]$Silent,
    # Also keep a copy of every rendered utterance WAV in this folder (testing).
    [string]$SaveDir = ''
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$SampleRate = 22050
$CR = [string][char]13
$projectRoot = Get-UnvProjectRoot
$workDir = Join-Path $projectRoot 'cache\bot-voice'
$bankDir = Join-Path $workDir 'bank'
$logFile = Join-Path $workDir 'bot-voice.log'
$bankVersion = 'v1'

function Write-VoiceLog {
    param([string]$Message)
    try {
        $line = '{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
        Add-Content -LiteralPath $logFile -Value $line -Encoding ascii
    }
    catch { }
}

# ---------------------------------------------------------------- synthesis

$script:RngState = 0x2545F491

function Get-VoiceNoise {
    $script:RngState = ($script:RngState -bxor (($script:RngState -shl 13) -band 0xFFFFFFFF)) -band 0xFFFFFFFF
    $script:RngState = ($script:RngState -bxor ($script:RngState -shr 17)) -band 0xFFFFFFFF
    $script:RngState = ($script:RngState -bxor (($script:RngState -shl 5) -band 0xFFFFFFFF)) -band 0xFFFFFFFF
    return (($script:RngState / 2147483648.0) - 1.0)
}

function New-Resonator {
    param([double]$Frequency, [double]$Bandwidth)
    $c = -[Math]::Exp(-2.0 * [Math]::PI * $Bandwidth / $SampleRate)
    $b = 2.0 * [Math]::Exp(-[Math]::PI * $Bandwidth / $SampleRate) * [Math]::Cos(2.0 * [Math]::PI * $Frequency / $SampleRate)
    return @{ A = (1.0 - $b - $c); B = $b; C = $c; Y1 = 0.0; Y2 = 0.0 }
}

function Invoke-Resonator {
    param($R, [double]$X)
    $y = $R.A * $X + $R.B * $R.Y1 + $R.C * $R.Y2
    $R.Y2 = $R.Y1
    $R.Y1 = $y
    return $y
}

# Vowel formants (F1, F2, F3 with bandwidths), same alphabet model as the
# Space Hulk squad vox (basteez/mumble-speech style).
$Vowels = @{
    a = @(@(850.0, 90.0), @(1400.0, 110.0), @(2800.0, 170.0))
    e = @(@(450.0, 80.0), @(2200.0, 110.0), @(2900.0, 170.0))
    i = @(@(310.0, 70.0), @(2600.0, 120.0), @(3300.0, 200.0))
    o = @(@(500.0, 80.0), @(900.0, 100.0), @(2800.0, 170.0))
    u = @(@(340.0, 70.0), @(800.0, 100.0), @(2700.0, 170.0))
}

function New-Syllable {
    param(
        [string]$Voice,
        [string]$Vowel,
        [double]$Duration,
        [double]$Pitch
    )
    $n = [int]($SampleRate * $Duration)
    $tract = @()
    foreach ($f in $Vowels[$Vowel]) {
        $bw = $f[1]
        if ($Voice -eq 'alien') { $bw = $bw * 0.8 }
        $tract += ,(New-Resonator -Frequency $f[0] -Bandwidth $bw)
    }
    $glide = [Math]::Pow(2.0, -1.5 / 12.0)
    $step = [Math]::Pow($glide, 1.0 / [Math]::Max($n, 1))
    $freq = $Pitch
    $phase = 0.0
    $attack = [int](0.006 * $SampleRate)
    $release = [int](0.018 * $SampleRate)
    if ($Voice -eq 'alien') {
        $attack = [int](0.003 * $SampleRate)
        $release = [int](0.012 * $SampleRate)
    }
    $out = New-Object double[] $n
    for ($i = 0; $i -lt $n; $i++) {
        if ($Voice -eq 'alien') {
            # Narrow pulse train plus a little breath, for a dry chitter.
            $src = -0.35
            if ($phase -lt 0.18) { $src = 1.0 }
            $src += 0.12 * (Get-VoiceNoise)
            # Fast vibrato gives the chirp.
            $vib = 1.0 + 0.06 * [Math]::Sin(2.0 * [Math]::PI * 38.0 * $i / $SampleRate)
            $phase += ($freq * $vib) / $SampleRate
        }
        else {
            # Sawtooth through a radio band, like the squad vox.
            $src = 2.0 * $phase - 1.0
            $phase += $freq / $SampleRate
        }
        if ($phase -ge 1.0) { $phase -= 1.0 }
        $freq *= $step
        $x = $src
        foreach ($r in $tract) { $x = Invoke-Resonator -R $r -X $x }
        $env = 1.0
        if ($i -lt $attack) { $env = $i / [Math]::Max($attack, 1) }
        elseif ($i -gt $n - $release) { $env = ($n - $i) / [Math]::Max($release, 1) }
        $out[$i] = $x * $env * 0.22
    }
    return ,$out
}

function New-HumanSquelch {
    param([double]$Duration, [bool]$Rising)
    $n = [int]($SampleRate * $Duration)
    $out = New-Object double[] $n
    $tone = 920.0
    if ($Rising) { $tone = 1800.0 }
    for ($i = 0; $i -lt $n; $i++) {
        $noise = Get-VoiceNoise
        $t = $i / [Math]::Max($n - 1, 1)
        $env = 1.0 - $t
        if ($Rising) { $env = $t }
        $click = [Math]::Sin(2.0 * [Math]::PI * $tone * $i / $SampleRate)
        $out[$i] = ($noise * 0.35 + $click * 0.25) * $env
    }
    return ,$out
}

function New-AlienClick {
    param([double]$Duration, [bool]$Rising)
    # Two or three short mandible ticks.
    $n = [int]($SampleRate * $Duration)
    $out = New-Object double[] $n
    $ticks = 3
    if ($Rising) { $ticks = 2 }
    $tickLen = [int]($SampleRate * 0.006)
    for ($k = 0; $k -lt $ticks; $k++) {
        $start = [int](($k + 0.2) * $n / ($ticks + 0.2))
        $base = 2600.0 + 700.0 * $k
        if (-not $Rising) { $base = 3200.0 - 600.0 * $k }
        for ($j = 0; $j -lt $tickLen -and ($start + $j) -lt $n; $j++) {
            $env = 1.0 - ($j / $tickLen)
            $tone = [Math]::Sin(2.0 * [Math]::PI * $base * $j / $SampleRate)
            $out[$start + $j] += ($tone * 0.55 + (Get-VoiceNoise) * 0.35) * $env * $env
        }
    }
    return ,$out
}

function Write-VoiceWav {
    param([string]$Path, [double[]]$Samples, [double]$Gain = 1.0)
    $peak = 0.0
    foreach ($s in $Samples) { $a = [Math]::Abs($s); if ($a -gt $peak) { $peak = $a } }
    $scale = $Gain
    if ($peak * $Gain -gt 0.86) { $scale = 0.86 / $peak }
    $count = $Samples.Length
    $stream = [System.IO.File]::Create($Path)
    $writer = New-Object System.IO.BinaryWriter($stream)
    try {
        $dataLen = $count * 2
        $writer.Write([System.Text.Encoding]::ASCII.GetBytes('RIFF'))
        $writer.Write([int](36 + $dataLen))
        $writer.Write([System.Text.Encoding]::ASCII.GetBytes('WAVE'))
        $writer.Write([System.Text.Encoding]::ASCII.GetBytes('fmt '))
        $writer.Write([int]16)
        $writer.Write([int16]1)
        $writer.Write([int16]1)
        $writer.Write([int]$SampleRate)
        $writer.Write([int]($SampleRate * 2))
        $writer.Write([int16]2)
        $writer.Write([int16]16)
        $writer.Write([System.Text.Encoding]::ASCII.GetBytes('data'))
        $writer.Write([int]$dataLen)
        foreach ($s in $Samples) {
            $v = [int][Math]::Round($s * $scale * 32767.0)
            if ($v -gt 32767) { $v = 32767 }
            if ($v -lt -32767) { $v = -32767 }
            $writer.Write([int16]$v)
        }
    }
    finally {
        $writer.Close()
        $stream.Close()
    }
}

function Read-VoiceWav {
    param([string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $count = [int](($bytes.Length - 44) / 2)
    $out = New-Object double[] $count
    for ($i = 0; $i -lt $count; $i++) {
        $out[$i] = [BitConverter]::ToInt16($bytes, 44 + $i * 2) / 32767.0
    }
    return ,$out
}

# Pitch buckets: each bot name maps to one of five pitches per voice.
$HumanPitches = @(104.0, 116.0, 128.0, 140.0, 152.0)
$AlienPitches = @(230.0, 262.0, 296.0, 332.0, 372.0)
$VowelNames = @('a', 'e', 'i', 'o', 'u')

function Initialize-VoiceBanks {
    if (-not (Test-Path -LiteralPath $bankDir)) {
        New-Item -ItemType Directory -Force -Path $bankDir | Out-Null
    }
    $stamp = Join-Path $bankDir 'version.txt'
    $complete = (Test-Path -LiteralPath $stamp) -and ((Get-Content -LiteralPath $stamp -TotalCount 1) -eq $bankVersion)
    if ($complete) {
        foreach ($voice in 'human', 'alien') {
            foreach ($part in 'on', 'off') {
                if (-not (Test-Path -LiteralPath (Join-Path $bankDir ('{0}_{1}.wav' -f $voice, $part)))) { $complete = $false }
            }
            for ($p = 0; $p -lt 5; $p++) {
                foreach ($v in $VowelNames) {
                    if (-not (Test-Path -LiteralPath (Join-Path $bankDir ('{0}_{1}_{2}.wav' -f $voice, $p, $v)))) { $complete = $false }
                }
            }
        }
    }
    if ($complete) { return $false }

    Write-VoiceWav -Path (Join-Path $bankDir 'human_on.wav') -Samples (New-HumanSquelch -Duration 0.028 -Rising $true)
    Write-VoiceWav -Path (Join-Path $bankDir 'human_off.wav') -Samples (New-HumanSquelch -Duration 0.024 -Rising $false)
    Write-VoiceWav -Path (Join-Path $bankDir 'alien_on.wav') -Samples (New-AlienClick -Duration 0.030 -Rising $true)
    Write-VoiceWav -Path (Join-Path $bankDir 'alien_off.wav') -Samples (New-AlienClick -Duration 0.036 -Rising $false)
    for ($p = 0; $p -lt 5; $p++) {
        foreach ($v in $VowelNames) {
            Write-VoiceWav -Path (Join-Path $bankDir ('human_{0}_{1}.wav' -f $p, $v)) -Samples (New-Syllable -Voice human -Vowel $v -Duration 0.085 -Pitch $HumanPitches[$p])
            Write-VoiceWav -Path (Join-Path $bankDir ('alien_{0}_{1}.wav' -f $p, $v)) -Samples (New-Syllable -Voice alien -Vowel $v -Duration 0.058 -Pitch $AlienPitches[$p])
        }
    }
    Set-Content -LiteralPath $stamp -Value $bankVersion -Encoding ascii
    return $true
}

$script:BankCache = @{}

function Get-BankSamples {
    param([string]$Name)
    if (-not $script:BankCache.ContainsKey($Name)) {
        $script:BankCache[$Name] = Read-VoiceWav -Path (Join-Path $bankDir ($Name + '.wav'))
    }
    return ,$script:BankCache[$Name]
}

function Get-NameHash {
    param([string]$Name)
    $h = 5381
    foreach ($ch in $Name.ToLowerInvariant().ToCharArray()) {
        $h = (($h * 33) + [int]$ch) % 1000003
    }
    return $h
}

function Get-SyllableCount {
    param([string]$Text)
    $words = @($Text -split '\s+' | Where-Object { $_ })
    $count = [int][Math]::Ceiling($words.Count * 0.8)
    if ($count -lt 2) { $count = 2 }
    if ($count -gt 9) { $count = 9 }
    return $count
}

function Add-Samples {
    param([System.Collections.Generic.List[double]]$Target, [double[]]$Source, [double]$Gain)
    foreach ($s in $Source) { $Target.Add($s * $Gain) }
}

function Add-Silence {
    param([System.Collections.Generic.List[double]]$Target, [double]$Seconds)
    $n = [int]($SampleRate * $Seconds)
    for ($i = 0; $i -lt $n; $i++) { $Target.Add(0.0) }
}

function New-MumbleUtterance {
    param(
        [string]$Voice,
        [string]$Name,
        [string]$Text,
        [string]$Path
    )
    $bucket = (Get-NameHash -Name $Name) % 5
    $rnd = New-Object System.Random ((Get-NameHash -Name ($Name + '|' + $Text)))
    $count = Get-SyllableCount -Text $Text
    $buf = New-Object 'System.Collections.Generic.List[double]'
    if ($Voice -eq 'alien') {
        Add-Samples -Target $buf -Source (Get-BankSamples 'alien_on') -Gain 0.55
        Add-Silence -Target $buf -Seconds 0.015
        for ($k = 0; $k -lt $count; $k++) {
            $v = $VowelNames[$rnd.Next(0, 5)]
            Add-Samples -Target $buf -Source (Get-BankSamples ('alien_{0}_{1}' -f $bucket, $v)) -Gain 0.75
            $gap = 0.018 + 0.014 * $rnd.NextDouble()
            # Occasional mandible tick inside longer phrases.
            if ($count -gt 4 -and $k -eq [int][Math]::Floor($count / 2)) {
                Add-Silence -Target $buf -Seconds 0.01
                Add-Samples -Target $buf -Source (Get-BankSamples 'alien_off') -Gain 0.35
            }
            Add-Silence -Target $buf -Seconds $gap
        }
        Add-Samples -Target $buf -Source (Get-BankSamples 'alien_off') -Gain 0.5
    }
    else {
        Add-Samples -Target $buf -Source (Get-BankSamples 'human_on') -Gain 0.55
        Add-Silence -Target $buf -Seconds 0.02
        for ($k = 0; $k -lt $count; $k++) {
            $v = $VowelNames[$rnd.Next(0, 5)]
            Add-Samples -Target $buf -Source (Get-BankSamples ('human_{0}_{1}' -f $bucket, $v)) -Gain 0.8
            Add-Silence -Target $buf -Seconds (0.022 + 0.012 * $rnd.NextDouble())
        }
        Add-Samples -Target $buf -Source (Get-BankSamples 'human_off') -Gain 0.5
    }
    Write-VoiceWav -Path $Path -Samples ($buf.ToArray())
    return [pscustomobject]@{
        Voice     = $Voice
        Name      = $Name
        Bucket    = $bucket
        Syllables = $count
        Seconds   = [Math]::Round($buf.Count / $SampleRate, 3)
        Path      = $Path
    }
}

function Remove-ColorCodes {
    param([string]$Text)
    if (-not $Text) { return '' }
    $t = $Text -replace '\^(?:x[0-9A-Fa-f]{3}|.)', ''
    return $t.Trim()
}

# ---------------------------------------------------------------- main

if (-not (Test-Path -LiteralPath $workDir)) {
    New-Item -ItemType Directory -Force -Path $workDir | Out-Null
}

$built = Initialize-VoiceBanks
if ($built) { Write-VoiceLog 'Generated mumble syllable banks.' }

if ($GenerateOnly) {
    $files = @(Get-ChildItem -LiteralPath $bankDir -Filter *.wav)
    Write-Output ('banks: {0} wav files in {1} (rebuilt: {2})' -f $files.Count, $bankDir, $built)
    return
}

if ($Demo) {
    if (-not $SaveDir) { $SaveDir = Join-Path $workDir 'demo' }
    if (-not (Test-Path -LiteralPath $SaveDir)) { New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null }
    $demoLines = @(
        @('human', 'Brick', 'building up the base, cover me'),
        @('human', 'Beef', 'base is taking hits, get back here'),
        @('human', 'NightShift', 'contact, guns up'),
        @('alien', 'Skulk', 'eggs first, then we hunt'),
        @('alien', 'Fade', 'they are hitting the base, defend the overmind'),
        @('alien', 'Shade', 'prey spotted, swarm them')
    )
    $i = 0
    foreach ($d in $demoLines) {
        $i++
        $path = Join-Path $SaveDir ('demo{0}_{1}_{2}.wav' -f $i, $d[0], $d[1])
        $u = New-MumbleUtterance -Voice $d[0] -Name $d[1] -Text $d[2] -Path $path
        Write-Output ('demo {0}: voice={1} name={2} pitch_bucket={3} syllables={4} seconds={5} file={6}' -f $i, $u.Voice, $u.Name, $u.Bucket, $u.Syllables, $u.Seconds, $u.Path)
        if (-not $Silent) {
            $p = New-Object System.Media.SoundPlayer $path
            $p.PlaySync()
            Start-Sleep -Milliseconds 250
        }
    }
    return
}

$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\UnvanquishedBotVoice', [ref]$createdNew)
if (-not $createdNew) {
    Write-VoiceLog 'Another bot voice watcher is already running. Exiting.'
    $mutex.Dispose()
    return
}

try {
    Read-UnvServerConfig
    $install = Get-UnvLocalValue 'UNV_INSTALL'
    $pidFile = Get-UnvPidFile $install
    $gamesLog = Join-Path (Get-UnvHomePath -GameDir $install -Name 'home-server') 'game\games.log'

    function Get-WatchedServerId {
        if (-not (Test-Path -LiteralPath $pidFile)) { return 0 }
        $raw = (Get-Content -LiteralPath $pidFile -TotalCount 1)
        if (-not $raw) { return 0 }
        $serverPid = 0
        if (-not [int]::TryParse($raw.Trim(), [ref]$serverPid)) { return 0 }
        $proc = Get-Process -Id $serverPid -ErrorAction SilentlyContinue
        if (-not $proc) { return 0 }
        if ($proc.ProcessName -notmatch '^daemon') { return 0 }
        return $serverPid
    }

    # The pid file appears right after the server process starts. Wait up to 60 s.
    $serverId = 0
    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline) {
        $serverId = Get-WatchedServerId
        if ($serverId) { break }
        Start-Sleep -Milliseconds 500
    }
    if (-not $serverId) {
        Write-VoiceLog 'No running server found. Exiting.'
        return
    }
    Write-VoiceLog ('Watching server pid {0}, log {1}' -f $serverId, $gamesLog)

    $bots = @{}
    $teams = @{}
    $names = @{}
    $pending = New-Object System.Collections.Queue
    $recent = @{}
    $position = [long]-1
    $carry = ''
    $player = $null
    $busyUntil = Get-Date
    $slotFile = 0
    $lastServerCheck = Get-Date
    $utterCount = 0

    # Learn who is a bot from the part of the log written before the watcher started.
    function Read-History {
        if (-not (Test-Path -LiteralPath $gamesLog)) { return }
        $text = ''
        $fs = New-Object System.IO.FileStream($gamesLog, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
        try {
            $sr = New-Object System.IO.StreamReader($fs)
            $text = $sr.ReadToEnd()
            $script:histLen = $fs.Position
        }
        finally { $fs.Close() }
        $lastInit = $text.LastIndexOf('InitGame:')
        if ($lastInit -gt 0) { $text = $text.Substring($lastInit) }
        foreach ($line in ($text -split "\n")) {
            Update-Roster $line.TrimEnd($CR)
        }
    }

    function Update-Roster {
        param([string]$line)
        if ($line -match '^\s*[\d:]+:\d\d\s+InitGame:') {
            $bots.Clear(); $teams.Clear(); $names.Clear()
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ClientConnect:\s+(\d+)\s') {
            $slot = [int]$matches[1]
            $bots[$slot] = $line.TrimEnd().EndsWith('[BOT]')
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ClientDisconnect:\s+(\d+)\s') {
            $slot = [int]$matches[1]
            $bots.Remove($slot)
            $teams.Remove($slot)
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ChangeTeam:\s+(\d+)\s+(\w+):\s*(.*)$') {
            $slot = [int]$matches[1]
            $teams[$slot] = $matches[2].ToLowerInvariant()
            $names[$slot] = Remove-ColorCodes $matches[3].Replace(' switched teams', '')
            return
        }
    }

    $script:histLen = [long]0
    Read-History
    $position = $script:histLen
    Write-VoiceLog ('Roster from history: {0} bot slots' -f @($bots.Keys | Where-Object { $bots[$_] }).Count)

    while ($true) {
        if (((Get-Date) - $lastServerCheck).TotalSeconds -ge 2) {
            $lastServerCheck = Get-Date
            if ((Get-WatchedServerId) -ne $serverId) {
                Write-VoiceLog 'Server stopped. Exiting.'
                break
            }
        }

        if (Test-Path -LiteralPath $gamesLog) {
            $fs = $null
            try {
                $fs = New-Object System.IO.FileStream($gamesLog, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
                $len = $fs.Length
                if ($len -lt $position) {
                    $position = 0
                    $carry = ''
                }
                if ($len -gt $position) {
                    [void]$fs.Seek($position, [System.IO.SeekOrigin]::Begin)
                    $toRead = [int]($len - $position)
                    $bytes = New-Object byte[] $toRead
                    $got = 0
                    while ($got -lt $toRead) {
                        $n = $fs.Read($bytes, $got, $toRead - $got)
                        if ($n -le 0) { break }
                        $got += $n
                    }
                    $position += $got
                    $text = $carry + [System.Text.Encoding]::UTF8.GetString($bytes, 0, $got)
                    $lines = $text -split "\n"
                    $carry = $lines[$lines.Length - 1]
                    for ($li = 0; $li -lt $lines.Length - 1; $li++) {
                        $line = $lines[$li].TrimEnd($CR)
                        if ($line -match '^\s*[\d:]+:\d\d\s+(Say|SayTeam|SayArea|SayAreaTeam):\s+(\d+)\s+"(.*?)":\s?(.*)$') {
                            $slot = [int]$matches[2]
                            $kind = $matches[1]
                            $speaker = Remove-ColorCodes $matches[3]
                            $message = Remove-ColorCodes $matches[4]
                            if ($slot -lt 0) { continue }
                            if (-not ($bots.ContainsKey($slot) -and $bots[$slot])) { continue }
                            $now = Get-Date
                            if ($recent.ContainsKey($slot) -and (($now - $recent[$slot]).TotalSeconds -lt 3)) { continue }
                            $recent[$slot] = $now
                            $voice = 'human'
                            if ($teams.ContainsKey($slot) -and $teams[$slot] -eq 'alien') { $voice = 'alien' }
                            if ($pending.Count -ge 4) { [void]$pending.Dequeue() }
                            $pending.Enqueue([pscustomobject]@{ Voice = $voice; Name = $speaker; Text = $message })
                            Write-VoiceLog ('bot chat: {0} [{1}] {2}: {3}' -f $kind, $voice, $speaker, $message)
                            continue
                        }
                        Update-Roster $line
                    }
                }
            }
            finally {
                if ($fs) { $fs.Close() }
            }
        }

        # Play queued mumbles one after another, without blocking the log tail.
        if ($pending.Count -gt 0 -and (Get-Date) -ge $busyUntil) {
            $item = $pending.Dequeue()
            try {
                $slotFile = 1 - $slotFile
                $path = Join-Path $workDir ('utter{0}.wav' -f $slotFile)
                $u = New-MumbleUtterance -Voice $item.Voice -Name $item.Name -Text $item.Text -Path $path
                if ($SaveDir) {
                    if (-not (Test-Path -LiteralPath $SaveDir)) { New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null }
                    $utterCount++
                    Copy-Item -LiteralPath $path -Destination (Join-Path $SaveDir ('utter{0:D3}_{1}_{2}.wav' -f $utterCount, $item.Voice, ($item.Name -replace '[^\w-]', '_'))) -Force
                }
                if ($player) { $player.Dispose() }
                $player = New-Object System.Media.SoundPlayer $path
                $player.Load()
                $player.Play()
                $busyUntil = (Get-Date).AddSeconds($u.Seconds + 0.2)
                Write-VoiceLog ('mumble: {0} [{1}] pitch_bucket={2} syllables={3} seconds={4}' -f $item.Name, $item.Voice, $u.Bucket, $u.Syllables, $u.Seconds)
            }
            catch {
                Write-VoiceLog ('mumble failed: {0}' -f $_.Exception.Message)
                $busyUntil = (Get-Date).AddMilliseconds(300)
            }
        }

        Start-Sleep -Milliseconds 200
    }
}
finally {
    try { $mutex.ReleaseMutex() } catch { }
    $mutex.Dispose()
}
