"""Build the compact read-only mobile catalog from the checked-in USDA extract."""
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def build():
    asset = ROOT / "assets/usda28.db"
    asset.parent.mkdir(exist_ok=True)
    temporary = asset.with_suffix(".tmp")
    temporary.unlink(missing_ok=True)
    with sqlite3.connect(temporary) as db:
        db.execute("""CREATE TABLE foods (code TEXT PRIMARY KEY, name TEXT NOT NULL,
                   kcal REAL, protein REAL, carbs REAL, fat REAL, fiber REAL,
                   sodium REAL, portion REAL, unit TEXT)""")
        with (ROOT / "data/usda.tsv").open(encoding="utf-8") as source:
            rows = ([value or None for value in line.rstrip("\r\n").split("\t")]
                    for line in source)
            db.executemany("INSERT INTO foods VALUES (?,?,?,?,?,?,?,?,?,?)", rows)
        db.execute("CREATE INDEX food_name ON foods(name COLLATE NOCASE)")
        count, = db.execute("SELECT count(*) FROM foods").fetchone()
        if count != 8790:
            raise ValueError(f"Expected 8790 foods, got {count}")
    db.close()
    temporary.replace(asset)

if __name__ == "__main__":
    build()
