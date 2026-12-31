# StoreFlow 1.0.4+5 — SharedPreferences Android Release fix

## Потвърдена причина

Преди поправката lock файлът съдържаше shared_preferences 2.5.6, Android implementation 2.5.1, platform interface 2.4.2 и JNI 1.1.0. Това е разрешим, съвместим dependency graph; различните номера на federated пакетите не означават сами по себе си конфликт.

Проблемът е известен Release/R8 дефект в Android JNI имплементацията. [Официалният changelog](https://pub.dev/packages/shared_preferences_android/changelog#252) посочва поправка на NoSuchMethodError в 2.5.2. Версия 2.5.5 използва обновени Pigeon/JNI и премахва временните consumer-rule workarounds.

Има и локално доказателство: старият R8 mapping преобразува `kotlin.coroutines.Continuation` в `i5`, докато генерираният Dart JNI lookup търси оригиналния клас в подписа на `SharedPreferencesApiRegistrar.getAll`. Така наличен метод вече няма търсения JVM подпис. Новият mapping запазва `kotlin.coroutines.Continuation` с оригиналното име.

Старият подписан APK е инсталиран начисто в отделен нов емулатор и грешката е възпроизведена след успешен синтетичен `/api/health`. Следователно не е само hot reload, стар кеш или грешка в URL проверката. Чистото изграждане само по себе си с 2.5.1 не е достатъчната поправка.

## Промени

| Пакет | Преди | След |
|---|---|---|
| shared_preferences | 2.5.6 | 2.5.6, exact constraint |
| shared_preferences_android | 2.5.1 | 2.5.5, explicit exact dependency |
| shared_preferences_platform_interface | 2.4.2 | 2.4.2 |
| jni | 1.1.0 | 1.1.2 |

Няма dependency_overrides, ръчно редактиран pub cache, изключен R8 или произволен custom ProGuard workaround. `flutter pub get` обнови само Android implementation и JNI.

Server URL продължава да използва същия поддържан SharedPreferences API и същия legacy ключ `pocketbase_server_url`; няма миграция към различен DataStore за тази настройка. Съществуващата тема има свой отделен Async backend, който не е местен. Данните не се изчистват.

Полето приема пълен HTTP/HTTPS URL с порт, включително локален или частен Tailscale IPv4. Старият LAN IP вече не е hardcoded default в source; POCKETBASE_URL остава поддържан и записаната настройка има приоритет. Запазването продължава да изисква успешен `/api/health`; invalid/unreachable/timeout не се представят за успех.

Server Settings показва кратки съобщения на български за native plugin failure, timeout и липса на мрежа. Подробният exception/stack trace се записва в developer logcat, а не в UI. Не се логват credentials/auth headers от health клиента.

Променени файлове:

- `pubspec.yaml`, `pubspec.lock` — фиксирани зависимости, версия 1.0.4+5.
- `lib/services/pocketbase_service.dart` — кратки съобщения/diagnostic logging и премахнат стар LAN default.
- `lib/screens/server_settings_screen.dart` — безопасно показване на грешките и injectable saver за widget проверка.
- `test/server_url_settings_test.dart` — native-error UI regression и private Tailscale IPv4 пример.
- `.gitignore` — изключени локалните APK/AVD/log artifacts.
- `tool/verify_server_settings_android.py`, `tool/test_native_server_preferences.py`, `tool/server_settings_health_fixture.py` — възпроизводими native проверки върху отделния емулатор.

PocketBase schema, migrations, inventory, finalization, Caddy и Tailscale не са променяни. Не е отварян порт 8090 публично.

## Чисто изграждане

Изпълнени са `flutter pub get`, `flutter clean`, отново `flutter pub get`, `gradlew clean --no-daemon`, Flutter tests/analyze и пълен signed Release build. Генерираните plugin registrations са възстановени от фиксирания lock файл. Не е използван hot reload/hot restart за native промяната.

```powershell
flutter pub get
flutter clean
flutter pub get
# От android/ със съществуващия Android Studio JBR:
.\gradlew.bat clean --no-daemon
# От корена:
flutter analyze
flutter test --no-pub
flutter build apk --release --dart-define=POCKETBASE_URL=https://oneplus-enchilada.tailb36676.ts.net
```

## Реални проверки

- Flutter: **214 успешни**, 4 пропуснати live-backend теста; analyze: **No issues found**.
- Старият Release APK възпроизведе NoSuchMethodError на отделен емулатор с Android 17/API 37.2.
- Новият **minified, signed Release** APK мина 7 native UI сценария: отваряне/въвеждане/успешно запазване, process force-stop/restart с прочетен същия URL, invalid URL, недостъпен порт, реален 8-second timeout, рестарт след неуспехите и повторен install -r със запазена настройка.
- Health fixture слушаше само на localhost и бе достъпен за емулатора чрез adb reverse. Няма inventory/backend записи. При тестовете не се изпращаше Authorization към health endpoint.
- apksigner потвърди същия Release сертификат като предишния APK; файлът на signing key е непроменен. aapt: StoreFlow, applicationId `com.expiry_tracker.expiry_tracker`, versionName 1.0.4, versionCode 5.
- На стария потребителски емулатор имаше debug подпис; инсталирането бе отказано от Android. Не го деинсталирахме и не изчистихме данните му. Native тестовете използваха отделен AVD `StoreFlowNativeVerify`.
- По изричното уточнение на потребителя проверката продължи само с емулатор. Не е извършена инсталация/проверка на физически телефон.

Артефакти са в `artifacts/shared-preferences-fix/`: `old-native-failure.png/xml`, `native-save-success.png/xml`, `persisted-after-restart-settings.png/xml`, `native-timeout.png/xml`, `persisted-after-apk-update-settings.png/xml`, `native-report.json`, `verification.json`, build/test logs и старият R8 mapping.

## APK и обновяване

`artifacts/shared-preferences-fix/StoreFlow-1.0.4-5-release.apk` — генериран на 18.11.2026, 20:58:47 Europe/Sofia.

SHA-256: `03cb55541c95420b42be9edc57bffed519bbd2f83b4b8c7812b8aefb8a1a896a`.

За физически телефон използвайте същия Release подпис и обновяване без изтриване:

```powershell
adb devices
adb -s DEVICE_SERIAL install -r artifacts/shared-preferences-fix/StoreFlow-1.0.4-5-release.apk
```

Не деинсталирайте приложението и не използвайте `pm clear`. При подписен конфликт спрете и проверете действително инсталираната версия/сертификат, вместо да изтривате данни. След обновяване отворете Настройки на сървъра, запазете правилния за текущата мрежа URL, затворете/стартирайте приложението и проверете адреса отново. Частен Tailscale адрес изисква работещ Tailscale достъп на телефона; това не се заменя с публично отваряне на PocketBase.

Няма автоматична GitHub публикация.
