# Чек-лист релізу в сторі

Хто що робить: **[агент]** — готує вікно розробки; **[власник]** — лише власник (консолі, акаунти, публікація).

## Перед збіркою
- [ ] [агент] `server/scripts/check.sh` і `app/tool/check.sh` зелені на гілці релізу; `tool/e2e_web.mjs` зелений.
- [ ] [агент] Бекенд розгорнуто тим самим кодом (ревізія з тегом `candidate` → перевірки → трафік).
- [ ] [власник] Політику приватності доповнено (перелік — `docs/store/privacy-answers.md`, розділ «Спершу») і опубліковано на karavanstudio.dev.
- [ ] [агент] Версія в `app/pubspec.yaml` (`x.y.z+build`), build-номер більший за попередній завантажений.
- [ ] [власник] «Що нового» затверджено (`docs/store/listing.md`).

## Android (Google Play)
- [ ] [агент] `flutter build appbundle --release` лише upload-ключем із `app/android/key.properties` (під `.gitignore`; секрет у репозиторій не потрапляє).
- [ ] [хаб/власник] Після першого завантаження в Play — SHA ключа Play App Signing у Firebase (`docs/deploy.md`).
- [ ] [хаб] Обмеження API-ключів — після SHA Play App Signing, перед релізом (таблиця в `docs/ops.md`).
- [ ] [агент] App Check у збірці: Play Integrity.
- [ ] [власник] Play Console: сторінка (тексти, скріншоти `build/store-screenshots/play-*`, feature graphic 1024×500), Data safety за `docs/store/privacy-answers.md`, цільова аудиторія 18+, рейтинг вмісту (анкета IARC: вміст користувачів, фото, спілкування між користувачами).
- [ ] [власник] Завантажити AAB у внутрішнє тестування → закрите тестування (12+ тестувальників 14 днів, якщо акаунт розробника новий) → продакшн.
- [ ] [власник] Play Console → «Meets basic device integrity» для App Check.

## iOS (App Store)
- [ ] [агент] `flutter build ipa --release`; Associated Domains і `apple-app-site-association` для посилань-запрошень перевірено.
- [ ] [агент] App Check у збірці: App Attest з резервом DeviceCheck (у консолі зареєстровано лише App Attest — так задумано, `docs/ops.md`).
- [x] [власник] Firebase App Check: App Attest зареєстровано, App ID має App Attest (2026-11-30).
- [ ] [власник] App Store Connect: тексти, скріншоти `iphone-6.9` і `ipad-13`, App Privacy за `docs/store/privacy-answers.md`, вікова категорія, URL політики й підтримки.
- [ ] [власник] Sign in with Apple увімкнено (вимога Apple, бо є вхід через Google).
- [ ] [власник] Модерація вмісту користувачів (вимога 1.2): у застосунку є скарга на фото, приховування організатором, видалення учасника — вказати в нотатках для рев'ю; додати тестову групу й посилання для рев'юера.
- [ ] [власник] TestFlight → подання на рев'ю.

## Після публікації
- [ ] [агент] Перевірити посилання-запрошення: відкриваються в застосунку (Android App Links, iOS Universal Links).
- [ ] [агент] Push на справжніх пристроях, вхід організатора Google/Apple, вхід учасника за посиланням.
- [ ] [власник] Відповіді на відгуки; моніторинг збоїв у консолях.

## Не робити
- Не завантажувати AAB/IPA і не натискати «Опублікувати» без прямого «так» власника.
- Не вмикати App Check enforce і не міняти платежі/Premium у межах релізу.
