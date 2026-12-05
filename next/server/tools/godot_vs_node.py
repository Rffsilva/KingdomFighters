#!/usr/bin/env python3
"""Runs Godot's in-process Gateway test (tests/test_game_server.gd) as a CLIENT against the Node server.
Usage: godot_vs_node.py /path/to/godot   (from the repo root; builds and starts next/server on a free port).
The test's own checks of the Gateway object (player counts, room tables) are skipped: they inspect the Godot server's memory."""
import os, re, subprocess, sys, time, socket, tempfile

godot = sys.argv[1]
root = os.getcwd()
src = open("tests/test_game_server.gd").read()
out = []
for line in src.split("\n"):
    s = line.strip()
    if "_gateway = Gateway.new" in line:
        line = line.replace("_gateway = Gateway.new(rules, SPAWN)", "pass")
    elif s.startswith("if _gateway.listen"):
        out.append(line.replace(s, 'if false:')); continue
    elif "_url = " in line and "_gateway" in line:
        line = line.replace(s, '_url = OS.get_environment("KF_NODE_URL")')
    elif s.startswith("for k in Gateway.EMPTY_ROOM_TICKS"):
        line = line.replace(s, "for k in 1:")
    elif "_gateway.players() == 0 or" in line:
        line = line.replace("_gateway.players() == 0 or ", "")
    elif s.startswith("_check(") and "_gateway" in s:
        line = line.replace(s, "pass")
    elif s.startswith("_gateway."):
        line = line.replace(s, "pass")
    out.append(line)
body = "\n".join(out).replace("Vector2i(0, -330) * CombatSim.UNITS_PER_PX", "Vector2i(0, 300) * CombatSim.UNITS_PER_PX")  # the production courtyard spawn
dst = "tests/_node_client_game_server.gd"
open(dst, "w").write(body)
s = socket.socket(); s.bind(("127.0.0.1", 0)); port = s.getsockname()[1]; s.close()
data = tempfile.mkdtemp()
srv = subprocess.Popen(["node", "next/server/dist/server.cjs", f"port={port}", f"data={data}", "accounts=0"],
                       cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(2)
try:
    env = dict(os.environ, KF_NODE_URL=f"ws://127.0.0.1:{port}")
    r = subprocess.run([godot, "--headless", "--path", ".", "--script", "res://" + dst], env=env, capture_output=True, text=True, timeout=180)
    print(r.stdout[-1500:], r.stderr[-1500:])
    print("exit", r.returncode)
finally:
    srv.terminate(); os.remove(dst)
