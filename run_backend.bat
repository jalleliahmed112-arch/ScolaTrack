@echo off
echo ===================================================
echo   DEMARRAGE DU SERVEUR BACKEND SPRING BOOT (SCOL)
echo ===================================================
cd /d "%~dp0scol"

rem Setup JAVA_HOME if not already set or invalid
if not defined JAVA_HOME (
    if exist "C:\Program Files\Android\Android Studio\jbr\bin\java.exe" (
        set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
    ) else if exist "C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.3\jbr\bin\java.exe" (
        set "JAVA_HOME=C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.3\jbr"
    )
)

rem Find Maven executable
set "MVN_CMD=mvn"
where mvn >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    if exist "C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.3\plugins\maven-plugin\lib\maven3\bin\mvn.cmd" (
        set "MVN_CMD=C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.3\plugins\maven-plugin\lib\maven3\bin\mvn.cmd"
    )
)

echo JAVA_HOME: %JAVA_HOME%
echo MVN: %MVN_CMD%
echo.

"%MVN_CMD%" spring-boot:run
pause
