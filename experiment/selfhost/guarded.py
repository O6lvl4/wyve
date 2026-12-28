"""Run a program that may be broken, without harm to the machine: it is stopped when it takes too long or too much memory."""
import subprocess, tempfile, time

def run(cmd, seconds=10, megabytes=1024):
    """The exit code and the output; the code is None if it was stopped."""
    with tempfile.TemporaryFile() as out:
        p = subprocess.Popen(cmd, stdout=out, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        end = time.monotonic() + seconds; pause = .002
        try:
            while p.poll() is None:
                time.sleep(pause); pause = min(pause * 2, .1)
                used = subprocess.run(["ps", "-o", "rss=", "-p", str(p.pid)], capture_output=True, text=True).stdout.strip() if pause > .03 else ""
                if time.monotonic() > end or int(used or 0) > megabytes * 1024 or out.seek(0, 2) > 64 << 20:
                    p.kill(); p.wait(); return None, b""
        finally:
            if p.poll() is None: p.kill(); p.wait()
        out.seek(0); return p.returncode, out.read()
