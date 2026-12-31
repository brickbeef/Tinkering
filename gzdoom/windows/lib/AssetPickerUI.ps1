# Space Hulk Armory Asset Picker UI (WinForms dialog).
# UTF-8 without BOM.

function Show-SHAssetPicker {
    param(
        [System.Windows.Forms.Form]$OwnerForm,
        [string]$GameDir,
        [System.Collections.IDictionary]$Visuals
    )
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $colBg     = [System.Drawing.Color]::FromArgb(14, 17, 22)
    $colPanel  = [System.Drawing.Color]::FromArgb(22, 27, 35)
    $colCard   = [System.Drawing.Color]::FromArgb(30, 36, 46)
    $colBorder = [System.Drawing.Color]::FromArgb(58, 68, 84)
    $colGold   = [System.Drawing.Color]::FromArgb(218, 178, 84)
    $colText   = [System.Drawing.Color]::FromArgb(232, 236, 242)
    $colMuted  = [System.Drawing.Color]::FromArgb(152, 162, 178)
    $colAccent = [System.Drawing.Color]::FromArgb(72, 148, 224)
    $colGreen  = [System.Drawing.Color]::FromArgb(88, 196, 126)

    $fontTitle = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
    $fontHead  = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $fontBody  = New-Object System.Drawing.Font('Segoe UI', 9)
    $fontSmall = New-Object System.Drawing.Font('Segoe UI', 8.5)
    $fontMono  = New-Object System.Drawing.Font('Consolas', 8.5)

    $activePack = Resolve-SHPackPath -GameDir $GameDir -Kind 'sprite' -Name ([string]$Visuals.spritePack)
    $hasPack = [bool]($activePack -and (Test-Path -LiteralPath $activePack))
    $roles = Get-SHAssetRoles
    $spriteSets = Get-SHAvailableSpriteSets -GameDir $GameDir -ActivePackPath $activePack
    $spriteMap = @{}
    foreach ($sp in $spriteSets) { $spriteMap[$sp.Prefix] = $sp }

    # Working copy of overrides so Cancel discards edits
    $savedOv = Read-SHAssetOverrides -GameDir $GameDir
    $workOv = [ordered]@{}
    foreach ($k in $savedOv.Keys) {
        $workOv[$k] = [ordered]@{ sprite = [string]$savedOv[$k].sprite; height = [int]$savedOv[$k].height }
    }

    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'Armory Asset Picker - Sprites & Sizes'
    $dlg.Size = New-Object System.Drawing.Size(986, 650)
    $dlg.MinimumSize = New-Object System.Drawing.Size(986, 650)
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false
    $dlg.MinimizeBox = $false
    $dlg.StartPosition = 'CenterParent'
    $dlg.BackColor = $colBg
    $dlg.ForeColor = $colText

    $lblHdr = New-Object System.Windows.Forms.Label
    $lblHdr.Text = 'ARMORY ASSET PICKER  (SPRITES & IN-GAME SIZES)'
    $lblHdr.Font = $fontTitle
    $lblHdr.ForeColor = $colGold
    $lblHdr.Location = New-Object System.Drawing.Point(16, 12)
    $lblHdr.Size = New-Object System.Drawing.Size(560, 24)
    $dlg.Controls.Add($lblHdr)

    $lblSub = New-Object System.Windows.Forms.Label
    $lblSub.Font = $fontSmall
    $lblSub.ForeColor = $colMuted
    $lblSub.Location = New-Object System.Drawing.Point(16, 38)
    $lblSub.Size = New-Object System.Drawing.Size(940, 18)
    $dlg.Controls.Add($lblSub)

    # --- LEFT PANE: ROLES ---
    $pnlLeft = New-Object System.Windows.Forms.Panel
    $pnlLeft.Location = New-Object System.Drawing.Point(16, 64)
    $pnlLeft.Size = New-Object System.Drawing.Size(308, 496)
    $pnlLeft.BackColor = $colPanel
    $pnlLeft.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($pnlLeft)

    $lblL = New-Object System.Windows.Forms.Label
    $lblL.Text = '1. SELECT ROLE (UNITS & PROPS)'
    $lblL.Font = $fontHead
    $lblL.ForeColor = $colGold
    $lblL.Location = New-Object System.Drawing.Point(10, 8)
    $lblL.Size = New-Object System.Drawing.Size(286, 20)
    $pnlLeft.Controls.Add($lblL)

    $cmbCat = New-Object System.Windows.Forms.ComboBox
    $cmbCat.DropDownStyle = 'DropDownList'
    $cmbCat.Font = $fontSmall
    $cmbCat.BackColor = $colCard
    $cmbCat.ForeColor = $colText
    $cmbCat.Location = New-Object System.Drawing.Point(10, 32)
    $cmbCat.Size = New-Object System.Drawing.Size(286, 24)
    [void]$cmbCat.Items.AddRange(@('All Categories', 'Squad & Allies', 'Enemies', 'Bosses', 'Props & Pickups', 'Weapons'))
    $cmbCat.SelectedIndex = 0
    $pnlLeft.Controls.Add($cmbCat)

    $txtRoleSearch = New-Object System.Windows.Forms.TextBox
    $txtRoleSearch.Font = $fontSmall
    $txtRoleSearch.BackColor = $colCard
    $txtRoleSearch.ForeColor = $colText
    $txtRoleSearch.BorderStyle = 'FixedSingle'
    $txtRoleSearch.Location = New-Object System.Drawing.Point(10, 62)
    $txtRoleSearch.Size = New-Object System.Drawing.Size(286, 22)
    $pnlLeft.Controls.Add($txtRoleSearch)

    $lstRoles = New-Object System.Windows.Forms.ListBox
    $lstRoles.Font = $fontMono
    $lstRoles.BackColor = $colCard
    $lstRoles.ForeColor = $colText
    $lstRoles.BorderStyle = 'FixedSingle'
    $lstRoles.Location = New-Object System.Drawing.Point(10, 90)
    $lstRoles.Size = New-Object System.Drawing.Size(286, 394)
    $pnlLeft.Controls.Add($lstRoles)

    # --- CENTER PANE: PREVIEW & SIZE ---
    $pnlMid = New-Object System.Windows.Forms.Panel
    $pnlMid.Location = New-Object System.Drawing.Point(336, 64)
    $pnlMid.Size = New-Object System.Drawing.Size(304, 496)
    $pnlMid.BackColor = $colPanel
    $pnlMid.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($pnlMid)

    $lblRoleTitle = New-Object System.Windows.Forms.Label
    $lblRoleTitle.Font = $fontHead
    $lblRoleTitle.ForeColor = $colGold
    $lblRoleTitle.Location = New-Object System.Drawing.Point(12, 8)
    $lblRoleTitle.Size = New-Object System.Drawing.Size(280, 20)
    $pnlMid.Controls.Add($lblRoleTitle)

    $lblRoleMeta = New-Object System.Windows.Forms.Label
    $lblRoleMeta.Font = $fontSmall
    $lblRoleMeta.ForeColor = $colMuted
    $lblRoleMeta.Location = New-Object System.Drawing.Point(12, 30)
    $lblRoleMeta.Size = New-Object System.Drawing.Size(280, 34)
    $pnlMid.Controls.Add($lblRoleMeta)

    $pbPreview = New-Object System.Windows.Forms.PictureBox
    $pbPreview.Location = New-Object System.Drawing.Point(12, 68)
    $pbPreview.Size = New-Object System.Drawing.Size(280, 196)
    $pbPreview.BackColor = $colBg
    $pbPreview.BorderStyle = 'FixedSingle'
    $pbPreview.SizeMode = 'Zoom'
    $pnlMid.Controls.Add($pbPreview)

    $lblSizeRef = New-Object System.Windows.Forms.Label
    $lblSizeRef.Text = 'IN-GAME HEIGHT VS 56u MARINE'
    $lblSizeRef.Font = $fontSmall
    $lblSizeRef.ForeColor = $colGold
    $lblSizeRef.Location = New-Object System.Drawing.Point(12, 272)
    $lblSizeRef.Size = New-Object System.Drawing.Size(280, 18)
    $pnlMid.Controls.Add($lblSizeRef)

    $pbSizeBar = New-Object System.Windows.Forms.PictureBox
    $pbSizeBar.Location = New-Object System.Drawing.Point(12, 292)
    $pbSizeBar.Size = New-Object System.Drawing.Size(280, 86)
    $pbSizeBar.BackColor = $colBg
    $pbSizeBar.BorderStyle = 'FixedSingle'
    $pnlMid.Controls.Add($pbSizeBar)

    $trkHeight = New-Object System.Windows.Forms.TrackBar
    $trkHeight.Location = New-Object System.Drawing.Point(10, 386)
    $trkHeight.Size = New-Object System.Drawing.Size(206, 36)
    $trkHeight.Minimum = 10
    $trkHeight.Maximum = 136
    $trkHeight.TickFrequency = 10
    $trkHeight.BackColor = $colPanel
    $pnlMid.Controls.Add($trkHeight)

    $numHeight = New-Object System.Windows.Forms.NumericUpDown
    $numHeight.Font = $fontBody
    $numHeight.BackColor = $colCard
    $numHeight.ForeColor = $colText
    $numHeight.Location = New-Object System.Drawing.Point(222, 390)
    $numHeight.Size = New-Object System.Drawing.Size(68, 24)
    $numHeight.Minimum = 10
    $numHeight.Maximum = 136
    $pnlMid.Controls.Add($numHeight)

    $lblHeightInfo = New-Object System.Windows.Forms.Label
    $lblHeightInfo.Font = $fontSmall
    $lblHeightInfo.ForeColor = $colMuted
    $lblHeightInfo.Location = New-Object System.Drawing.Point(12, 426)
    $lblHeightInfo.Size = New-Object System.Drawing.Size(280, 20)
    $pnlMid.Controls.Add($lblHeightInfo)

    $btnResetRole = New-Object System.Windows.Forms.Button
    $btnResetRole.Text = 'Reset This Role to Default'
    $btnResetRole.Font = $fontSmall
    $btnResetRole.FlatStyle = 'Flat'
    $btnResetRole.FlatAppearance.BorderColor = $colBorder
    $btnResetRole.BackColor = $colCard
    $btnResetRole.ForeColor = $colText
    $btnResetRole.Location = New-Object System.Drawing.Point(12, 454)
    $btnResetRole.Size = New-Object System.Drawing.Size(280, 30)
    $pnlMid.Controls.Add($btnResetRole)

    # --- RIGHT PANE: SPRITE CHOICES ---
    $pnlRight = New-Object System.Windows.Forms.Panel
    $pnlRight.Location = New-Object System.Drawing.Point(652, 64)
    $pnlRight.Size = New-Object System.Drawing.Size(308, 496)
    $pnlRight.BackColor = $colPanel
    $pnlRight.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($pnlRight)

    $lblR = New-Object System.Windows.Forms.Label
    $lblR.Text = '2. CHOOSE SPRITE SET'
    $lblR.Font = $fontHead
    $lblR.ForeColor = $colGold
    $lblR.Location = New-Object System.Drawing.Point(10, 8)
    $lblR.Size = New-Object System.Drawing.Size(286, 20)
    $pnlRight.Controls.Add($lblR)

    $cmbSprKind = New-Object System.Windows.Forms.ComboBox
    $cmbSprKind.DropDownStyle = 'DropDownList'
    $cmbSprKind.Font = $fontSmall
    $cmbSprKind.BackColor = $colCard
    $cmbSprKind.ForeColor = $colText
    $cmbSprKind.Location = New-Object System.Drawing.Point(10, 32)
    $cmbSprKind.Size = New-Object System.Drawing.Size(286, 24)
    [void]$cmbSprKind.Items.AddRange(@('All Sprites', 'Animated Units (40f)', 'Weapons & Off-Hand', 'Props & Pickups', 'Classic Default'))
    $cmbSprKind.SelectedIndex = 0
    $pnlRight.Controls.Add($cmbSprKind)

    $txtSprSearch = New-Object System.Windows.Forms.TextBox
    $txtSprSearch.Font = $fontSmall
    $txtSprSearch.BackColor = $colCard
    $txtSprSearch.ForeColor = $colText
    $txtSprSearch.BorderStyle = 'FixedSingle'
    $txtSprSearch.Location = New-Object System.Drawing.Point(10, 62)
    $txtSprSearch.Size = New-Object System.Drawing.Size(286, 22)
    $pnlRight.Controls.Add($txtSprSearch)

    $lstSprites = New-Object System.Windows.Forms.ListBox
    $lstSprites.Font = $fontSmall
    $lstSprites.BackColor = $colCard
    $lstSprites.ForeColor = $colText
    $lstSprites.BorderStyle = 'FixedSingle'
    $lstSprites.Location = New-Object System.Drawing.Point(10, 90)
    $lstSprites.Size = New-Object System.Drawing.Size(286, 394)
    $pnlRight.Controls.Add($lstSprites)

    # --- BOTTOM BAR ---
    $btnResetAll = New-Object System.Windows.Forms.Button
    $btnResetAll.Text = 'Reset All to Defaults'
    $btnResetAll.Font = $fontSmall
    $btnResetAll.FlatStyle = 'Flat'
    $btnResetAll.FlatAppearance.BorderColor = $colBorder
    $btnResetAll.BackColor = $colCard
    $btnResetAll.ForeColor = [System.Drawing.Color]::FromArgb(235, 130, 120)
    $btnResetAll.Location = New-Object System.Drawing.Point(16, 570)
    $btnResetAll.Size = New-Object System.Drawing.Size(166, 32)
    $dlg.Controls.Add($btnResetAll)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = 'Cancel'
    $btnCancel.Font = $fontSmall
    $btnCancel.FlatStyle = 'Flat'
    $btnCancel.FlatAppearance.BorderColor = $colBorder
    $btnCancel.BackColor = $colCard
    $btnCancel.ForeColor = $colText
    $btnCancel.DialogResult = 'Cancel'
    $btnCancel.Location = New-Object System.Drawing.Point(716, 570)
    $btnCancel.Size = New-Object System.Drawing.Size(108, 32)
    $dlg.Controls.Add($btnCancel)

    $btnSave = New-Object System.Windows.Forms.Button
    $btnSave.Text = 'Save & Apply'
    $btnSave.Font = $fontHead
    $btnSave.FlatStyle = 'Flat'
    $btnSave.FlatAppearance.BorderColor = $colGold
    $btnSave.BackColor = [System.Drawing.Color]::FromArgb(52, 44, 22)
    $btnSave.ForeColor = $colGold
    $btnSave.Location = New-Object System.Drawing.Point(832, 570)
    $btnSave.Size = New-Object System.Drawing.Size(128, 32)
    $dlg.Controls.Add($btnSave)

    $state = @{
        FilteredRoles   = @()
        FilteredSprites = @()
        CurrentRole     = $null
        Busy            = $false
        OwnedBitmaps    = (New-Object System.Collections.Generic.List[System.Drawing.Bitmap])
    }

    $updateHeader = {
        $cnt = $workOv.Count
        $spName = if ($Visuals.Contains('spritePack')) { [string]$Visuals['spritePack'] } else { '' }
        $chName = if ($Visuals.Contains('chapter')) { [string]$Visuals['chapter'] } else { 'ultramarines' }
        $lblSub.Text = ('Pack: {0}  |  Chapter: {1}  |  Custom overrides: {2}  (Applies on next deploy from Campaign, Skirmish, or Seeds)' -f $spName, $chName, $cnt)
    }

    $drawSizeBar = {
        param([int]$HeightVal, [int]$DefVal, [string]$LabelText)
        $old = $pbSizeBar.Image
        $pbSizeBar.Image = $null
        if ($old) { $old.Dispose() }
        $bmp = New-Object System.Drawing.Bitmap(280, 86)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        try {
            $g.Clear($colBg)
            $maxU = [Math]::Max(96.0, [Math]::Max([double]$HeightVal, 64.0))
            $baseY = 72
            $maxPx = 56.0
            $marH = [int][Math]::Round((56.0 / $maxU) * $maxPx)
            $curH = [int][Math]::Max(4, [Math]::Round(([double]$HeightVal / $maxU) * $maxPx))
            $penLine = New-Object System.Drawing.Pen($colBorder, 1)
            $g.DrawLine($penLine, 8, $baseY, 272, $baseY)
            $brMar = New-Object System.Drawing.SolidBrush($colAccent)
            $brCur = New-Object System.Drawing.SolidBrush($colGold)
            $brTxt = New-Object System.Drawing.SolidBrush($colText)
            $brMut = New-Object System.Drawing.SolidBrush($colMuted)
            $g.FillRectangle($brMar, 24, ($baseY - $marH), 26, $marH)
            $g.FillRectangle($brCur, 74, ($baseY - $curH), 26, $curH)
            $g.DrawString('56u', $fontSmall, $brMut, 22, 4)
            $g.DrawString(($HeightVal.ToString() + 'u'), $fontSmall, $brCur, 72, 4)
            $pct = [int][Math]::Round(([double]$HeightVal / 56.0) * 100.0)
            $g.DrawString(('Marine Ref: 56u'), $fontSmall, $brMut, 118, 18)
            $g.DrawString(('Selected: ' + $HeightVal + 'u (' + $pct + '%)'), $fontSmall, $brTxt, 118, 36)
            $g.DrawString(('Default: ' + $DefVal + 'u'), $fontSmall, $brMut, 118, 54)
            $penLine.Dispose(); $brMar.Dispose(); $brCur.Dispose(); $brTxt.Dispose(); $brMut.Dispose()
        }
        finally { $g.Dispose() }
        $pbSizeBar.Image = $bmp
    }

    $refreshRoleList = {
        param([string]$KeepKey = '')
        $state.Busy = $true
        try {
            $cat = [string]$cmbCat.SelectedItem
            $q = ([string]$txtRoleSearch.Text).Trim().ToLowerInvariant()
            $lstRoles.Items.Clear()
            $list = New-Object System.Collections.Generic.List[hashtable]
            $selIdx = 0
            foreach ($r in $roles) {
                if ($cat -ne 'All Categories' -and $r.Category -ne $cat) { continue }
                if ($q -and ($r.Label.ToLowerInvariant() -notlike ('*' + $q + '*')) -and ($r.Key.ToLowerInvariant() -notlike ('*' + $q + '*'))) { continue }
                $eff = Get-SHRoleEffectiveConfig -Role $r -Overrides $workOv -HasPack $hasPack
                $mark = if ($eff.IsCustom) { '*' } else { ' ' }
                $row = ('{0} {1,-19} {2,-7} {3,3}u' -f $mark, $r.Label.Substring(0, [Math]::Min(19, $r.Label.Length)), $eff.Sprite, $eff.Height)
                $idx = $lstRoles.Items.Add($row)
                $list.Add($r)
                if ($KeepKey -and $r.Key -eq $KeepKey) { $selIdx = $idx }
            }
            $state.FilteredRoles = @($list)
            if ($lstRoles.Items.Count -gt 0) { $lstRoles.SelectedIndex = $selIdx }
        }
        finally { $state.Busy = $false }
    }

    $refreshSpriteList = {
        param([string]$SelectPrefix = '')
        $state.Busy = $true
        try {
            $kindF = [string]$cmbSprKind.SelectedItem
            $q = ([string]$txtSprSearch.Text).Trim().ToLowerInvariant()
            $lstSprites.Items.Clear()
            $list = New-Object System.Collections.Generic.List[hashtable]
            $selIdx = -1
            foreach ($sp in $spriteSets) {
                if ($kindF -eq 'Animated Units (40f)' -and $sp.Kind -ne 'unit') { continue }
                if ($kindF -eq 'Weapons & Off-Hand' -and $sp.Kind -ne 'weapon') { continue }
                if ($kindF -eq 'Props & Pickups' -and $sp.Kind -ne 'prop') { continue }
                if ($kindF -eq 'Classic Default' -and $sp.Kind -ne 'classic') { continue }
                if ($q -and ($sp.Label.ToLowerInvariant() -notlike ('*' + $q + '*'))) { continue }
                $idx = $lstSprites.Items.Add($sp.Label)
                $list.Add($sp)
                if ($SelectPrefix -and $sp.Prefix -eq $SelectPrefix) { $selIdx = $idx }
            }
            $state.FilteredSprites = @($list)
            if ($selIdx -ge 0) { $lstSprites.SelectedIndex = $selIdx }
        }
        finally { $state.Busy = $false }
    }

    $showCurrentRole = {
        $r = $state.CurrentRole
        if ($null -eq $r) { return }
        $state.Busy = $true
        try {
            $eff = Get-SHRoleEffectiveConfig -Role $r -Overrides $workOv -HasPack $hasPack
            $lblRoleTitle.Text = ($r.Label + '  [' + $r.Category + ']')
            $lblRoleMeta.Text = ($r.ActorClass + '  |  ' + $r.Note)
            $trkHeight.Minimum = [int]$r.MinH
            $trkHeight.Maximum = [int]$r.MaxH
            $numHeight.Minimum = [int]$r.MinH
            $numHeight.Maximum = [int]$r.MaxH
            $clampedH = [Math]::Max([int]$r.MinH, [Math]::Min([int]$r.MaxH, [int]$eff.Height))
            $trkHeight.Value = $clampedH
            $numHeight.Value = $clampedH
            $lblHeightInfo.Text = ('Sprite: {0}  |  Height: {1}u  (Default: {2}, {3}u)' -f $eff.Sprite, $clampedH, $r.DefaultSprite, $r.DefaultHeight)
            $lstSprites.Enabled = (-not [bool]$r.SizeOnly)

            $oldImg = $pbPreview.Image
            $pbPreview.Image = $null
            if ($oldImg) { $oldImg.Dispose() }
            $chKey = if ($Visuals.Contains('chapter')) { [string]$Visuals['chapter'] } else { 'ultramarines' }
            $hexKey = if ($Visuals.Contains('customArmorHex')) { [string]$Visuals['customArmorHex'] } else { '#808080' }
            $prev = Get-SHSpritePreviewBitmap -GameDir $GameDir -Role $r -SpritePrefix $eff.Sprite -SpriteMap $spriteMap -ChapterKey $chKey -CustomArmorHex $hexKey
            if ($prev.Bitmap) { $pbPreview.Image = $prev.Bitmap }
            $pbPreview.Refresh()
            & $drawSizeBar $clampedH ([int]$r.DefaultHeight) $r.Label
            $pbSizeBar.Refresh()
            & $updateHeader
        }
        finally { $state.Busy = $false }
        & $refreshSpriteList $eff.Sprite
    }

    $commitEdit = {
        param([string]$NewSprite, [int]$NewHeight)
        $r = $state.CurrentRole
        if ($null -eq $r) { return }
        $defSpr = if ($hasPack -and -not $r.SizeOnly) { [string]$r.DefaultSprite } else { 'CLASSIC' }
        if ($NewSprite -eq $defSpr -and $NewHeight -eq [int]$r.DefaultHeight) {
            if ($workOv.Contains($r.Key)) { $workOv.Remove($r.Key) }
        }
        else {
            $workOv[$r.Key] = [ordered]@{ sprite = $NewSprite; height = $NewHeight }
        }
        & $refreshRoleList $r.Key
        & $showCurrentRole
    }

    $lstRoles.Add_SelectedIndexChanged({
        if ($state.Busy) { return }
        $i = $lstRoles.SelectedIndex
        if ($i -ge 0 -and $i -lt $state.FilteredRoles.Count) {
            $state.CurrentRole = $state.FilteredRoles[$i]
            & $showCurrentRole
        }
    })
    $cmbCat.Add_SelectedIndexChanged({ if (-not $state.Busy) { $k = if ($state.CurrentRole) { $state.CurrentRole.Key } else { '' }; & $refreshRoleList $k; if ($lstRoles.SelectedIndex -ge 0) { $state.CurrentRole = $state.FilteredRoles[$lstRoles.SelectedIndex]; & $showCurrentRole } } })
    $txtRoleSearch.Add_TextChanged({ if (-not $state.Busy) { $k = if ($state.CurrentRole) { $state.CurrentRole.Key } else { '' }; & $refreshRoleList $k; if ($lstRoles.SelectedIndex -ge 0) { $state.CurrentRole = $state.FilteredRoles[$lstRoles.SelectedIndex]; & $showCurrentRole } } })

    $cmbSprKind.Add_SelectedIndexChanged({ if (-not $state.Busy -and $state.CurrentRole) { $eff = Get-SHRoleEffectiveConfig -Role $state.CurrentRole -Overrides $workOv -HasPack $hasPack; & $refreshSpriteList $eff.Sprite } })
    $txtSprSearch.Add_TextChanged({ if (-not $state.Busy -and $state.CurrentRole) { $eff = Get-SHRoleEffectiveConfig -Role $state.CurrentRole -Overrides $workOv -HasPack $hasPack; & $refreshSpriteList $eff.Sprite } })

    $lstSprites.Add_SelectedIndexChanged({
        if ($state.Busy -or $null -eq $state.CurrentRole -or $state.CurrentRole.SizeOnly) { return }
        $i = $lstSprites.SelectedIndex
        if ($i -ge 0 -and $i -lt $state.FilteredSprites.Count) {
            $sp = $state.FilteredSprites[$i]
            & $commitEdit $sp.Prefix ([int]$numHeight.Value)
        }
    })

    $trkHeight.Add_Scroll({
        if ($state.Busy -or $null -eq $state.CurrentRole) { return }
        $eff = Get-SHRoleEffectiveConfig -Role $state.CurrentRole -Overrides $workOv -HasPack $hasPack
        & $commitEdit $eff.Sprite ([int]$trkHeight.Value)
    })

    $numHeight.Add_ValueChanged({
        if ($state.Busy -or $null -eq $state.CurrentRole) { return }
        $eff = Get-SHRoleEffectiveConfig -Role $state.CurrentRole -Overrides $workOv -HasPack $hasPack
        & $commitEdit $eff.Sprite ([int]$numHeight.Value)
    })

    $btnResetRole.Add_Click({
        if ($null -eq $state.CurrentRole) { return }
        if ($workOv.Contains($state.CurrentRole.Key)) { $workOv.Remove($state.CurrentRole.Key) }
        & $refreshRoleList $state.CurrentRole.Key
        & $showCurrentRole
    })

    $btnResetAll.Add_Click({
        $ans = [System.Windows.Forms.MessageBox]::Show('Reset all unit and prop overrides back to built-in defaults?', 'Reset All Overrides', 'YesNo', 'Question')
        if ($ans -eq 'Yes') {
            $workOv.Clear()
            $k = if ($state.CurrentRole) { $state.CurrentRole.Key } else { '' }
            & $refreshRoleList $k
            & $showCurrentRole
        }
    })

    $btnSave.Add_Click({
        Save-SHAssetOverrides -GameDir $GameDir -Overrides $workOv | Out-Null
        $dlg.DialogResult = 'OK'
        $dlg.Close()
    })

    & $refreshRoleList 'magus'
    if ($lstRoles.SelectedIndex -ge 0) {
        $state.CurrentRole = $state.FilteredRoles[$lstRoles.SelectedIndex]
        & $showCurrentRole
    }

    $dlg.CancelButton = $btnCancel
    try {
        if ($null -ne $OwnerForm) { return $dlg.ShowDialog($OwnerForm) }
        return $dlg.ShowDialog()
    }
    finally {
        if ($pbPreview.Image) { $pbPreview.Image.Dispose() }
        if ($pbSizeBar.Image) { $pbSizeBar.Image.Dispose() }
        $dlg.Dispose()
    }
}
