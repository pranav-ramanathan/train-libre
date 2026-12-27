#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

python3 - <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(".")
failures = []

def check(cond: bool, rule: str, msg: str) -> None:
    if not cond:
        failures.append(f"[{rule}] {msg}")

def read(rel: str) -> str:
    p = root / rel
    if not p.exists():
        return ""
    return p.read_text(encoding="utf-8")

# 1. Release R8/ProGuard hygiene
gradle = read("android/app/build.gradle.kts")
if "isMinifyEnabled = true" in gradle:
    check(
        "proguardFiles(" in gradle and "proguard-rules.pro" in gradle,
        "android-proguard-config",
        "android/app/build.gradle.kts enables isMinifyEnabled without proguardFiles(..., \"proguard-rules.pro\").",
    )
    proguard = read("android/app/proguard-rules.pro")
    check(
        bool(proguard.strip()) and "native <methods>;" in proguard,
        "android-proguard-jni",
        "android/app/proguard-rules.pro must exist and preserve JNI native methods.",
    )

# 2. Local release signing fallback when key.properties is absent
check(
    "keystorePropertiesFile.exists()" in gradle and 'signingConfigs.getByName("debug")' in gradle,
    "android-release-signing-fallback",
    "android/app/build.gradle.kts must fall back to debug signing when key.properties is absent.",
)

# 3. Dark-mode & Android 12+ SplashScreen resources (no white flash on dark cold start)
check(
    (root / "android/app/src/main/res/drawable-night/launch_background.xml").exists(),
    "android-dark-splash-drawable",
    "Missing android/app/src/main/res/drawable-night/launch_background.xml (prevents white flash on dark mode launch).",
)
for rel in (
    "android/app/src/main/res/values-v31/styles.xml",
    "android/app/src/main/res/values-night-v31/styles.xml",
):
    txt = read(rel)
    check(
        "windowSplashScreenBackground" in txt and "windowSplashScreenAnimatedIcon" in txt,
        "android-v31-splash",
        f"{rel} must define Android 12+ windowSplashScreenBackground and windowSplashScreenAnimatedIcon.",
    )

# 4. Cutout attribute targetApi safety for minSdk 26
for rel in (
    "android/app/src/main/res/values/styles.xml",
    "android/app/src/main/res/values-night/styles.xml",
):
    txt = read(rel)
    if "windowLayoutInDisplayCutoutMode" in txt:
        check(
            'tools:targetApi="p"' in txt or 'tools:targetApi="28"' in txt,
            "android-cutout-minsdk-guard",
            f"{rel} uses windowLayoutInDisplayCutoutMode without tools:targetApi guard for minSdk 26.",
        )

# 5. Galaxy S24 120Hz LTPO + edge-to-edge + cutout in MainActivity.kt
main_kt = read("android/app/src/main/kotlin/com/rfivesix/trainlibre/MainActivity.kt")
check(
    "preferredDisplayModeId" in main_kt,
    "s24-high-refresh-rate",
    "MainActivity.kt must request highest refresh rate via preferredDisplayModeId for S24 120Hz LTPO.",
)
check(
    "WindowCompat.setDecorFitsSystemWindows(window, false)" in main_kt,
    "s24-edge-to-edge",
    "MainActivity.kt must enable edge-to-edge via WindowCompat.setDecorFitsSystemWindows(window, false).",
)
check(
    "layoutInDisplayCutoutMode" in main_kt,
    "s24-display-cutout",
    "MainActivity.kt must set layoutInDisplayCutoutMode for S24 punch-hole cutout.",
)

# 6. Native Android scroll physics (do not force iOS bouncing on Android)
main_dart = read("lib/main.dart")
scroll_block = re.search(r"class NoGlowScrollBehavior[\s\S]+?\n\}", main_dart)
check(
    bool(scroll_block)
    and "TargetPlatform.android" in scroll_block.group(0)
    and "ClampingScrollPhysics" in scroll_block.group(0),
    "android-native-scroll-physics",
    "NoGlowScrollBehavior in lib/main.dart must use ClampingScrollPhysics on TargetPlatform.android.",
)

# 7. Gesture/3-button nav bar inset for floating SnackBars
main_screen = read("lib/features/app/presentation/main_screen.dart")
pad_block = re.search(r"dynamicBottomPadding[\s\S]{0,300};", main_screen)
check(
    bool(pad_block) and ("bottomInset" in pad_block.group(0) or "MediaQuery.paddingOf(context).bottom" in pad_block.group(0)),
    "android-snackbar-bottom-inset",
    "main_screen.dart dynamicBottomPadding must include MediaQuery.paddingOf(context).bottom.",
)

# 8. Bonsai on-device AI must remain available on Android
ai_service = read("lib/services/ai_service.dart")
check(
    "AiProvider.bonsai" in ai_service and "Platform.isAndroid" in ai_service,
    "android-bonsai-enabled",
    "lib/services/ai_service.dart must allow AiProvider.bonsai on Android as well as iOS.",
)

# 9. Bonsai model storage on Android must use support dir, not evictable cache
bonsai_dl = read("lib/services/bonsai_download.dart")
check(
    "Platform.isAndroid" in bonsai_dl and "getApplicationSupportDirectory" in bonsai_dl,
    "android-bonsai-storage",
    "lib/services/bonsai_download.dart must use getApplicationSupportDirectory on Android.",
)

# 10. Avoid animated full-screen BackdropFilter on Android (120Hz frame budget)
speed_dial = read("lib/features/app/presentation/widgets/speed_dial_menu_overlay.dart")
check(
    "TargetPlatform.android" in speed_dial,
    "s24-no-android-speed-dial-blur",
    "speed_dial_menu_overlay.dart must bypass full-screen BackdropFilter blur on Android.",
)

if failures:
    print("Android/S24 lint gate FAILED:", file=sys.stderr)
    for f in failures:
        print(f"  - {f}", file=sys.stderr)
    sys.exit(1)

print("Android/S24 lint gate PASSED (10/10 rules).")
PY
