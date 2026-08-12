"""Aplicativo desktop NIL LAV Caixa, sem abrir o navegador externo."""
import os
import socket
import sys
import threading
import time
from pathlib import Path

import uvicorn


def application_dir() -> Path:
    return Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parent


def wait_for_server(port: int, timeout: float = 12) -> bool:
    deadline = time.time() + timeout
    while time.time() < deadline:
        with socket.socket() as sock:
            sock.settimeout(.25)
            if sock.connect_ex(("127.0.0.1", port)) == 0:
                return True
        time.sleep(.1)
    return False


def main(check_only: bool = False) -> int:
    base = application_dir()
    data_dir = base / "data"
    data_dir.mkdir(parents=True, exist_ok=True)
    os.environ["NILLAV_DATA_DIR"] = str(data_dir)
    log_stream = (data_dir / "desktop.log").open("a", encoding="utf-8", buffering=1)
    sys.stdout = sys.stderr = log_stream

    from app.main import app as fastapi_app

    config = uvicorn.Config(fastapi_app, host="127.0.0.1", port=8765, log_level="warning")
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, daemon=True)
    thread.start()
    if not wait_for_server(8765):
        print("Servidor interno não iniciou dentro do tempo esperado.")
        log_stream.close()
        return 1

    if check_only:
        server.should_exit = True
        thread.join(timeout=5)
        log_stream.close()
        return 0

    import webview

    window = webview.create_window(
        "NIL LAV — Controle de Caixa",
        "http://127.0.0.1:8765",
        width=1280,
        height=820,
        min_size=(900, 620),
        background_color="#F2F7F9",
        text_select=True,
    )

    def close_server():
        server.should_exit = True

    window.events.closed += close_server
    webview.start(private_mode=False)
    server.should_exit = True
    thread.join(timeout=5)
    log_stream.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main("--check" in sys.argv))
