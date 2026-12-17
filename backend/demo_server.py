
"""Goalpara disaster-response demo API with SQLite persistence."""

import argparse
import hashlib
import heapq
import json
import math
import secrets
import sqlite3
import threading
import time

from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
from uuid import uuid4


# --------------------------------------------------
# CONFIGURATION
# --------------------------------------------------

BASE_DIR = Path(__file__).parent
DB_PATH = BASE_DIR / "disaster_response.db"

DATA = json.loads(
    (BASE_DIR / "data" / "goalpara_demo.json").read_text(
        encoding="utf-8"
    )
)

LOCK = threading.Lock()
MISSION = None
LEG_SECONDS = 12.0


def current_time():
    return datetime.now(timezone.utc).isoformat()


# --------------------------------------------------
# DATABASE INITIALIZATION
# --------------------------------------------------

def get_db():
    connection = sqlite3.connect(DB_PATH, timeout=15)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")
    return connection


def initialize_database():
    with get_db() as db:

        db.execute("""
            CREATE TABLE IF NOT EXISTS victims (
                victim_id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                phone TEXT NOT NULL UNIQUE,
                blood_group TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                password_salt TEXT NOT NULL,
                created_at TEXT NOT NULL
            )
        """)

        db.execute("""
            CREATE TABLE IF NOT EXISTS emergency_contacts (
                contact_id INTEGER PRIMARY KEY AUTOINCREMENT,
                victim_id INTEGER NOT NULL,
                contact_name TEXT NOT NULL,
                contact_phone TEXT NOT NULL,
                relationship TEXT,
                FOREIGN KEY (victim_id)
                    REFERENCES victims(victim_id)
                    ON DELETE CASCADE
            )
        """)

        db.execute("""
            CREATE TABLE IF NOT EXISTS incidents (
                incident_id TEXT PRIMARY KEY,
                victim_id INTEGER,
                status TEXT NOT NULL,
                latitude REAL,
                longitude REAL,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                FOREIGN KEY (victim_id)
                    REFERENCES victims(victim_id)
            )
        """)

        db.execute("""
            CREATE TABLE IF NOT EXISTS sessions (
                session_id INTEGER PRIMARY KEY AUTOINCREMENT,
                victim_id INTEGER NOT NULL,
                token_hash TEXT NOT NULL UNIQUE,
                created_at TEXT NOT NULL,
                FOREIGN KEY (victim_id)
                    REFERENCES victims(victim_id)
                    ON DELETE CASCADE
            )
        """)

        db.commit()

    print(f"SQLite database ready: {DB_PATH}", flush=True)


# --------------------------------------------------
# PASSWORD SECURITY
# --------------------------------------------------

def hash_password(password, salt):
    return hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt.encode("utf-8"),
        200000
    ).hex()


def public_victim(victim_id):
    with get_db() as db:
        victim = db.execute(
            """
            SELECT victim_id, name, phone, blood_group
            FROM victims
            WHERE victim_id = ?
            """,
            (victim_id,)
        ).fetchone()

        if victim is None:
            return None

        contact = db.execute(
            """
            SELECT contact_name, contact_phone, relationship
            FROM emergency_contacts
            WHERE victim_id = ?
            ORDER BY contact_id
            LIMIT 1
            """,
            (victim_id,)
        ).fetchone()

    result = dict(victim)
    result["emergency_contact"] = (
        dict(contact) if contact else None
    )

    return result


def mission_contact():
    """Return registered victim and emergency-contact details for the active demo mission."""
    if MISSION is None:
        return None

    victim_id = MISSION.get("victim_id")
    if victim_id is None:
        return None

    return public_victim(victim_id)


def authenticate_request(handler):
    header = handler.headers.get("Authorization", "")

    if not header.startswith("Bearer "):
        return None

    token = header[7:].strip()

    if not token:
        return None

    token_hash = hashlib.sha256(
        token.encode("utf-8")
    ).hexdigest()

    with get_db() as db:
        session = db.execute(
            """
            SELECT victim_id
            FROM sessions
            WHERE token_hash = ?
            """,
            (token_hash,)
        ).fetchone()

    return session["victim_id"] if session else None


# --------------------------------------------------
# VICTIM REGISTRATION AND LOGIN
# --------------------------------------------------

def register_victim(payload):
    name = str(payload.get("name", "")).strip()
    phone = str(payload.get("phone", "")).strip()
    blood_group = str(payload.get("blood_group", "")).strip()
    password = str(payload.get("password", ""))

    contact_name = str(
        payload.get("contact_name", "")
    ).strip()

    contact_phone = str(
        payload.get("contact_phone", "")
    ).strip()

    relationship = str(
        payload.get("relationship", "")
    ).strip()

    if not all([
        name,
        phone,
        blood_group,
        password,
        contact_name,
        contact_phone
    ]):
        raise ValueError("Please complete all required fields.")

    if len(password) < 6:
        raise ValueError("Password must contain at least 6 characters.")

    if len(phone) > 20 or len(contact_phone) > 20:
        raise ValueError("Phone number is too long.")

    salt = secrets.token_hex(16)
    password_hash = hash_password(password, salt)

    try:
        with get_db() as db:
            cursor = db.execute(
                """
                INSERT INTO victims
                (name, phone, blood_group, password_hash,
                 password_salt, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (
                    name,
                    phone,
                    blood_group,
                    password_hash,
                    salt,
                    current_time()
                )
            )

            victim_id = cursor.lastrowid

            db.execute(
                """
                INSERT INTO emergency_contacts
                (victim_id, contact_name, contact_phone, relationship)
                VALUES (?, ?, ?, ?)
                """,
                (
                    victim_id,
                    contact_name,
                    contact_phone,
                    relationship
                )
            )

            db.commit()

    except sqlite3.IntegrityError:
        raise ValueError(
            "This phone number is already registered."
        )

    return public_victim(victim_id)


def login_victim(payload):
    phone = str(payload.get("phone", "")).strip()
    password = str(payload.get("password", ""))

    if not phone or not password:
        raise ValueError("Enter your phone number and password.")

    with get_db() as db:
        victim = db.execute(
            "SELECT * FROM victims WHERE phone = ?",
            (phone,)
        ).fetchone()

        if victim is None:
            raise ValueError("Invalid phone number or password.")

        expected_hash = hash_password(
            password,
            victim["password_salt"]
        )

        if not secrets.compare_digest(
            expected_hash,
            victim["password_hash"]
        ):
            raise ValueError("Invalid phone number or password.")

        token = secrets.token_urlsafe(32)
        token_hash = hashlib.sha256(
            token.encode("utf-8")
        ).hexdigest()

        db.execute(
            """
            INSERT INTO sessions
            (victim_id, token_hash, created_at)
            VALUES (?, ?, ?)
            """,
            (
                victim["victim_id"],
                token_hash,
                current_time()
            )
        )

        db.commit()

    return {
        "token": token,
        "victim": public_victim(victim["victim_id"])
    }


# --------------------------------------------------
# GOALPARA ROUTING
# --------------------------------------------------

def route(start, finish):
    queue = [(0, start, [])]
    seen = set()

    while queue:
        distance, node, links = heapq.heappop(queue)

        if node in seen:
            continue

        seen.add(node)

        if node == finish:
            points = [DATA["nodes"][start]]

            for index in links:
                points.extend(
                    DATA["edges"][index]["points"][1:]
                )

            return {
                "points": points,
                "distance": round(distance)
            }

        for index, edge in enumerate(DATA["edges"]):
            if (
                edge["a"] == node
                and not edge["blocked"]
                and edge["b"] not in seen
            ):
                heapq.heappush(
                    queue,
                    (
                        distance + edge["length"],
                        edge["b"],
                        links + [index]
                    )
                )

    raise ValueError(
        "No route avoiding the simulated debris was found."
    )


def position(points, fraction):
    lengths = [
        math.hypot(
            (b[1] - a[1]) * 0.898,
            b[0] - a[0]
        )
        for a, b in zip(points, points[1:])
    ]

    distance = sum(lengths) * fraction

    for a, b, length in zip(
        points, points[1:], lengths
    ):
        if distance <= length and length:
            ratio = distance / length

            return [
                a[i] + (b[i] - a[i]) * ratio
                for i in range(2)
            ]

        distance -= length

    return points[-1]


# --------------------------------------------------
# INCIDENT DATABASE OPERATIONS
# --------------------------------------------------

def save_incident(incident_id, victim_id, status, location):
    latitude = location[0] if location else None
    longitude = location[1] if location else None
    now = current_time()

    with get_db() as db:
        db.execute(
            """
            INSERT INTO incidents
            (incident_id, victim_id, status, latitude,
             longitude, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (
                incident_id,
                victim_id,
                status,
                latitude,
                longitude,
                now,
                now
            )
        )
        db.commit()


def update_incident(incident_id, status):
    with get_db() as db:
        db.execute(
            """
            UPDATE incidents
            SET status = ?, updated_at = ?
            WHERE incident_id = ?
            """,
            (status, current_time(), incident_id)
        )
        db.commit()


# --------------------------------------------------
# RESCUE MISSION
# --------------------------------------------------

def snapshot():
    if MISSION is None:
        return None

    result = dict(MISSION)

    if result["status"] in ("to_victim", "to_hospital"):
        fraction = min(
            1,
            (time.monotonic() - result["started"]) / LEG_SECONDS
        )

        result["position"] = position(
            result["route"]["points"],
            fraction
        )

        if fraction >= 1:
            new_status = (
                "arrived"
                if result["status"] == "to_victim"
                else "complete"
            )

            MISSION["status"] = new_status
            MISSION["position"] = result["position"]
            result["status"] = new_status

            update_incident(
                result["id"],
                new_status
            )

    return {
        key: value
        for key, value in result.items()
        if key != "started"
    }


def action(name, payload):
    global MISSION

    with LOCK:
        current = snapshot()

        if name == "sos":
            if current and current["status"] != "complete":
                return current

            incident_id = uuid4().hex[:8]
            victim_id = payload.get("victim_id")

            if victim_id is not None:
                with get_db() as db:
                    exists = db.execute(
                        "SELECT victim_id FROM victims WHERE victim_id = ?",
                        (victim_id,)
                    ).fetchone()

                if exists is None:
                    raise ValueError("Victim profile not found.")

            victim_location = DATA["nodes"][DATA["victim"]]

            MISSION = {
                "id": incident_id,
                "victim_id": victim_id,
                "status": "pending",
                "position": DATA["nodes"][DATA["rescuer"]],
                "route": None
            }

            save_incident(
                incident_id,
                victim_id,
                "pending",
                victim_location
            )

        elif name == "accept":
            if (
                not current
                or current["id"] != payload.get("id")
                or current["status"] != "pending"
            ):
                raise ValueError("This SOS is no longer pending.")

            MISSION.update(
                status="to_victim",
                started=time.monotonic(),
                route=route(
                    DATA["rescuer"],
                    DATA["victim"]
                )
            )

            update_incident(MISSION["id"], "to_victim")

        elif name == "hospital":
            if (
                not current
                or current["id"] != payload.get("id")
                or current["status"] != "arrived"
            ):
                raise ValueError(
                    "The rescuer must reach the victim first."
                )

            MISSION.update(
                status="to_hospital",
                started=time.monotonic(),
                route=route(
                    DATA["victim"],
                    DATA["hospital"]
                )
            )

            update_incident(MISSION["id"], "to_hospital")

        else:
            raise ValueError("Unknown action.")

        return snapshot()


# --------------------------------------------------
# HTTP API
# --------------------------------------------------

class Handler(BaseHTTPRequestHandler):

    def reply(self, data, status=200):
        body = json.dumps(data, allow_nan=False).encode()

        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header(
            "Access-Control-Allow-Headers",
            "Content-Type, Authorization"
        )
        self.send_header(
            "Access-Control-Allow-Methods",
            "GET, POST, OPTIONS"
        )
        self.end_headers()

        self.wfile.write(body)

    def read_payload(self):
        size = int(self.headers.get("Content-Length", 0))

        if not 0 <= size <= 4096:
            raise ValueError("Invalid request length.")

        return json.loads(
            self.rfile.read(size) or b"{}"
        )

    def do_OPTIONS(self):
        self.reply({})

    def do_GET(self):
        path = urlsplit(self.path).path

        if path == "/demo/map":
            self.reply(DATA)
            return

        if path == "/demo/state":
            with LOCK:
                self.reply({"mission": snapshot()})
            return

        if path == "/demo/contact":
            with LOCK:
                contact = mission_contact()
            self.reply({"contact": contact})
            return

        if path == "/auth/profile":
            victim_id = authenticate_request(self)

            if victim_id is None:
                self.reply({"error": "Authentication required."}, 401)
                return

            self.reply({
                "victim": public_victim(victim_id)
            })
            return

        self.reply({"error": "Unknown endpoint."}, 404)

    def do_POST(self):
        try:
            payload = self.read_payload()
            path = urlsplit(self.path).path

            if path == "/auth/register":
                victim = register_victim(payload)
                self.reply({"victim": victim}, 201)
                return

            if path == "/auth/login":
                self.reply(login_victim(payload))
                return

            if path in (
                "/demo/sos",
                "/demo/accept",
                "/demo/hospital"
            ):
                if path == "/demo/sos":
                    victim_id = authenticate_request(self)

                    if victim_id is not None:
                        payload["victim_id"] = victim_id

                result = action(
                    path.rsplit("/", 1)[-1],
                    payload
                )

                self.reply({"mission": result})
                return

            self.reply({"error": "Unknown endpoint."}, 404)

        except (ValueError, TypeError, AttributeError) as exc:
            self.reply({"error": str(exc)}, 400)

        except sqlite3.Error:
            self.reply({"error": "Database operation failed."}, 500)


# --------------------------------------------------
# SERVER STARTUP
# --------------------------------------------------

if __name__ == "__main__":
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--host",
        default="127.0.0.1"
    )

    parser.add_argument(
        "--port",
        type=int,
        default=8000
    )

    args = parser.parse_args()

    initialize_database()

    with ThreadingHTTPServer(
        (args.host, args.port),
        Handler
    ) as server:

        print(
            f"Goalpara exercise backend on {args.host}:{args.port}",
            flush=True
        )

        server.serve_forever()
