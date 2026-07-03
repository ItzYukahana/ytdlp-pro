@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion
set "AUTO_PROXY_MODE=0"

:: ===================== ПУТИ =====================
set "BASE=%~dp0"

set "YTDLP=!BASE!yt-dlp.exe"
set "FFMPEG=!BASE!FFmpeg\bin"

set "VIDEO_DIR=!BASE!video"
set "AUDIO_DIR=!BASE!audio"

set "TEMP_DIR=!BASE!Temp"
set "ARCHIVE_DIR=!BASE!Archive"
set "LOGFILE=!BASE!log.txt"

set "PLAYLIST_FILE=!TEMP_DIR!\temp file with links.txt"
set "META_FILE=!TEMP_DIR!\meta.txt"
set "URL_CHECK_FILE=!TEMP_DIR!\check.txt"

if not exist "!VIDEO_DIR!" mkdir "!VIDEO_DIR!" 2>nul
if not exist "!AUDIO_DIR!" mkdir "!AUDIO_DIR!" 2>nul
if not exist "!TEMP_DIR!" mkdir "!TEMP_DIR!" 2>nul
if not exist "!ARCHIVE_DIR!" mkdir "!ARCHIVE_DIR!" 2>nul

:: ===================== ЛОГ СЧЁТЧИК =====================
set /a COUNT=0
if exist "!LOGFILE!" (
    for /f %%A in ('type "!LOGFILE!" 2^>nul ^| find /c /v ""') do set /a COUNT=%%A
)

:START_MENU
echo.
echo =======================================
echo     YT-DLP PRO 
echo =======================================
echo.
echo Введите ссылку 
echo Введите "U" для обновления yt-dlp.
echo Введите "P" для настройки ПРОКСИ.
echo Введите "9" для ОЧИСТКИ ВСЕХ АРХИВОВ.
echo Введите "0" для выхода.
echo.
set /p raw_input=Ввод: 

set "input_url=!raw_input:"=!"

if "!input_url!"=="0" goto EXIT_APP

if "!input_url!"=="9" (
    echo.
    echo Очистка папки архивов...
    if exist "!ARCHIVE_DIR!\*.txt" del /q "!ARCHIVE_DIR!\*.txt" 2>nul
    echo Все архивы успешно удалены!
    pause
    cls
    goto START_MENU
)

if /i "!input_url!"=="U" (
    echo.
    echo Запуск обновления yt-dlp...
    "!YTDLP!" -U
    echo.
    pause
    cls
    goto START_MENU
)

if /i "!input_url!"=="P" (
    cls
    goto PROXY_MENU
)

if exist "!TEMP_DIR!" rd /s /q "!TEMP_DIR!" 2>nul
mkdir "!TEMP_DIR!" 2>nul

:: ===================== АНАЛИЗ ССЫЛКИ =====================
echo.
echo Анализ ссылки...

set "IS_YOUTUBE=0"
set "IS_PLAYLIST=0"
set "PL_TITLE="

> "!URL_CHECK_FILE!" echo(!input_url!

findstr /i "youtube.com youtu.be" "!URL_CHECK_FILE!" >nul 2>&1
if not errorlevel 1 set "IS_YOUTUBE=1"

if "!IS_YOUTUBE!"=="1" goto ANALYZE_YOUTUBE

echo Обнаружена ссылка стороннего сайта (будет обработана напрямую).
goto CHOOSE_FORMAT

:ANALYZE_YOUTUBE
findstr /i /c:"watch?v=" /c:"youtu.be/" /c:"shorts/" "!URL_CHECK_FILE!" >nul 2>&1
if not errorlevel 1 (
    echo Обнаружено одиночное видео YouTube.
    set "IS_PLAYLIST=0"
) else (
    findstr /i /c:"list=" /c:"/c/" /c:"/channel/" /c:"/user/" /c:"@" /c:"/playlist" "!URL_CHECK_FILE!" >nul 2>&1
    if not errorlevel 1 (
        echo Обнаружен YouTube Плейлист или Канал. Получение названия...
        set "IS_PLAYLIST=1"
        
        set "PL_TITLE="
        "!YTDLP!" --print "playlist_title" --playlist-end 1 --no-warnings "!input_url!" > "!META_FILE!" 2>nul
        
        if exist "!META_FILE!" (
            set /p PL_TITLE=<"!META_FILE!"
            del "!META_FILE!" 2>nul
        )
        
        if defined PL_TITLE set "PL_TITLE=!PL_TITLE:"=!"
        if not defined PL_TITLE set "PL_TITLE=Playlist"
        if "!PL_TITLE!"=="NA" set "PL_TITLE=Playlist"
        if "!PL_TITLE!"=="" set "PL_TITLE=Playlist"
        echo Название: !PL_TITLE!
    ) else (
        echo Обнаружена обычная ссылка YouTube.
        set "IS_PLAYLIST=0"
    )
)
goto CHOOSE_FORMAT

:CHOOSE_FORMAT
echo.
echo Что будем скачивать? (0 - В главное меню)
echo 1 - Видео
echo 2 - Аудио
echo.
set /p mode=Выбор: 

if "!mode!"=="0" (
    cls
    goto START_MENU
)

if not "!mode!"=="1" if not "!mode!"=="2" (
    echo Неверный выбор!
    pause
    cls
    goto START_MENU
)

:: ===================== НАСТРОЙКА ПАПОК =====================
set "TARGET_VIDEO_DIR=!VIDEO_DIR!"
set "TARGET_AUDIO_DIR=!AUDIO_DIR!"

if "!IS_PLAYLIST!"=="1" (
    call :SANITIZE_TITLE
    set "TARGET_VIDEO_DIR=!VIDEO_DIR!\!PL_TITLE!"
    set "TARGET_AUDIO_DIR=!AUDIO_DIR!\!PL_TITLE!"
)

if "!mode!"=="1" if not exist "!TARGET_VIDEO_DIR!" mkdir "!TARGET_VIDEO_DIR!" 2>nul
if "!mode!"=="2" if not exist "!TARGET_AUDIO_DIR!" mkdir "!TARGET_AUDIO_DIR!"

if "!IS_PLAYLIST!"=="1" (
    echo Сбор ссылок плейлиста... Это может занять время.
    "!YTDLP!" --flat-playlist --print "webpage_url" "!input_url!" > "!PLAYLIST_FILE!"
) else (
    echo !input_url! > "!PLAYLIST_FILE!"
)

:: ===================== НАСТРОЙКА КАЧЕСТВА =====================
if "!mode!"=="1" goto MENU_VIDEO
if "!mode!"=="2" goto MENU_AUDIO

:MENU_VIDEO
echo.
echo === ВИДЕО === (0 - В главное меню)
echo 1 - оригинал
echo 2 - выбор качества (для YouTube)
echo 3 - 1080p MP4 (стандарт)
echo.
set /p vmode=Выбор: 

if "!vmode!"=="0" (cls & goto START_MENU)
if "!vmode!"=="1" (
    set "QUALITY_TAG=original"
    goto START_DOWNLOAD
)
if "!vmode!"=="3" (
    set "QUALITY_TAG=1080p_mp4"
    goto START_DOWNLOAD
)
if "!vmode!"=="2" goto VIDEO_QUALITY

echo Неверный выбор!
goto MENU_VIDEO

:VIDEO_QUALITY
echo.
echo Разрешение: (0 - В главное меню)
echo 1 - 144p
echo 2 - 240p
echo 3 - 480p
echo 4 - 720p
echo 5 - 1080p
echo 6 - 1440p
echo 7 - 2160p
echo.
set /p res=Выбор: 

if "!res!"=="0" (cls & goto START_MENU)

if "!res!"=="1" (set "FILTER=bestvideo[height<=144]+bestaudio/best[height<=144]/best" & set "QUALITY_TAG=144p")
if "!res!"=="2" (set "FILTER=bestvideo[height<=240]+bestaudio/best[height<=240]/best" & set "QUALITY_TAG=240p")
if "!res!"=="3" (set "FILTER=bestvideo[height<=480]+bestaudio[height<=480]/best" & set "QUALITY_TAG=480p")
if "!res!"=="4" (set "FILTER=bestvideo[height<=720]+bestaudio[height<=720]/best" & set "QUALITY_TAG=720p")
if "!res!"=="5" (set "FILTER=bestvideo[height<=1080]+bestaudio[height<=1080]/best" & set "QUALITY_TAG=1080p")
if "!res!"=="6" (set "FILTER=bestvideo[height<=1440]+bestaudio[height<=1440]/best" & set "QUALITY_TAG=1440p")
if "!res!"=="7" (set "FILTER=bestvideo[height<=2160]+bestaudio[height<=2160]/best" & set "QUALITY_TAG=2160p")

goto START_DOWNLOAD

:MENU_AUDIO
echo.
echo === АУДИО === (0 - В главное меню)
echo 1 - оригинал
echo 2 - форматы
echo 3 - M4A 320kbps
echo.
set /p amode=Выбор: 

if "!amode!"=="0" (cls & goto START_MENU)
if "!amode!"=="1" (
    set "QUALITY_TAG=original"
    goto START_DOWNLOAD
)
if "!amode!"=="3" (
    set "QUALITY_TAG=m4a_320kbps"
    goto START_DOWNLOAD
)
if "!amode!"=="2" goto AUDIO_QUALITY

echo Неверный выбор!
goto MENU_AUDIO

:AUDIO_QUALITY
echo.
echo Формат: (0 - В главное меню)
echo 1 - WAV
echo 2 - MP3
echo 3 - FLAC
echo 4 - M4A
echo 5 - OPUS
echo.
set /p af=Выбор: 

if "!af!"=="0" (cls & goto START_MENU)

if "!af!"=="1" (set "AUDIO_FORMAT=wav" & set "QUALITY_TAG=wav")
if "!af!"=="2" (set "AUDIO_FORMAT=mp3" & set "QUALITY_TAG=mp3")
if "!af!"=="3" (set "AUDIO_FORMAT=flac" & set "QUALITY_TAG=flac")
if "!af!"=="4" (set "AUDIO_FORMAT=m4a" & set "QUALITY_TAG=m4a")
if "!af!"=="5" (set "AUDIO_FORMAT=opus" & set "QUALITY_TAG=opus")

goto START_DOWNLOAD

:: ===================== ЦИКЛ СКАЧИВАНИЯ =====================
:START_DOWNLOAD
if "!IS_YOUTUBE!"=="1" (
    if "!mode!"=="1" set "CURRENT_ARCHIVE=!ARCHIVE_DIR!\video_!QUALITY_TAG!.txt"
    if "!mode!"=="2" set "CURRENT_ARCHIVE=!ARCHIVE_DIR!\audio_!QUALITY_TAG!.txt"
) else (
    set "CURRENT_ARCHIVE=!ARCHIVE_DIR!\archive_generic.txt"
)

echo.
echo =======================================
echo НАЧАЛО ЗАГРУЗКИ
echo Использование архива: !CURRENT_ARCHIVE!
echo =======================================

for /f "usebackq delims=" %%U in ("!PLAYLIST_FILE!") do (
    call :DOWNLOAD_ITEM "%%U"
)

echo.
echo =====================
echo ВСЕ ЗАДАЧИ ЗАВЕРШЕНЫ
echo =====================
if exist "!TEMP_DIR!" rd /s /q "!TEMP_DIR!" 2>nul
pause
cls
goto START_MENU

:EXIT_APP
if exist "!TEMP_DIR!" rd /s /q "!TEMP_DIR!" 2>nul
exit

:: ===================== ФУНКЦИИ =====================
:DOWNLOAD_ITEM
set "url=%~1"
set "STATUS=successfully"
set "PROXY_PARAM="

if "!AUTO_PROXY_MODE!"=="1" (
    call :AUTO_PROXY_DOWNLOAD "!url!"
) else (
    call :GET_PROXY_FOR_URL "!url!"
    echo.
    echo ---------------------------------------
    echo Обработка: !url!
    echo Используемый прокси: !PROXY_PARAM!
    echo ---------------------------------------
    call :RUN_YTDLP "!url!" "!PROXY_PARAM!"
    if errorlevel 1 set "STATUS=not successfully"
)

goto :DOWNLOAD_ITEM_AFTER

:DOWNLOAD_ITEM_AFTER
set "SITE=unknown"
set "SIZE=unknown"
set "TITLE=unknown"

"!YTDLP!" !PROXY_PARAM! --print "%%(extractor)s" --print "%%(filesize,filesize_approx)s" --print "%%(title)s" --no-warnings --no-playlist "!url!" > "!META_FILE!" 2>nul
    findstr /i /c:"youtube.com" /c:"youtu.be" "!URL_CHECK_FILE!" >nul 2>nul

if exist "!META_FILE!" (
    <"!META_FILE!" (
        set /p SITE=
        set /p SIZE=
        set /p TITLE=
    )
    del "!META_FILE!" 2>nul
)

if defined SITE set "SITE=!SITE:"=!"
if defined SIZE set "SIZE=!SIZE:"=!"
if defined TITLE set "TITLE=!TITLE:"=!"

if not defined SITE set "SITE=unknown"
if not defined SIZE set "SIZE=unknown"
if "!SIZE!"=="NA" set "SIZE=unknown"
if not defined TITLE set "TITLE=unknown"

set /a COUNT+=1
set "TIME=!date! !time!"
echo !COUNT! ^| !url! ^| !mode! ^| !SITE! ^| !SIZE! ^| !TITLE! ^| !TIME! ^| !STATUS!>> "!LOGFILE!"

goto :eof

:RUN_YTDLP
set "url=%~1"
set "PROXY_PARAM=%~2"
set "LOG_PROXY=!BASE!proxy_error.log"

if "!mode!"=="1" (
    if "!vmode!"=="1" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -f "bestvideo+bestaudio/best" --no-warnings -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
    if "!vmode!"=="3" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -f "bestvideo[height<=1080]+bestaudio[height<=1080]/best" --merge-output-format mp4 --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --no-warnings -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
    if "!vmode!"=="2" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -f "!FILTER!" --no-warnings -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
)

if "!mode!"=="2" (
    if "!amode!"=="1" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -x --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --no-warnings -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
    if "!amode!"=="3" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -x --audio-format m4a --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --postprocessor-args "ffmpeg:-b:a 320k" --no-warnings -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
    if "!amode!"=="2" (
        "!YTDLP!" !PROXY_PARAM! --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "!FFMPEG!" -x --audio-format !AUDIO_FORMAT! --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --no-warnings -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "!url!" 2>"!LOG_PROXY!"
    )
)

if errorlevel 1 exit /b 1
exit /b 0

:AUTO_PROXY_DOWNLOAD
set "url=%~1"
set "STATUS=not successfully"
set "PROXY_PARAM="
set "found_proxy=0"
set "excluded="

if not exist "!BASE!proxy list.txt" (
    echo Файл proxy list.txt не найден.
    echo Запустите Update Proxies.bat для его создания.
    pause
    goto :eof
)

echo.
echo ---------------------------------------
echo Автоматический режим прокси: !url!
echo ---------------------------------------

for /f "usebackq tokens=* delims=" %%P in ("!BASE!proxy list.txt") do (
    set "proxy=%%P"
    if defined proxy call :AUTO_PROXY_TRY "!proxy!"
    if "!AUTO_PROXY_TRY_RESULT!"=="0" (
        set "STATUS=successfully"
        set "found_proxy=1"
        goto :proxy_selected
    )
    if "!AUTO_PROXY_TRY_RESULT!"=="2" goto :proxy_error_exit
)

if "!found_proxy!"=="0" (
    echo Не найден рабочий прокси в proxy list.txt.
    set "STATUS=not successfully"
)
goto :proxy_done

:proxy_selected
goto :proxy_done

:proxy_error_exit
goto :proxy_done

:proxy_done
goto :eof

:AUTO_PROXY_TRY
set "proxy=%~1"
set "AUTO_PROXY_TRY_RESULT=1"
if "%proxy%"=="" exit /b 1

call :IS_EXCLUDED_PROXY "%proxy%"
if "%IS_EXCLUDED_RESULT%"=="1" exit /b 1

set "PROXY_PARAM=--proxy %proxy%"
echo Попытка прокси: %proxy%
call :RUN_YTDLP "!url!" "!PROXY_PARAM!"
set "runrc=%ERRORLEVEL%"
if %runrc% NEQ 0 (
    call :CHECK_PROXY_ERROR
    if "%PROXY_ERROR%"=="1" (
        echo Прокси %proxy% не рабочий, добавляем в исключение.
        set "excluded=!excluded!|%proxy%|"
        set "AUTO_PROXY_TRY_RESULT=1"
        exit /b 1
    )
    echo Ошибка не связана с прокси:
    type "!BASE!proxy_error.log"
    set "AUTO_PROXY_TRY_RESULT=2"
    exit /b 0
)
set "AUTO_PROXY_TRY_RESULT=0"
exit /b 0

:IS_EXCLUDED_PROXY
set "proxy=%~1"
set "IS_EXCLUDED_RESULT=0"
if defined excluded (
    set "check=!excluded:|%proxy%|=!"
    if not "!check!"=="!excluded!" set "IS_EXCLUDED_RESULT=1"
)
goto :eof

:CHECK_PROXY_ERROR
set "PROXY_ERROR=0"
if exist "!BASE!proxy_error.log" (
    findstr /I /C:"tunnel" /C:"connection" /C:"timed out" /C:"refused" /C:"403" /C:"429" /C:"socks" "!BASE!proxy_error.log" >nul 2>&1
    if not errorlevel 1 set "PROXY_ERROR=1"
)
goto :eof

:SANITIZE_TITLE
set "PL_TITLE=!PL_TITLE::=-!"
set "PL_TITLE=!PL_TITLE:?=-!"
set "PL_TITLE=!PL_TITLE:/=-!"
set "PL_TITLE=!PL_TITLE:\=-!"
set "PL_TITLE=!PL_TITLE:"='!"
set "PL_TITLE=!PL_TITLE:<=_!"
set "PL_TITLE=!PL_TITLE:>=_!"
set "PL_TITLE=!PL_TITLE:|=_!"
set "PL_TITLE=!PL_TITLE:*=_!"

:TRIM_LOOP
if "!PL_TITLE:~-1!"==" " set "PL_TITLE=!PL_TITLE:~0,-1!" & goto TRIM_LOOP
if "!PL_TITLE:~-1!"=="." set "PL_TITLE=!PL_TITLE:~0,-1!" & goto TRIM_LOOP

if "!PL_TITLE!"=="" set "PL_TITLE=Playlist"
goto :eof

:: ===================== МЕНЮ ПРОКСИ =====================
:PROXY_MENU
echo.
echo =======================================
echo     УПРАВЛЕНИЕ ПРОКСИ
echo =======================================
echo.
if "!AUTO_PROXY_MODE!"=="1" (
    echo Автоматический режим прокси: ВКЛЮЧЁН
    echo B - Отключить автоматический режим прокси
    echo 0 - Вернуться в главное меню
) else (
    echo Автоматический режим прокси: ВЫКЛЮЧЕН
    echo A - Включить автоматический режим прокси
    echo 1 - Добавить/Изменить прокси
    echo 2 - Просмотреть активные прокси
    echo 3 - Удалить прокси для сайта
    echo 4 - Очистить все прокси
    echo 0 - Вернуться в главное меню
)
echo.
set /p proxy_choice=Выбор:

if /i "!proxy_choice!"=="0" (
    cls
    goto START_MENU
)

if /i "!proxy_choice!"=="A" (
    if "!AUTO_PROXY_MODE!"=="1" (
        echo Автоматический режим прокси уже включён.
        pause
        cls
        goto PROXY_MENU
    )
    set "AUTO_PROXY_MODE=1"
    echo.
    echo Автоматический режим прокси включён.
    echo Все последующие скачивания будут выполняться выполняться через proxy list.txt.
    pause
    cls
    goto START_MENU
)

if /i "!proxy_choice!"=="B" (
    if "!AUTO_PROXY_MODE!"=="0" (
        echo Автоматический режим прокси уже выключен.
        pause
        cls
        goto PROXY_MENU
    )
    set "AUTO_PROXY_MODE=0"
    echo.
    echo Автоматический режим прокси отключен.
    pause
    cls
    goto START_MENU
)

if /i "!proxy_choice!"=="1" (
    if "!AUTO_PROXY_MODE!"=="1" (
        echo В режиме AUTO прокси нельзя настраивать доменные прокси.
        pause
        cls
        goto PROXY_MENU
    )
    goto ADD_PROXY
)

if /i "!proxy_choice!"=="2" (
    if "!AUTO_PROXY_MODE!"=="1" (
        echo В режиме AUTO прокси нельзя просматривать доменные прокси.
        pause
        cls
        goto PROXY_MENU
    )
    goto VIEW_PROXIES
)

if /i "!proxy_choice!"=="3" (
    if "!AUTO_PROXY_MODE!"=="1" (
        echo В режиме AUTO прокси нельзя удалять доменные прокси.
        pause
        cls
        goto PROXY_MENU
    )
    goto REMOVE_PROXY
)

if /i "!proxy_choice!"=="4" (
    if "!AUTO_PROXY_MODE!"=="1" (
        echo В режиме AUTO прокси нельзя очищать доменные прокси.
        pause
        cls
        goto PROXY_MENU
    )
    goto CLEAR_ALL_PROXIES
)

echo Неверный выбор!
pause
cls
goto PROXY_MENU

:ADD_PROXY
echo.
echo Введите адрес прокси (например: 192.168.1.1:8080):
set /p proxy_address=Ввод: 

if "!proxy_address!"=="" (
    echo Адрес прокси не может быть пустым!
    pause
    goto PROXY_MENU
)

echo.
echo Введите сайт/домен для этого прокси (например: youtube.com):
set /p proxy_domain=Ввод: 

if "!proxy_domain!"=="" (
    echo Домен не может быть пустым!
    pause
    goto PROXY_MENU
)

call :SAVE_PROXY "!proxy_address!" "!proxy_domain!"
echo.
echo Прокси успешно сохранён!
pause
cls
goto PROXY_MENU

:VIEW_PROXIES
cls
echo.
echo =======================================
echo     АКТИВНЫЕ ПРОКСИ
echo =======================================
echo.

if not exist "!PROXY_FILE!" (
    echo Прокси не найдены. Файл не существует.
    echo.
    pause
    goto PROXY_MENU
)

type "!PROXY_FILE!"
echo.
pause
goto PROXY_MENU

:REMOVE_PROXY
echo.
echo Введите домен прокси для удаления (например: youtube.com):
set /p del_domain=Ввод: 

if "!del_domain!"=="" (
    echo Домен не может быть пустым!
    pause
    goto PROXY_MENU
)

call :DELETE_PROXY "!del_domain!"
echo.
echo Прокси удалён!
pause
cls
goto PROXY_MENU

:CLEAR_ALL_PROXIES
echo.
echo Вы уверены? (Y/N)
set /p confirm=Подтверждение: 

if /i "!confirm!"=="Y" (
    if exist "!PROXY_FILE!" del /q "!PROXY_FILE!"
    echo Все прокси очищены!
) else (
    echo Отменено.
)
pause
cls
goto PROXY_MENU

:: ===================== ФУНКЦИИ ПРОКСИ =====================
:SAVE_PROXY
set "proxy_address=%~1"
set "proxy_domain=%~2"
set "PROXY_FILE=!BASE!proxy settings.txt"

setlocal enabledelayedexpansion
if exist "!PROXY_FILE!" (
    set "found=0"
    for /f "usebackq tokens=1,2 delims=|" %%A in ("!PROXY_FILE!") do (
        if "%%B"=="!proxy_domain!" (
            set "found=1"
        )
    ) 2>nul
    
    if "!found!"=="0" (
        echo !proxy_address!^|!proxy_domain!>> "!PROXY_FILE!"
    ) else (
        REM Удаляем старую запись и добавляем новую
        setlocal enabledelayedexpansion
        set "temp_file=!BASE!Temp\proxy_temp.txt"
        if not exist "!BASE!Temp" mkdir "!BASE!Temp" 2>nul
        type nul > "!temp_file!" 2>nul
        
        for /f "usebackq tokens=1,2 delims=|" %%A in ("!PROXY_FILE!") do (
            if not "%%B"=="!proxy_domain!" (
                echo %%A^|%%B>> "!temp_file!"
            )
        ) 2>nul
        
        move /y "!temp_file!" "!PROXY_FILE!" >nul 2>nul
        echo !proxy_address!^|!proxy_domain!>> "!PROXY_FILE!"
        endlocal
    )
) else (
    echo !proxy_address!^|!proxy_domain!> "!PROXY_FILE!"
)
endlocal
goto :eof

:DELETE_PROXY
set "del_domain=%~1"
set "PROXY_FILE=!BASE!proxy settings.txt"

if not exist "!PROXY_FILE!" goto :eof

setlocal enabledelayedexpansion
set "temp_file=!BASE!Temp\proxy_temp.txt"
if not exist "!BASE!Temp" mkdir "!BASE!Temp" 2>nul
type nul > "!temp_file!" 2>nul

for /f "usebackq delims=|" %%A in ("!PROXY_FILE!") do (
    for /f "tokens=2 delims=|" %%D in ("%%A") do (
        if not "%%D"=="!del_domain!" (
            echo %%A>> "!temp_file!"
        )
    )
) 2>nul

move /y "!temp_file!" "!PROXY_FILE!" >nul 2>nul
endlocal
goto :eof

:GET_PROXY_FOR_URL
set "url=%~1"
set "PROXY_FILE=!BASE!proxy settings.txt"
set "PROXY_PARAM="

if not exist "!PROXY_FILE!" goto :eof

for /f "usebackq tokens=1,2 delims=|" %%A in ("!PROXY_FILE!") do (
    set "proxy_addr=%%A"
    set "proxy_dom=%%B"
    if not "!url!"=="" (
        call set "temp=%%url:%%proxy_dom%%=%%"
        if not "!temp!"=="!url!" (
            set "PROXY_PARAM=--proxy !proxy_addr!"
        )
    )
) 2>nul

goto :eof