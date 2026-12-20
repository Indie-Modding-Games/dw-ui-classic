#!/usr/bin/env bash
# Installs the Lua formatter and linter into a folder, at the versions and checksums dw-engine's
# development image pins (its .devcontainer/Dockerfile): StyLua's release binary, and luacheck
# from its source rock on Lua 5.4 with lua-argparse and lua-filesystem from the system.
#   checks/lua_tools.sh <folder>    then add <folder>/bin to PATH
set -euo pipefail
folder="$(mkdir -p "${1:?folder}" && cd "$1" && pwd)"
stylua_version=2.6.0
stylua_sha256=48ee7db28346f96f4bd545e190ab080a88a7b5a664e97649cf5d5c60426f402d
luacheck_version=1.2.0
luacheck_sha256=4bad582d6c70cbb948fa79bc362786d8c86633fe0c26ed7383c8a134a83d3c46
release=https://github.com

mkdir -p "$folder/bin" "$folder/lua"
cd "$folder"
curl -fsSLo stylua.zip \
  "$release/JohnnyMorganz/StyLua/releases/download/v$stylua_version/stylua-linux-x86_64-musl.zip"
echo "$stylua_sha256  stylua.zip" | sha256sum -c -
unzip -qo stylua.zip stylua -d bin
curl -fsSLo luacheck.rock \
  "$release/lunarmodules/luacheck/releases/download/v$luacheck_version/luacheck-$luacheck_version-1.src.rock"
echo "$luacheck_sha256  luacheck.rock" | sha256sum -c -
unzip -qo luacheck.rock 'luacheck/src/luacheck/*'
rm -rf lua/luacheck
mv luacheck/src/luacheck lua/
rm -r stylua.zip luacheck.rock luacheck
cat >bin/luacheck <<SCRIPT
#!/bin/sh
LUA_PATH="$folder/lua/?.lua;$folder/lua/?/init.lua;;" exec lua5.4 "$folder/bin/luacheck.lua" "\$@"
SCRIPT
echo 'require "luacheck.main"' >bin/luacheck.lua
chmod 755 bin/stylua bin/luacheck
bin/stylua --version
bin/luacheck --version
