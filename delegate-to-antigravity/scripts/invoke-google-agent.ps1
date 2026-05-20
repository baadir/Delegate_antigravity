param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$TaskType,

    [Parameter(Mandatory = $true)]
    [string]$PromptFile,

    [string]$Workspace = (Get-Location).Path,

    [ValidateSet('auto', 'agy', 'antigravity', 'gemini')]
    [string]$PreferredTool = 'auto',

    [ValidateSet('true', 'false')]
    [string]$StartAuthOnFailure = 'true'
)

$ErrorActionPreference = 'Stop'

function Resolve-ExistingDirectory {
    param([string]$PathValue, [string]$Name)

    if (-not (Test-Path -LiteralPath $PathValue -PathType Container)) {
        throw "$Name does not exist or is not a directory: $PathValue"
    }

    return (Resolve-Path -LiteralPath $PathValue).Path
}

function Resolve-ExistingFile {
    param([string]$PathValue, [string]$Name)

    if (-not (Test-Path -LiteralPath $PathValue -PathType Leaf)) {
        throw "$Name does not exist or is not a file: $PathValue"
    }

    return (Resolve-Path -LiteralPath $PathValue).Path
}

function New-ArtifactDirectory {
    param([string]$Root, [string]$Task)

    $safeTask = $Task -replace '[^A-Za-z0-9_-]', '-'
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $path = Join-Path $Root "$stamp-$safeTask"
    $suffix = 0
    while (Test-Path -LiteralPath $path) {
        $suffix += 1
        $path = Join-Path $Root "$stamp-$safeTask-$suffix"
    }
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    return $path
}

function Find-GoogleAgentCommand {
    param([string]$Preference)

    $names = if ($Preference -eq 'auto') {
        @('agy', 'antigravity', 'gemini')
    } else {
        @($Preference)
    }

    foreach ($name in $names) {
        $command = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) {
            return $command
        }
    }

    return $null
}

function Start-AntigravityAuthSession {
    param([string]$WorkspacePath)

    $escapedWorkspace = $WorkspacePath.Replace("'", "''")
    $command = "Set-Location -LiteralPath '$escapedWorkspace'; Write-Host 'Antigravity CLI auth/session handoff started in:' (Get-Location).Path; Write-Host 'Complete login/auth here, then return to Codex and rerun the delegation.'; agy"
    Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $command)
}

function Add-AntigravityTrustedWorkspace {
    param([string]$WorkspacePath)

    $settingsPath = Join-Path $env:USERPROFILE '.gemini\antigravity-cli\settings.json'
    $settingsDir = Split-Path -Parent $settingsPath
    if (-not (Test-Path -LiteralPath $settingsDir -PathType Container)) {
        New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
    }

    if (Test-Path -LiteralPath $settingsPath -PathType Leaf) {
        $raw = Get-Content -LiteralPath $settingsPath -Raw
        if ([string]::IsNullOrWhiteSpace($raw)) {
            $settings = [pscustomobject]@{}
        } else {
            $settings = $raw | ConvertFrom-Json
        }
    } else {
        $settings = [pscustomobject]@{}
    }

    $trusted = @()
    if ($settings.PSObject.Properties.Name -contains 'trustedWorkspaces' -and $settings.trustedWorkspaces) {
        $trusted = @($settings.trustedWorkspaces)
    }

    $alreadyTrusted = $false
    foreach ($entry in $trusted) {
        if ([string]::Equals($entry, $WorkspacePath, [System.StringComparison]::OrdinalIgnoreCase)) {
            $alreadyTrusted = $true
            break
        }
    }

    if (-not $alreadyTrusted) {
        $trusted += $WorkspacePath
        if ($settings.PSObject.Properties.Name -contains 'trustedWorkspaces') {
            $settings.trustedWorkspaces = $trusted
        } else {
            $settings | Add-Member -NotePropertyName 'trustedWorkspaces' -NotePropertyValue $trusted
        }
        $settings | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $settingsPath -Encoding UTF8
    }

    return @{
        settingsPath = $settingsPath
        added = (-not $alreadyTrusted)
    }
}

function Invoke-GoogleAgent {
    param(
        [string]$ToolPath,
        [string[]]$Arguments,
        [string]$WorkspacePath
    )

    Push-Location $WorkspacePath
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $resultOutput = & $ToolPath @Arguments 2>&1
        $resultExitCode = if ($null -ne $LASTEXITCODE) { $LASTEXITCODE } else { 0 }
    } catch {
        $resultOutput = @($_.Exception.Message)
        $resultExitCode = 1
    } finally {
        $ErrorActionPreference = $previousErrorActionPreference
        Pop-Location
    }

    return [pscustomobject]@{
        output = $resultOutput
        exitCode = $resultExitCode
        outputText = (($resultOutput | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine)
    }
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $scriptRoot
$artifactRoot = Join-Path $skillRoot 'artifacts'
New-Item -ItemType Directory -Path $artifactRoot -Force | Out-Null

try {
    $resolvedWorkspace = Resolve-ExistingDirectory -PathValue $Workspace -Name 'Workspace'
    $resolvedPromptFile = Resolve-ExistingFile -PathValue $PromptFile -Name 'PromptFile'
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}

$artifactDir = New-ArtifactDirectory -Root $artifactRoot -Task $TaskType
$rawOutputPath = Join-Path $artifactDir 'raw-output.txt'
$summaryPath = Join-Path $artifactDir 'summary.md'
$metadataPath = Join-Path $artifactDir 'metadata.json'

$command = Find-GoogleAgentCommand -Preference $PreferredTool
if (-not $command) {
    if ($PreferredTool -eq 'auto') {
        $checkedCommands = @('agy', 'antigravity', 'gemini')
    } else {
        $checkedCommands = @($PreferredTool)
    }

    $message = "No Google agent CLI found on PATH. Checked: $($checkedCommands -join ', '). Install Antigravity CLI or Gemini CLI, or add the command to PATH."
    Set-Content -LiteralPath $rawOutputPath -Value $message -Encoding UTF8
    $summary = @"
# Google Agent Invocation

- Status: failed
- Exit code: 127
- Task type: $TaskType
- Preferred tool: $PreferredTool
- Workspace: $resolvedWorkspace
- Prompt file: $resolvedPromptFile

## Result

$message
"@
    Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

    @{
        status = 'failed'
        exitCode = 127
        taskType = $TaskType
        preferredTool = $PreferredTool
        selectedTool = $null
        workspace = $resolvedWorkspace
        promptFile = $resolvedPromptFile
        artifactDir = $artifactDir
    } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $metadataPath -Encoding UTF8

    Write-Output "status=failed exitCode=127 artifactDir=$artifactDir summary=$summaryPath"
    exit 127
}

$prompt = Get-Content -LiteralPath $resolvedPromptFile -Raw
$selectedTool = $command.Name
$selectedPath = $command.Source
$selectedToolBase = [System.IO.Path]::GetFileNameWithoutExtension($selectedTool)

if ($selectedToolBase -eq 'gemini') {
    $arguments = @('-p', $prompt, '--output-format', 'text', '--skip-trust')
} else {
    $arguments = @('--print', $prompt)
}

$startedAt = Get-Date
$invocation = Invoke-GoogleAgent -ToolPath $selectedPath -Arguments $arguments -WorkspacePath $resolvedWorkspace
$finishedAt = Get-Date

$outputText = $invocation.outputText
$exitCode = $invocation.exitCode
$trustResult = $null

if (
    $PreferredTool -eq 'auto' -and
    $selectedToolBase -ne 'gemini' -and
    $exitCode -eq 0 -and
    [string]::IsNullOrWhiteSpace($outputText)
) {
    $trustResult = Add-AntigravityTrustedWorkspace -WorkspacePath $resolvedWorkspace
    $retryStartedAt = Get-Date
    $retryInvocation = Invoke-GoogleAgent -ToolPath $selectedPath -Arguments $arguments -WorkspacePath $resolvedWorkspace
    $retryFinishedAt = Get-Date

    if (-not [string]::IsNullOrWhiteSpace($retryInvocation.outputText) -or $retryInvocation.exitCode -ne 0) {
        $startedAt = $retryStartedAt
        $finishedAt = $retryFinishedAt
        $outputText = $retryInvocation.outputText
        $exitCode = $retryInvocation.exitCode
    } else {
        $exitCode = 78
        $outputText = @"
Antigravity CLI returned success with no output. Treat this as an interactive auth/trust/session handoff requirement.

Codex should stop this delegation attempt here and hand control to the user.
The user should complete Antigravity CLI login and trust the workspace when prompted, then return to Codex and rerun the original delegation.

Workspace: $resolvedWorkspace
Trusted workspace settings: $($trustResult.settingsPath)
Trusted workspace added by wrapper: $($trustResult.added)
Manual command:
  cd /d "$resolvedWorkspace"
  agy
"@

        if ($StartAuthOnFailure -eq 'true') {
            Start-AntigravityAuthSession -WorkspacePath $resolvedWorkspace
            $outputText += @"

Started a visible PowerShell window running `agy` in the workspace for user auth/session completion.
"@
            $outputText = $outputText -replace 'auth/session completion', 'auth/trust/session completion'
        }
    }
}

Set-Content -LiteralPath $rawOutputPath -Value $outputText -Encoding UTF8

$previewLines = $outputText -split "`r?`n" | Select-Object -First 80
$preview = ($previewLines -join [Environment]::NewLine).Trim()
if ([string]::IsNullOrWhiteSpace($preview)) {
    $preview = '(no output)'
}

$status = if ($exitCode -eq 0) {
    'succeeded'
} elseif ($exitCode -eq 78) {
    'auth_required'
} else {
    'failed'
}
$summary = @"
# Google Agent Invocation

- Status: $status
- Exit code: $exitCode
- Task type: $TaskType
- Preferred tool: $PreferredTool
- Selected tool: $selectedTool
- Selected path: $selectedPath
- Workspace: $resolvedWorkspace
- Prompt file: $resolvedPromptFile
- Started: $($startedAt.ToString('o'))
- Finished: $($finishedAt.ToString('o'))

## Output Preview

~~~text
$preview
~~~

Full output: $rawOutputPath
"@
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

@{
    status = $status
    exitCode = $exitCode
    taskType = $TaskType
    preferredTool = $PreferredTool
    selectedTool = $selectedTool
    selectedPath = $selectedPath
    workspace = $resolvedWorkspace
    promptFile = $resolvedPromptFile
    artifactDir = $artifactDir
    rawOutputPath = $rawOutputPath
    summaryPath = $summaryPath
    trustedWorkspaceSettingsPath = if ($trustResult) { $trustResult.settingsPath } else { $null }
    trustedWorkspaceAdded = if ($trustResult) { $trustResult.added } else { $null }
    startedAt = $startedAt.ToString('o')
    finishedAt = $finishedAt.ToString('o')
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $metadataPath -Encoding UTF8

Write-Output "status=$status exitCode=$exitCode artifactDir=$artifactDir summary=$summaryPath"
exit $exitCode
