@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ===================== ПУТИ =====================
set "BASE=%~dp0"

set "YTDLP=%BASE%yt-dlp.exe"
set "FFMPEG=%BASE%FFmpeg\bin\ffmpeg.exe"

set "VIDEO_DIR=%BASE%video"
set "AUDIO_DIR=%BASE%audio"

set "LOGFILE=%BASE%log.txt"
set "TMPINFO=%BASE%tmp.json"

if not exist "%VIDEO_DIR%" mkdir "%VIDEO_DIR%"
if not exist "%AUDIO_DIR%" mkdir "%AUDIO_DIR%"

:: ===================== ЛОГ СЧЁТЧИК =====================
set /a COUNT=0
if exist "%LOGFILE%" (
    for /f %%A in ('type "%LOGFILE%" ^| find /c /v ""') do set /a COUNT=%%A
)

echo.
echo =========================
echo   YT-DLP DOWNLOADER
echo =========================
echo.

set /p url=Введите ссылку: 

echo.
echo 1 - Видео
echo 2 - Аудио
echo.
set /p mode=Выбор: 

set "STATUS=successfully"

if "%mode%"=="1" goto VIDEO
if "%mode%"=="2" goto AUDIO

echo Неверный выбор!
pause
exit

:: ===================== ВИДЕО =====================
:VIDEO
echo.
echo === ВИДЕО ===
echo.

echo 1 - оригинал
echo 2 - выбор качества
echo 3 - 1080p + MP3
echo.

set /p vmode=Выбор: 

:: ---------- ORIGINAL ----------
if "%vmode%"=="1" (
    echo Скачивание оригинала...

    %YTDLP% --dump-json "%url%" > "%TMPINFO%"

    %YTDLP% ^
    --ffmpeg-location "%FFMPEG%" ^
    -f "bestvideo+bestaudio" ^
    -P "%VIDEO_DIR%" ^
    -o "%%(title)s.%%(ext)s" ^
    "%url%"

    if errorlevel 1 set "STATUS=not successfully"
    goto LOG
)

:: ---------- 1080p + MP3 ----------
if "%vmode%"=="3" (
    echo Скачивание 1080p + MP3...

    %YTDLP% --dump-json "%url%" > "%TMPINFO%"

    %YTDLP% ^
    --ffmpeg-location "%FFMPEG%" ^
    -f "bestvideo[height<=1080]+bestaudio" ^
    --extract-audio ^
    --audio-format mp3 ^
    --embed-thumbnail ^
    --embed-metadata ^
    --parse-metadata "uploader:%(artist)s" ^
    -P "%VIDEO_DIR%" ^
    -o "%%(title)s.%%(ext)s" ^
    "%url%"

    if errorlevel 1 set "STATUS=not successfully"
    goto LOG
)

:: ---------- QUALITY ----------
echo.
echo Разрешение:
echo 1 - 144p
echo 2 - 240p
echo 3 - 480p
echo 4 - 720p
echo 5 - 1080p
echo 6 - 1440p
echo 7 - 2160p
echo.

set /p res=Выбор: 

set "FILTER="

if "%res%"=="1" set "FILTER=bestvideo[height<=144]+bestaudio"
if "%res%"=="2" set "FILTER=bestvideo[height<=240]+bestaudio"
if "%res%"=="3" set "FILTER=bestvideo[height<=480]+bestaudio"
if "%res%"=="4" set "FILTER=bestvideo[height<=720]+bestaudio"
if "%res%"=="5" set "FILTER=bestvideo[height<=1080]+bestaudio"
if "%res%"=="6" set "FILTER=bestvideo[height<=1440]+bestaudio"
if "%res%"=="7" set "FILTER=bestvideo[height<=2160]+bestaudio"

if not defined FILTER set "FILTER=bestvideo+bestaudio"

echo Скачивание видео...

%YTDLP% ^
--ffmpeg-location "%FFMPEG%" ^
-f "%FILTER%" ^
-P "%VIDEO_DIR%" ^
-o "%%(title)s.%%(ext)s" ^
"%url%"

if errorlevel 1 set "STATUS=not successfully"
goto LOG

:: ===================== АУДИО =====================
:AUDIO
echo.
echo === АУДИО ===
echo.

echo 1 - оригинал
echo 2 - форматы
echo 3 - M4A 320kbps

echo.
set /p amode=Выбор: 

:: ---------- RAW ----------
if "%amode%"=="1" (
    echo Скачивание аудио...

    %YTDLP% --dump-json "%url%" > "%TMPINFO%"

    %YTDLP% ^
    --ffmpeg-location "%FFMPEG%" ^
    -x ^
    --embed-thumbnail ^
    --embed-metadata ^
    --parse-metadata "uploader:%(artist)s" ^
    -P "%AUDIO_DIR%" ^
    -o "%%(title)s.%%(ext)s" ^
    "%url%"

    if errorlevel 1 set "STATUS=not successfully"
    goto LOG
)

:: ---------- M4A 320 ----------
if "%amode%"=="3" (
    echo M4A 320kbps...

    %YTDLP% --dump-json "%url%" > "%TMPINFO%"

    %YTDLP% ^
    --ffmpeg-location "%FFMPEG%" ^
    -x --audio-format m4a ^
    --embed-thumbnail ^
    --embed-metadata ^
    --parse-metadata "uploader:%(artist)s" ^
    --postprocessor-args "ffmpeg:-b:a 320k" ^
    -P "%AUDIO_DIR%" ^
    -o "%%(title)s.%%(ext)s" ^
    "%url%"

    if errorlevel 1 set "STATUS=not successfully"
    goto LOG
)

:: ---------- FORMATS ----------
echo.
echo Формат:
echo 1 - WAV
echo 2 - MP3
echo 3 - FLAC
echo 4 - M4A
echo 5 - OPUS
echo.

set /p af=Выбор: 

set "AUDIO_FORMAT=mp3"

if "%af%"=="1" set "AUDIO_FORMAT=wav"
if "%af%"=="2" set "AUDIO_FORMAT=mp3"
if "%af%"=="3" set "AUDIO_FORMAT=flac"
if "%af%"=="4" set "AUDIO_FORMAT=m4a"
if "%af%"=="5" set "AUDIO_FORMAT=opus"

echo Скачивание аудио...

%YTDLP% ^
--ffmpeg-location "%FFMPEG%" ^
-x --audio-format %AUDIO_FORMAT% ^
--embed-thumbnail ^
--embed-metadata ^
--parse-metadata "uploader:%(artist)s" ^
-P "%AUDIO_DIR%" ^
-o "%%(title)s.%%(ext)s" ^
"%url%"

if errorlevel 1 set "STATUS=not successfully"
goto LOG

:: ===================== ЛОГ =====================
:LOG

for /f "delims=" %%A in ('powershell -command "(Get-Content '%TMPINFO%' | ConvertFrom-Json).extractor"') do set "SITE=%%A"
for /f "delims=" %%A in ('powershell -command "(Get-Content '%TMPINFO%' | ConvertFrom-Json).filesize"') do set "SIZE=%%A"
for /f "delims=" %%A in ('powershell -command "(Get-Content '%TMPINFO%' | ConvertFrom-Json).title"') do set "TITLE=%%A"

if "%SITE%"=="" set "SITE=unknown"
if "%SIZE%"=="" set "SIZE=unknown"
if "%TITLE%"=="" set "TITLE=unknown"

set /a COUNT+=1
set "TIME=%date% %time%"

echo !COUNT! ^| %url% ^| %mode% ^| !SITE! ^| !SIZE! ^| !TITLE! ^| !TIME! ^| !STATUS!>> "%LOGFILE%"

echo.
echo =====================
echo ГОТОВО: !STATUS!
echo =====================
pause
exit