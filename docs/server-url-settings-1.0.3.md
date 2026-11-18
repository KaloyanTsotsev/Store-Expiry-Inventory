# StoreFlow 1.0.3+4 — пълен адрес на PocketBase

Променени са `lib/services/pocketbase_service.dart`, `lib/screens/server_settings_screen.dart`, `pubspec.yaml`; добавен е `test/server_url_settings_test.dart`.

`saveServerIp()` е заменен със `saveServerUrl()`. Гол IPv4 адрес се преобразува в `http://IP:8090`; пълните HTTP/HTTPS адреси запазват схемата и изричния порт, включително :443. Допуска се само коренов адрес. Uri проверките се допълват с проверка на оригиналния authority/path, защото Uri нормализира някои невалидни за тази настройка стойности. Отказват се credentials, query, fragment, произволни пътища, encoded host, control characters, backslash и невалидни портове/hostnames.

Преди запис отделен HTTP клиент проверява GET `/api/health`, без старата auth сесия, с общ timeout 8 секунди и без redirects. Изискват се HTTP 200 и JSON code=200. При провал активната връзка, сесията и настройките остават. При отказ на preference записа се възстановява и оптимистичният memory cache на SharedPreferences. Конкурентните запазвания се изпълняват последователно.

Съществуващият ключ `pocketbase_server_url` е запазен. Валиден стар адрес има приоритет пред POCKETBASE_URL и не се презаписва при стартиране. Невалидна стара стойност не се активира и не се изтрива; използва се build default. При липса на запис се използва POCKETBASE_URL; глобалният LAN fallback в source не е променян. Няма изтриване на чернови или други локални данни. Реална промяна на origin изчиства auth; същият сървър, включително еквивалентен :443, запазва сесията.

Екранът показва пълния URL в полето и текущата настройка; полето е „Адрес на сървъра“, без фиксирано описание за порт 8090. За съществуваща инсталация със запазен LAN адрес въведете предпочитания HTTPS URL ръчно и натиснете „Провери и запази“. След реална смяна влезте отново.

Резултати на 18.11.2026:

- `flutter analyze`: No issues found.
- `flutter test --no-pub`: 211 успешни, 4 пропуснати live теста.
- Допълнително 55 теста за настройките минаха с HTTPS POCKETBASE_URL, включително приоритет на стар LAN override.
- Read-only GET към `https://oneplus-enchilada.tailb36676.ts.net/api/health`: HTTP 200, JSON code 200.
- Release build успешен с `flutter build apk --release --dart-define=POCKETBASE_URL=https://oneplus-enchilada.tailb36676.ts.net`.
- aapt потвърди versionName=1.0.3, versionCode=4, StoreFlow и същия application ID `com.expiry_tracker.expiry_tracker`.
- apksigner потвърди същия сертификат като предишния release; SHA-256 на съществуващия keystore е непроменен. Не е създаван ключ.

APK: `build/releases/StoreFlow-1.0.3-4-release.apk`, генериран на 18.11.2026, 20:35:42 Europe/Sofia. Същият файл е наличен и в `build/app/outputs/flutter-apk/app-release.apk`.

Логове: `build/server-url-tests.log`, `build/server-url-https-default-tests.log`, `build/server-url-analyze.log`, `build/server-url-release.log`. Подпис/хеш/време: `build/server-url-release-verification.json`.

PocketBase backend, Caddy и Tailscale не са променяни. Не е публикувано в GitHub и не е инсталирано автоматично на телефон.
