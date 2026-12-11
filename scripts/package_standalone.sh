#!/bin/bash
# ViPER4iOS — builds the "standalone" package: the system-wide tweak (from
# Theos' staging folder) plus the ViPER4iOS manager app.
#   scripts/package_standalone.sh <roothide|rootless> <theos staging dir> <ViPER4iOS.app> <out.deb>
set -euo pipefail
SCHEME=$1 STAGE=$2 APP=$3 OUT=$4
ROOT=$(cd "$(dirname "$0")/.." && pwd)
VERSION=$(cat "$ROOT/VERSION")
case $SCHEME in
  roothide) PREFIX=""; ARCH=iphoneos-arm64e ;;
  rootless) PREFIX="var/jb/"; ARCH=iphoneos-arm64 ;;
  *) echo "unknown scheme $SCHEME"; exit 1 ;;
esac
WORK=$(mktemp -d)
cp -a "$STAGE/." "$WORK/"
rm -rf "$WORK/DEBIAN"
mkdir -p "$WORK/${PREFIX}Applications" "$WORK/DEBIAN"
cp -a "$APP" "$WORK/${PREFIX}Applications/ViPER4iOS.app"
sed -e "s/^Package: .*/Package: com.1992ade.viper4ios/" \
    -e "s/^Name: .*/Name: ViPER4iOS/" \
    -e "s/^Version: .*/Version: $VERSION/" \
    -e "/^Architecture:/d" -e "/^Conflicts:/d" -e "/^Replaces:/d" -e "/^Provides:/d" \
    -e "s/^Description: .*/Description: ViPER4Android FX for the whole system: your settings apply directly to the system for an effect in every app, and the ViPER4iOS app gives you every ViPER4Android setting, presets and per-device profiles. Works alongside ViPER Player (settings are shared)./" \
    "$ROOT/jailbreak/control" > "$WORK/DEBIAN/control"
cat >> "$WORK/DEBIAN/control" <<CTRL
Architecture: $ARCH
Conflicts: com.1992ade.viperplayer.system
Replaces: com.1992ade.viperplayer.system
Provides: com.1992ade.viperplayer.system
CTRL
cat > "$WORK/DEBIAN/postinst" <<'SH'
#!/bin/sh
if [ -d /var/jb/Applications/ViPER4iOS.app ]; then uicache -p /var/jb/Applications/ViPER4iOS.app || uicache -a; else uicache -a; fi
# Restart the audio server so it loads (or drops) the tweak right away.
killall -9 mediaserverd 2>/dev/null
exit 0
SH
cat > "$WORK/DEBIAN/postrm" <<'SH'
#!/bin/sh
[ "$1" = remove ] || [ "$1" = purge ] && { uicache -a || true; killall -9 mediaserverd 2>/dev/null; }
exit 0
SH
chmod 755 "$WORK/DEBIAN/postinst" "$WORK/DEBIAN/postrm"
dpkg-deb -Zgzip --root-owner-group -b "$WORK" "$OUT"
rm -rf "$WORK"
dpkg-deb -I "$OUT" | sed -n '1,30p'
