@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

set "url=https://raw.githubusercontent.com/TheSpeedX/PROXY-List/master/http.txt"
set "out=%~dp0proxy list.txt"
set "temp=%TEMP%\proxy_list_tmp.txt"

echo Загрузка свежего списка прокси...
if not exist "%out%" (
    type nul > "%out%"
)

curl -s -L "%url%" > "%temp%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $temp='%temp%'; $out='%out%'; $lines = New-Object System.Collections.Generic.List[string]; foreach ($line in Get-Content -Path $temp) { $s = $line.Trim(); if ([string]::IsNullOrWhiteSpace($s)) { continue }; if ($s -match '^#') { continue }; if ($s -match '^(?<ip>\d{1,3}(?:\.\d{1,3}){3})\s*:\s*(?<port>\d+)') { $lines.Add($matches.ip + ':' + $matches.port) } }; if ($lines.Count -eq 0) { $lines.Add('') }; [System.IO.File]::WriteAllLines($out, $lines, [System.Text.Encoding]::UTF8); Remove-Item $temp -Force"

echo Готово! Список сохранен в proxy list.txt.
pause