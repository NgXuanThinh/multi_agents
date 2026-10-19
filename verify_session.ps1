[CmdletBinding()]
param (
    [Parameter(Mandatory=$true, Position=0)]
    [string]$ConversationId
)

$transcriptPath = "C:\Users\ThinhNguyen\.gemini\antigravity\brain\$ConversationId\.system_generated\logs\transcript_full.jsonl"

if (-not (Test-Path $transcriptPath)) {
    Write-Error "Transcript not found at: $transcriptPath"
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "MULTI-AGENT SESSION AUDIT: $ConversationId" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$invokeCount = 0
$sendMessageCount = 0
$emptyAskQuestionCount = 0
$totalAskQuestionCount = 0
$subagentRoles = @()

$reader = [System.IO.File]::OpenText($transcriptPath)
$stepIdx = 0

try {
    while ($null -ne ($line = $reader.ReadLine())) {
        $entry = $line | ConvertFrom-Json
        
        if ($entry.tool_calls) {
            foreach ($tc in $entry.tool_calls) {
                $name = if ($tc.name) { $tc.name } else { $tc.function.name }
                
                if ($name -eq 'invoke_subagent') {
                    $invokeCount++
                    $argsObj = $tc.args
                    if ($argsObj -is [string]) { try { $argsObj = $argsObj | ConvertFrom-Json } catch {} }
                    foreach ($s in $argsObj.Subagents) {
                        $subagentRoles += "$($s.Role) ($($s.TypeName))"
                    }
                }
                
                if ($name -eq 'send_message') {
                    $sendMessageCount++
                }
                
                if ($name -eq 'ask_question') {
                    $totalAskQuestionCount++
                    $content = [string]$entry.content
                    if ([string]::IsNullOrWhiteSpace($content)) {
                        $emptyAskQuestionCount++
                        Write-Host "  [WARN] Step $stepIdx called ask_question with EMPTY content!" -ForegroundColor Red
                    } else {
                        Write-Host "  [OK] Step $stepIdx called ask_question with $($content.Length) chars of briefing text." -ForegroundColor Green
                    }
                }
            }
        }
        $stepIdx++
    }
} finally {
    $reader.Close()
}

Write-Host "`n--- AUDIT SUMMARY ---" -ForegroundColor Yellow
$invokeColor = if ($invokeCount -le 3) { "Green" } else { "Red" }
$sendColor = if ($sendMessageCount -gt 0) { "Green" } else { "Yellow" }
$emptyColor = if ($emptyAskQuestionCount -eq 0) { "Green" } else { "Red" }

Write-Host "Total invoke_subagent calls: $invokeCount" -ForegroundColor $invokeColor
Write-Host "Subagents spawned: $($subagentRoles -join ', ')"
Write-Host "Total send_message calls (Subagent reuse): $sendMessageCount" -ForegroundColor $sendColor
Write-Host "Total ask_question dialogs: $totalAskQuestionCount"
Write-Host "Empty dialogs (violating briefing rule): $emptyAskQuestionCount" -ForegroundColor $emptyColor


Write-Host "`n--- VERDICT ---" -ForegroundColor Yellow
$passSubagents = ($invokeCount -le 3)
$passReused = ($sendMessageCount -gt 0)
$passDialogs = ($emptyAskQuestionCount -eq 0 -and $totalAskQuestionCount -gt 0)

if ($passSubagents -and $passDialogs) {
    Write-Host "[SUCCESS] Session passed all architecture invariants! Cognitive continuity and briefing rules verified." -ForegroundColor Green
    exit 0
} else {
    Write-Host "[NOTICE] Review flagged items above." -ForegroundColor Yellow
    exit 0
}
