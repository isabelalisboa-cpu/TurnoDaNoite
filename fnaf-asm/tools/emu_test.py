"""Runs fnaf.exe's own machine code in the Unicorn x86 emulator.
Windows API calls are replaced by small Python stubs; the game logic
(WindowProc, check_game_state, ChecarMapa, MoveEnemy, StartNight, ...) is the
real compiled code. Usage: python3 emu_test.py path/to/fnaf.exe
"""
import random
import re
import subprocess
import sys

import pefile
from unicorn import Uc, UC_ARCH_X86, UC_MODE_32, UC_HOOK_CODE
from unicorn.x86_const import (UC_X86_REG_EAX, UC_X86_REG_ECX, UC_X86_REG_EDX,
                               UC_X86_REG_ESP, UC_X86_REG_EIP)

EXE = sys.argv[1]
pe = pefile.PE(EXE)
BASE = pe.OPTIONAL_HEADER.ImageBase
SYM = {}
for line in subprocess.check_output(["i686-w64-mingw32-nm", EXE], text=True).splitlines():
    p = line.split()
    if len(p) == 3:
        SYM[p[2]] = int(p[0], 16)

uc = Uc(UC_ARCH_X86, UC_MODE_32)
uc.mem_map(BASE, 0x100000)
uc.mem_write(BASE, pe.get_memory_mapped_image()[:0x100000])
STACK, STUBS, RET = 0x00800000, 0x00900000, 0x00A00000
uc.mem_map(STACK - 0x100000, 0x100000)
uc.mem_map(STUBS, 0x10000)
uc.mem_map(RET, 0x1000)
uc.mem_write(STUBS, b"\xc3" * 0x10000)
uc.mem_write(RET, b"\xf4")

# --- import stubs -----------------------------------------------------------
stub_name = {}
i = 0
for entry in pe.DIRECTORY_ENTRY_IMPORT:
    for imp in entry.imports:
        addr = STUBS + i * 16
        stub_name[addr] = imp.name.decode()
        uc.mem_write(imp.address, addr.to_bytes(4, "little"))
        i += 1

ARGS = {"GetTickCount": 0, "Sleep": 1, "SetTimer": 4, "KillTimer": 2, "MessageBoxA": 4,
        "SetWindowTextA": 2, "lstrcmpA": 2, "lstrcpyA": 2, "lstrcatA": 2,
        "GetModuleFileNameA": 3, "LoadImageA": 6, "DeleteObject": 1,
        "InvalidateRect": 3, "DestroyWindow": 1, "wsprintfA": 0,
        "DefWindowProcA": 4, "PostQuitMessage": 1}
rng = random.Random(1234)
log = {"messages": [], "titles": [], "images": [], "randrange": 0}


def rd_u32(a):
    return int.from_bytes(uc.mem_read(a, 4), "little")


def rd_str(a):
    out = bytearray()
    while True:
        b = uc.mem_read(a, 1)[0]
        if not b:
            return out.decode("latin1")
        out.append(b)
        a += 1


def wr_str(a, s):
    uc.mem_write(a, s.encode("latin1") + b"\0")


def hook(uc_, addr, size, _):
    if addr == SYM["RandomRange"]:            # deterministic random source
        ecx = uc.reg_read(UC_X86_REG_ECX)
        log["randrange"] += 1
        uc.reg_write(UC_X86_REG_EAX, rng.randrange(ecx))
        esp = uc.reg_read(UC_X86_REG_ESP)
        uc.reg_write(UC_X86_REG_EIP, rd_u32(esp))
        uc.reg_write(UC_X86_REG_ESP, esp + 4)
        return
    if addr not in stub_name:
        return
    name = stub_name[addr]
    esp = uc.reg_read(UC_X86_REG_ESP)
    a = [rd_u32(esp + 4 + 4 * k) for k in range(8)]
    ret = 0
    if name == "lstrcmpA":
        ret = 0 if rd_str(a[0]) == rd_str(a[1]) else 1
    elif name == "lstrcpyA":
        wr_str(a[0], rd_str(a[1])); ret = a[0]
    elif name == "lstrcatA":
        wr_str(a[0], rd_str(a[0]) + rd_str(a[1])); ret = a[0]
    elif name == "GetModuleFileNameA":
        wr_str(a[1], "C:\\game\\fnaf.exe"); ret = 16
    elif name == "LoadImageA":
        log["images"].append(rd_str(a[1]).split("\\")[-1]); ret = 0x1234
    elif name == "MessageBoxA":
        log["messages"].append(rd_str(a[1])); ret = 1
    elif name == "SetWindowTextA":
        log["titles"].append(rd_str(a[1])); ret = 1
    elif name == "wsprintfA":
        fmt = rd_str(a[1]).replace("%%", "%")
        vals = iter(a[2:])
        out = ""
        k = 0
        while k < len(fmt):
            m = re.match(r"%(0?)(\d*)d", fmt[k:])
            if m:
                w = int(m.group(2) or 0)
                out += str(next(vals)).rjust(w, "0" if m.group(1) else " ")
                k += m.end()
            else:
                out += fmt[k]; k += 1
        wr_str(a[0], out); ret = len(out)
    elif name == "GetTickCount":
        ret = 0
    else:
        ret = 1
    uc.reg_write(UC_X86_REG_EAX, ret)
    uc.reg_write(UC_X86_REG_EIP, rd_u32(esp))
    uc.reg_write(UC_X86_REG_ESP, esp + 4 + 4 * ARGS.get(name, 0))


uc.hook_add(UC_HOOK_CODE, hook)


def call(fn, *args):
    esp = STACK - 0x1000
    for v in reversed(args):
        esp -= 4; uc.mem_write(esp, v.to_bytes(4, "little"))
    esp -= 4; uc.mem_write(esp, RET.to_bytes(4, "little"))
    uc.reg_write(UC_X86_REG_ESP, esp)
    uc.emu_start(SYM[fn], RET, count=5_000_000)
    return uc.reg_read(UC_X86_REG_EAX)


def b(name, off=0):
    return uc.mem_read(SYM[name] + off, 1)[0]


def d(name, off=0):
    return rd_u32(SYM[name] + off)


def setb(name, v, off=0):
    uc.mem_write(SYM[name] + off, bytes([v]))


def setd(name, v, off=0):
    uc.mem_write(SYM[name] + off, v.to_bytes(4, "little"))


def key(ch):
    call("WindowProc", 1, 0x0102, ord(ch) if isinstance(ch, str) else ch, 0)


def second():
    setd("seconds_elapsed", d("seconds_elapsed") + 1)
    call("check_game_state")


MOVE = 5                                     # MOVE_INTERVAL in the release build
EDGES = {(7, 4), (4, 5), (4, 1), (5, 1), (1, 2), (2, 3), (3, 6), (6, 9), (9, 8)}
ADJ = {(x, y) for x, y in EDGES} | {(y, x) for x, y in EDGES}
fails = []


def check(cond, msg):
    print(("PASS  " if cond else "FAIL  ") + msg)
    if not cond:
        fails.append(msg)


# ---------------------------------------------------------------- 1. menu
call("ShowMenu")
check(d("in_menu") == 1 and log["images"][-1] == "menu.bmp",
      "starts in the menu showing menu.bmp")
for k in "ad 5":
    key(k)
check(d("in_menu") == 1 and b("estado_portas") == 0 and d("cam_up") == 0,
      "a, d, space, 5 do nothing in the menu")
key(13)
check(d("in_menu") == 0 and log["images"][-1] == "office_00.bmp" and
      b("enemy_pos") == 7 and b("enemy_pos", 1) == 8,
      "Enter starts the night: office shown, animatronics at 7 and 8")

# ------------------------------------------- 2. movement over many nights
moves1, moves2, seq2 = set(), set(), []
backwards2 = 0
opp_succeeded_not_moved = 0
for night in range(300):
    call("StartNight")
    key("a"); key("d")                       # both doors closed: nobody gets in
    setd("ai_level", 20); setd("ai_level", 20, 4)
    setd("battery", 10**6)                   # do not run out of power
    for s in range(1, 360):
        p1, p2 = b("enemy_pos"), b("enemy_pos", 1)
        second()
        n1, n2 = b("enemy_pos"), b("enemy_pos", 1)
        if s % MOVE == 0:
            if n1 != p1:
                moves1.add((p1, n1))
            elif p1 not in (1,):              # AI 20 always succeeds; must move
                opp_succeeded_not_moved += 1
            if n2 != p2:
                moves2.add((p2, n2)); seq2.append((p2, n2))
                if (p2, n2) in {(9, 8), (6, 9), (3, 6)}:
                    backwards2 += 1
        if d("game_over"):
            break

walk1 = {m for m in moves1 if m != (1, 5)}   # 1 -> 5 is the door retreat
check(all(m in ADJ for m in walk1) and all(2 not in m for m in moves1),
      f"animatronic 1 only uses its path: {sorted(moves1)}")
check({x for m in moves1 for x in m} <= {7, 4, 5, 1},
      "animatronic 1 never leaves rooms 7, 4, 5, 1")
check(opp_succeeded_not_moved == 0,
      "a successful roll is never wasted on an invalid room (it re-rolls)")
check(moves2 == {(8, 9), (9, 6), (6, 3), (3, 8)},
      f"animatronic 2 moves 8->9->6->3, closed door sends it to 8: {sorted(moves2)}")
check(backwards2 == 0, "animatronic 2 never walks backwards")
check(not log["messages"] or all("06:00" in m for m in log["messages"]),
      "with both doors closed nobody gets in (only 6 AM wins)")

# ------------------------------------------- 3. watching animatronic 2
call("StartNight")
setd("ai_level", 0); setd("ai_level", 20, 4); setd("battery", 10**6)  # only #2 moves
for room in (8, 9, 6, 3):
    setb("enemy_pos", room, 1); setb("enemy_prev", 0, 1)
    setd("cam_up", 1); setd("cur_cam", room)
    for s in range(60):
        second()
    stayed = b("enemy_pos", 1) == room and not d("game_over")
    setd("cam_up", 0)
    check(stayed, f"animatronic 2 frozen on camera {room} while watched (60 s, AI 20)")
setd("cam_up", 1); setd("cur_cam", 9)
setb("enemy_pos", 8, 1); setb("enemy_prev", 0, 1)
for s in range(5):
    second()
check(b("enemy_pos", 1) == 9, "watching a different camera does not stop it")

# ------------------------------------------- 4. open door -> game over -> menu
for who, room, door in ((0, 1, "left"), (1, 3, "right")):
    call("StartNight")
    setd("ai_level", 20, 4 * who)
    setd("ai_level", 0, 4 * (1 - who))
    setb("enemy_pos", room, who)
    log["messages"].clear()
    while not d("game_over") and d("seconds_elapsed") < 30:
        second()
    check(d("game_over") == 1 and log["messages"] and "escrit\xf3rio" in log["messages"][0] and "FIM DE JOGO" in log["messages"][0],
          f"animatronic {who + 1} at the open {door} door gets in: game over")
    check(d("in_menu") == 1 and log["images"][-1] == "menu.bmp",
          "after the message the game returns to the menu")
key(13)
check(d("game_over") == 0 and d("seconds_elapsed") == 0 and d("battery") == 1000 and
      b("enemy_pos") == 7 and b("enemy_pos", 1) == 8 and d("ai_level") == 5 and
      d("ai_level", 4) == 3,
      "Enter starts a fresh night (time, power, rooms, AI reset)")

# ------------------------------------------- 5. camera shows either animatronic
call("StartNight")
key(" ")
for k, want in (("7", "cam7_1.bmp"), ("8", "cam8_1.bmp"), ("5", "cam5_0.bmp")):
    key(k)
    check(log["images"][-1] == want, f"camera {k} shows {want}")

# ------------------------------------------- 6. pt-BR text
call("StartNight")
t = log["titles"][-1]
check(t.startswith("00:00   |   Energia: 100%   |   Uso: 1") and "espa\xe7o c\xe2mera" in t,
      f"title bar in pt-BR, 24h clock, Windows-1252 accents: {t!r}")
for s_ in range(60):
    second()
check(log["titles"][-1].startswith("01:00"), "one hour later the clock shows 01:00")
call("ShowMenu")
check("Enter iniciar" in log["titles"][-1], "menu title in pt-BR")

print()
print("ALL PASSED" if not fails else f"{len(fails)} FAILED")
sys.exit(1 if fails else 0)
