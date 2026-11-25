import os
import psycopg
from flask import Flask, jsonify

app = Flask(__name__)
DSN = (f"host=db dbname={os.environ['POSTGRES_DB']} "
       f"user={os.environ['POSTGRES_USER']} password={os.environ['POSTGRES_PASSWORD']}")

@app.get("/api/health")
def health():
    try:
        with psycopg.connect(DSN, connect_timeout=3) as conn:
            conn.execute("SELECT 1")
        return jsonify(status="ok", database="up")
    except Exception:
        return jsonify(status="degraded", database="down"), 503

@app.get("/api/cours")
def cours():
    with psycopg.connect(DSN) as conn:
        rows = conn.execute("SELECT code, titre, enseignant FROM cours ORDER BY code").fetchall()
    return jsonify([{"code": r[0], "titre": r[1], "enseignant": r[2]} for r in rows])
