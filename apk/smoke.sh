#!/bin/bash
# Emülatörde APK turu: kurulum, çevrimdışı açılış, menü, oyun, geri tuşu, ana ekran, çıkış.
PKG=com.kutahya.ejderha
ACT=$PKG/.MainActivity
mkdir -p shots; N=1; FAIL=0
note(){ echo; echo "=================== $* ==================="; }
shot(){ adb exec-out screencap -p > "shots/$(printf %02d $N)-$1.png"; echo "[ekran $N] $1"; N=$((N+1)); }
dump(){ adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml ui.xml >/dev/null 2>&1; }
key(){ adb shell input keyevent "$1"; }
focus(){ adb shell dumpsys window | grep -E "mCurrentFocus" | head -1 | sed -E 's/^ *//' | cut -c1-170; }
tap_t(){ local q="$1" out="" tries=0
  while [ $tries -lt 4 ]; do dump; out=$(python3 apk/tap_text.py "$q") && break; tries=$((tries+1)); sleep 3; done
  if [ $tries -ge 4 ]; then echo "!! '$q' bulunamadi"; FAIL=$((FAIL+1)); cp ui.xml "shots/ui-yok-$N.xml" 2>/dev/null; return 1; fi
  local x=${out% *} y=${out#* }; echo "-> dokun '$q' ($x,$y)"; adb shell input tap "$x" "$y"; }
hold_drag(){ adb shell input swipe "$1" "$2" "$3" "$4" "$5" & DRAG_PID=$!; }

adb wait-for-device; adb logcat -G 16M >/dev/null 2>&1
adb shell wm size; adb shell wm density

note "1) KURULUM"
adb install -r kutahya-ejderha.apk || { echo "!! KURULUM BASARISIZ"; exit 1; }
adb shell dumpsys package $PKG | grep -E "versionCode|versionName" | head -2

note "2) CEVRIMDISI ACILIS (3B harita yuklenmeli)"
adb shell svc wifi disable; adb shell svc data disable; sleep 3
adb logcat -c
adb shell am start -W -n $ACT | grep -E "Status|TotalTime"
for t in 15 30 45; do sleep 15; shot "yukleme-$t"s; done
echo "odak: $(focus)"
tap_t "got it" && sleep 3
tap_t "anladim" && sleep 3
shot "menu"
adb shell dumpsys meminfo $PKG | grep -E "TOTAL PSS|TOTAL:" | head -2
adb shell dumpsys gfxinfo $PKG | grep -E "Total frames|Janky" | head -2

note "3) OYUN: serbest ucus, parmakla surukle, ates"
tap_t "serbest ucus" && sleep 30
shot "oyun-basladi"
# soldaki cubuk bolgesi (yatay ekran, sol alt) ve ATES dugmesi (sag alt)
W=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); SW=${W%x*}; SH=${W#*x}
CX=$((SW/7)); CY=$((SH*70/100)); FX=$((SW*88/100)); FY=$((SH*72/100))
hold_drag $CX $CY $((CX+SW/12)) $CY 10000; adb shell input swipe $FX $FY $FX $FY 8000 & sleep 9
shot "oyun-surukle-ates"; wait
echo "odak: $(focus)"

note "4) GERI TUSU: oyunda -> duraklat, tekrar -> menu"
key KEYCODE_BACK; sleep 5; shot "geri-1-duraklat"
echo "odak: $(focus)  (beklenen: uygulama odakta)"
key KEYCODE_BACK; sleep 6; shot "geri-2-menu"
echo "odak: $(focus)  (beklenen: uygulama odakta, menu)"

note "5) ANA EKRAN ve DONUS"
key KEYCODE_HOME; sleep 4; echo "odak: $(focus)"
adb shell am start -n $ACT >/dev/null; sleep 8; shot "ana-ekran-donus"; echo "odak: $(focus)"

note "6) MENUDE GERI: 2 hizli basis = cikis"
key KEYCODE_BACK; sleep 0.4; key KEYCODE_BACK; sleep 4
shot "cikis-sonrasi"
if focus | grep -q "$PKG"; then echo "!! CIKIS CALISMADI"; FAIL=$((FAIL+1)); else echo "CIKIS TAMAM: $(focus)"; fi

note "SONUC"
adb logcat -d > shots/logcat.txt
echo "--- cokme / hata ---"; grep -E "FATAL EXCEPTION|AndroidRuntime: |Process $PKG.*died|ANR in $PKG" shots/logcat.txt | head -20
echo "--- WebView konsol / hata ---"; grep -iE "chromium|Capacitor.*(error|Console)|CONSOLE" shots/logcat.txt | grep -iE "error|uncaught|webgl|context" | cut -c1-220 | head -15
echo "bulunamayan dokunma (FAIL): $FAIL"
exit 0
