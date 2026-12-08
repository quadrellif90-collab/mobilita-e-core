# Mettere il progetto in distribuzione

Cosa c'è già, cosa serve per distribuire davvero, e cosa dipende da te.

## 1. Com'è adesso

| Cosa | Stato |
| --- | --- |
| Codice e build | Compila in Debug e Release, app e widget; test in CI a ogni push su `main` |
| IPA | Automatica a ogni push (runner macOS gratuiti perché il repository è pubblico), release `ipa-build-N` con le note |
| Firma | IPA **senza firma**: la mette SideStore, AltStore o Sideloadly con il tuo Apple ID |
| Privacy | `PrivacyInfo.xcprivacy` nell'app (nessun dato raccolto, nessun tracciamento), nessuna chiave nei sorgenti |
| Analisi statica | CodeQL su Swift una volta a settimana e a mano |
| Aggiornamenti | Dependabot mensile sulle azioni di GitHub |
| Licenza | **Tutti i diritti riservati**: il codice è pubblico per consultazione, non per l'uso da parte di altri |

## 2. Per installarla sul tuo iPhone (senza App Store)

1. Apri l'IPA in **SideStore**, **AltStore** o **Sideloadly** e firmala con il tuo Apple ID.
2. Con un Apple ID gratuito la firma dura 7 giorni: l'app va rifirmata (AltStore la rinnova da sola se lo apri).
3. La variante pubblicata non chiede iCloud, Salute né App Group: i dati restano sul telefono e il widget mostra il segnaposto. Per la variante completa serve un **Apple Developer Program** a pagamento.
4. Dettagli passo per passo in [Installazione](Installazione.md).

## 3. Per distribuirlo ad altri

| Strada | Cosa serve | Costo |
| --- | --- | --- |
| **TestFlight** | Apple Developer Program, un archivio firmato, la scheda dell'app | 99 $/anno |
| **App Store** | Come sopra, più la revisione di Apple e la scheda completa (screenshot, descrizione, privacy) | 99 $/anno |
| **Altri iPhone senza App Store** | IPA firmata per i loro dispositivi (registrazione UDID) oppure che ognuno la firmi col proprio Apple ID | gratis, ma scomodo |

**Licenza**: con «tutti i diritti riservati» nessuno può ridistribuire l'app. Se vuoi che altri possano usarla o modificarla, va cambiata la licenza (`LICENSE`) prima di pubblicare: per esempio una licenza Creative Commons per i contenuti e MIT o Apache 2.0 per il codice.

## 4. Cose da decidere prima di pubblicare

- **Nome e icona**: oggi «Mobilità e Core» e un'icona generata; per l'App Store serve un nome unico e un'icona definitiva (1024×1024, senza trasparenza).
- **Privacy policy**: l'app non raccoglie niente e non ha server, quindi basta una pagina che lo dica; Apple la chiede comunque per l'App Store.
- **Contenuti**: gli esercizi, le schede e la tecnica sono scritti a mano: vanno riletti da un professionista prima di distribuirli come guida.
- **Dimostrazioni**: arrivano dal catalogo libero di wger.de (CC BY-SA 4) con autore e fonte; la licenza richiede l'attribuzione, che l'app mostra.
- **Salute**: le descrizioni d'uso sono già nell'`Info.plist`; per l'App Store vanno riviste come testo per l'utente.
- **Lingua**: solo italiano. Per altri mercati serve la localizzazione.

## 5. Controlli da rifare a ogni release

1. `main` allineato, working tree pulito.
2. Build dell'app e del widget verdi, test verdi in CI.
3. Numero di build cresciuto (`CFBundleVersion` e `CURRENT_PROJECT_VERSION`).
4. Sezione `## Build N` in [`CHANGELOG.md`](../CHANGELOG.md) (le note della release vengono da lì).
5. Release `ipa-build-N` pubblicata con `MobilitaECore.ipa`.
6. Prova sul telefono: primo avvio, una sessione, il widget, la scheda di oggi.

## 6. Servizi esterni usati (tutti gratuiti)

| Servizio | A cosa serve | Costo |
| --- | --- | --- |
| GitHub Actions (macOS) | build dell'IPA e test | gratis sui repository pubblici |
| GitHub Releases | distribuzione dell'IPA | gratis |
| GitHub CodeQL | analisi di sicurezza del codice | gratis sui repository pubblici |
| Dependabot | aggiornamenti delle azioni | gratis |
| wger.de | catalogo libero delle dimostrazioni | gratis, con attribuzione CC BY-SA 4 |
| iCloud (CloudKit) | sincronizzazione dei dati dell'utente | con l'account iCloud dell'utente, non nostro |

Nessuno di questi richiede un server nostro, un database a pagamento o una chiave da custodire.
