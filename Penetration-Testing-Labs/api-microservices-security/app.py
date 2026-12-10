from flask import Flask, jsonify, request
import base64
import binascii
import hashlib
import hmac
import json
import time

app = Flask(__name__)

SECRET = "synthetic-lab-secret"
USERS = {
    "alice": {"id": 101, "tenant": "alpha", "role": "user", "password": "alice-lab-password"},
    "bob": {"id": 202, "tenant": "beta", "role": "user", "password": "bob-lab-password"},
    "admin": {"id": 999, "tenant": "alpha", "role": "admin", "password": "admin-lab-password"},
}


def b64(value):
    return base64.urlsafe_b64encode(value).rstrip(b"=")


def issue_token(username):
    header = b64(json.dumps({"alg": "HS256", "typ": "JWT"}, separators=(",", ":")).encode())
    payload = b64(json.dumps({
        "sub": username,
        "tenant": USERS[username]["tenant"],
        "role": USERS[username]["role"],
        "exp": int(time.time()) + 3600,
    }, separators=(",", ":")).encode())
    signed = hmac.new(SECRET.encode(), header + b"." + payload, hashlib.sha256).digest()
    return (header + b"." + payload + b"." + b64(signed)).decode()


def verify_token():
    authorization = request.headers.get("Authorization", "")
    if not authorization.startswith("Bearer "):
        return None
    token = authorization.removeprefix("Bearer ")
    try:
        header, payload, signature = token.split(".")
        signing_input = f"{header}.{payload}".encode()
        expected = b64(hmac.new(SECRET.encode(), signing_input, hashlib.sha256).digest()).decode()
        if not hmac.compare_digest(signature, expected):
            return None
        decoded = base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4))
        claims = json.loads(decoded)
        if claims["exp"] < int(time.time()):
            return None
        return claims
    except (ValueError, KeyError, json.JSONDecodeError, binascii.Error):
        return None


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.post("/login")
def login():
    credentials = request.get_json(silent=True) or {}
    username = credentials.get("username")
    password = credentials.get("password", "")
    if (
        not isinstance(username, str)
        or not isinstance(password, str)
        or username not in USERS
        or not hmac.compare_digest(password, USERS[username]["password"])
    ):
        return jsonify(error="unknown synthetic account"), 401
    return jsonify(access_token=issue_token(username))


@app.get("/api/users/<int:user_id>")
def get_user(user_id):
    claims = verify_token()
    if claims is None:
        return jsonify(error="invalid or missing token"), 401
    target = next((user for user in USERS.values() if user["id"] == user_id), None)
    if target is None:
        return jsonify(error="user not found"), 404
    # Deliberately vulnerable: object existence is not checked against tenant/role.
    return jsonify(id=user_id, tenant=target["tenant"], role=target["role"], requested_by=claims["sub"])


@app.get("/api/tenants/<tenant>/orders")
def tenant_orders(tenant):
    claims = verify_token()
    if claims is None:
        return jsonify(error="invalid or missing token"), 401
    # Deliberately vulnerable: tenant path is not compared with token tenant.
    return jsonify(tenant=tenant, records=[{"order_id": "LAB-001", "owner": claims["sub"]}])


@app.post("/graphql")
def graphql():
    claims = verify_token()
    if claims is None:
        return jsonify(error="invalid or missing token"), 401
    query = request.json.get("query", "") if request.is_json else ""
    if "profile" in query.lower():
        return jsonify(data={"profile": {"user": claims["sub"], "tenant": claims["tenant"]}})
    return jsonify(errors=[{"message": "Only the lab profile field is available"}])
