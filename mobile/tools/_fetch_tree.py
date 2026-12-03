import json
import re
import urllib.parse
import urllib.request

VM = "http://127.0.0.1:42159/rqfzgk5-Yl4=/"
ISO = urllib.parse.quote("isolates/2264929860551707", safe="")

with urllib.request.urlopen(VM + "ext.flutter.debugDumpApp?isolateId=" + ISO, timeout=20) as r:
    data = json.load(r)

text = data["result"]["data"]
with open(r"C:\Users\Administrator\AppData\Local\Temp\treedump.txt", "w", encoding="utf-8") as f:
    f.write(text)

lines = text.splitlines()
print("lines:", len(lines))
pat = re.compile(
    r"Splash|VideoPlayer|CircularProgress|Discovery|_HomeAppBar|ColoredBox|Skip|Sound on|GoRouter|Route"
)
hits = [i for i, ln in enumerate(lines) if pat.search(ln)]
for i in hits[:80]:
    print(f"{i:6d}: {lines[i].rstrip()}")
