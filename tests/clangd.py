"""clangd.py <file> <text> <clangd…>: the file where clangd says that the first <text> in it is defined, and how many mistakes it shows."""
import json, subprocess, sys
from pathlib import Path

file, text = Path(sys.argv[1]).resolve(), sys.argv[2]
source = file.read_text(); at = source.index(text); uri = file.as_uri()
server = subprocess.Popen([*sys.argv[3:], "--log=error"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)

def send(**message):
    b = json.dumps({"jsonrpc": "2.0", **message}).encode()
    server.stdin.write(b"Content-Length: %d\r\n\r\n" % len(b) + b); server.stdin.flush()

def wait(wanted):
    while True:
        size = 0
        while (line := server.stdout.readline()).strip():
            if line.lower().startswith(b"content-length"): size = int(line.split(b":")[1])
        if not line: sys.exit("clangd ended")
        message = json.loads(server.stdout.read(size))
        if wanted(message): return message

send(id=1, method="initialize", params={"processId": None, "rootUri": None, "capabilities": {}}); wait(lambda m: m.get("id") == 1)
send(method="initialized", params={})
send(method="textDocument/didOpen", params={"textDocument": {"uri": uri, "languageId": "objective-c", "version": 1, "text": source}})
shown = wait(lambda m: m.get("method") == "textDocument/publishDiagnostics" and m["params"]["uri"] == uri)["params"]["diagnostics"]
place = {"line": source.count("\n", 0, at), "character": at - source.rfind("\n", 0, at) - 1}
send(id=2, method="textDocument/definition", params={"textDocument": {"uri": uri}, "position": place})
for found in wait(lambda m: m.get("id") == 2)["result"]: print(found["uri"].rsplit("/", 1)[-1])
print("mistakes:", len(shown))
server.kill()
