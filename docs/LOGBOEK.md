# Logboek opname-app (blueprint collective)

Kort chronologisch overzicht van versies en beslissingen aan de app-kant.
Nieuwste bovenaan. De API-afspraken met de website staan in
`OneDrive/Apps/APP-API.md`; wensen richting de plugin-kant in
`APP-API-WENSEN.md`.

## 2026-12-11 — Opschonen + WWS-onz "Opslaan bij eenheid" (2.9.7+36)

Paul: "doe alle 4" (functies, opschonen, Crashlytics/CI, OneDrive). Code is
gecommit en gepusht; nog **niet** gebouwd of naar TestFlight — eerst de
functiewensen van Paul erbij.

- **Opschonen.** Twee stijl-lints uit (`public_member_api_docs`,
  `lines_longer_than_80_chars`; samen ≈680 meldingen). `dart fix --apply`: 28
  fixes in 7 bestanden (7× `DropdownButtonFormField.value → initialValue`, 14×
  `const`, 1× `final`, onnodige import); handmatig 2× `withOpacity →
  withValues`. Dode code weg: `main_tab_screen.dart` (43 r.), `_RaamSchuif` in
  `portefeuille_scherm.dart` (98 r.). **Analyzer nu 0 meldingen** (ongefilterd),
  tests 22/22.
- **Correctie op 9 dec:** "0 waarschuwingen" was onvolledig — mijn filter
  miste niet-ingesprongen regels. Er stonden 2 **warnings** in
  `stability_logger_service.dart` (ongebruikt `_crashlyticsReady` en
  `_initializeCrashlyticsIfAvailable`): resten van de in april 2026 bewust
  verwijderde Crashlytics-koppeling. Verwijderd; het lokale JSONL-crashlog is
  het echte mechanisme. Dit had elke CI-run laten falen (warnings zijn fataal).
- **`initialValue`-valkuil:** een dropdown volgt daarna geen `setState` meer.
  Bij de WWS-dropdowns onschuldig (gebruiker kiest zelf); bij de
  opdrachtgever-dropdown in `start_screen` (kan na Nextcloud-sync wijzigen)
  een `ValueKey(sel?.id)` gezet zodat hij wél herbouwt.
- **WWS-onz: knop "Opslaan bij eenheid"** → `POST /entiteit/{id}/wws-onz`
  (bestaande `saveWwsOnz`), `entiteitId` uit de `EntiteitLinkStore` van 11 sep.
  Eerst in de uitkomstkaart gezet (dus pas na "Bereken punten" zichtbaar) —
  Paul zag 'm niet. Daarna verplaatst naar de **onderbalk naast "Bereken
  punten"**, met bovenaan een altijd zichtbare statusregel: "Gekoppeld aan
  eenheid #…" of "Nog geen eenheid … sluit eerst de opname af". De knop
  verschijnt alleen bij een koppeling; die bestaat uitsluitend voor dossiers
  die **na 11 sep met 2.9.5+** zijn afgesloten.
- **Stabiele adressleutel voor de koppeling.** `getFolderName()` (de oude
  sleutel) bevat de straatnaam; bij een GPS-opname kan die bij afsluiten nog
  leeg zijn en later wél bekend → sleutel verschilt → koppeling niet gevonden
  (knop weg én risico op duplicaat bij opnieuw afsluiten). Nieuw:
  `EntiteitLinkStore.adresSleutel(postcode|huisnr|toev)`; afsluiten en WWS-onz
  lezen eerst die en vallen terug op de mapnaam-sleutel. Randgeval blijft: een
  dossier waarvan de mapnaam al vóór deze versie veranderde, wordt niet
  teruggevonden.
  Restpunt "aantallen >1" blijkt al klaar sinds de teller-rijen (8 sep): de
  `Map<String,int>` gaat 1-op-1 de JSON in. Nog open: postcode→COROP
  (hoort serverzijdig; gemeente→COROP-tabel) en de serverproef met
  `testdossier.json` (zit in OneDrive, zie hieronder).
- **CI geschreven maar nog niet op GitHub.** `.github/workflows/flutter-ci.yml`
  (ubuntu, Flutter 3.41.2, `analyze --no-fatal-infos` + `test` bij push/PR op
  `opname-app-v2`/`main`) staat **ongevolgd** lokaal klaar. Pushen werd
  geweigerd: de HTTPS-inlog in de macOS-sleutelhanger is een *OAuth-token
  zonder `workflow`-scope* ("refusing to allow an OAuth App to create or
  update workflow"). Geen SSH-sleutels, geen `gh`. De CI-commit is daarom uit
  de historie gehaald zodat gewone pushes doorgaan. **Actie Paul:** óf het
  bestand via GitHub-web uploaden (Add file → Upload, map
  `.github/workflows/`), óf een token mét `workflow`-scope in de sleutelhanger.
- **Crashlytics: bewust niet ingebouwd.** Vereist een Firebase-project +
  `ios/Runner/GoogleService-Info.plist` van Paul en voegt Firebase-pods toe.
  Zonder plist crasht de init. Pas doen als Paul het bestand aanlevert.
- **OneDrive nog steeds kapot** (sinds 13 sep): sync-service draait, zakelijk
  account staat erin (`Business1`), maar de sync-map ontbreekt → OneDrive
  vraagt in de menubalk om de map opnieuw te koppelen. Alleen Paul kan dat.
  Tot dan: WENSEN-antwoorden en `testdossier.json` onbereikbaar.
- **NIEUW — adressuggesties tijdens het typen (2.9.8+37).** Pauls wens: bij
  appartementen is GPS op locatie te grof en moest eerst de postcode worden
  opgezocht. Nu toont "Voer adres handmatig in" tijdens het typen de passende
  adressen uit de PDOK Locatieserver (`/suggest`, `fq=type:adres` → **elk
  appartement een eigen regel**, bv. "Ruysdaelkade 79A-1, 1072AL Amsterdam").
  Kiezen → `/lookup` → postcode/huisnummer gevuld → bijpassend
  BAG-verblijfsobject via dezelfde huisletter/toevoeging-koppeling als de
  GPS-route (`_bagKandidaatVoorPdokAdres`), daarna WOZ + energielabel. Debounce
  350 ms via volgnummer (geen Timer/dispose nodig); zonder BAG-treffer blijven
  de PDOK-gegevens staan. 2 tests op de parse-helpers → 24 tests.
- **LES — `flutter run --release` blijft hangen.** Na een geslaagde
  installatie blijft `flutter run` aan de app gekoppeld en eindigt pas als de
  app sluit; de achtergrondtaak meldt dus nooit "klaar", en een volgende build
  gaat ernaast draaien (vandaag 3 tegelijk → de onderbalk-versie landde niet).
  Voortaan kabel-installs met `flutter build ios --release
  --dart-define-from-file=tool/dart_defines.json` + `xcrun devicectl device
  install app` + `… process launch` — niet-blijvend. Hangende processen:
  `pkill -f "flutter_tools.snapshot run -d <device>"`.
- **Standaard gebouwtype → meergezins/appartement (2.9.9+38).** Wens Paul na
  het testen van de adressuggesties ("adressen zijn nu top"): het merendeel
  van de opnames is een appartement. In het afsluitscherm staat de categorie
  nu standaard op "Woning in een appartementencomplex", eerste type "Kop eind
  of Hoek — onderste verdieping" (= `.first`, zelfde conventie als voorheen bij
  eengezins; eventueel nog te wijzigen naar "Tussenligging — tussenligging").
  Een bewaard concept per dossier (AfsluitFormStore) houdt zijn eigen keuze.
- **OneDrive hersteld door Paul → antwoord website-kant van 11 sep gelezen**
  (plugin v0.81.0, contract 1.7; drie maanden onzichtbaar geweest). Verwerkt
  in 2.10.0+39: (1) **`upsert=1`** standaard bij `POST /entiteit` + postcode
  zonder spatie; afsluitvenster toont `resultaat` (aangemaakt/bijgewerkt).
  Geen `bag_id` (kamers delen één verblijfsobject). Dekt het time-out-
  rest-risico van 10 sep. (2) **Ketelherkenning** kan nooit synchroon
  (pc-keten, 15–60 min): afsluiten meldt "volgt automatisch"; model
  `BlueprintEntiteitDetail` leest `ketel_herkend` + `herkenning{…}` (nieuwe
  klasse `BlueprintHerkenning`); detailscherm toont kaart "Ketel
  (AI-herkenning)". Schrijfpad pc-runner → eenheid wacht nog op Paul.
  (3) `entiteit_id` in `opname.json` als de koppeling al bekend is (eerste
  afsluiting: pas na de website-stap — gemeld). (4) **`bag_service`: alle
  zeven `http.get` via `_get` met 10 s tijdslimiet** (OPDRACHT-3DBAG-TIMEOUT.md
  van 23 okt: "zelfde bom, langere lont"). (5) Website-kant deed de
  **WWS-onz-serverproef zelf: 279 pt / € 2.356,14 = exact** → punt af.
  COROP blijft handmatig tot Pauls go. Antwoord teruggeschreven in
  APP-API-WENSEN.md (11 dec). Nieuw beschikbaar op collective: ISSO-hulp en
  "Wat is dit?"-fotoherkenning (OPDRACHT-AI-APP.md) — kandidaat.
- **Fotonummering loopt nu door (2.10.0+39).** Wens Paul: na teruggaan naar
  een dossier begon de nummering bij 1. Oorzaak: de per-adres teller werd
  alleen bewaard als het fotoscherm met een resultaat terugkeerde (niet via
  de kop-terugknop/app sluiten). Fix bij de bron: `DossierPhotoStore.
  sequenceFromFilename`/`highestSequenceForPrefix` lezen het hoogste nummer
  uit de bestanden op schijf; camera gebruikt max(startnummer, hoogste+1) bij
  elke opname en toont "foto #N" direct juist. Test
  `foto_volgnummer_test.dart` (→ 28 tests). Prefix bevat al postcode +
  huisnummer + toevoeging, dus appartementen blijven gescheiden.
- **Beslissingen Paul (11 dec, avond):** AI-functies (ISSO-hulp, "Wat is
  dit?") **later**, pas ná het samenvoegen van de sites — anders een tweede
  inlog (collective) per adviseur. **COROP: go** voor het gemeente→COROP-
  bestand (verzoek + voorgesteld formaat in APP-API-WENSEN.md). Conflictkopie
  `APP-API-WENSEN-DESKTOP-001NRMG.md` (22 jul) naar de Prullenmand. Standaard
  appartement-type blijft `.first` (geen andere keuze gemaakt). **TestFlight:**
  IPA 2.10.0+39 gebouwd; eerste upload **mislukt** met dezelfde altool-fout
  als op 22 okt; ASC-API: opnieuw `REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED`
  (Apple vernieuwt de Program License Agreement periodiek). Paul accepteerde
  als Account Holder de PLA op **developer.apple.com/account**; de doorvoer
  naar de API duurde ~5 min (eerste hercheck nog 403, daarna 200 met de app
  "PM Opname App"). Upload daarna **GESLAAGD** zonder herbouw (Delivery UUID
  `72ef398b-5a8c-49e1-98de-df8121db84b9`). **TestFlight staat nu op
  2.10.0+39**; vervaldatum verschuift naar ±11 mrt 2027. **Les: check de
  agreements (API-check, 20 s) vóór elke TestFlight-upload, en wacht na
  acceptatie enkele minuten.** CI-bestand moet Paul zelf
  via github.com uploaden (token zonder `workflow`-recht).
- **Geborgd (11 dec, einde dag).** Lokaal = GitHub (`18c61b7`). **T9-kopie
  fast-forward naar diezelfde stand** (was 14 commits achter, schoon). Verse
  **backup in OneDrive** `Backups/photo_organizer_app/` (vorige was 14 aug):
  `photo_organizer_app-2026-12-11.bundle` (alle takken/tags),
  `broncode-2026-12-11.zip`, `dart_defines-2026-12-11.json`,
  `flutter-ci-2026-12-11.yml` (nog niet in Git), LEESMIJ aangevuld.
  Op Pauls verzoek ook `env-testflight-2026-12-11.txt` (kopie van
  `.env.testflight`, rechten 600) erbij; het `.p8`-sleutelbestand staat in
  `~/.appstoreconnect/private_keys` en zit niet in de backup.
- **Open voor deze update:** Android-voorbereiding
  (applicationId, icoon, keystore, volumeknop); splash. TestFlight build 35
  verloopt ±20 jan 2027 → deze update vóór die datum uploaden.

## 2026-12-09 — Balans vóór de volgende update (nog 2.9.6+35)

Paul wil een update maken (functies aanpassen + opschonen); eerst alle
logboeken nagelopen op openstaand werk. Geen code gewijzigd.

- **Stand.** Git schoon en gelijk aan GitHub (`f342182`); in 7 weken niets
  bijgekomen. Tests 22/22 groen. Analyzer: 0 fouten/waarschuwingen, 720 infos
  — ~680 daarvan zijn twee stijl-lints (`public_member_api_docs` 377 en
  `lines_longer_than_80_chars`), de rest: 26× `prefer_const_constructors`,
  ~10× `deprecated_member_use` (9× `DropdownButtonFormField.value →
  initialValue`, 2× `withOpacity → withValues`), 1× onnodige import.
  Toolchain: Flutter 3.41.2, Xcode 27.0 ✓; Android-toolchain `[!]`.
- **Afgerond uit 22 okt (toen afgebroken omdat de T9 wegviel):** de
  GitHub-branch `desktop-wip-2026-09-30` was op 22 okt al verwijderd (lokaal
  gearchiveerd als tag `archief/desktop-wip-2026-09-30`); vandaag de
  **T9-kopie gelijkgetrokken** met `origin/opname-app-v2` (stond op `3fd4a46`
  + ongecommitte 3DBAG-diff; diff eerst als patch bewaard, daarna
  `reset --hard`, lokale WIP-branch weg). T9 = `f342182`, schoon. Blijft exFAT:
  bewerken kan, **bouwen alleen op de interne SSD**.
- **OneDrive-uitwisselmap al sinds 13 sep onbereikbaar** (`~/OneDrive - PM
  Labels` is een dode symlink naar `~/Library/CloudStorage/OneDrive-PMLabels`).
  Daardoor niet te zien of de website-kant de ketel-terugmelding of de
  server-idempotentie heeft beantwoord. **Actie Paul: OneDrive opnieuw
  aanmelden/koppelen.**
- **Crashlytics zit NIET in de app** (geen firebase in pubspec, geen
  GoogleService-Info.plist, geen init) — `docs/onderhoud_en_toekomst.md`
  (7 juni) stelt het tegendeel en is verder ook achterhaald (tests, gal,
  TestFlight-team zijn al gedaan). Opfrissen hoort bij het opschonen.
- **Dependencies:** 79 verouderd; transitief `flutter_secure_storage_macos`
  en `js` discontinued. Grote sprongen (camera 0.10→0.12, http 0.13→1.6,
  image 3→4 met API-breuk in `three_d_bag_service`, geolocator 9→14,
  permission_handler 11→13). Bewust **niet** meenemen in een functie-update;
  apart, met toestel-test (camera/zaklamp/volumeknop zijn gevoelig).
- **TestFlight-houdbaarheid:** build 35 is geüpload op 22 okt → verloopt
  **±20 jan 2027** (90 dagen). De komende update moet vóór die datum naar
  TestFlight.
- **Openstaand (uit alle logboeken), wacht op anderen:** ketel-terugmelding
  (website-kant moet veld leveren; app leest `ketel_herkend`/`herkenning`);
  server-idempotentie `POST /entiteit`; geometrie handmatig → XML + Uniec 3
  (afstemmen pc-kant); twee-sites-splitsing blueprint-collective.nl (besluit
  endpoints); adviseurnaam onzichtbaar in VABI (reverse-oracle-XML van Paul);
  gebouwtype 2-onder-1-kap-codes verifiëren bij zo'n opname.
- **Openstaand, app-kant (kandidaten voor deze update):** WWS-onz: serverproef
  dossier, aantallen >1 per voorziening, postcode→COROP automatisch,
  "opslaan bij eenheid"-knop (service `saveWwsOnz` bestaat al); Android:
  applicationId, launcher-icoon, keystore, volumeknop-sluiter (MainActivity
  leeg); eigen splash/launch-image (nog placeholder); `main_tab_screen.dart`
  en `_RaamSchuif` zijn dood en kunnen weg; CI (analyze+test bij push).

## 2026-10-22 — Afsluiten werkt ook als 3DBAG eruit ligt (2.9.6+35)

Op 22-10 lag 3dbag.nl eruit en liep elke afsluiting vast op "operation timed
out". De desktop had de fix al gemaakt — als **ongecommitte wijzigingen in de
T9-werkmap** (`/Volumes/T9/AIProgramas/photo_organizer_app`), die op een
verouderde basis staat (2.2.0+10 / WIP-commit `3fd4a46`). Overgezet naar de
echte branch en geverifieerd (22 tests groen, Paul bevestigt op toestel).

- **`ThreeDBagService`**: 10 s tijdslimiet per verzoek; elke netwerkfout wordt
  opgevangen (`null` i.p.v. hangen); na één mislukking wordt 3DBAG de rest van
  de sessie overgeslagen (niet 3× wachten per aanroep). `laatsteFout` voor de
  melding, `resetOnbereikbaar()` voor een bewuste herkansing.
- **Afsluitscherm**: gebouwoverzicht in try/catch; resultaatvenster meldt
  "3DBAG … overgeslagen, de opname is gewoon afgesloten"; Ververs-knop bij
  gebouwhoogte reset de onbereikbaar-vlag en probeert opnieuw.
- **Git**: commit `4e72680`, gepusht naar `opname-app-v2`.
- **LET OP — T9 en de desktop-branch.** De remote branch
  `desktop-wip-2026-09-30` (commit `3fd4a46`) is een WIP-snapshot op basis van
  20 juli; alles daarin (energielabel-detailsheet, WWS-tellertjes) zat al in
  `opname-app-v2`. **Niet mergen** — dat zou ~50 commits, alle tests en het
  WWS-onzelfstandig-werk weggooien. De desktop moet vóór nieuw werk eerst
  `opname-app-v2` van GitHub ophalen; de T9-kopie is verouderd en de
  ongecommitte 3DBAG-wijziging daar is nu overgenomen (kan weg).
- **TestFlight MISLUKT (Apple-kant, niet de app).** IPA 2.9.6+35 bouwde goed,
  maar `altool` kon niet uploaden: "Unable to find Apple ID for Bundle ID" /
  "Could not determine provider public id … verify your account has access".
  Beide routes (API-sleutel én Apple ID + app-wachtwoord) zien **nul apps en
  nul teams**; `.env.testflight` is ongewijzigd sinds 7 juni en werkte op 8 sep
  nog. Ook met `--asc-provider MX5MAASSN8` mislukt het. **Oorzaak bevestigd**
  via de App Store Connect API (JWT met de API-sleutel, in een scratch-venv met
  pyjwt): `FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED` — "a required
  agreement is missing or has expired". Dus géén verlopen lidmaatschap of
  sleutelprobleem, maar een **nog niet geaccepteerde Program License
  Agreement**; Apple blokkeert dan álle uploads en API-sleutels (altool meldt
  dat misleidend als "Unable to find Apple ID for Bundle ID" / "No applications
  found" / 403). Oplossing: Account Holder accepteert de overeenkomst op
  appstoreconnect.apple.com/agreements (en de banner op developer.apple.com),
  daarna gewoon opnieuw uploaden.
  **Afloop:** Paul accepteerde de overeenkomst dezelfde middag; de upload
  daarna slaagde direct zonder herbouw (`UPLOAD SUCCEEDED`, Delivery UUID
  `a6797780-1383-48ad-98c7-3d67c0f6766b`). **TestFlight staat nu op 2.9.6+35.**

## 2026-09-11 — Veldbugs: zaklamp, dubbele objecten, ketel-melding (2.9.5+34)

Drie bevindingen tijdens het opnemen, met Paul opgelost/voorbereid.

- **Zaklamp dooft direct (opgelost, op toestel bevestigd).** De zaklamp ging
  vrijwel meteen weer uit zodra je 'm aanzette (zonder foto). Oorzaak: de
  volumeknop-sluiter houdt continu een `AVAudioSession` + `MPVolumeView` actief,
  en dat doofde de torch op iOS 26. Fix: zolang de zaklamp aan staat pauzeren we
  de volumeknop-sluiter (annuleren van het abonnement → native `onCancel` →
  audiosessie deactiveren). De scherm-sluiter blijft werken; zaklamp uit =
  volumeknop-sluiter komt terug. In `tagged_camera_capture_view.dart`.
- **Twee keer afsluiten = twee objecten op de site (opgelost, app-kant).**
  `_syncNaarBlueprintObject` deed altijd `createEntiteit` (POST = nieuw). Nieuw
  `EntiteitLinkStore` onthoudt het aangemaakte `entiteitId` per dossier; bij een
  volgende afsluiting/retry doet de app `updateEntiteit(id)` i.p.v. nieuw
  aanmaken. Rest-risico (eerste POST slaagt serverzijdig maar app ziet time-out)
  → serverzijdige idempotentie gevraagd in APP-API-WENSEN.
- **Terugmelding "AI herkende ketel" (app-kant klaar, wacht op site).** Het
  afsluit-resultaat toont "🔥 AI herkende ketel: …" zodra de site het meestuurt
  (`ketel_herkend`/`toestel_herkend` of een `herkenning`-object, defensief
  gelezen). Contract + architectuurvraag (sync bij afsluiten vs. async via
  `GET /entiteit/{id}`, want de ketelfoto gaat naar Nextcloud) staan in
  APP-API-WENSEN.md; de pc/website-kant vult het veld. Nog NIET naar TestFlight
  (2.9.4+33 staat daar); wel gecommit + gepusht.

## 2026-09-08 — WWS onzelfstandig afgemaakt + iOS 15 (2.9.4+33)

Vervolg op dezelfde dag; WWS-onzelfstandig (kamerverhuur) verder afgewerkt en
een paar bevindingen uit het veld opgelost.

- **WWS onzelfstandig in blokjes-stijl.** Na de WWS-knop een keuze zelfstandig /
  onzelfstandig; het onzelfstandig-scherm heeft nu dezelfde tegel-grid als de
  zelfstandige WWS (Gebouw / Gedeelde ruimtes / Extra gedeeld / Buitenruimtes /
  Kamers), elk met sub-scherm. Bereken → `POST /bd/v1/wws-onz`.
- **Keuzes als nette aanvinkvakjes.** Keuken-/sanitairvoorzieningen en
  aftrekpunten waren rommelige FilterChips; nu net als de zelfstandige WWS:
  voorzieningen als teller-rijen (−/aantal/+), aftrekpunten als CheckboxListTile.
- **WOZ ophalen in onzelfstandig.** Gebouw-scherm heeft nu een knop "Ophalen"
  naast WOZ-waarde die live `POST /bd/v1/woz` doet (postcode + huisnummer +
  toevoeging uit het opgehaalde adres) en de waarde invult, met melding +
  peildatum. Huisnummer/toevoeging worden vanaf het startscherm meegegeven.
- **Bouwfout ontdekt: kale `flutter run` = geen BAG-sleutel.** "Adres ophalen"
  faalde ("bag sleutel ontbreekt in deze build") omdat een directe `flutter run`
  de dart-defines oversloeg. Altijd bouwen via `./tool/run_ios.sh` of
  `./tool/build_testflight.sh` — die geven `tool/dart_defines.json` mee.
- **iOS deployment target 13.0 → 15.0.** Lost Apple-waarschuwing 90068 op
  (vanaf voorjaar 2027 eist App Store Connect iOS 15.0+). Aangepast in Podfile
  (platform + post_install voor alle pods) en de drie configs in
  `Runner.xcodeproj`; `pod install` gedraaid; geverifieerd dat de gebouwde IPA
  `MinimumOSVersion = 15.0` heeft. TestFlight-upload nu zonder waarschuwingen.
- **Nog te doen (later):** serverproef van het WWS-onz-dossier; eventueel
  aantallen>1 per voorziening in de output; postcode→COROP auto-invullen;
  "opslaan bij eenheid"-knop. Nieuw spoor: geometrie ook handmatig invoeren →
  hoe komt dat in de XML én voortaan ook naar Uniec 3 (afstemmen pc-kant).

## 2026-09-08 — Veldbevindingen verwerkt (2.8.0+26)

Batch uit de logboeken (13 aug → 8 sep), in overleg met Paul in deze volgorde:

- **Adres-bug (opdracht 4, hoge prio).** `opname.json`/XML kreeg soms
  `straat:""` + `plaats:"Locatie"` ("53 Locatie 2101HL" op de site). Oorzaak:
  GPS-terugval in `start_screen` zette plaats op de letterlijke tekst 'Locatie'.
  Fix: placeholder weg; `BagService.resolveBagDataForExport` vult straat/plaats
  nu ook via `lookupByAddress` op postcode+huisnummer, en "Locatie" telt als
  leeg; afsluitscherm waarschuwt (Terug / Toch afsluiten) bij een onvolledig
  adres. Helper `heeftCompleetAdres` + test.
- **Eigenaar (opdracht 3).** Instellingen-veld Eigenaar (WP-user-ID + naam) +
  knop "Ophalen uit inlogaccount" (`GET /wp/v2/users/me`). `POST /entiteit`
  stuurt nu `eigenaar` mee; opname.json krijgt `eigenaar {id,naam}`. Meteen:
  BAG-pand-id → `bag_pand_id` i.p.v. `pand` (contract §3.3).
- **Afsluiten robuuster + afstemvraag opnames-zonder-object.** Website-stap
  toont bij een fout nu HTTP-status + tijdstip (matchbaar met Wordfence Live
  Traffic) + knop "Opnieuw naar website"; concept wordt pas gewist als de
  website-stap lukt. Antwoord op de pc-afstemvraag in APP-API-WENSEN (kernpunt:
  de app stuurt GEEN fotoserie naar de site — alleen 1× createEntiteit + 1 foto;
  Wordfence moet naar die entiteit-call kijken, niet naar fotoseries).
- **WWS-tellertjes per tegel (7 sep).** Live puntenteller per tegel via stil
  narekenen op `POST bd/v1/wws`; aangeleverd MET-TELLERS-bestand was exact de
  huidige versie + tellers, dus overgenomen.

- **Basis-URL (opdracht 21 aug):** bleek al een instelling (URL + namespace
  apart, in Instellingen; defaults in code). Migratie = instelling, geen
  release. Twee-sites-splitsing bewust nog niet gebouwd (wacht op besluit welke
  endpoints meeverhuizen).
- **Polish (2.8.1+27):** na een `CV`-foto een hint om ook het CV-typeplaatje te
  maken (frontklep). Losse-foto's: app schrijft altijd naar `foto's/`-submap —
  een losse foto in de dossier-root is handmatig, niet door de app (afgevangen,
  genoteerd in WENSEN).

## 2026-09-08 — WWS keuze zelfstandig/onzelfstandig + onzelfstandig-scherm (2.9.0+29)

- **WWS-knop → keuze** zelfstandig / onzelfstandig (bottom sheet in
  `start_screen`).
- **WWS onzelfstandig gebouwd** (veldspec `REGELS.md` + `testdossier.json`
  kwamen binnen): `lib/models/wws_onz_data.dart` (model + alle keuzelijsten,
  `toJson` exact in het dossier-formaat) + `lib/screens/wws_onz_screen.dart`
  (2.9.1: tegel/blokjes-opzet zoals de zelfstandige WWS — tegels Gebouw, Gedeelde ruimtes, Extra gedeelde ruimtes, Buitenruimtes,
  Kamers met eigen voorzieningen + geneste ruimten). "Bereken punten" →
  `BlueprintApiService.rekenWwsOnz` (`POST /bd/v1/wws-onz`, server rekent) →
  totaal + per kamer punten/max huur. `saveWwsOnz` (`POST /entiteit/{id}/wws-onz`)
  staat klaar als service. Voorgevuld met adres/postcode/plaats/bouwjaar/WOZ/label.
- v1-vereenvoudigingen: voorzieningen aan/uit (aantal 1); COROP handmatig
  (default Utrecht); opslaan-bij-eenheid nog niet als knop. Test
  `wws_onz_json_test`. 22 tests groen.

## 2026-08-15 — Volumeknop-sluiter blijft werken (2.7.1+23)

Klacht Paul: de volumeknop-sluiter stopte "na een tijdje" (juist lastig bij
weggewerkte ketels/typeplaatjes). Oorzaak: iOS deactiveert de
`AVCaptureEventInteraction` bij een korte onderbreking (melding,
Bedieningspaneel, scherm dimt) en zette 'm niet terug; de app stelde 'm alleen
bij het openen scherp, en de `resumed`-tak sloeg juist over als de camera nog
leefde. Fix op twee lagen:
- **Dart** (`tagged_camera_capture_view`): `_rearmVolumeButton()` bij élke
  `resumed` (ook als de camera nog draait) én na een verse camerastart.
- **Native** (`AppDelegate.swift`): observer op
  `UIApplication.didBecomeActiveNotification` bouwt de capture-interaction
  opnieuw op zodra de app weer actief is — zelfhelend, ook als Flutters
  levenscyclus net niet meepakt. Observer netjes opgeruimd in `stop()`.

## 2026-08-15 — Afsluitscherm herzien (2.7.0+22)

Drie wensen van Paul:
1. **Formulier onthoudt de invoer** (sprong eerst op nul). `initState` vulde
   alles opnieuw uit `widget.bagData` bij elk heropenen. Nieuw
   `lib/services/afsluit_form_store.dart`: bewaart de afsluit-formulierstaat
   per dossier (autosave 500 ms bij wijziging + save in `dispose` als vangnet);
   `_restoreForm()` zet 'm terug in initState. Concept wordt gewist zodra de
   opname is afgesloten. Test `afsluit_form_store_test.dart`.
2. **Drie afsluitknoppen → één knop "Opname afsluiten".** `_afsluiten()` doet
   alles best-effort: XML+PDF's+JSON → mail → Nextcloud-upload → formulier-
   samenvatting opslaan → eenheid op de website (blueprint-data.nl). Eén
   resultaatvenster toont per onderdeel wat lukte. `_save` en
   `_uploadToNextcloud` verwijderd. (Website-koppeling zit er bewust in — keuze
   Paul.)
3. **Continue foto-upload zichtbaar + betrouwbaar.** Bestond al (elke foto →
   `Lopend/<dossier>` op Nextcloud) maar slikte fouten stil weg. Nu: teller
   (bezig/geüpload/mislukt) als statusregel in het camerascherm, en 2
   uploadpogingen i.p.v. 1. Mislukte foto's gaan alsnog mee bij het afsluiten.

18 tests groen. iOS + Android bouwen.

**Naar TestFlight**: build 22 (2.7.0+22) geüpload naar App Store Connect
(tag `testflight-2.7.0-build22`, Delivery UUID 15bdff59). Ging nu vlot via
`tool/build_testflight.sh --upload` omdat het Apple Distribution-certificaat er
sinds 13 aug weer in staat. (iOS-13-waarschuwing blijft — voorjaar 2027 ≥15.0.)

## 2026-08-14 — Eerste Android-build lukt (2.6.1+21)

Doel: `flutter build apk`. De Mac had **geen Android SDK** (alleen Xcode/iOS).
Setup via Homebrew: `android-commandlinetools` (sdkmanager) + `openjdk@17`
(JDK) + `sdkmanager` platform-tools/android-35/build-tools;35.0.0 + licenties
geaccepteerd + `flutter config --android-sdk` en `--jdk-dir`. JDK-home:
`/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home`,
SDK: `/opt/homebrew/share/android-commandlinetools`.

Twee verouderde plugins braken de moderne Android-build (AGP 8.11 / Kotlin
2.2.20 / Gradle 8.14):
- **gallery_saver 2.3.2** (geen namespace, niet onderhouden) → vervangen door
  **gal**; `PhotoLibraryService` gebruikt nu `Gal.putImage(album:)`. iOS
  gebruikt nog eerst de native `photo_library_channel`; gal is de terugval.
- **permission_handler 10.3.6** (verwijderde v1-embedding) → **11.3.1**. v13
  vereist een nieuwere Kotlin-Gradle-DSL dan dit project (`compilerOptions`);
  11.x werkt en heeft de v1-embedding er ook al uit. Publieke API ongewijzigd.

Resultaat: `build/app/outputs/flutter-apk/app-debug.apk` (~150 MB debug, alle
ABI's). iOS bouwt nog gewoon (geverifieerd). Alle 17 tests groen.

**Nog nodig voor een echte Android-release (Play Store):** applicationId van
placeholder `com.example.photo_organizer_app` → `nl.paulweijers...`; Android
launcher-icoon; keystore + signingConfig; Google Play Console-account (€25);
testen op een Android-toestel; en de **volumeknop-sluiter** heeft nog geen
Android-kant (MainActivity.kt is leeg — Kotlin onKeyDown VOLUME_UP/DOWN →
EventChannel `blueprint/volume_button`).

## 2026-08-14 — Foto-labels als data (2.6.0+20)

Koerswijziging uit de pc-kant (`OneDrive/Apps/LEESMIJ-VOOR-CLAUDE.md` +
`APP-FORMULIER-VELDEN.md`): **de app-XML is de basis, de PC-kant doet de
foto-herkenning; GEEN Claude-API in de app.** De app hoeft alleen de foto's
goed te labelen en dat label als DATA mee te geven (scheelt ~90% AI-kosten).

- **Nieuw submenu "Installatie/meter"** in het opnamescherm
  (`lib/screens/wonen2_screen.dart`): CV, CV plaatje, Boiler, Boiler plaatje,
  Geiser, WP, Meter, Gasmeter, MV, Zon. (Meter = label, niet verplicht — keuze
  Paul.)
- **Label in de bestandsnaam**: `1018TA_102_0031_CVPLAATJE.jpg`, zowel in de
  Foto's-albumkopie (`PhotoLibraryService`) als de dossier-/Nextcloud-kopie
  (`DossierPhotoStore`). Helpers `labelForFilename`/`labelFromFilename` +
  `test/foto_label_test.dart`.
- **opname.json** krijgt een `fotos`-lijst met per foto `{bestand, label}`.
- **Ingetrokken**: de CV-herkenning-endpointwens bij de website-kant (13 aug) —
  de PC doet het, geen site-endpoint nodig. Genoteerd in APP-API-WENSEN.

Openstaand (komt van Paul, zelfde Excel-opzet schermtekst|code|sub):
ventilatie-varianten + resterende gebouwgegevens-enums; plus de "annotaties →
data" voor glas/muurconstructie/kozijn per gevel (nu nog in beeld gebrand).

## 2026-08-13 — Build 19 naar TestFlight + herstel distributie-certificaat

- **2.5.3+19 geüpload naar App Store Connect / TestFlight** (tag
  `testflight-2.5.3-build19`, Delivery UUID f9cfc8d5-…). Upload via
  `xcrun altool` met de App Store Connect API-key (8MMFTK5BXF).
- **Certificaat-herstel:** de App Store-upload faalde eerst ("No signing
  certificate iOS Distribution found"). Oorzaak: het **Apple Distribution**-
  certificaat was uit de Sleutelhanger verdwenen (alleen Apple Development
  restte). Opgelost door in Xcode → Settings → Accounts → Manage Certificates →
  `+` → Apple Distribution een nieuw certificaat aan te maken. Daarna
  `xcodebuild -exportArchive -allowProvisioningUpdates` → getekende IPA →
  altool-upload. Bij het tekenen vraagt de Sleutelhanger eenmalig toegang tot
  de private key → **Sta altijd toe** (Mac-inlogwachtwoord). Command-line
  cloud-signing via de API-key kon het cert NIET aanmaken ("Cloud signing
  permission error"); het certificaat moet lokaal in de keychain staan.
- **Waarschuwing bij upload (geen actie nu):** MinimumOSVersion is 13.0; vanaf
  **voorjaar 2027** eist Apple minimaal iOS 15.0. T.z.t. de deployment target
  in `ios/` naar 15.0 bumpen.

## 2026-08-13 — XML-opnamevelden: gebouwtype, examennummer, adviseur (versies 2.5.0 → 2.5.3)

Blok werk rond het VABI-monitorbestand dat de app aanlevert (via de Nextcloud).
De app vult een template (`assets/import_template.xml`, een VABI-projectbestand
v11.2) door gerichte tag-vervanging — zie `lib/services/xml_export_service.dart`.

- **2.5.0+16 — Examennummer + gebouwtype-keuzelijsten.**
  - Examennummer (Wonen) uit Instellingen → `<Vakbekwaamheidsnummer>`. Bevestigd
    werkend in VABI.
  - Twee getrapte keuzelijsten in het afsluitscherm (categorie → type),
    `lib/models/gebouwtype_optie.dart`, o.b.v. Pauls Excel *Variabelen vabi
    template*. Kernvondst: die Excel geeft de EP-Online **BuildingCategory**,
    maar de app-XML gebruikt het **ObjectClassificatie**-blok
    (Gebouwtype/Subtype/Ligging/Daktype) — een ander nummersysteem.
- **2.5.1+17 — Gebouwtype-codes geoogst + adviseurnaamvelden.**
  - Uit 148 echte monitorbestanden de koppeling BuildingCategory ↔
    ObjectClassificatie afgeleid. Gebouwtype: 0 eengezins / 1 appartement.
    Subtype: 0 vrijstaand / 1 kop-eind-hoek / 2 tussen.
  - Instellingen: velden Voorletters/Tussenvoegsel/Achternaam adviseur
    toegevoegd (boven de examennummers).
- **2.5.2+18 — Ligging compleet + adviseurnaam naar `<Adviseur>`-blok.**
  - Via `<BuildingCategorySupplement>` (Pauls "sub") de volledige
    appartement-mapping geoogst: Ligging = 2 bovenste / 1 tussen / 0 onderste.
    `Daktype` blijft -1 (per woning; adviseur bevestigt in VABI). Gebouwtype
    werkt nu bevestigd in VABI.
  - Adviseurnaam ook naar het `<Adviseur>`-blok (Algemeen) i.p.v. alleen de
    BezoekendeEpAdviseur-registratievelden. **NB: nog niet zichtbaar in VABI —
    open punt**, Paul levert een reverse-oracle-XML aan om het juiste veld te
    vinden.
- **2.5.3+19 — Instellingen slaan automatisch op.**
  - Adviseur-, examen- en e-mailvelden: stille autosave (onChanged, 600 ms
    debounce) via gedeelde `_currentSettings`-helper. Reden: de adviseurnaam
    bleef niet bewaard omdat op Opslaan gedrukt moest worden. Round-trip-test
    `test/app_settings_adviseur_test.dart` bewijst dat de opslaglaag klopt.

**Openstaand:**
- Adviseurnaam in de VABI-XML: juiste doelveld nog te bepalen (reverse-oracle).
- Gebouwtype "Twee onder 1 kap" (BC4) en appartement sub 3/7: niet in de
  dataset, codes afgeleid uit het patroon — verifiëren bij zo'n opname.
- **Volgende (13 aug, middag): CV-installatie via typeplaatje-herkenning.**
  Besluit: via de site (endpoint `POST /bd/v1/toestel-herkennen`, staat in
  APP-API-WENSEN), niet met een API-sleutel in de app. Zie `TYPEPLAATJE-PLAN.md`.

Borging 13 aug: git bundle + broncode-zip + dart_defines in
`OneDrive/Backups/photo_organizer_app/` (gedateerd), LEESMIJ bijgewerkt.

## Eerder

- **2.4.3+15** — Volumeknop als camerasluiter via de officiële Apple-API
  `AVCaptureEventInteraction` (iOS 17.2+), met de oude volume-observatie als
  terugval.
- **2.4.2+14** — Zelfherstel eenheidsnaam als de site de BAG-pandcode als naam
  gebruikte (later aan websitekant opgelost: `pand` ≠ naam, veld `bag_pand_id`).
- **2.4.x** — Adresvelden los meesturen bij intake, BAG via
  `/adressenuitgebreid`, GPS-adres via PDOK Locatieserver, BAG-sleutel uit de
  broncode.
- **2.3.0+11 (TestFlight)** — Energielabel klikbaar met detail-sheet;
  project verhuisd naar interne SSD.

_Voor de volledige geschiedenis: `git log` en de git bundle in de backupmap._
