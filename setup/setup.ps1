# Claude Code 자동 설치 스크립트 (Windows)
# 설치하기.bat 을 더블클릭하면 실행됩니다.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$here      = Split-Path -Parent $MyInvocation.MyCommand.Path
$files     = Join-Path $here 'files'
$work      = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Claude작업'
$desktop   = [Environment]::GetFolderPath('Desktop')
$claudeBin = Join-Path $env:USERPROFILE '.local\bin'
$claudeExe = Join-Path $claudeBin 'claude.exe'

function Step($n, $msg) { Write-Host ''; Write-Host "[$n/5] $msg" -ForegroundColor Cyan }
function Ok($msg)       { Write-Host "  -> $msg" -ForegroundColor Green }
function Fail($msg) {
    Write-Host ''
    Write-Host "문제가 생겼습니다: $msg" -ForegroundColor Red
    Write-Host '이 창을 사진 찍어서 보내 주십시오.' -ForegroundColor Yellow
    Read-Host '엔터를 누르면 창이 닫힙니다'
    exit 1
}
function Find-GitBash {
    @(
        "$env:ProgramFiles\Git\bin\bash.exe",
        "${env:ProgramFiles(x86)}\Git\bin\bash.exe",
        "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
}

Clear-Host
Write-Host '=============================================' -ForegroundColor Magenta
Write-Host '   Claude 설치를 시작합니다. 창을 닫지 마십시오!' -ForegroundColor Magenta
Write-Host '=============================================' -ForegroundColor Magenta

try {
    # 인터넷에서 받은 파일 차단 해제
    Get-ChildItem -Path (Split-Path $here -Parent) -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

    # 1. Git (Claude Code가 Windows에서 필요로 하는 도구)
    Step 1 'Git 확인 중 (Claude가 사용하는 도구입니다)'
    $gitBash = Find-GitBash
    if (-not $gitBash) {
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            Fail 'Git을 자동으로 설치할 수 없습니다. https://git-scm.com 에서 Git을 설치한 뒤 다시 실행해 주십시오.'
        }
        Write-Host '  Git 설치 중... 몇 분 걸립니다. "예/허용"을 묻는 창이 뜨면 "예"를 눌러 주십시오.'
        winget install --id Git.Git -e --source winget --silent --accept-package-agreements --accept-source-agreements | Out-Host
        $gitBash = Find-GitBash
        if (-not $gitBash) { Fail 'Git 설치에 실패했습니다.' }
    }
    [Environment]::SetEnvironmentVariable('CLAUDE_CODE_GIT_BASH_PATH', $gitBash, 'User')
    $env:CLAUDE_CODE_GIT_BASH_PATH = $gitBash
    Ok 'Git 준비 완료'

    # 2. Claude Code (공식 설치 스크립트)
    Step 2 'Claude 설치 중'
    if (Test-Path $claudeExe) {
        Ok '이미 설치되어 있습니다'
    } else {
        powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://claude.ai/install.ps1 | iex" | Out-Host
        if (-not (Test-Path $claudeExe)) { Fail 'Claude 설치에 실패했습니다.' }
        Ok 'Claude 설치 완료'
    }
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (-not $userPath) { $userPath = '' }
    if (($userPath -split ';') -notcontains $claudeBin) {
        [Environment]::SetEnvironmentVariable('Path', ($userPath.TrimEnd(';') + ";$claudeBin").TrimStart(';'), 'User')
    }

    # 3. 작업 폴더 만들기
    Step 3 "작업 폴더 만들기 ($work)"
    New-Item -ItemType Directory -Force -Path (Join-Path $work '.claude') | Out-Null
    if (-not (Test-Path (Join-Path $work 'CLAUDE.md'))) {
        Copy-Item (Join-Path $files 'CLAUDE.md') $work
    }
    Copy-Item (Join-Path $files 'settings.json') (Join-Path $work '.claude\settings.json') -Force
    Copy-Item (Join-Path $files 'start-claude.bat') $work -Force
    Ok '작업 폴더 준비 완료'

    # 4. 로그인 방식을 Console(API) 계정으로 고정
    Step 4 '기본 설정 저장'
    $userClaudeDir = Join-Path $env:USERPROFILE '.claude'
    $userSettings  = Join-Path $userClaudeDir 'settings.json'
    New-Item -ItemType Directory -Force -Path $userClaudeDir | Out-Null
    $cfg = New-Object PSObject
    if (Test-Path $userSettings) {
        try { $cfg = Get-Content $userSettings -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $cfg = New-Object PSObject }
        if (-not $cfg) { $cfg = New-Object PSObject }
    }
    $cfg | Add-Member -NotePropertyName 'forceLoginMethod' -NotePropertyValue 'console' -Force
    $json = $cfg | ConvertTo-Json -Depth 20
    [IO.File]::WriteAllText($userSettings, $json, (New-Object System.Text.UTF8Encoding($false)))
    Ok '설정 저장 완료'

    # 5. 바탕화면 바로가기
    Step 5 '바탕화면에 "Claude 시작" 아이콘 만들기'
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut((Join-Path $desktop 'Claude 시작.lnk'))
    $lnk.TargetPath       = Join-Path $work 'start-claude.bat'
    $lnk.WorkingDirectory = $work
    $lnk.IconLocation     = "$claudeExe,0"
    $lnk.Save()
    Ok '바로가기 생성 완료'
}
catch {
    Fail $_.Exception.Message
}

Write-Host ''
Write-Host '=============================================' -ForegroundColor Green
Write-Host '   설치가 끝났습니다!' -ForegroundColor Green
Write-Host '=============================================' -ForegroundColor Green
Write-Host ''
Write-Host '앞으로는 바탕화면의 "Claude 시작" 아이콘을 더블클릭하면 됩니다.'
Write-Host ''
Write-Host '처음 한 번만 로그인이 필요합니다:'
Write-Host '  1) 검은 창에서 질문이 나오면 엔터를 눌러 진행하십시오.'
Write-Host '  2) 브라우저가 열리면, 초대 메일로 만든 계정으로 로그인하십시오.'
Write-Host '  3) "Authorize(허용)" 버튼을 누르고 검은 창으로 돌아오십시오.'
Write-Host ''
Read-Host '엔터를 누르면 지금 바로 Claude를 시작합니다'
Start-Process -FilePath (Join-Path $work 'start-claude.bat') -WorkingDirectory $work
