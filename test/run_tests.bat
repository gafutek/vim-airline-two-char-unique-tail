@echo off
rem ------------------------------------------------------------
rem Run two_char_unique_tail tests on Windows (console vim.exe).
rem
rem   run_tests.bat                      -> uses vim.exe from PATH
rem   set VIM_EXE=C:\path\to\vim.exe & run_tests.bat
rem   set TCUT_AIRLINE_DIR=C:\path\to\vim-airline & run_tests.bat
rem        (use the real vim-airline instead of the built-in stubs)
rem ------------------------------------------------------------
setlocal EnableDelayedExpansion
if "%VIM_EXE%"=="" set "VIM_EXE=vim.exe"

where "%VIM_EXE%" >nul 2>&1
if errorlevel 1 if not exist "%VIM_EXE%" (
  echo [ERROR] vim not found: %VIM_EXE%
  exit /b 98
)

set "HERE=%~dp0"
set "TCUT_RESULT=%HERE%result.txt"
if exist "%TCUT_RESULT%" del "%TCUT_RESULT%"

rem --- Optional: second drive letter via subst (for the different-drive tests)
set "SUBST_DIR=%TEMP%\tcut_other_drive"
set "TCUT_OTHER_DRIVE="
if not exist "%SUBST_DIR%" mkdir "%SUBST_DIR%"
for %%D in (X Y Z W V) do (
  if not defined TCUT_OTHER_DRIVE (
    if not exist %%D:\ (
      subst %%D: "%SUBST_DIR%" >nul 2>&1
      if exist %%D:\ set "TCUT_OTHER_DRIVE=%%D:"
    )
  )
)

rem --- Optional: UNC path via the administrative share of the TEMP drive
rem     (skipped automatically by the test when the share is unavailable)
set "T=%TEMP%"
set "TCUT_UNC_ROOT=\\localhost\!T:~0,1!$!T:~2!\tcut_unc"
if not exist "%TEMP%\tcut_unc" mkdir "%TEMP%\tcut_unc"

echo Vim      : %VIM_EXE%
echo Drive    : %TCUT_OTHER_DRIVE%
echo UNC root : %TCUT_UNC_ROOT%
echo.

"%VIM_EXE%" -u NONE -i NONE -N -es -S "%HERE%test_two_char_unique_tail.vim"
set "RC=%ERRORLEVEL%"

if defined TCUT_OTHER_DRIVE subst %TCUT_OTHER_DRIVE% /D >nul 2>&1
rmdir /s /q "%SUBST_DIR%" >nul 2>&1
rmdir /s /q "%TEMP%\tcut_unc" >nul 2>&1

if exist "%TCUT_RESULT%" (
  type "%TCUT_RESULT%"
) else (
  echo [ERROR] result file was not created. Did Vim start? ^(VIM_EXE=%VIM_EXE%^)
  set "RC=99"
)
echo.
echo exit code: %RC%
exit /b %RC%
