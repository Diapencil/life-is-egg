"""Serve only the chosen web export on localhost with Python 3.9+."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import webbrowser

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--built", action="store_true", help="Serve the local rebuild instead of Proto 3.3")
parser.add_argument("--port", type=int)
parser.add_argument("--no-browser", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
web = root / ("build/web" if args.built else "web")
if not (web / "index.html").is_file():
    parser.error(f"Missing {web}/index.html. Run tools/rebuild.py first.")
port = args.port or (8134 if args.built else 8133)


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
    }

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


with ThreadingHTTPServer(("127.0.0.1", port), partial(Handler, directory=str(web))) as server:
    url = f"http://127.0.0.1:{server.server_port}/"
    print(web, url, "Ctrl+C to stop", flush=True)
    if not args.no_browser:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
