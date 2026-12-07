#!/usr/bin/env bash
set -euo pipefail

apk=${1:?Укажите путь к APK}
profile=${2:-debug}
case "$profile" in
	debug) version_code=1 ;;
	arm64-release) version_code=2 ;;
	*) printf 'Неизвестный профиль проверки: %s\n' "$profile" >&2; exit 2 ;;
esac
build_tools="${ANDROID_SDK_ROOT:-${ANDROID_HOME:?Укажите путь к Android SDK}}/build-tools/36.0.0"

test -s "$apk"
"$build_tools/apksigner" verify --verbose "$apk"
"$build_tools/zipalign" -c -P 16 4 "$apk"
badging=$("$build_tools/aapt" dump badging "$apk")
manifest=$("$build_tools/aapt" dump xmltree "$apk" AndroidManifest.xml)
printf '%s\n' "$badging" | sed -n '/^package:/p; /^application-label:/p; /^sdkVersion:/p; /^targetSdkVersion:/p; /^native-code:/p'
printf '%s\n' "$badging" | grep -Fq "package: name='com.holygrade.angellastjudgment' versionCode='$version_code' versionName='0.1.0'"
printf '%s\n' "$badging" | grep -Fxq "application-label:'Ангел: Последний суд'"
printf '%s\n' "$badging" | grep -Fxq "sdkVersion:'24'"
printf '%s\n' "$badging" | grep -Fxq "targetSdkVersion:'36'"
printf '%s\n' "$manifest" | awk '
	/E: activity-alias / { alias = 1; exported = main = launcher = 0; next }
	/^      E:/ { alias = 0 }
	alias && /android:exported.*0xffffffff$/ { exported = 1 }
	alias && /"android.intent.action.MAIN"/ { main = 1 }
	alias && /"android.intent.category.LAUNCHER"/ { launcher = 1 }
	alias && exported && main && launcher { found = 1 }
	END { exit !found }
'
printf '%s\n' "$manifest" | grep -Eq 'android:screenOrientation\([^)]*\)=\(type 0x10\)0x1$'
if [[ "$profile" == arm64-release ]]; then
	printf '%s\n' "$badging" | grep -Fxq "native-code: 'arm64-v8a'"
	if printf '%s\n' "$manifest" | grep -Eq 'android:debuggable\([^)]*\)=\(type 0x12\)0xffffffff$'; then
		echo 'В release APK включена отладка' >&2
		exit 1
	fi
else
	for architecture in armeabi-v7a arm64-v8a x86_64; do
		printf '%s\n' "$badging" | grep -Eq "^native-code:.*'$architecture'"
	done
fi
if printf '%s\n' "$badging" | grep -Fq 'android.permission.INTERNET'; then
	echo 'В манифесте обнаружено разрешение INTERNET' >&2
	exit 1
fi
unzip -tq "$apk"
archive_entries=$(unzip -Z1 "$apk")
printf '%s\n' "$archive_entries" | grep -Fxq 'assets/content/souls.json'
if [[ "$profile" == arm64-release ]]; then
	required_entries=(
		assets/main.tscn.remap
		assets/scripts/game/interrogator.gdc
		assets/scripts/game/local_interrogator.gdc
		assets/scripts/game/save_store.gdc
		assets/scripts/game/session.gdc
		assets/scripts/ui/court.gdc
		assets/scripts/ui/soul_portrait.gdc
	)
	for entry in "${required_entries[@]}"; do
		if ! printf '%s\n' "$archive_entries" | grep -Fxq "$entry"; then
			printf 'В APK отсутствует %s\n' "$entry" >&2
			exit 1
		fi
	done
	if printf '%s\n' "$archive_entries" | grep -Eq '^assets/(tests|tools)/'; then
		echo 'В release APK обнаружены отладочные компоненты' >&2
		exit 1
	fi
fi
