"""Bezi v ohrade: 127.0.0.1:8000 -> /spoj/s, potom spusti prikaz."""
import socket, subprocess, sys, threading
def pumpa(a, b):
    try:
        while True:
            d = a.recv(65536)
            if not d: break
            b.sendall(d)
    except OSError: pass
    for s, h in ((b, socket.SHUT_WR), (a, socket.SHUT_RD)):
        try: s.shutdown(h)
        except OSError: pass
def spoj(c):
    u = socket.socket(socket.AF_UNIX)
    try: u.connect("/spoj/s")
    except OSError: return c.close()
    t = threading.Thread(target=pumpa, args=(c, u), daemon=True); t.start(); pumpa(u, c); t.join(5); c.close(); u.close()
l = socket.create_server(("127.0.0.1", 8000))
def prijem():
    while True: threading.Thread(target=spoj, args=(l.accept()[0],), daemon=True).start()
threading.Thread(target=prijem, daemon=True).start()
sys.exit(subprocess.run(sys.argv[1:]).returncode)
