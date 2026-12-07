# Ангел: Последний суд

Офлайн-игра для Android на Godot 4.7.2 и GDScript. Версия 0.1.0, пакет `com.holygrade.angellastjudgment`. Системные требования — Android 7.0 (API 24) или новее и OpenGL ES 3.0.

Игрок принимает печать последнего суда и рассматривает 30 дел в трёх главах. Введите вопрос о поступке, мотивах, последствиях или раскаянии. После допроса направьте душу в Рай, Чистилище или Ад. Журнал показывает ранее принятые решения. От хода слушаний зависит финал. Диалоги текущего дела и решения сохраняются после каждого действия.

Сюжет и 30 дел в этом проекте составлены для Android-версии. В исходной ветке репозитория был только начальный README, поэтому сверка с прежним ТЗ ещё предстоит.

## Установка тестовой сборки

Откройте успешный запуск [Android APK](https://github.com/holygrade100-droid/angel-last-judgment/actions/workflows/android.yml). Скачайте артефакт `angel-last-judgment-0.1.0-android-apk`, распакуйте архив и откройте APK на телефоне. Каждая сборка с новым тестовым ключом потребует удалить предыдущую сборку, если Android откажется обновлять её из-за подписи. При удалении приложения локальный прогресс стирается.

## Разработка и проверка

Откройте `project.godot` в Godot 4.7.2 или запустите проект командой `godot --path .`. Автоматическая проверка игрового цикла:

```sh
godot --headless --editor --import --quit
godot --headless --script res://tests/smoke.gd
```

Для экспорта APK установите JDK 17, Android SDK (Platform 36, Build Tools 36.0.0 и Platform Tools) и шаблоны экспорта Godot 4.7.2. В настройках редактора укажите пути к Android SDK и JDK.

```sh
mkdir -p build
godot --headless --export-debug 'Android APK' build/angel-last-judgment-0.1.0.apk
tools/verify_apk.sh build/angel-last-judgment-0.1.0.apk
```

GitHub Actions самостоятельно устанавливает инструменты, запускает игровые проверки, проверяет подпись и манифест APK, затем публикует APK и SHA-256 вместе. Задача запускается для Pull Request, коммитов в `main` и вручную.

## Компактный release APK

Подписанный APK для `arm64-v8a` доступен в [GitHub Releases](https://github.com/holygrade100-droid/angel-last-judgment/releases). У него версия 0.1.0 и код версии 2. При переходе с тестового APK Android потребует удалить прежнее приложение из-за другой подписи, а удаление сотрёт его локальный прогресс.

Для повторного экспорта задайте `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` и `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Для обновлений используйте тот же ключ подписи. Храните ключ и пароль вне репозитория.

```sh
mkdir -p build
godot --headless --export-release 'Android Release ARM64' build/angel-last-judgment-0.1.0-arm64.apk
tools/verify_apk.sh build/angel-last-judgment-0.1.0-arm64.apk arm64-release
```

## Экспорт для Google Play

Для `Android AAB` установите Android Build Template через меню **Project → Install Android Build Template**, затем настройте ключ загрузки через `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` и `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Экспортируйте через `godot --headless --export-release 'Android AAB' build/angel-last-judgment-0.1.0.aab`. Перед публикацией проверьте актуальный целевой API Google Play и увеличьте `version/code` при следующем релизе.

## Устройство проекта

- `content/souls.json` хранит дела, показания и варианты решений, учитываемые при расчёте финала.
- `scripts/game/session.gd` ведёт кампанию, журнал и финалы.
- `scripts/game/interrogator.gd` задаёт интерфейс поставщика ответов. `local_interrogator.gd` выбирает авторские реплики по теме вопроса без сети. Для будущего ИИ можно подключить другой поставщик и выдавать ответы через асинхронный интерфейс.
- `scripts/game/save_store.gd` хранит версию формата и резервную копию прогресса в приватном каталоге приложения.
- `scripts/ui/` реализует вертикальный интерфейс, прокрутку, портреты и поле свободного ввода.
