@echo off
rem Compila o fnaf.exe com NASM + MinGW (i686). Execute nesta pasta.
nasm -f win32 fnaf.asm -o fnaf.obj || goto :error
gcc -nostdlib -mwindows -e start fnaf.obj -o fnaf.exe -lkernel32 -luser32 -lgdi32 || goto :error
echo fnaf.exe compilado
goto :eof
:error
echo Falha na compilacao.
exit /b 1
