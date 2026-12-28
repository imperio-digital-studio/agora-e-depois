#!/usr/bin/env bash
set -x
PKG=br.com.imperiodigital.agoraedepois
APK=build/app/outputs/flutter-apk/app-release.apk
adb install -r "$APK" || exit 11
adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER $PKG | tee launcher.txt
grep -q "$PKG" launcher.txt || exit 12
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 15
adb shell pidof $PKG | tee pid.txt
test -s pid.txt || exit 13
adb shell dumpsys activity activities > activities.txt
grep -m2 -E "topResumedActivity|mResumedActivity" activities.txt | tee resumed.txt
grep -q "$PKG" resumed.txt || exit 14
# Espera a primeira tela de verdade (emulador lento na primeira abertura).
for i in $(seq 1 12); do
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml ui-inicial.xml >/dev/null 2>&1
  grep -qi 'Apoiar o app' ui-inicial.xml && break
  sleep 10
done
adb exec-out screencap -p > tela-inicial-claro.png
adb logcat -d > logcat-inicial.txt
grep -iE "flutter|exception|sqlite|drift" logcat-inicial.txt | tail -40 | tee logcat-resumo.txt
grep -oE '(text|content-desc)="[^"]*"' ui-inicial.xml | sort -u | tee textos-inicial.txt
# Traducao pt-BR: nada da marca antiga na tela inicial.
if grep -qiE 'Daysteps|Morning|Bedtime|After school|Homework' textos-inicial.txt; then
  echo "TELA INICIAL AINDA COM TEXTO ANTIGO" | tee traducao.txt
  exit 17
fi
# Area de doacao visivel na tela inicial (cartao Apoiar o app).
grep -qi 'Apoiar o app' textos-inicial.txt || { echo "SEM AREA DE DOACAO NA INICIAL" | tee doacao.txt; exit 18; }
grep -qi 'Rotina Visual' textos-inicial.txt || { echo "SEM NOME NOVO NA INICIAL" | tee nome.txt; exit 19; }
grep -qi 'Código QR' textos-inicial.txt || { echo "SEM QR DE DOACAO NA INICIAL" | tee doacao-qr.txt; exit 20; }
echo "pt-BR, nome novo e doacao com QR conferidos" | tee traducao.txt
adb logcat -d > logcat.txt
grep -iE "FATAL EXCEPTION" logcat.txt > crash.txt || true
test ! -s crash.txt || exit 15
adb shell cmd uimode night yes
sleep 3
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 12
adb shell pidof $PKG || exit 16
adb exec-out screencap -p > tela-inicial-escuro.png
adb shell uiautomator dump /sdcard/ui.xml
adb pull /sdcard/ui.xml ui-escuro.xml
adb shell cmd uimode night no
echo "TESTE-EMULADOR-OK" | tee resultado.txt
