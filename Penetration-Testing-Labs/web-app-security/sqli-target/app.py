"""Tiny, intentionally vulnerable Flask target used only by the SQLMap exercise.

The query below concatenates the user-controlled ``id`` parameter into a SQL
string. That is the entire point of this fixture: SQLMap is only ever pointed
at this synthetic service, never at an arbitrary system.
"""

import sqlite3

from flask import Flask, jsonify, request

app = Flask(__name__)

ITEMS = [
    (1, "Lab Widget", "Synthetic inventory item for the SQL injection lab"),
    (2, "Lab Gadget", "Second synthetic item with a deliberately boring name"),
]


def connect():
    connection = sqlite3.connect(":memory:")
    connection.execute(
        "CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT, description TEXT)"
    )
    connection.executemany(
        "INSERT INTO items (id, name, description) VALUES (?, ?, ?)", ITEMS
    )
    return connection


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/item")
def item():
    requested_id = request.args.get("id", "1")
    # Deliberately vulnerable: string concatenation instead of a bound parameter.
    query = (
        "SELECT id, name, description FROM items WHERE id = '"
        + requested_id
        + "'"
    )
    connection = connect()
    try:
        row = connection.execute(query).fetchone()
    except sqlite3.Error as exc:
        return jsonify(error=str(exc)), 500
    finally:
        connection.close()
    if row is None:
        return jsonify(item=None)
    return jsonify(item={"id": row[0], "name": row[1], "description": row[2]})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
