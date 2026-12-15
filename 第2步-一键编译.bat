@echo off
chcp 65001 >nul
title Step 2 - Build IPA / 第2步 一键编译
cd /d "%~dp0"

echo.
echo ============================================================
echo   [Step 2/2]  Build IPA on cloud Mac  /  云端编译 IPA
echo ============================================================
echo.
echo   This triggers a build on GitHub's cloud Mac.
echo   Takes about 3-8 minutes. No Mac needed on your PC.
echo.

rem ---- check remote bound ----
git remote get-url origin >nul 2>&1
if errorlevel 1 (
  echo   [ERROR] GitHub repo not bound yet.
  echo   请先运行「第1步-绑定Github.bat」
  pause
  exit /b 1
)

rem ---- commit any local changes ----
git add -A
git commit -m "trigger build" >nul 2>&1

echo.
echo   Triggering cloud build... / 正在触发云端编译...
git push origin main

if errorlevel 1 (
  echo.
  echo   [PUSH FAILED] Check your network / GitHub login.
  pause
  exit /b 1
)

echo.
echo ============================================================
echo   [OK] Build started! / 已触发编译！
echo.
echo   NEXT / 接下来:
echo   1) Open this page in browser / 浏览器打开下面网址:
echo.
for /f "tokens=*" %%a in ('git remote get-url origin') do set REMOTE=%%a
set REMOTE=%REMOTE:.git=%
set REMOTE=%REMOTE:git@github.com:=https://github.com/%
echo      %REMOTE%/actions
echo.
echo   2) Wait for the run to finish (green check), then click it.
echo      等运行完成（绿色对勾），点进去
echo.
echo   3) At the bottom "Artifacts", download
echo      "WeiXinKitReader-unsigned-IPA" (a .zip). Unzip it to get
echo      the .ipa file.
echo      在页面底部 Artifacts 下载 zip，解压得到 .ipa 文件
echo.
echo   4) Use AiSi assistant (爱思助手) to sign and install it.
echo      用爱思助手签名并安装到手机。
echo ============================================================
echo.

rem try to open the actions page
start "" "%REMOTE%/actions" >nul 2>&1

pause
