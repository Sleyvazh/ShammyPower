#!/usr/bin/env python3
"""Lance les tests Lua 5.1 de Shammy Power hors jeu (faux client WoW)."""
import glob, os, sys
import lupa.lua51 as lupa

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "ShammyPower")
STUB = os.path.join(ROOT, "tests", "wowstub.lua")

def fresh():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.globals().ADDON_DIR = ADDON
    lua.execute("dofile(%r)" % STUB)
    return lua

RUN = """
local path, index = ...
local T = dofile(path)
if index == 0 then return #T end
local entry = T[index]
local ok, err = xpcall(entry[2], debug.traceback)
if ok and #stub.protectedCalls > 0 then
  ok, err = false, "appel protege en combat : " .. table.concat(stub.protectedCalls, ", ")
end
return entry[1], ok, err
"""

def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    passed = failed = 0
    for path in sorted(glob.glob(os.path.join(ROOT, "tests", "test_*.lua"))):
        if only and only not in path:
            continue
        count = fresh().execute("local f = loadstring(...) ; return f", RUN)(path, 0)
        for i in range(1, int(count) + 1):
            lua = fresh()
            name, ok, err = lua.execute("local f = loadstring(...) ; return f", RUN)(path, i)
            label = "%s::%s" % (os.path.basename(path), name)
            if ok:
                passed += 1
                print("ok    " + label)
            else:
                failed += 1
                print("FAIL  " + label + "\n      " + str(err).replace("\n", "\n      "))
    print("%d passed, %d failed" % (passed, failed))
    sys.exit(1 if failed else 0)

main()
