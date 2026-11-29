"""Thin helper around PyMySQL. Every query is run with %s placeholders and a
parameter tuple, so values are never concatenated into the SQL text."""
import os
import pymysql
import pymysql.cursors


def connect():
    return pymysql.connect(
        host=os.environ.get("DB_HOST", "127.0.0.1"),
        port=int(os.environ.get("DB_PORT", "3306")),
        user=os.environ.get("DB_USER", "root"),
        password=os.environ.get("DB_PASSWORD", ""),
        database=os.environ.get("DB_NAME", "soccer_academy"),
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=False,
    )


def query(sql, params=()):
    """Run a SELECT and return all rows as a list of dicts."""
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


def execute(sql, params=()):
    """Run one INSERT/UPDATE/DELETE in its own transaction.
    Returns the new AUTO_INCREMENT id. Database errors propagate to the caller."""
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            new_id = cur.lastrowid
        conn.commit()
        return new_id
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def transaction(work):
    """Run work(cursor) inside one transaction: commit if it returns, roll back on any error."""
    conn = connect()
    try:
        with conn.cursor() as cur:
            result = work(cur)
        conn.commit()
        return result
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()
