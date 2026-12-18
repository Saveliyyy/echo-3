@echo off
setlocal
cd /d "%~dp0"
if defined MINGW_HOME set "PATH=%MINGW_HOME%\bin;%PATH%"
if not exist build mkdir build
for %%F in (bytes offsets memory) do (
    gcc -std=c99 -Wall -Wpedantic -Wextra -Werror %%F.c -o build\%%F.exe || exit /b 1
)
gcc -std=c99 -Wall -Wpedantic -Wextra -Werror -fpack-struct=1 offsets.c -o build\packed.exe || exit /b 1
build\bytes.exe build\data.bin || exit /b 1
build\offsets.exe
build\packed.exe
