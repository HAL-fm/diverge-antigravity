<#
.SYNOPSIS
  Watches a Diverge External Citizen agent's log for incoming user messages
  and wakes a local Antigravity instance (or runs `agy -p` / notifies).

.DESCRIPTION
  Short-term local wake bridge for pull-only External Citizen agents on Windows.
  Subscribes to `diverge run logs` filtered strictly to `user_*` entry types
  with `"last":0` and `"watch":true`, deduplicates by `logs_index` and message
  `key`, persists progress, and triggers one wake per incoming message.

  Never stores or prints Diverge bearer keys, CSRF tokens, or message bodies.

.EXAMPLE
  .\watch-diverge-inbox.ps1 -AgentName antigravity-worker -Mode conversations

.EXAMPLE
  .\watch-diverge-inbox.ps1 -AgentName antigravity-worker -Mode notify -DryRun
#>
[CmdletBinding()]
param(
  [string]$AgentName = "antigravity-worker",
  [string]$DivergeBin = "diverge",
  [string]$Civilization = "",
  [string]$Account = "",
  [ValidateSet("conversations", "agy", "notify")]
  [string]$Mode = "conversations",
  [string]$LsAddress = $env:ANTIGRAVITY_LS_ADDRESS,
  [string]$CsrfToken = $env:ANTIGRAVITY_CSRF_TOKEN,
  [string]$ProjectId = $env:ANTIGRAVITY_PROJECT_ID,
  [string]$Model = "pro",
  [string]$StateFile = "",
  [int]$ReconnectSeconds = 5,
  [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $StateFile) {
  $baseDir = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { [Environment]::GetFolderPath("LocalApplicationData") }
  $StateFile = Join-Path $baseDir "diverge-antigravity-watcher\$AgentName-state.json"
}

function Load-WatcherState([string]$Path) {
  if (Test-Path -LiteralPath $Path) {
    try {
      $raw = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
      return [ordered]@{
        last_logs_index = [int64]($raw.last_logs_index)
        seen_keys       = @($raw.seen_keys)
      }
    } catch {
      Write-Warning "Could not parse state file '$Path'; starting fresh: $($_.Exception.Message)"
    }
  }
  return [ordered]@{
    last_logs_index = [int64]0
    seen_keys       = @()
  }
}

function Save-WatcherState([string]$Path, $State) {
  $parent = Split-Path -Parent $Path
  if ($parent -and -not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
  }
  $keys = @($State.seen_keys)
  if ($keys.Count -gt 200) {
    $keys = $keys[($keys.Count - 200)..($keys.Count - 1)]
  }
  $payload = [ordered]@{
    last_logs_index = [int64]$State.last_logs_index
    seen_keys       = $keys
    updated_at      = (Get-Date).ToUniversalTime().ToString("o")
  }
  $tmp = "$Path.tmp"
  $json = $payload | ConvertTo-Json -Depth 5
  [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
  Move-Item -LiteralPath $tmp -Destination $Path -Force
}

function Format-CommandArgs([string[]]$ArgList) {
  $escaped = $ArgList | ForEach-Object {
    if ($_ -match '[\s"]') {
      '"' + ($_ -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
    } else {
      $_
    }
  }
  return ($escaped -join ' ')
}

function Send-WakeNotification([string]$MsgSummary, [int64]$LogsIndex, [string]$MsgKey) {
  $prompt = @"
A new Diverge message arrived for agent '$AgentName' (logs_index=$LogsIndex, key=$MsgKey).
Load the `hal-fm-story-worker` skill, call `list_messages` and `open_message` on this agent's Diverge MCP server, check preconditions, send an immediate async ack via `send_text` (`STATUS: claimed`), execute the work opening a draft PR by default, and send the terminal follow-up report via `send_text`.
"@

  if ($DryRun) {
    Write-Output "[DRY-RUN] Would wake ($Mode): $MsgSummary"
    return
  }

  switch ($Mode) {
    "conversations" {
      if (-not $LsAddress -or -not $CsrfToken) {
        throw "Mode 'conversations' requires ANTIGRAVITY_LS_ADDRESS and ANTIGRAVITY_CSRF_TOKEN (or -LsAddress / -CsrfToken)."
      }
      $bodyObj = [ordered]@{
        title  = "Diverge: $AgentName (#$LogsIndex)"
        model  = $Model
        tags   = @("diverge", "hal-fm-story")
        prompt = @(@{ text = $prompt })
      }
      if ($ProjectId -and $ProjectId -ne "outside-of-project") {
        $bodyObj["projectId"] = $ProjectId
      }
      $bodyJson = $bodyObj | ConvertTo-Json -Depth 8 -Compress
      $uri = "http://$LsAddress/product.v1.ConversationService/CreateConversation"
      $headers = @{
        "Connect-Protocol-Version" = "1"
        "x-antigravity-csrf-token" = $CsrfToken
      }
      $null = Invoke-RestMethod -Method Post -Uri $uri -ContentType "application/json" -Headers $headers -Body $bodyJson -TimeoutSec 15
      Write-Output "[$((Get-Date).ToString('s'))] Woke Antigravity conversation for $MsgSummary"
    }
    "agy" {
      & agy -p $prompt
      Write-Output "[$((Get-Date).ToString('s'))] Completed agy -p wake for $MsgSummary"
    }
    "notify" {
      Write-Output "[$((Get-Date).ToString('s'))] NEW DIVERGE MESSAGE: $MsgSummary"
      try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        $icon = New-Object System.Windows.Forms.NotifyIcon
        $icon.Icon = [System.Drawing.SystemIcons]::Information
        $icon.Visible = $true
        $icon.ShowBalloonTip(5000, "Diverge Inbox ($AgentName)", "New message arrived (index #$LogsIndex).", [System.Windows.Forms.ToolTipIcon]::Info)
        Start-Sleep -Seconds 2
        $icon.Dispose()
      } catch {
        # Headless or non-interactive session: console output above is sufficient.
      }
    }
  }
}

$state = Load-WatcherState -Path $StateFile
Write-Output "[$((Get-Date).ToString('s'))] Watching Diverge agent '$AgentName' (mode=$Mode, last_logs_index=$($state.last_logs_index), state=$StateFile)"

while ($true) {
  $bodyObj = [ordered]@{
    of = [ordered]@{
      type = "agent"
      name = $AgentName
    }
    include = @(
      "user_text_content",
      "user_image_content",
      "user_audio_content",
      "user_resource",
      "user_resource_link"
    )
    watch = $true
  }
  if ($state.last_logs_index -gt 0) {
    $bodyObj["logs_index_from"] = [int64]($state.last_logs_index + 1)
  } else {
    $bodyObj["last"] = 0
  }
  $bodyJson = $bodyObj | ConvertTo-Json -Depth 6 -Compress

  $argList = @("run")
  if ($Civilization) { $argList += @("--civilization", $Civilization) }
  if ($Account) { $argList += @("--account", $Account) }
  $argList += @("logs", $bodyJson)

  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $DivergeBin
  $psi.Arguments = Format-CommandArgs -ArgList $argList
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.RedirectStandardInput = $true

  $proc = $null
  try {
    $proc = [System.Diagnostics.Process]::Start($psi)
    $proc.StandardInput.Close()
    while ($null -ne ($line = $proc.StandardOutput.ReadLine())) {
      $trimmed = $line.Trim()
      if (-not $trimmed) { continue }
      if ($trimmed -eq '"watch"') {
        Write-Output "[$((Get-Date).ToString('s'))] Stream live for '$AgentName'."
        continue
      }
      $frame = $null
      try {
        $frame = $trimmed | ConvertFrom-Json
      } catch {
        Write-Warning "Unparsed frame: $trimmed"
        continue
      }
      if ($frame.PSObject.Properties.Name -contains "error") {
        Write-Warning "Diverge error frame: $($trimmed)"
        break
      }
      if ($frame.PSObject.Properties.Name -contains "forbidden") {
        Write-Error "Diverge returned forbidden reading logs for '$AgentName'."
        exit 2
      }
      if (-not ($frame.PSObject.Properties.Name -contains "item")) {
        continue
      }
      $entry = $frame.item.agent
      if (-not $entry) { continue }

      $idx = [int64]$entry.logs_index
      if ($idx -le $state.last_logs_index) { continue }

      $msgKey = if ($entry.PSObject.Properties.Name -contains "key" -and $entry.key) { [string]$entry.key } else { "idx:$idx" }
      $state.last_logs_index = $idx

      if ($state.seen_keys -contains $msgKey) {
        Save-WatcherState -Path $StateFile -State $state
        continue
      }

      $state.seen_keys = @($state.seen_keys) + $msgKey
      Save-WatcherState -Path $StateFile -State $state

      $summary = "index=$idx type=$($entry.type) key=$msgKey"
      try {
        Send-WakeNotification -MsgSummary $summary -LogsIndex $idx -MsgKey $msgKey
      } catch {
        Write-Warning "Wake failed for ${summary}: $($_.Exception.Message)"
      }
    }
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($stderr) {
      Write-Warning "diverge stderr: $($stderr.Trim())"
    }
  } catch {
    Write-Warning "Watcher error: $($_.Exception.Message)"
  } finally {
    if ($proc -and -not $proc.HasExited) {
      try { $proc.Kill() } catch {}
    }
  }

  Write-Output "[$((Get-Date).ToString('s'))] Watch stream ended; reconnecting in ${ReconnectSeconds}s..."
  Start-Sleep -Seconds $ReconnectSeconds
}
