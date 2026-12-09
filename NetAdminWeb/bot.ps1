<#
.SYNOPSIS
    Локальный Telegram-бот для NetAdmin Web (GitHub Pages).
.DESCRIPTION
    Принимает из Web App сообщения CKEXEC|<IP>|<команда> и выполняет их
    через RemoteAdminToolkit\scripts\run-command.ps1 (WMI + SMB).
#>
[CmdletBinding()]
param([switch]$Once)

$ErrorActionPreference = 'Continue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$settingsPath = Join-Path $root 'settings.json'
if (-not (Test-Path -LiteralPath $settingsPath)) { throw " settings.json not found: $settingsPath" }
$s = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
$token = [string]$s.BotToken
$allowed = @($s.AllowedChatIds)
$toolkit = [string]$s.ToolkitRoot
$executor = Join-Path $toolkit ([string]$s.ExecutorScript)

if (-not $token) { throw 'BotToken is empty in settings.json' }
if (-not (Test-Path -LiteralPath $executor)) { throw " Executor not found: $executor" }

function Api([string]$Action, [hashtable]$Params, [bool]$Post) {
    $url = "https://api.telegram.org/bot$token/$Action"
    $body = ($Params.GetEnumerator() | ForEach-Object {
        "$($_.Key)=$([uri]::EscapeDataString([string]$_.Value))"
    }) -join '&'
    if ($Post) {
        return Invoke-RestMethod -Uri $url -Method Post -Body $body `
            -ContentType 'application/x-www-form-urlencoded; charset=utf-8' -TimeoutSec 30 -ErrorAction Stop
    }
    if ($body) { $url += "?$body" }
    return Invoke-RestMethod -Uri $url -TimeoutSec 45 -ErrorAction Stop
}
function Reply([long]$Chat, [string]$Text) {
    if (-not $Text) { $Text = '(пустой ответ)' }
    if ($Text.Length -gt 3800) { $Text = $Text.Substring(0, 3800) + "`n... [обрезано]" }
    try { Api 'sendMessage' @{ chat_id = $Chat; text = $Text } $true | Out-Null }
    catch { Write-Host ("[!] sendMessage: " + $_.Exception.Message) -ForegroundColor Red }
}

function HelpText {
    return "NetAdmin Web`n`nWeb App: выберите один ПК и команду.`n`n/id - ваш chat_id`nPING - проверка связи`nCKEXEC|<IP>|<команда> - выполнить (только из Web App)"
}

function Run-Command([long]$Chat, [string]$Ip, [string]$Command) {
    if ($Ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { Reply $Chat "Некорректный IP: $Ip"; return }
    if (-not $Command) { Reply $Chat 'Пустая команда'; return }
    $list = Join-Path $env:TEMP ("na_bot_" + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.txt')
    try {
        [IO.File]::WriteAllText($list, $Ip + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
        Reply $Chat "Выполняю на $Ip`: $Command"
        $out = & $executor -PcList $list -Command $Command 2>&1 | Out-String
        Reply $Chat $out
    }
    catch { Reply $Chat ("[ERROR] " + $_.Exception.Message) }
    finally { Remove-Item -LiteralPath $list -Force -ErrorAction SilentlyContinue }
}

function Handle([long]$Chat, [string]$Text) {
    $t = $Text.Trim()
    if ($allowed.Count -gt 0 -and $allowed -notcontains "$Chat") {
        Reply $Chat "Доступ запрещён. Ваш chat_id: $Chat"
        return
    }
    if ($t -eq 'PING') { Reply $Chat 'PONG - бот на связи'; return }
    if ($t -match '^/id(@\S+)?\s*$') { Reply $Chat "Ваш chat_id: $Chat"; return }
    if ($t -match '^/help(@\S+)?\s*$') { Reply $Chat (HelpText); return }
    if ($t -like 'CKEXEC|*') {
        $parts = $t.Substring(7).Split('|', 2)
        if ($parts.Count -eq 2) { Run-Command $Chat $parts[0] $parts[1].Trim() }
        else { Reply $Chat 'Формат: CKEXEC|<IP>|<команда>' }
        return
    }
    Reply $Chat 'Неизвестная команда. Откройте Web App.'
}

Write-Host "NetAdmin bot started. Token: $($token.Substring(0,[Math]::Min(12,$token.Length)))..." -ForegroundColor Green
Write-Host "Allowed: $(if($allowed.Count){$allowed -join ', '}else{'ALL'})" -ForegroundColor Yellow
Write-Host "Executor: $executor" -ForegroundColor Gray

$offset = 0
while ($true) {
    try {
        $res = Api 'getUpdates' @{ offset = $offset; timeout = 30 } $false
        foreach ($u in $res.result) {
            $offset = [Math]::Max($offset, [int]$u.update_id + 1)
            if (-not $u.message) { continue }
            if (-not $u.message.text) { continue }
            Write-Host ("[{0}] chat={1}: {2}" -f (Get-Date -Format 'HH:mm:ss'), $u.message.chat.id, $u.message.text)
            Handle ([long]$u.message.chat.id) ([string]$u.message.text)
        }
    }
    catch {
        Write-Host ("[!] getUpdates: " + $_.Exception.Message) -ForegroundColor Red
        Start-Sleep -Seconds 5
    }
    if ($Once) { break }
}
