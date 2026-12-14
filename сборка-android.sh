#!/bin/sh
# Что это: сборка Android-пакета «Связь с Windows».
# Зачем: получить подписанный APK основной платформы из исходников этого дерева.
# Когда: вручную, в момент выкладки номера из ЖУРНАЛ.md. Другие системы этой командой не собираются и «заодно» не стартуют.
# Нельзя сломать: человеческий номер читается из верхней записи ЖУРНАЛ.md. Он пишется в versionName, в тег без буквы v и в имя файла витрины link-to-windows-icon_<номер>.apk. Служебный versionCode читается из файла «счётчик» и не равен номеру журнала. Скрипт счётчик сам не меняет: число правят до сборки, назад его не уменьшают. Замена уже выпущенного номера может поднять счётчик, не меняя номер журнала. Если упаковщик отвергнет номер с ведущим нулём, в служебные метаданные идёт форма без лишнего нуля, а людям остаётся номер журнала. Ключ автора в репозиторий не кладётся. Подпись релиза берётся из SIGN_KS, SIGN_ALIAS и SIGN_KS_PASS, пароль в дерево не пишется. Нет этих переменных — новая подпись не выдумывается, годится уже лежащий dist/link-to-windows-icon.apk. Чужим и отладочным ключом релиз не подписывать.
# Исключение номера 1.00: текст релиза на витрине — только файл релиз.txt, без блока «Что нового». Со следующей публичной сборки под абзацем дописывается «Что нового» из журнала этого номера. Исключение на другие номера не копировать.

set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$ROOT"

HUMAN=$(awk '/^## / { print $2; exit }' "$ROOT/ЖУРНАЛ.md")
CODE=$(tr -cd '0-9' < "$ROOT/счётчик")
if [ -z "$HUMAN" ] || [ -z "$CODE" ]; then
  echo "В журнале или в счётчике нет номера." >&2
  exit 1
fi

# Android принимает versionName «1.00» как строку. Служебная форма нужна только если упаковщик отвергнет ведущий ноль.
SERVICE_NAME=$HUMAN

SDK=${ANDROID_HOME:-/tmp/android-sdk}
BT=$(echo "$SDK"/build-tools/*)
JAR=$SDK/platforms/android-34/android.jar
if [ ! -x "$BT/aapt2" ] || [ ! -f "$JAR" ]; then
  echo "Android SDK не найден. Сборка пропущена." >&2
  exit 1
fi

OUT=$ROOT/out
rm -rf "$OUT"
mkdir -p "$OUT/classes" "$OUT/dex" "$ROOT/dist" "$ROOT/выкладка"

# versionName и versionCode в манифесте держатся равными журналу и счётчику, иначе aapt2 возьмёт устаревшую строку из XML.
python3 - "$ROOT/AndroidManifest.xml" "$CODE" "$SERVICE_NAME" << 'PY'
import pathlib, sys
path, code, name = sys.argv[1:]
text = pathlib.Path(path).read_text(encoding="utf-8")
import re
text2, n1 = re.subn(r'android:versionCode="\d+"', f'android:versionCode="{code}"', text, count=1)
text3, n2 = re.subn(r'android:versionName="[^"]*"', f'android:versionName="{name}"', text2, count=1)
if n1 != 1 or n2 != 1:
    sys.exit("В манифесте не найдены versionCode и versionName")
pathlib.Path(path).write_text(text3, encoding="utf-8")
PY

"$BT/aapt2" compile --dir "$ROOT/res" -o "$OUT/resources.zip"
"$BT/aapt2" link -o "$OUT/unsigned.apk" -I "$JAR" \
  --manifest "$ROOT/AndroidManifest.xml" \
  --java "$OUT/gen" \
  --min-sdk-version 18 \
  --target-sdk-version 34 \
  "$OUT/resources.zip"

javac --release 8 -classpath "$JAR" -d "$OUT/classes" \
  "$ROOT/src/ru/nickstokes215/linktowindowsicon/MainActivity.java" \
  $(find "$OUT/gen" -name '*.java')

"$BT/d8" --lib "$JAR" --min-api 18 --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class')

python3 - << 'PY'
import shutil, zipfile
shutil.copy("out/unsigned.apk", "out/withdex.apk")
with zipfile.ZipFile("out/withdex.apk", "a", compression=zipfile.ZIP_STORED) as z:
    z.write("out/dex/classes.dex", "classes.dex")
PY

"$BT/zipalign" -f -p 4 "$OUT/withdex.apk" "$OUT/aligned.apk"

SPARE=$ROOT/dist/link-to-windows-icon.apk
STORE=$ROOT/выкладка/link-to-windows-icon_${HUMAN}.apk

if [ -n "${SIGN_KS:-}" ]; then
  if [ -z "${SIGN_ALIAS:-}" ] || [ -z "${SIGN_KS_PASS:-}" ]; then
    echo "Для хранилища нужны SIGN_ALIAS и SIGN_KS_PASS." >&2
    exit 1
  fi
  # Пароль ключа, если он отдельно от пароля хранилища. В файл не пишется.
  if [ -n "${SIGN_KEY_PASS:-}" ]; then
    "$BT/apksigner" sign \
      --ks "$SIGN_KS" \
      --ks-key-alias "$SIGN_ALIAS" \
      --ks-pass "pass:${SIGN_KS_PASS}" \
      --key-pass "pass:${SIGN_KEY_PASS}" \
      --v1-signing-enabled true \
      --v2-signing-enabled true \
      --v3-signing-enabled true \
      --min-sdk-version 18 \
      --out "$OUT/signed.apk" \
      "$OUT/aligned.apk"
  else
    "$BT/apksigner" sign \
      --ks "$SIGN_KS" \
      --ks-key-alias "$SIGN_ALIAS" \
      --ks-pass "pass:${SIGN_KS_PASS}" \
      --v1-signing-enabled true \
      --v2-signing-enabled true \
      --v3-signing-enabled true \
      --min-sdk-version 18 \
      --out "$OUT/signed.apk" \
      "$OUT/aligned.apk"
  fi
  cp "$OUT/signed.apk" "$SPARE"
else
  echo "Ключа нет. Новая подпись не ставится." >&2
  if [ ! -f "$SPARE" ]; then
    echo "В дереве нет dist/link-to-windows-icon.apk." >&2
    exit 1
  fi
fi

cp "$SPARE" "$STORE"
"$BT/aapt" dump badging "$STORE" | head -5
echo "Витрина: $(basename "$STORE")"
echo "Номер журнала: $HUMAN"
echo "Служебный счётчик: $CODE"
