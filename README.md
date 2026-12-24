# Aquarius – Praćenje kvaliteta vazduha

**Aquarius** je mobilna Flutter aplikacija za Android za praćenje kvaliteta vazduha u realnom vremenu pomoću World Air Quality Index (WAQI) JSON API-ja, sa podrškom za **Android Home Screen widgete** u dve veličine (`4×2` i `2×2`), offline keširanjem i pozadinskim osvežavanjem.

---

## 1. Opis projekta

Aplikacija omogućava brz i pregledan uvid u trenutni indeks kvaliteta vazduha (AQI) na odabranoj mernoj stanici bez otvaranja internet pregledača:

- **Podrazumevana početna stanica:** Kragujevac – Nikole Pašića (`A377350`, Srbija)
- **Podrška za više stanica:** pretraga po gradu i dodavanje bilo kog WAQI identifikatora (`A377350`, `@14789` itd.)
- **Material 3 dizajn:** svetla krem (`#FAF7F2`) i tamnozelena (`#101918`) tema, usklađena sa zvaničnim Aquarius vizuelnim identitetom
- **Dinamička AQI klasifikacija:** 6 zvaničnih kategorija (Dobar, Umeren, Nezdrav za osetljive grupe, Nezdrav, Veoma nezdrav, Opasan)
- **Android Home Screen widgeti:** standardni `4×2` i kompaktni `2×2` widget sa podrškom za više nezavisnih instanci, ručno osvežavanje i automatsku sinhronizaciju

---

## 2. Pregled arhitekture

Projekat koristi **feature-first modularnu arhitekturu** sa jasnim razdvajanjem UI sloja, kontrole stanja (Riverpod), mrežnog sloja (Dio) i lokalnog/šifrovanog skladišta:

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                  # Root widget, lifecycle posmatrač, deep-link sa widgeta
│   ├── router.dart               # Material 3 Bottom Navigation Bar (Pregled, Stanice, Widget)
│   └── theme/                    # Light i Dark Material 3 tema sa Aquarius paletom
├── core/
│   ├── api/                      # WaqiApiClient (Dio, HTTPS, timeout, ograničen retry)
│   ├── config/                   # Konstante aplikacije, podrazumevana stanica, URL-ovi
│   ├── constants/                # AqiCategory enum (boje, opsezi, kontrastne tekst boje)
│   ├── errors/                   # Centralizovani AppException bez curenja tokena
│   ├── storage/                  # SecureTokenStorage i SharedPrefsAsyncStorage
│   └── utils/                    # Piecewise AQI skala, parsiranje JSON-a i vremenskih zona
├── features/
│   ├── air_quality/              # Modeli, repozitorijum, controller, Pregled + CustomPainter gauge
│   ├── stations/                 # Pretraga (debounce), dodavanje/izmena/brisanje stanica
│   ├── home_widget/              # Sinhronizacija widgeta, WorkManager servis, preview i pinovanje
│   └── settings/                 # Podešavanja, onboarding unos tokena, tema i intervali
└── shared/
    ├── services/                 # Riverpod provideri (testabilni kroz overrides)
    └── widgets/                  # AquariusHeaderLogo, AqiScaleBar
```

### Razmena podataka sa Android widgetima

Flutter aplikacija i nativni Android widgeti razmenjuju podatke isključivo putem `home_widget` (`HomeWidgetPreferences` `SharedPreferences`):

- Po stanici se čuva samo JSON snapshot bez tokena (`station_{stationId}_json` sa vrednostima `aqi`, `pm25`, `pm10`, vremenom merenja i `isOffline` statusom).
- Po instanci widgeta (`appWidgetId`) čuvaju se nezavisna podešavanja (`widget_{id}_station_id`, `widget_{id}_theme`, `widget_{id}_show_extra`).
- **API token se nikada ne upisuje u widget podatke, logove niti poruke o greškama.**

---

## 3. Preduslovi za pokretanje

- **Flutter SDK:** 3.50.x (Dart 3.14+)
- **Android SDK:** API 23+ (minSdk 23, targetSdk/compileSdk 36)
- **JDK:** Java 17+
- **WAQI API token:** besplatno se preuzima na [aqicn.org/data-platform/token/](https://aqicn.org/data-platform/token/)

---

## 4. Instalacija zavisnosti

```bash
flutter pub get
```

Za regenerisanje Android launcher ikonica (`assets/branding/aquarius_logo.png`):

```bash
dart run flutter_launcher_icons
```

---

## 5. Konfiguracija API tokena i bezbednost

1. Pokrenite aplikaciju — pri prvom pokretanju prikazuje se ekran za unos ličnog WAQI API tokena.
2. Token možete u svakom trenutku promeniti, proveriti ili ukloniti u **Podešavanjima** (desni gornji ugao).
3. Token se lokalno čuva u šifrovanom skladištu (`flutter_secure_storage`, Android Keystore AES-GCM + RSA-OAEP), koje je dostupno i pozadinskim Dart izolatima.
4. Token **nije hardkodovan** u izvornom kodu niti sačuvan u Git repozitorijumu.

### Napomena za javnu distribuciju (Backend Proxy)

Ukoliko se aplikacija u budućnosti distribuira javno sa zajedničkim API ključem umesto da svaki korisnik unosi sopstveni WAQI token, **neophodno je uvesti backend proxy servis**:

- Mobilni klijent ne sme sadržati zajednički API token u APK/AAB paketu (mogućnost dekompilacije).
- Backend proxy čuva tajni token na serveru, primenjuje rate limiting, kešira odgovore po stanici radi poštovanja WAQI kvota i prosleđuje sanitizovane podatke klijentu.

---

## 6. Pokretanje aplikacije i build paketa

### Pokretanje na povezanom Android uređaju ili emulatoru

```bash
flutter run
```

### Windows na mreži sa prilagođenim CA sertifikatom (Gradle PKIX greška)

Ako mreža zahteva CA sertifikat koji Java ne prepoznaje, možete proslediti njegov otisak
i pokrenuti skriptu iz korena projekta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-android.ps1 -CertificateThumbprint <otisak>
```

Skripta kopira Java skladište sertifikata u `.dart_tool/android-network/`, dodaje
izabrani CA iz Windows pouzdanog skladišta i koristi kopiju samo za to pokretanje.
Sistemski sertifikati i instalirana Java se ne menjaju, a HTTPS provera ostaje
uključena. `flutter clean` uklanja lokalnu kopiju; sledeće pokretanje je ponovo
pravi. Sertifikat se ne ugrađuje u aplikaciju. Bez `-DeviceId` koristi se
podrazumevani izbor Flutter-a; po potrebi se može proslediti i `-JavaHome`.

ID uređaja prikazuje `flutter devices`. Ako Flutter koristi drugi JDK, prosledite
`-JavaHome 'putanja-do-jdk'` prema izlazu `flutter doctor -v`. Bez potrebe za
prilagođenim CA sertifikatom koristite standardni `flutter run`.

U `android/gradle.properties` isključeno je inkrementalno Kotlin kompajliranje
(`kotlin.incremental=false`) zbog greške pri radu sa keševima dodataka na različitim
Windows diskovima. To može usporiti naredne Kotlin buildove.

Ako telefon prijavi `INSTALL_FAILED_USER_RESTRICTED`, otključajte ga, dozvolite
instalaciju preko USB-a u opcijama za programere (ako postoji ta opcija) i potvrdite
instalaciju na ekranu telefona. Zatim ponovite komandu. Napravljeni APK je u
`build/app/outputs/flutter-apk/app-debug.apk` i može se preneti na telefon za ručnu
instalaciju.

### Build APK i AAB paketa

```bash
# Debug APK
flutter build apk --debug

# Release APK
flutter build apk --release

# Release Android App Bundle (Google Play)
flutter build appbundle --release
```

---

## 7. Dodavanje i konfiguracija Android widgeta

### Automatsko dodavanje iz aplikacije

1. Otvorite karticu **Widget** u donjoj navigaciji.
2. Izaberite veličinu (**4×2 Standardni** ili **2×2 Kompaktni**), mernu stanicu, temu (**Svetla**, **Tamna**, **Sistemska**), interval osvežavanja i prikaz `PM2.5` / `PM10`.
3. Dodirnite **Dodaj widget na početni ekran**.

### Ručno dodavanje sa početnog ekrana

Ako vaš Android launcher ne podržava automatsko pinovanje:
1. Zadržite prst na praznom delu početnog ekrana.
2. Otvorite **Widgeti** (`Widgets`) i pronađite **Aquarius**.
3. Prevucite željeni widget (`Aquarius 4×2` ili `Aquarius 2×2`) na početni ekran i po želji izaberite stanicu za tu instancu.

Svaka instanca widgeta čuva sopstvenu konfiguraciju, tako da na ekranu možete imati više widgeta za različite merne stanice istovremeno.

---

## 8. Pozadinsko osvežavanje i poznata Android ograničenja

### Arhitektura pozadinskog osvežavanja

- Koristi se **jedan** pouzdani mehanizam u Dart sloju (`workmanager` + `home_widget` background callback), bez duplih paralelnih Kotlin schedulera.
- Periodični zadatak koristi `UniquePeriodicWork` (`ExistingPeriodicWorkPolicy.update`), zahtev za aktivnom mrežnom konekcijom (`NetworkType.connected`) i `BackoffPolicy.exponential`.
- Podržani intervali su **15**, **30** (podrazumevano) i **60 minuta**.
- Klik na ikonicu osvežavanja na widgetu pokreće Dart `backgroundCallback` i kada je aplikacija potpuno zatvorena.
- Dupli API zahtevi za istu stanicu sprečavaju se in-flight deduplikacijom i vremenskim guard-om.
- Kada je aplikacija otvorena, podaci se automatski osvežavaju na svakih **5 minuta** i pri povratku aplikacije iz pozadine (timer se pauzira kada aplikacija nije aktivna).

### Poznata Android ograničenja

- **Minimalni interval:** Android `WorkManager` ne dozvoljava periodične zadatke češće od **15 minuta**.
- **Doze Mode i Battery Optimization:** operativni sistem upravlja tačnim trenutkom izvršavanja pozadinskih zadataka radi uštede baterije, pa osvežavanje ne mora nastupiti u tačno određenom minutu.
- **Offline stanje:** ako internet nije dostupan, aplikacija i widgeti prikazuju poslednji uspešno preuzeti snapshot sa jasnom oznakom offline/zastarelog stanja, bez resetovanja AQI vrednosti na `0`.

---

## 9. Dodavanje novih mernih stanica

1. Otvorite karticu **Stanice**.
2. Koristite polje za pretragu po nazivu grada (sa automatskim debounce-om) ili dodirnite **Dodaj ID** i unesite WAQI identifikator stanice (npr. `A377350` ili `@14789`).
3. Aplikacija proverava validnost stanice preko WAQI API-ja pre čuvanja.
4. Za svaku stanicu možete dodeliti prilagođeni naziv, označiti je kao podrazumevanu, promeniti aktivnu stanicu ili otvoriti originalnu stranicu na AQICN sajtu.

---

## 10. Testiranje i verifikacija

Pokretanje statičke analize i testova:

```bash
flutter analyze
flutter test
```

### Pokriveni unit i widget testovi

- `test/core/aqi_category_test.dart` — klasifikacija za granične AQI vrednosti (`0, 50, 51, 100, 101, 150, 151, 200, 201, 300, 301, 500, 650`), kontrastne boje teksta i piecewise pozicioniranje markera na skali.
- `test/core/json_and_time_test.dart` — deserijalizacija kompletnih i nepotpunih WAQI JSON odgovora (null, `"-"`, string brojevi), parsiranje vremenskih zona, detekcija zastarelosti (> 2h) i mapiranje API/HTTP grešaka bez izlaganja tokena.
- `test/features/stations_repository_test.dart` — automatsko inicijalno dodavanje Kragujevca (`A377350`), podrška za `A377350` i `@14789` kao odvojene stanice, validacija pre čuvanja, izmena naziva, brisanje i offline keš fallback.
- `test/widgets/aquarius_ui_test.dart` — skeleton loading, error stanje, offline i stale banneri, promena AQI boje/kategorije, promena aktivne stanice i preview `4×2` / `2×2` widgeta u svetloj i tamnoj temi.

### Ručna verifikacija na Android uređaju / emulatoru

Za potpunu verifikaciju na fizičkom uređaju ili Android emulatoru (sa aktivnim WAQI API tokenom) potrebno je proveriti:
- Dodavanje oba widgeta (`4×2` i `2×2`) na početni ekran i promenu njihovih dimenzija
- Više instanci widgeta sa različitim stanicama i temama (Light / Dark)
- Ručno osvežavanje widgeta i periodično pozadinsko osvežavanje nakon zatvaranja aplikacije
- Otvaranje tačne merne stanice klikom na widget
- Prikaz poslednjih podataka u offline režimu

---

## 11. Izvori podataka

- Podaci o kvalitetu vazduha: [World Air Quality Index (WAQI / AQICN)](https://aqicn.org/)
- Zvanična dokumentacija API-ja: [aqicn.org/json-api/doc/](https://aqicn.org/json-api/doc/)
- Svaka merna stanica u aplikaciji prikazuje i originalne pružaoce podataka (`data.attributions`) koje vraća WAQI servis.
