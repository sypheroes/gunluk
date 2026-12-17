#!/usr/bin/env bash
# flutter create'ten SONRA bir kez çalıştır (birden fazla çalıştırmak güvenlidir).
#   - minSdk = 24
#   - core library desugaring (flutter_local_notifications için)
set -euo pipefail

cd "$(dirname "$0")"
F="android/app/build.gradle.kts"
G="android/app/build.gradle"

if [ -f "$F" ]; then
  echo "Düzenleniyor: $F"
  [ -f "$F.bak" ] || cp "$F" "$F.bak"

  # 1) minSdk = 24
  sed -i -E 's/minSdk[[:space:]]*=[[:space:]]*(flutter\.minSdkVersion|[0-9]+)/minSdk = 24/' "$F"

  # 2) isCoreLibraryDesugaringEnabled = true (compileOptions içine)
  if ! grep -q 'isCoreLibraryDesugaringEnabled' "$F"; then
    if grep -qE 'compileOptions[[:space:]]*\{' "$F"; then
      awk '{ print } /compileOptions[ \t]*\{/ && !done { print "        isCoreLibraryDesugaringEnabled = true"; done=1 }' "$F" > "$F.tmp"
      mv "$F.tmp" "$F"
    else
      echo "HATA: $F içinde 'compileOptions {' bulunamadı. README'deki elle düzeltme adımına bak." >&2
      exit 1
    fi
  fi

  # 3) coreLibraryDesugaring bağımlılığı
  if ! grep -q 'coreLibraryDesugaring(' "$F"; then
    if grep -qE '^dependencies[[:space:]]*\{' "$F"; then
      awk '{ print } /^dependencies[ \t]*\{/ && !done { print "    coreLibraryDesugaring(\"com.android.tools:desugar_jdk_libs:2.1.4\")"; done=1 }' "$F" > "$F.tmp"
      mv "$F.tmp" "$F"
    else
      printf '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n' >> "$F"
    fi
  fi
  echo "Tamam: $F güncellendi."

elif [ -f "$G" ]; then
  echo "Düzenleniyor (Groovy): $G"
  [ -f "$G.bak" ] || cp "$G" "$G.bak"

  sed -i -E 's/minSdkVersion[[:space:]]+(flutter\.minSdkVersion|[0-9]+)/minSdkVersion 24/' "$G"

  if ! grep -q 'coreLibraryDesugaringEnabled' "$G"; then
    if grep -qE 'compileOptions[[:space:]]*\{' "$G"; then
      awk '{ print } /compileOptions[ \t]*\{/ && !done { print "        coreLibraryDesugaringEnabled true"; done=1 }' "$G" > "$G.tmp"
      mv "$G.tmp" "$G"
    else
      echo "HATA: $G içinde 'compileOptions {' bulunamadı." >&2
      exit 1
    fi
  fi

  if ! grep -q 'coreLibraryDesugaring ' "$G"; then
    if grep -qE '^dependencies[[:space:]]*\{' "$G"; then
      awk '{ print } /^dependencies[ \t]*\{/ && !done { print "    coreLibraryDesugaring '"'"'com.android.tools:desugar_jdk_libs:2.1.4'"'"'"; done=1 }' "$G" > "$G.tmp"
      mv "$G.tmp" "$G"
    else
      printf "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n" >> "$G"
    fi
  fi
  echo "Tamam: $G güncellendi."
else
  echo "HATA: android/app/build.gradle(.kts) bulunamadı. Önce şunu çalıştır:" >&2
  echo "  flutter create --org com.berkay --project-name gunluk --platforms android ." >&2
  exit 1
fi

# 4) Eski eklentileri compileSdk 36 ile derle (AAR metadata hatası için)
R="android/build.gradle.kts"
if [ -f "$R" ] && ! grep -q 'gunluk-compileSdk' "$R"; then
  cat > "$R.tmp" <<'KTS'
// gunluk-compileSdk: eski eklentileri yeni Android API'siyle derle
subprojects {
    afterEvaluate {
        (extensions.findByName("android") as? com.android.build.gradle.BaseExtension)
            ?.compileSdkVersion(36)
    }
}

KTS
  cat "$R" >> "$R.tmp" && mv "$R.tmp" "$R"
  echo "Tamam: $R güncellendi."
fi
