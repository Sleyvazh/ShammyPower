# Shammy Power

Totem coordination for shamans on WoW Forever. The addon itself is in `ShammyPower/` (see `ShammyPower/README.md`).

- Tests: `pip install lupa && python3 tests/run.py` (Lua 5.1 on a fake game client).
- Release: bump `## Version` in `ShammyPower/ShammyPower.toc`, add a `## <version>` section to `CHANGELOG.md`, then push a tag `v<version>` (Release), `v<version>-beta` or `v<version>-alpha`. The CurseForge workflow runs the tests, zips `ShammyPower/` and uploads it. Repository settings: secret `CF_API_TOKEN`, variable `CF_PROJECT_ID` (or `## X-Curse-Project-ID` in the .toc).

License: MIT.
