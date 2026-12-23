# GUI for RustDesk Instance Selection
#
# (c) 2024 by suuhm (erweitert um persistente Pfad-Konfiguration)
#
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[string]$global:IPATH = ""
[string]$global:RustDeskExePath = ""

$ConfigDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$ConfigFile = Join-Path -Path $ConfigDir -ChildPath "rustdesk-multi-instance.config.json"

Function Load-Config {
    if (Test-Path -LiteralPath $ConfigFile) {
        try {
            $cfg = Get-Content -LiteralPath $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
            return [PSCustomObject]@{
                RustDeskExePath = [string]$cfg.RustDeskExePath
                InstancePath    = [string]$cfg.InstancePath
            }
        }
        catch {
            Write-Warning "Konnte Config nicht lesen, verwende Standardwerte: $($_.Exception.Message)"
        }
    }

    return [PSCustomObject]@{
        RustDeskExePath = ""
        InstancePath    = ""
    }
}

Function Save-Config {
    Param(
        [string]$RustDeskExePath,
        [string]$InstancePath
    )

    $cfg = [PSCustomObject]@{
        RustDeskExePath = $RustDeskExePath
        InstancePath    = $InstancePath
    }

    $cfg | ConvertTo-Json -Depth 2 | Set-Content -LiteralPath $ConfigFile -Encoding UTF8
}

Function Create-GUI {
    Param(
        [string]$RustDeskExePath = "",
        [string]$InstanzPath = ""
    )

    $global:RustDeskExePath = $RustDeskExePath
    $global:IPATH = $InstanzPath

    $Form = New-Object System.Windows.Forms.Form
    $Form.Text = "RustDesk Multi Instance (c) 2024 by suuhm"
    $Form.Size = New-Object System.Drawing.Size(400, 410)
    $Form.FormBorderStyle = "FixedDialog"
    $Form.MaximizeBox = $false

    $ButtonBrowseRustDesk = New-Object System.Windows.Forms.Button
    $ButtonBrowseRustDesk.Text = "Browse RustDesk.exe"
    $ButtonBrowseRustDesk.Size = New-Object System.Drawing.Size(150, 30)
    $ButtonBrowseRustDesk.Location = New-Object System.Drawing.Point(20, 20)
    $ButtonBrowseRustDesk.add_Click({
        $openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
        $openFileDialog.Filter = "Executable Files (*.exe)|*.exe"
        if ($global:RustDeskExePath -and (Test-Path -LiteralPath $global:RustDeskExePath)) {
            $openFileDialog.InitialDirectory = Split-Path -Path $global:RustDeskExePath -Parent
            $openFileDialog.FileName = Split-Path -Path $global:RustDeskExePath -Leaf
        }
        if ($openFileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $global:RustDeskExePath = $openFileDialog.FileName
            $LabelExe.Text = $global:RustDeskExePath
            Save-Config -RustDeskExePath $global:RustDeskExePath -InstancePath $global:IPATH
        }
    })
    $Form.Controls.Add($ButtonBrowseRustDesk)

    $LabelExe = New-Object System.Windows.Forms.Label
    $LabelExe.Text = if ($global:RustDeskExePath) { $global:RustDeskExePath } else { "Keine rustdesk.exe gewählt" }
    $LabelExe.Size = New-Object System.Drawing.Size(190, 30)
    $LabelExe.Location = New-Object System.Drawing.Point(180, 25)
    $Form.Controls.Add($LabelExe)

    $ButtonBrowseInstanz = New-Object System.Windows.Forms.Button
    $ButtonBrowseInstanz.Text = "Browse Instance Path"
    $ButtonBrowseInstanz.Size = New-Object System.Drawing.Size(150, 30)
    $ButtonBrowseInstanz.Location = New-Object System.Drawing.Point(20, 60)
    $ButtonBrowseInstanz.add_Click({
        $folderBrowserDialog = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($global:IPATH -and (Test-Path -LiteralPath $global:IPATH)) {
            $folderBrowserDialog.SelectedPath = $global:IPATH
        }
        if ($folderBrowserDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $global:IPATH = $folderBrowserDialog.SelectedPath
            $LabelPath.Text = $global:IPATH
            UpdateListView $global:IPATH
            Save-Config -RustDeskExePath $global:RustDeskExePath -InstancePath $global:IPATH
        }
    })
    $Form.Controls.Add($ButtonBrowseInstanz)

        # Stop Button
    $ButtonStop = New-Object System.Windows.Forms.Button
    $ButtonStop.Text = "Stop RustDesk"
    $ButtonStop.Size = New-Object System.Drawing.Size(150, 30)
    $ButtonStop.Location = New-Object System.Drawing.Point(20, 315)
    $ButtonStop.add_Click({
        $procs = Get-Process -Name "rustdesk" -ErrorAction SilentlyContinue
        if (-not $procs) {
            [System.Windows.Forms.MessageBox]::Show("RustDesk läuft aktuell nicht.") | Out-Null
            return
        }

        foreach ($p in $procs) {
            [void]$p.CloseMainWindow()
        }

        Start-Sleep -Milliseconds 800

        $remaining = Get-Process -Name "rustdesk" -ErrorAction SilentlyContinue
        if ($remaining) {
            $answer = [System.Windows.Forms.MessageBox]::Show(
                "RustDesk reagiert noch. Prozess hart beenden?",
                "RustDesk beenden",
                [System.Windows.Forms.MessageBoxButtons]::YesNo
            )
            if ($answer -eq [System.Windows.Forms.DialogResult]::Yes) {
                $remaining | Stop-Process -Force -ErrorAction SilentlyContinue
            }
        }
    })
    $Form.Controls.Add($ButtonStop)


    $LabelPath = New-Object System.Windows.Forms.Label
    $LabelPath.Text = if ($global:IPATH) { $global:IPATH } else { "Kein Instanz-Pfad gewählt" }
    $LabelPath.Size = New-Object System.Drawing.Size(190, 30)
    $LabelPath.Location = New-Object System.Drawing.Point(180, 65)
    $Form.Controls.Add($LabelPath)

    Function UpdateListView {
        Param([string]$path)
        $ListView.Items.Clear()
        if ([string]::IsNullOrWhiteSpace($path) -or !(Test-Path -LiteralPath $path)) {
            return
        }
        $instanzDirs = Get-ChildItem -LiteralPath $path -Directory | Select-Object -ExpandProperty Name
        foreach ($dir in $instanzDirs) {
            $listViewItem = New-Object System.Windows.Forms.ListViewItem
            $listViewItem.Text = $dir
            $ListView.Items.Add($listViewItem)
        }
    }

    $ListView = New-Object System.Windows.Forms.ListView
    $ListView.Size = New-Object System.Drawing.Size(350, 150)
    $ListView.Location = New-Object System.Drawing.Point(20, 105)
    $ListView.View = [System.Windows.Forms.View]::Details
    $ListView.Columns.Add("Instances", 350)
    $Form.Controls.Add($ListView)

    # Start Button
    $ButtonStart = New-Object System.Windows.Forms.Button
    $ButtonStart.Text = "Start Instance"
    $ButtonStart.Size = New-Object System.Drawing.Size(150, 30)
    $ButtonStart.Location = New-Object System.Drawing.Point(20, 275)
    $ButtonStart.add_Click({
        $selectedItems = $ListView.SelectedItems
        if ($selectedItems.Count -eq 1) {
            if ([string]::IsNullOrWhiteSpace($global:RustDeskExePath) -or !(Test-Path -LiteralPath $global:RustDeskExePath)) {
                [System.Windows.Forms.MessageBox]::Show("Bitte zuerst eine gültige rustdesk.exe wählen.") | Out-Null
                return
            }
            $selectedInstanzPath = Join-Path -Path $global:IPATH -ChildPath ($selectedItems[0].Text)
            Write-Host "$($global:RustDeskExePath) - and $selectedInstanzPath"

            # Warnen, falls bereits eine RustDesk-Instanz laeuft: RustDesk ist Single-Instance,
            # ein neuer Start wuerde nur an die laufende Instanz weitergereicht und die
            # instanz-spezifische Konfiguration (eigener Rendezvous-/Relay-Server) nicht laden.
            if (Get-Process -Name "rustdesk" -ErrorAction SilentlyContinue) {
                [System.Windows.Forms.MessageBox]::Show("Es laeuft bereits eine RustDesk-Instanz. Bitte zuerst ueber 'Stop RustDesk' beenden, sonst wird die Instanz-Konfiguration nicht geladen.") | Out-Null
                return
            }

            # APPDATA nur fuer den aktuellen Prozess setzen, damit der per Start-Process
            # gestartete RustDesk-Prozess diesen Wert erbt. Der fruehere Registry-Weg
            # (HKCU:\Environment) erreicht den Kindprozess NICHT und ueberschrieb zudem
            # dauerhaft das echte APPDATA des Benutzers.
            $env:APPDATA = $selectedInstanzPath
            Start-Process -FilePath $global:RustDeskExePath -WorkingDirectory $selectedInstanzPath
        }
    })
    $Form.Controls.Add($ButtonStart)

    $ButtonCreateInstanz = New-Object System.Windows.Forms.Button
    $ButtonCreateInstanz.Text = "Create Instance"
    $ButtonCreateInstanz.Size = New-Object System.Drawing.Size(150, 30)
    $ButtonCreateInstanz.Location = New-Object System.Drawing.Point(200, 275)
    $ButtonCreateInstanz.add_Click({
        if ([string]::IsNullOrWhiteSpace($global:IPATH) -or !(Test-Path -LiteralPath $global:IPATH)) {
            [System.Windows.Forms.MessageBox]::Show("Bitte zuerst einen gültigen Instance Path wählen.") | Out-Null
            return
        }
        $instanzName = Show-InputBox -Prompt "Enter Instance Name"
        if ($instanzName -ne "") {
            $newInstanzPath = Join-Path -Path $global:IPATH -ChildPath $instanzName
            if (!(Test-Path -LiteralPath $newInstanzPath)) {
                New-Item -ItemType Directory -Path $newInstanzPath | Out-Null
                $sourcePath = Join-Path -Path $env:APPDATA -ChildPath "RustDesk"
                # Die Vorlage-Konfiguration muss in den NEUEN Instanz-Ordner kopiert werden,
                # denn beim Start wird APPDATA auf <IPATH>\<InstanzName> gesetzt und RustDesk
                # sucht die Config unter <IPATH>\<InstanzName>\RustDesk\config\*.toml.
                # Vorher wurde faelschlich nach <IPATH>\RustDesk kopiert -> Instanz blieb ohne Config.
                $st = Join-Path -Path $newInstanzPath -ChildPath "RustDesk"
                if ((Test-Path -LiteralPath $sourcePath) -and !(Test-Path -LiteralPath $st)) {
                    Write-Host "copy $sourcePath to $st"
                    Copy-Item -Recurse -Path $sourcePath -Destination $newInstanzPath
                }
                UpdateListView $global:IPATH
                Write-Output "New Instance '$instanzName' created successfully."
            }
            else {
                Write-Output "Instance '$instanzName' already exists."
            }
        }
        else {
            Write-Output "No instance name entered."
        }
    })
    $Form.Controls.Add($ButtonCreateInstanz)

    # Gespeicherte Umgebungen beim Start direkt laden
    if ($global:IPATH -and (Test-Path -LiteralPath $global:IPATH)) {
        UpdateListView $global:IPATH
    }

    $Form.ShowDialog()
}

# Function for input box
Function Show-InputBox {
    Param(
        [string]$Prompt
    )
    $result = Read-Host -Prompt $Prompt
    return $result
}

# Config laden und GUI starten
$SavedConfig = Load-Config
Create-GUI -RustDeskExePath $SavedConfig.RustDeskExePath -InstanzPath $SavedConfig.InstancePath
