#!/bin/sh
# Flash an Intel-HEX file through a SEGGER J-Link (FPB-RA6T3 on-board J-Link OB)
# usage: jlink_upload.sh <J-Link device name> <file.hex>
DEVICE="$1"
HEX="$2"
JLINK=""
if [ -n "$JLINK_PATH" ] && [ -x "$JLINK_PATH/JLinkExe" ]; then JLINK="$JLINK_PATH/JLinkExe"; fi
[ -z "$JLINK" ] && JLINK=$(command -v JLinkExe 2>/dev/null)
[ -z "$JLINK" ] && [ -x /Applications/SEGGER/JLink/JLinkExe ] && JLINK=/Applications/SEGGER/JLink/JLinkExe
[ -z "$JLINK" ] && [ -x /opt/SEGGER/JLink/JLinkExe ] && JLINK=/opt/SEGGER/JLink/JLinkExe
if [ -z "$JLINK" ]; then
  echo "ERROR: SEGGER J-Link software (JLinkExe) not found. Install it from https://www.segger.com/downloads/jlink/ or set JLINK_PATH." >&2
  exit 1
fi
SCRIPT=$(mktemp)
printf 'r\nh\nloadfile "%s"\nr\ng\nexit\n' "$HEX" > "$SCRIPT"
"$JLINK" -device "$DEVICE" -if SWD -speed 4000 -autoconnect 1 -NoGui 1 -ExitOnError 1 -CommandFile "$SCRIPT"
RC=$?
rm -f "$SCRIPT"
exit $RC
