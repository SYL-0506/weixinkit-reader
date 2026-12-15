@echo off
chcp 65001 >nul
title Step 1 - Bind GitHub Repo / 第1步 绑定GitHub仓库
cd /d "%~dp0"

echo.
echo ============================================================
echo   [Step 1/2]  Bind GitHub repository  /  绑定 GitHub 仓库
echo ============================================================
echo.
echo   This links this folder to your GitHub repo, so the cloud
echo   Mac can compile the IPA for your iPhone.
echo.
echo   Before you start, you need ONE thing:
echo   A free GitHub account and an EMPTY repository.
echo   (See the manual: "How to create GitHub repo")
echo.
echo ------------------------------------------------------------
echo.

set /p REPOURL="Paste your repo URL here / 粘贴仓库地址 (e.g. https://github.com/YOURNAME/weixinkit.git): "

if "%REPOURL%"=="" (
  echo   [ERROR] Nothing entered. / 没有输入地址。
  pause
  exit /b 1
)

echo.
echo   Setting remote... / 正在绑定...
git remote remove origin >nul 2>&1
git remote add origin "%REPOURL%"
git branch -M main

echo.
echo   Pushing source code to GitHub... / 正在把源码推送到 GitHub...
echo   (First time may ask for GitHub login - sign in via browser)
echo.
git push -u origin main

if errorlevel 1 (
  echo.
  echo   [PUSH FAILED] / 推送失败
  echo   Common causes: repo URL wrong, or not logged in to GitHub.
  echo   See manual "Fix GitHub login" section.
  pause
  exit /b 1
)

echo.
echo ============================================================
echo   [OK] Source uploaded! / 源码上传成功！
echo   Now run "第2步-一键编译.bat" after GitHub finishes building.
echo   接下来等 GitHub 编译完，再运行「第2步-一键编译.bat」
echo ============================================================
echo.
pause
