# =====================================================================
# backup.ps1 - backup of study_rooms_db (lab 17)
# Run in : PowerShell, from the project folder:  .\backup\backup.ps1
# Needs  : pg_dump, pg_dumpall and psql in PATH. PostgreSQL asks for the
#          password; it is never stored in this file.
# Result : files in backup\dumps\ (ignored by git, never upload dumps)
# =====================================================================
param(
    [string]$DbName = "study_rooms_db",
    [string]$DbUser = "postgres"
)

$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$dir   = Join-Path $PSScriptRoot "dumps"
New-Item -ItemType Directory -Force -Path $dir | Out-Null

# 1. Logical backup in custom format (compressed, restorable with pg_restore)
$custom = Join-Path $dir "${DbName}_$stamp.dump"
pg_dump -U $DbUser -d $DbName -Fc -f $custom
Write-Host "Custom-format dump: $custom"

# 2. Plain SQL backup (readable, can be opened in any editor)
$plain = Join-Path $dir "${DbName}_$stamp.sql"
pg_dump -U $DbUser -d $DbName -f $plain
Write-Host "Plain SQL dump:     $plain"

# 3. Roles of the cluster (app_user, report_reader). The dump contains
#    password hashes, so it must stay local and must NOT be committed.
$globals = Join-Path $dir "globals_$stamp.sql"
pg_dumpall -U $DbUser --globals-only -f $globals
Write-Host "Roles dump:         $globals"

# 4. CSV export of the main report (lab 11 / 17 export)
$csv = Join-Path $dir "reservations_$stamp.csv"
psql -U $DbUser -d $DbName -c "\copy (SELECT * FROM v_reservation_details ORDER BY booking_date, start_time) TO '$csv' WITH (FORMAT csv, HEADER true)"
Write-Host "CSV export:         $csv"
