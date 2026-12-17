#!/usr/bin/env python3
"""tests/fake-printer.py – pretends to be printers, for the printer-finder tests. Changes nothing.

  python3 tests/fake-printer.py IPP-ADDRESS [JETDIRECT-ONLY-ADDRESS]
  e.g.   python3 tests/fake-printer.py 127.0.0.2 127.0.0.3

IPP-ADDRESS:  answers IPP Get-Printer-Attributes on port 631 like an office colour laser
              (model, location, state, 4 toners, its own address with a hostname we must replace)
              and also opens 9100 (JetDirect), like real office printers do.
JETDIRECT-ONLY-ADDRESS (optional): only port 9100 open, like an old label printer.
Port 631 needs root (tests run as root). Stops with Ctrl+C or kill.
"""
import socket
import struct
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MODEL = "Kyocera ECOSYS P5021cdn"   # made-up answers for the test, not a real device's data
INFO = "Office 2nd floor"
LOCATION = "Room 2.14"


def attr(tag, name, value):
    if isinstance(value, bool):
        raw = b"\x01" if value else b"\x00"
    elif isinstance(value, int):
        raw = struct.pack(">i", value)
    else:
        raw = value.encode()
    return bytes([tag]) + struct.pack(">H", len(name)) + name.encode() + struct.pack(">H", len(raw)) + raw


def multi(tag, name, values):
    return b"".join(attr(tag, name if i == 0 else "", v) for i, v in enumerate(values))


def response(request_id):
    body = struct.pack(">BBHI", 2, 0, 0x0000, request_id)          # status successful-ok
    body += b"\x01" + attr(0x47, "attributes-charset", "utf-8") + attr(0x48, "attributes-natural-language", "en")
    body += b"\x04"                                                # printer-attributes group
    body += attr(0x41, "printer-make-and-model", MODEL)
    body += attr(0x42, "printer-name", "KM-P5021")
    body += attr(0x41, "printer-info", INFO)
    body += attr(0x41, "printer-location", LOCATION)
    body += attr(0x22, "color-supported", True)
    body += attr(0x23, "printer-state", 3)                         # idle → "ready"
    body += multi(0x45, "printer-uri-supported", ["ipps://km-p5021.local:443/ipp/print", "ipp://km-p5021.local/ipp/print"])
    body += multi(0x41, "marker-names", ["Black", "Cyan", "Magenta", "Yellow"])
    body += multi(0x21, "marker-levels", [80, 45, -1, 5])
    return body + b"\x03"


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.path != "/ipp/print" or len(data) < 8 or struct.unpack(">H", data[2:4])[0] != 0x000B:
            self.send_response(404)
            self.end_headers()
            return
        out = response(struct.unpack(">I", data[4:8])[0])
        self.send_response(200)
        self.send_header("Content-Type", "application/ipp")
        self.send_header("Content-Length", str(len(out)))
        self.end_headers()
        self.wfile.write(out)

    def log_message(self, *_):
        pass


def listen_only(ip, port):
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind((ip, port))
    s.listen(16)
    while True:
        c, _ = s.accept()
        c.close()


if __name__ == "__main__":
    ipp_ip = sys.argv[1]
    threading.Thread(target=listen_only, args=(ipp_ip, 9100), daemon=True).start()
    if len(sys.argv) > 2:
        threading.Thread(target=listen_only, args=(sys.argv[2], 9100), daemon=True).start()
    ThreadingHTTPServer((ipp_ip, 631), Handler).serve_forever()
