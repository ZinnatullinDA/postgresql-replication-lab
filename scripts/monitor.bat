
@echo off
cd /d "%~dp0.."

echo ========================================
echo POSTGRESQL CLUSTER MONITORING
echo ========================================
echo Date: %date% %time%

echo.
echo ========== CONTAINERS ==========
docker compose ps -a

echo.
echo ========== PRIMARY ==========
docker exec -i pg-primary psql -U postgres -d practice3 -P pager=off -v ON_ERROR_STOP=1 < sql\monitoring\monitor_primary.sql

echo.
echo ========== REPLICA ==========
docker exec -i pg-replica psql -U postgres -d practice3 -P pager=off -v ON_ERROR_STOP=1 < sql\monitoring\monitor_replica.sql

echo.
echo ========================================
echo END OF MONITORING
echo ========================================
