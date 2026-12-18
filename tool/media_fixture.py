"""Generate a five-minute synthetic playback fixture and serve it on loopback."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import subprocess
import tempfile


class MediaServer(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in self.fixtures:
            self.send_error(404)
            return
        mime, data = self.fixtures[self.path]
        request = self.headers.get("Range", "")
        start, end = 0, len(data) - 1
        if request:
            match = re.fullmatch(r"bytes=(\d+)-(\d*)", request)
            if not match:
                self.send_error(416)
                return
            start = int(match[1])
            end = min(int(match[2] or end), end)
            if start > end:
                self.send_error(416)
                return
            self.send_response(206)
            self.send_header("Content-Range", f"bytes {start}-{end}/{len(data)}")
        else:
            self.send_response(200)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(end - start + 1))
        self.send_header("Content-Type", mime)
        self.end_headers()
        self.wfile.write(data[start:end + 1])


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "v.mp4"
        subprocess.run([
            "ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i",
            "testsrc=size=256x144:rate=4:duration=300", "-f", "lavfi", "-i",
            "sine=frequency=440:sample_rate=22050:duration=300", "-af", "volume=0.05",
            "-c:v", "libx264", "-threads", "1", "-profile:v", "baseline", "-pix_fmt",
            "yuv420p", "-preset", "ultrafast", "-g", "8", "-crf", "26", "-c:a", "aac",
            "-b:a", "24k", "-movflags", "faststart", str(path)
        ], check=True)
        MediaServer.fixtures = {
            "/v.mp4": ("video/mp4", path.read_bytes()),
            "/t.srt": ("application/x-subrip", b"1\n00:00:00,000 --> 00:04:59,000\nJFlix subtitle check\n")
        }
    with ThreadingHTTPServer(("127.0.0.1", 8989), MediaServer) as server:
        print("Serving v.mp4 and t.srt on http://127.0.0.1:8989", flush=True)
        server.serve_forever()
