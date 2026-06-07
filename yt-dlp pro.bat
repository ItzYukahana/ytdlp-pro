@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ===================== ПУТИ =====================
set "BASE=%~dp0"

set "YTDLP=%BASE%yt-dlp.exe"
set "FFMPEG=%BASE%FFmpeg\bin"

set "VIDEO_DIR=%BASE%video"
set "AUDIO_DIR=%BASE%audio"

set "LOGFILE=%BASE%log.txt"
set "PLAYLIST_FILE=%BASE%playlist.txt"
set "META_FILE=%BASE%meta.txt"
set "ARCHIVE_FILE=%BASE%archive.txt"

if not exist "%VIDEO_DIR%" mkdir "%VIDEO_DIR%"
if not exist "%AUDIO_DIR%" mkdir "%AUDIO_DIR%"

:: ===================== ЛОГ СЧЁТЧИК =====================
set /a COUNT=0
if exist "%LOGFILE%" (
    for /f %%A in ('type "%LOGFILE%" ^| find /c /v ""') do set /a COUNT=%%A
)

:START_MENU
echo.
echo =========================
echo    YT-DLP PRO
echo =========================
echo.

echo Введите ссылку или Youtube плейлист.
echo Или введите "U" для обновления yt-dlp.
echo.
set /p input_url=Ввод: 

:: Обновление yt-dlp
if /i "%input_url%"=="U" (
    echo.
    echo Запуск обновления yt-dlp...
    %YTDLP% -U
    echo.
    pause
    cls
    goto START_MENU
)

:: Очищаем старый временный файл плейлиста, если он остался
if exist "%PLAYLIST_FILE%" del "%PLAYLIST_FILE%"

:: ===================== МГНОВЕННЫЙ АНАЛИЗ ССЫЛКИ =====================
set "IS_PLAYLIST=0"

:: Быстрая текстовая проверка ссылки на наличие признаков плейлиста, канала или альбома
echo %input_url% | findstr /i "list= @ /user/ /c/ /playlist album" >nul
if not errorlevel 1 set "IS_PLAYLIST=1"

set "TARGET_VIDEO_DIR=%VIDEO_DIR%"
set "TARGET_AUDIO_DIR=%AUDIO_DIR%"

if "%IS_PLAYLIST%"=="1" (
    echo.
    echo Обнаружен Youtube плейлист. Получение названия папки...
    
    set "PL_TITLE=Playlist"
    %YTDLP% --print "playlist_title" --playlist-end 1 --no-warnings "%input_url%" > "%META_FILE%" 2>nul
    for /f "usebackq delims=" %%I in ("%META_FILE%") do set "PL_TITLE=%%I"
    if exist "%META_FILE%" del "%META_FILE%"
    
    if "!PL_TITLE!"=="" set "PL_TITLE=Playlist"
    if "!PL_TITLE!"=="NA" set "PL_TITLE=Playlist"
    
    echo Название: !PL_TITLE!
    
    :: Очистка названия от запрещенных символов Windows
    set "PL_TITLE=!PL_TITLE::=-!"
    set "PL_TITLE=!PL_TITLE:?=-!"
    set "PL_TITLE=!PL_TITLE:/=-!"
    set "PL_TITLE=!PL_TITLE:\=-!"
    set "PL_TITLE=!PL_TITLE:"='!"
    set "PL_TITLE=!PL_TITLE:<=_!"
    set "PL_TITLE=!PL_TITLE:>=_!"
    set "PL_TITLE=!PL_TITLE:|=_!"
    set "PL_TITLE=!PL_TITLE:*=_!"
    
    set "TARGET_VIDEO_DIR=%VIDEO_DIR%\!PL_TITLE!"
    set "TARGET_AUDIO_DIR=%AUDIO_DIR%\!PL_TITLE!"
    
    if not exist "!TARGET_VIDEO_DIR!" mkdir "!TARGET_VIDEO_DIR!"
    if not exist "!TARGET_AUDIO_DIR!" mkdir "!TARGET_AUDIO_DIR!"

    echo Сбор ссылок из плейлиста...
    %YTDLP% --flat-playlist --print "webpage_url" "%input_url%" > "%PLAYLIST_FILE%"
) else (
    echo.
    echo Обнаружена ссылка.
    echo %input_url% > "%PLAYLIST_FILE%"
)

:: ===================== ВЫБОР ФОРМАТА =====================
echo.
echo 1 - Видео
echo 2 - Аудио
echo.
set /p mode=Выбор: 

if "%mode%"=="1" goto MENU_VIDEO
if "%mode%"=="2" goto MENU_AUDIO

echo Неверный выбор!
pause
exit

:: ===================== МЕНЮ ВИДЕО =====================
:MENU_VIDEO
echo.
echo === ВИДЕО ===
echo 1 - оригинал
echo 2 - выбор качества
echo 3 - 1080p + MP3
echo.
set /p vmode=Выбор: 

if "%vmode%"=="2" (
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
    
    set "FILTER=bestvideo+bestaudio"
    if "!res!"=="1" set "FILTER=bestvideo[height<=144]+bestaudio"
    if "!res!"=="2" set "FILTER=bestvideo[height<=240]+bestaudio"
    if "!res!"=="3" set "FILTER=bestvideo[height<=480]+bestaudio"
    if "!res!"=="4" set "FILTER=bestvideo[height<=720]+bestaudio"
    if "!res!"=="5" set "FILTER=bestvideo[height<=1080]+bestaudio"
    if "!res!"=="6" set "FILTER=bestvideo[height<=1440]+bestaudio"
    if "!res!"=="7" set "FILTER=bestvideo[height<=2160]+bestaudio"
)
goto START_DOWNLOAD

:: ===================== МЕНЮ АУДИО =====================
:MENU_AUDIO
echo.
echo === АУДИО ===
echo 1 - оригинал
echo 2 - форматы
echo 3 - M4A 320kbps
echo.
set /p amode=Выбор: 

if "%amode%"=="2" (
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
    if "!af!"=="1" set "AUDIO_FORMAT=wav"
    if "!af!"=="2" set "AUDIO_FORMAT=mp3"
    if "!af!"=="3" set "AUDIO_FORMAT=flac"
    if "!af!"=="4" set "AUDIO_FORMAT=m4a"
    if "!af!"=="5" set "AUDIO_FORMAT=opus"
)
goto START_DOWNLOAD

:: ===================== ЦИКЛ СКАЧИВАНИЯ =====================
:START_DOWNLOAD
echo.
echo =======================================
echo НАЧАЛО ЗАГРУЗКИ
echo =======================================

for /f "usebackq delims=" %%U in ("%PLAYLIST_FILE%") do (
    call :DOWNLOAD_ITEM "%%U"
)

echo.
echo =====================
echo ВСЕ ЗАДАЧИ ЗАВЕРШЕНЫ
echo =====================
if exist "%PLAYLIST_FILE%" del "%PLAYLIST_FILE%"
pause
exit

:: ===================== ФУНКЦИЯ СКАЧИВАНИЯ И ЛОГОВ =====================
:DOWNLOAD_ITEM
set "url=%~1"
set "STATUS=successfully"

echo.
echo ---------------------------------------
echo Обработка: %url%
echo ---------------------------------------

:: СКАЧИВАНИЕ ВИДЕО ИЛИ АУДИО (С проверкой архива)
if "%mode%"=="1" (
    if "%vmode%"=="1" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -f "bestvideo+bestaudio" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "%vmode%"=="3" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -f "bestvideo[height<=1080]+bestaudio" --extract-audio --audio-format mp3 --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "%vmode%"=="2" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -f "!FILTER!" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
)

if "%mode%"=="2" (
    if "%amode%"=="1" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -x --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "%amode%"=="3" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -x --audio-format m4a --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --postprocessor-args "ffmpeg:-b:a 320k" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "%amode%"=="2" (
        %YTDLP% -i --download-archive "%ARCHIVE_FILE%" --ffmpeg-location "%FFMPEG%" -x --audio-format !AUDIO_FORMAT! --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
)

if errorlevel 1 set "STATUS=not successfully"

:: --- БЫСТРОЕ ЛОГИРОВАНИЕ ---
set "SITE=unknown"
set "SIZE=unknown"
set "TITLE=unknown"

%YTDLP% --print "%%(extractor)s" --print "%%(filesize,filesize_approx)s" --print "%%(title)s" --no-warnings "%url%" > "%META_FILE%" 2>nul

set "LINE=1"
for /f "usebackq delims=" %%A in ("%META_FILE%") do (
    if "!LINE!"=="1" set "SITE=%%A"
    if "!LINE!"=="2" set "SIZE=%%A"
    if "!LINE!"=="3" set "TITLE=%%A"
    set /a LINE+=1
)
if exist "%META_FILE%" del "%META_FILE%"

if "!SITE!"=="" set "SITE=unknown"
if "!SIZE!"=="" set "SIZE=unknown"
if "!SIZE!"=="NA" set "SIZE=unknown"
if "!TITLE!"=="" set "TITLE=unknown"

set /a COUNT+=1
set "TIME=!date! !time!"

echo !COUNT! ^| %url% ^| %mode% ^| !SITE! ^| !SIZE! ^| !TITLE! ^| !TIME! ^| !STATUS!>> "%LOGFILE%"

goto :eof