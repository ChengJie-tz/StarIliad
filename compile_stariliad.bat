@echo off
set TOOLS=D:\Steam\steamapps\common\Don't Starve Mod Tools\mod_tools
set MOD=D:\Steam\steamapps\common\Don't Starve Together\mods\StarIliad

for /r "%MOD%\images" %%F in (*.png) do (
  "%TOOLS%\png.exe" "%%F" "%MOD%"
)
for /r "%MOD%\fx" %%F in (*.png) do (
  "%TOOLS%\png.exe" "%%F" "%MOD%"
)
for /r "%MOD%\bigportraits" %%F in (*.png) do (
  "%TOOLS%\png.exe" "%%F" "%MOD%"
)

set MAX_TEXTURE_SIZE=8192

for /r "%MOD%\exported" %%F in (*.scml) do (
  "%TOOLS%\scml.exe" "%%F" "%MOD%"
)