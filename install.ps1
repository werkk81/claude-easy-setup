# One-line installer. Paste this into PowerShell:
#   irm https://raw.githubusercontent.com/werkk81/claude-easy-setup/main/install.ps1 | iex
#
# Downloads this repository as a zip, unpacks it to a temp folder and runs setup\setup.ps1.
# This file is ASCII only on purpose (Korean text is written as \uXXXX escapes),
# so it reads correctly however PowerShell decodes the download.
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    function K($s) { [regex]::Unescape($s) }

    $zipUrl = 'https://github.com/werkk81/claude-easy-setup/archive/refs/heads/main.zip'
    $tmp = Join-Path $env:TEMP ('claude-easy-setup-' + [Guid]::NewGuid().ToString('N'))

    try {
        New-Item -ItemType Directory -Path $tmp -Force | Out-Null
        Write-Host (K '\uC124\uCE58 \uD30C\uC77C\uC744 \uBC1B\uB294 \uC911\uC785\uB2C8\uB2E4...') -ForegroundColor Cyan
        $zip = Join-Path $tmp 'setup.zip'
        Invoke-WebRequest -Uri $zipUrl -OutFile $zip -UseBasicParsing
        Expand-Archive -Path $zip -DestinationPath $tmp -Force
        $setup = Get-ChildItem -Path $tmp -Recurse -Filter 'setup.ps1' | Select-Object -First 1
        if (-not $setup) { throw 'setup.ps1 not found in the download.' }
        powershell -NoProfile -ExecutionPolicy Bypass -File $setup.FullName
    }
    catch {
        Write-Host ''
        Write-Host ((K '\uBB38\uC81C\uAC00 \uC0DD\uACBC\uC2B5\uB2C8\uB2E4: ') + $_.Exception.Message) -ForegroundColor Red
        Write-Host (K '\uC774 \uCC3D\uC744 \uC0AC\uC9C4 \uCC0D\uC5B4\uC11C \uBCF4\uB0B4 \uC8FC\uC2ED\uC2DC\uC624.') -ForegroundColor Yellow
    }
    finally {
        Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
