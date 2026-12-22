#!/usr/bin/env python3
"""Fake nbfc daemon: speaks the nbfc unix-socket protocol for tests."""
import json
import os
import socket
import sys

SOCK = sys.argv[1]
LOG = sys.argv[2]

FANS = [
    {"Name": "fan0", "Temperature": 40.0, "CriticalTemperature": 90.0,
     "AutoMode": False, "Critical": False, "CurrentSpeed": 42.0,
     "TargetSpeed": 42.0, "RequestedSpeed": 42.0, "SpeedSteps": 100},
    {"Name": "fan1", "Temperature": 41.0, "CriticalTemperature": 90.0,
     "AutoMode": True, "Critical": False, "CurrentSpeed": 100.0,
     "TargetSpeed": 100.0, "RequestedSpeed": 100.0, "SpeedSteps": 100},
]


def handle(conn):
    buf = b""
    while b"\nEND" not in buf:
        data = conn.recv(4096)
        if not data:
            break
        buf += data

    line, _, _ = buf.partition(b"\nEND")
    if not line:
        conn.close()
        return

    req = json.loads(line.decode())
    cmd = req.get("Command")

    # log every request so the evidence log shows what the UI sent
    with open(LOG, "a") as f:
        f.write(json.dumps(req, sort_keys=True) + "\n")

    if cmd == "status":
        resp = {"Status": "OK", "PID": 1234, "SelectedConfigId": "test",
                "ReadOnly": False, "Fans": FANS}
    elif cmd == "set-fan-speed":
        resp = {"Status": "OK"}
    else:
        resp = {"Error": "unknown command"}

    conn.sendall((json.dumps(resp) + "\nEND").encode())
    conn.close()


os.path.exists(SOCK) and os.unlink(SOCK)
srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
srv.bind(SOCK)
srv.listen(8)
print("ready", flush=True)
while True:
    conn, _ = srv.accept()
    handle(conn)