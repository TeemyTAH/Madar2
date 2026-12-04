$ErrorActionPreference = 'Stop'

Write-Host "`n========== MADAR BACKEND VERIFICATION ==========" -ForegroundColor Cyan

Write-Host "`n[1/3] Python compilation" -ForegroundColor Yellow
python -m compileall -q backend ai_engine
if ($LASTEXITCODE -ne 0) { throw "Python compilation failed." }

Write-Host "`n[2/3] Automated tests" -ForegroundColor Yellow
python -m pytest -q
if ($LASTEXITCODE -ne 0) { throw "Automated test suite failed." }

Write-Host "`n[3/3] Fresh SQLite bootstrap, integrity, and foreign keys" -ForegroundColor Yellow
@'
import shutil
import sqlite3
import tempfile
from pathlib import Path
from backend.app.database.database_manager import DatabaseManager

schema_source = Path("backend/app/database/schema.sql").resolve()
with tempfile.TemporaryDirectory(prefix="madar_verify_") as temp:
    root = Path(temp)
    schema_target = root / "backend/app/database/schema.sql"
    schema_target.parent.mkdir(parents=True)
    shutil.copy2(schema_source, schema_target)
    manager = DatabaseManager(base_dir=root)
    path = manager.initialize_database()
    conn = sqlite3.connect(path)
    try:
        integrity = conn.execute("PRAGMA integrity_check").fetchone()[0]
        foreign_keys = conn.execute("PRAGMA foreign_key_check").fetchall()
    finally:
        conn.close()
    print("Fresh database:", path.name)
    print("Integrity:", integrity)
    print("Foreign-key violations:", len(foreign_keys))
    if integrity != "ok" or foreign_keys:
        raise SystemExit("SQLite bootstrap/integrity verification failed.")
'@ | python -
if ($LASTEXITCODE -ne 0) { throw "SQLite bootstrap/integrity verification failed." }

Write-Host "`nMADAR BACKEND VERIFICATION: ALL CHECKS PASSED" -ForegroundColor Green
