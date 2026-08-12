import socket
from pathlib import Path

import uvicorn

ROOT = Path(__file__).resolve().parent


def local_ip():
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.connect(("8.8.8.8", 80))
        address = sock.getsockname()[0]
        sock.close()
        return address
    except OSError:
        return "IP-DO-COMPUTADOR"


if __name__ == "__main__":
    (ROOT / "data").mkdir(exist_ok=True)
    print(f"NIL LAV Caixa iniciado.\nPC: http://127.0.0.1:8000\nRede futura/celular: http://{local_ip()}:8000")
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000)

