import os
import socket
import sys
from pathlib import Path

import uvicorn

ROOT = Path(__file__).resolve().parent.parent


def port_in_use():
    with socket.socket() as sock:
        sock.settimeout(.3)
        return sock.connect_ex(("127.0.0.1", 8000)) == 0


if __name__ == "__main__":
    if port_in_use():
        raise SystemExit
    data = ROOT / "data"
    data.mkdir(exist_ok=True)
    pid_file = data / "server.pid"
    log = (data / "server.log").open("a", encoding="utf-8", buffering=1)
    sys.stdout = sys.stderr = log
    pid_file.write_text(str(os.getpid()), encoding="utf-8")
    try:
        uvicorn.run("app.main:app", host="0.0.0.0", port=8000)
    finally:
        pid_file.unlink(missing_ok=True)
        log.close()

