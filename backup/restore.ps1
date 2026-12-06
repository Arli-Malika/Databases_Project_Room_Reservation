# =====================================================================
# restore.ps1 - restore a backup into a NEW database and verify it (lab 17)
# Run in : PowerShell:  .\backup\restore.ps1 -DumpFile .\backup\dumps\study_rooms_db_<time>.dump
# The original database is not touched: we restore into study_rooms_restore,
# so a wrong restore can never destroy live data.
# =====================================================================
param(
    [Parameter(Mandatory = $true)] [string]$DumpFile,
    [string]$NewDb  = "study_rooms_restore",
    [string]$DbUser = "postgres"
)

# 1. Fresh empty database
psql -U $DbUser -d postgres -c "DROP DATABASE IF EXISTS $NewDb;"
psql -U $DbUser -d postgres -c "CREATE DATABASE $NewDb;"

# 2. Restore the custom-format dump
pg_restore -U $DbUser -d $NewDb --no-owner --no-privileges $DumpFile

# 3. Verify: the row counts must match the original database
$check = "SELECT 'users' AS t, COUNT(*) FROM users UNION ALL SELECT 'rooms', COUNT(*) FROM rooms UNION ALL SELECT 'reservations', COUNT(*) FROM reservations UNION ALL SELECT 'reservation_log', COUNT(*) FROM reservation_log;"
Write-Host "--- restored database ($NewDb) ---"
psql -U $DbUser -d $NewDb -c $check
Write-Host "--- original database (study_rooms_db) ---"
psql -U $DbUser -d study_rooms_db -c $check
