<h1 align="center">Mobilità e Core</h1>

<p align="center">
  <strong>Il tuo allenamento. I tuoi dati. Il tuo telefono.</strong><br>
  <sub>Mobilità, stabilità, core, prevenzione e recupero. Offline, on‑device, senza account.</sub>
</p>

<p align="center">
  <img alt="Piattaforme" src="https://img.shields.io/badge/piattaforme-iPhone%20%C2%B7%20iPad-0f766e?style=flat-square">
  <img alt="iOS" src="https://img.shields.io/badge/iOS-17%2B-111827?style=flat-square">
  <img alt="Nessun account" src="https://img.shields.io/badge/account-nessuno-0f766e?style=flat-square">
  <img alt="Solo sul telefono" src="https://img.shields.io/badge/dati-solo%20sul%20telefono-0f766e?style=flat-square">
  <img alt="Licenza" src="https://img.shields.io/badge/licenza-tutti%20i%20diritti%20riservati-b91c1c?style=flat-square">
  <img alt="Ultima release" src="https://img.shields.io/github/v/release/quadrellif90-collab/mobilita-e-core?style=flat-square&label=build">
  <img alt="Workflow IPA" src="https://img.shields.io/github/actions/workflow/status/quadrellif90-collab/mobilita-e-core/ipa.yml?style=flat-square&label=IPA">
</p>

<p align="center">
  <a href="https://github.com/quadrellif90-collab/mobilita-e-core/releases/latest">⬇ Scarica</a> ·
  <a href="Docs/Installazione.md">📲 Installazione</a> ·
  <a href="CHANGELOG.md">Note di ogni build</a> ·
  <a href="Docs/Confronto-app.md">Confronto con le altre app</a> ·
  <a href="#funzioni">Funzioni</a> ·
  <a href="#struttura">Struttura</a> ·
  <a href="#dati-privacy-e-icloud">Privacy</a> ·
  <a href="LICENSE">Licenza</a>
</p>

---

## Scarica

| Piattaforma | File | Note |
| --- | --- | --- |
| **iPhone · iPad** | [`MobilitaECore.ipa`](https://github.com/quadrellif90-collab/mobilita-e-core/releases/latest) | IPA **senza firma**: lo firmi tu con l'Apple ID |
| **Mac · Simulatore** | progetto Xcode | `Mobilità e Core.xcodeproj`, richiede Xcode 26 |

**Primo avvio.** Apri l'`.ipa` in **SideStore**, **AltStore** o **Sideloadly**, firmalo con il tuo Apple ID e conferma: si installa sopra la versione che hai già, quindi schede, storico, misure e foto restano dove sono.

> **Non è sull'App Store e non c'è un server.** L'IPA arriva dalle release di questo repository: aggiornare significa installare il file nuovo sopra quello vecchio, non scaricare da un negozio.

Vuoi compilarlo da te? Apri `Mobilità e Core.xcodeproj` in Xcode, scegli un simulatore iPhone e premi Run. Al primo avvio l'app importa la libreria degli esercizi e crea le schede predefinite.

---

## Funzioni

| Schermata | Cosa fa |
| --- | --- |
| **Primo avvio** | Cinque passi con obiettivo, esperienza, giorni e minuti, attrezzi, distretti da proteggere e Apple Salute; compone la prima settimana |
| **Schede** | Schede predefinite e personali, pacchetti per sport, preferite, ricerca, settimana di scarico, programma settimanale, genera la settimana o il piano di quattro, routine di oggi, avviso di recupero |
| **Dettaglio scheda** | Blocchi con fasi, serie, recuperi, attrezzi e carichi, riscaldamento prima, duplica, esporta, avvia; se la scheda lavora la zona indicata dal fisioterapista parte già adattata; calcola dischi e massimo stimato |
| **Profilo** | Età, altezza e peso, esperienza, giorni e minuti, obiettivo e distretti da proteggere; la zona si sceglie sulla figura, fino ai piccoli muscoli; da qui arrivano generatore, consigli e il ritorno al carico in tre tappe |
| **Libreria** | 114 esercizi con distretto, categoria, obiettivi e istruzioni, filtri, preferiti, «I miei attrezzi», esercizi tuoi, GIF, video |
| **Dettaglio esercizio** | Tecnica, errori comuni, respiro, più facile e più difficile, dimostrazione online, progressi, la prossima volta con il carico in kg e i dischi, confronto con la dimostrazione, confronto |
| **Player** | Countdown, intervalli lavoro/riposo, serie e ripetizioni, pausa, salto, beep, voce che guida, Live Activity con i comandi, ripresa della sessione |
| **Storico** | Sessioni per giorno, dettaglio con il massimo stimato, calendario, record con il massimo stimato, confronti, ripeti, esporta |
| **Statistiche** | Grafici, distretti, obiettivi, attrezzi, report del mese, confronto mesi, il tuo anno, la costanza, la mappa del corpo, il riepilogo della settimana |
| **Impostazioni** | Player, profilo personale, primo avvio, promemoria, attrezzi che hai, dimostrazioni degli esercizi, backup, iCloud, integrazioni, aggiornamenti |

### Allenamento

- Player a schermo intero con countdown prima di ogni esercizio, intervalli lavoro/riposo, serie, ripetizioni o durata, pausa, salto, beep e vibrazione nei secondi finali.
- Voce che guida: dalle impostazioni un interruttore fa dire alla voce di sistema in italiano l'esercizio, la serie, il target e il recupero («Serie 2 di 3, 12 ripetizioni»), con la musica che si abbassa invece di fermarsi.
- Schermo sempre acceso durante la sessione.
- Sessione ripresa: se l'app si chiude a metà, il player ha già salvato il punto di ripresa a ogni passo e in Schede compare «Sessione interrotta» con «Riprendi», che riparte in pausa dallo stesso esercizio con serie e tempo già fatti.
- Sessione in corso fuori dall'app: la schermata di blocco e la Dynamic Island mostrano fase, esercizio, serie e il tempo che scorre, con «In pausa» quando il player è fermo e tre pulsanti — Pausa/Riprendi, Salta il passo e +15 s di recupero.
- Allenamento libero: scegli gli esercizi al volo, imposta serie e recuperi, parti subito — senza creare una scheda.
- Timer a intervalli: lavoro, recupero e giri senza esercizi, con lo stesso player e la sessione «Timer intervalli» nello storico.
- Respiro guidato: schemi 4-4-4-4, 4-7-8 e 6-6 con cerchio che si allarga e si stringe e vibrazione a ogni cambio di fase.
- Programma settimanale: una scheda per ogni giorno, con riposo possibile; la scheda di oggi compare in cima a Schede con «Inizia».
- Come stai oggi: prima della prima seduta di ogni giorno l'app chiede come stai, il fastidio con la zona, se è cambiato qualcosa, se serve una revisione del fisioterapista; le risposte tolgono una o due serie a ogni esercizio oppure cambiano la scheda in una seduta di recupero, e la card in Schede le riporta con «Cambia come stai». Le domande arrivano anche dal widget «Avvia», da Siri e da «Ripeti sessione» nello Storico.
- La zona sul corpo: nel Profilo, nei passi del primo avvio, nelle indicazioni del fisioterapista e in «come stai oggi» la zona si sceglie sulla figura, davanti e dietro, con i piccoli muscoli, anche quelli nascosti sotto gli altri (sovraspinato, ileopsoas, trasverso, soleo…): ognuno tiene scelta la sua zona, che è quella che conta per schede, generatore e protezione.
- Calcolatore dei dischi: nel dettaglio di una scheda, sotto il peso, «Calcola i dischi» dice quanti chili per lato servono per arrivare al peso, con il bilanciere scelto e i dischi che hai (se il peso non si raggiunge lo dice); «Usa questo peso» lo scrive nella scheda, e lo stesso foglio stima il massimo per una ripetizione (Epley, con le ripetizioni in riserva) e le percentuali da 100% a 60% con le ripetizioni che ci stanno. Nel dettaglio dell'esercizio «La prossima volta» aggiunge il carico in kg con i dischi per lato, dalla stima e dalle ripetizioni del consiglio.
- La settimana in un colpo d'occhio: i sette giorni in fila con scheda, minuti e totale della settimana; toccando un giorno si apre la scheda o si cambia l'assegnazione.
- Genera la settimana: in Schede, dal «+», si scelgono obiettivo, giorni e minuti; l'app compone i giorni con esercizi diversi, due o tre serie e i recuperi della libreria, usando solo gli attrezzi che hai. Parte dai valori del profilo — un esercizio e una serie in meno per il principiante, in più per l'avanzato — e salta gli esercizi che caricano i distretti da proteggere, tranne la mobilità dolce. Se il fisioterapista non ha ancora indicato niente, prima di comporre si aprono da sole le sue domande.
- Routine di oggi: nei giorni senza scheda (nessuna settimana salvata o giorno di riposo) in Schede compare una seduta di 5, 10 o 15 minuti costruita su diario del dolore, zone deboli della valutazione e distretti da proteggere, con «Cambiala» che propone un'altra combinazione.
- Piano di quattro settimane: dal generatore si sceglie «Quattro settimane»; il volume sale nelle prime tre e la quarta è di scarico, «Salva il piano» mette tutte le schede nelle tue e la card in Schede fa passare alla settimana dopo, che diventa programma, widget e promemoria.
- Settimana più leggera: in «La settimana», «Alleggerisci i giorni che restano» copia le schede da oggi in avanti con una serie in meno e «leggera» nel titolo, senza toccare le originali.
- Applica alla settimana: dal dettaglio dell'esercizio, il consiglio di «La prossima volta» si scrive nelle schede della settimana con un tocco: serie, ripetizioni o secondi e recupero.
- Widget della scheda di oggi: dalla schermata Home nelle misure piccola e media, e dalla schermata di blocco in linea, in cerchio e in riquadro. C'è anche **«Recupero di oggi»**, con il punteggio e il consiglio della giornata.
- Avvio rapido: dalla schermata di blocco e da Siri o dai comandi rapidi si apre il player sulla scheda del giorno.
- Ripeti una sessione: stessi esercizi, parametri, attrezzi e recuperi, senza salvare nessuna scheda.
- Riscaldamento prima della scheda: due esercizi di mobilità sui distretti della scheda, eseguiti nel player e non aggiunti alla scheda.
- Settimana di scarico: ogni quarta settimana, «Inizia leggero» riduce una serie per esercizio, e nel player «Scarico · N serie in meno» resta in cima.

### Contenuti

- Libreria di 114 esercizi in italiano con distretto, categoria, obiettivi, istruzioni, icona e parametri predefiniti.
- 7 schede predefinite, una per obiettivo: mobilità, stabilità, core, recupero infortuni, prevenzione, tonificazione, cut.
- 8 pacchetti per sport (corsa, calcio, tennis, nuoto, sci, ciclismo, snowboard, canottaggio) con riscaldamento, lavoro, defaticamento e stretching; ogni sport che non ha ancora il suo pacchetto lo riceve al primo avvio dopo un aggiornamento.
- Tecnica per ogni esercizio: passi numerati, errori comuni, respiro, più facile e più difficile, scritti a mano per **tutti e 114** e modificabili dall'editor.
- Dimostrazione online: se un esercizio non ha GIF né video, il dettaglio cerca la dimostrazione prima nel catalogo libero **italiano** di **wger.de** (CC BY-SA 4, con autore e fonte), poi in quello inglese e infine su YouTube: niente da caricare. La ricerca va pagina per pagina e si ferma alla prima che trova.
- Impostazioni: la sezione **Libreria** mostra quanti esercizi e quante schede ci sono, con **«Ricarica la libreria»** che li ricarica e dice l'esito (o il problema, se i file della libreria non si leggono).
- Esercizi personali: creazione, modifica, eliminazione, icona e GIF.
- Esercizi preferiti e schede preferite: stella nella libreria e in Schede, sezione in cima e filtro dedicato.
- I miei attrezzi: corpo libero, elastici e manubri, con il filtro in Libreria e le voci da evitare segnate nel dettaglio.
- Link di YouTube: in un esercizio incolla «https://youtu.be/dQw4w9WgXcQ»: il video deve comparire nel dettaglio; incolla un testo di dodici caratteri o un link con pezzi in più: non deve comparire nessun video.
- Ricerca in Libreria e in Schede, per nome, istruzioni e titolo, con il messaggio quando non c'è nessun risultato.
- Schede personalizzate: editor completo con fasi, riordino, serie, recuperi, attrezzi e carichi.
- Modalità circuito: 2–6 giri con recupero tra i giri, e nel player «Giro 2 di 3».
- Esporta e importa una scheda come file leggibile, con anteprima e riepilogo degli esercizi mancanti.

### Storico e progressi

- Storico per giorno con dettaglio di ogni sessione: esercizi, serie, ripetizioni, secondi, attrezzi e carichi.
- Note e sensazioni a fine sessione: nota facoltativa, sforzo da 1 a 10 e distretto più sollecitato.
- Sforzo per esercizio: nel dettaglio di una sessione ogni esercizio ha il suo sforzo da 1 a 10, che «La prossima volta» usa al posto di quello della sessione.
- Condividi la sessione: dal suo dettaglio, un'immagine con titolo, data, minuti, serie, esercizi e distretto più sollecitato; se l'immagine non si salva, si condivide il riepilogo come testo.
- Esportazione: da Statistiche, un file di testo con tutte le sessioni oppure un **CSV** (una riga per esercizio, con attrezzi, peso e sforzi) per i fogli di calcolo.
- Diario del dolore: fastidio da 0 a 10 per distretto, medie, grafico delle ultime quattro settimane e avviso medico.
- Avviso di recupero: quando il fastidio delle ultime tre sessioni è alto, in cima a Schede compare «Oggi meglio recuperare».
- Valutazione del movimento: cinque prove con punteggio, barra di ogni zona, piano per quattro settimane, il confronto con la volta prima e il ri-test ogni quattro settimane.
- Foto dei progressi e misure del corpo, con confronto tra due mesi e variazione rispetto al mese prima.
- Calendario mensile dei giorni allenati, record personali per esercizio, progressi per esercizio e la prossima volta.
- Confronti: due esercizi, due mesi, due sessioni, con «Condividi» che esporta come testo.
- Statistiche con grafici settimanali e mensili, tempo per distretto, per obiettivo e per attrezzo.
- La costanza: giorni di fila, record e dodici mesi in quadratini, con «Condividi come immagine».
- Il tuo anno, obiettivi settimanali, sfida settimanale calcolata sulle ultime quattro settimane e i traguardi di lungo periodo.
- Report del mese in PDF impaginato, pronto da mandare o stampare.

### Altro

- Integrazioni: **Apple Salute** in lettura (battito a riposo, variabilità, sonno, allenamenti e peso) e in scrittura (ogni sessione entra in Salute come allenamento, il respiro guidato come minuti di consapevolezza), e **Intervals.icu** con la chiave API personale.
- Primo avvio: cinque passi (obiettivo, esperienza, giorni e minuti, attrezzi, distretti da proteggere, Apple Salute) che salvano il profilo e compongono la prima settimana; «Salta» lascia i valori di partenza e «Rivedi il primo avvio», in Impostazioni → Persona, riapre i passi senza toccare la settimana.
- Aggiornamento: aprendo Impostazioni (o con «Controlla aggiornamenti», al massimo una volta al giorno) l'app legge l'ultima release dal repository pubblico e, se è più nuova, la segnala in fondo a Schede e in Impostazioni → Informazioni con il link per scaricare l'IPA.
- Azioni rapide: tenendo premuta l'icona si aprono **Scheda di oggi**, **Allenamento libero**, **Timer intervalli** e **Respiro guidato**, anche ad app chiusa; Impostazioni → Documentazione raccoglie note delle build, installazione, repository e segnalazione di un problema.
- Elimina tutti i dati: in Impostazioni → Dati, con conferma, cancella schede, storico, misure e foto da questo telefono e da iCloud, azzera programma, profilo, indicazioni del fisioterapista e come stai oggi, e ricrea libreria e schede predefinite.
- Profilo personale: età, altezza e peso, esperienza, giorni e minuti, obiettivo e distretti da proteggere per infortuni o fastidi; da lì arrivano generatore e consigli — punteggio di recupero, giorni fatti negli ultimi sette, prossima seduta e avviso del diario del dolore — con i dati di Apple Salute solo se l'interruttore è acceso.
- La chiave di Intervals resta nel portachiavi dell'iPhone, mai nei sorgenti né nel backup.
- Sincronizzazione con il database privato di iCloud (SwiftData + CloudKit), con indicatore di stato nelle impostazioni.
- Backup completo su file: esercizi con GIF e video, schede personalizzate e storico, con ripristino che aggiunge o sostituisce e salta i doppioni.
- Promemoria settimanali e dei giorni di allenamento come notifiche locali (giorni e orario).
- Interfaccia in italiano, nessun account, nessuna dipendenza esterna.
- Accessibilità: i numeri dei record seguono la dimensione del testo di sistema e i grafici dei giorni (settimana e dodici mesi) hanno una descrizione per VoiceOver.
- Indicazioni del fisioterapista: nel Profilo la zona che fa male, il fastidio, i movimenti da fare e quelli da evitare (trazione, spinta, allungamento, rotazione, stabilizzazione, respiro); guidano generatore, piano di quattro settimane, routine e prossima seduta, il generatore le chiede da solo se non ci sono ancora, la scheda che le tocca si avvia adattata, e in Libreria c'è il filtro per movimento.

---

## Struttura

```
Mobilità e Core/
├── Models/          Exercise, Workout, WorkoutSession, BlockPlan, BodyMeasurement,
│                    ProgressPhoto e le enumerazioni (distretti, categorie, obiettivi,
│                    fasi, sport, attrezzi, modalità)
├── Data/            libreria, schede predefinite e per sport, trasferimento delle
│                    schede, statistiche, promemoria, integrazioni, profilo, piano
│                    di quattro settimane, routine di oggi, traguardi, aggiornamenti,
│                    backup, iCloud
├── Engine/          player (WorkoutPlayer, PlanBuilder), punto di ripresa della
│                    sessione, feedback e voce che guida
├── Views/           tutte le schermate
├── Resources/       ExerciseLibrary.json e la tecnica scritta a mano (4 file)
├── Intents/         «Avvia la scheda di oggi» per Siri e i comandi rapidi
└── Utils/           ApiKeyManager: chiavi nel portachiavi del telefono
Scheda di oggi/      il widget (Home, schermata di blocco, Live Activity)
```

| Cartella | Contenuto |
| --- | --- |
| `Models/` | Modelli SwiftData e enumerazioni di dominio. |
| `Data/` | Import, schede predefinite e per sport, trasferimento, statistiche, promemoria, integrazioni, profilo, piano di quattro settimane, routine di oggi, traguardi, aggiornamenti, schema e migrazione, configurazione CloudKit. |
| `Engine/` | Macchina a stati del player, punto di ripresa della sessione, feedback, voce che guida. |
| `Views/` | Schede, dettaglio scheda, editor, player, libreria, esercizi, storico, calendario, record, statistiche, impostazioni, promemoria, importazione. |
| `Resources/` | Libreria degli esercizi in JSON e la tecnica scritta a mano di tutti e 114. |
| `Intents/` | Comandi rapidi per Siri: apri il player sulla scheda di oggi. |
| `Utils/` | `ApiKeyManager`: le chiavi delle integrazioni nel portachiavi, mai nei sorgenti. |

### Formato del file di scheda

L'esportazione produce un JSON leggibile (cartella temporanea, poi condiviso con il foglio di condivisione di iOS). Le chiavi sono in italiano e un esempio completo è in [`Docs/Esempio-scheda.json`](Docs/Esempio-scheda.json):

```json
{
  "formato": "mobilita-e-core.scheda",
  "versione": 1,
  "app": "Mobilità e Core",
  "esportataIl": "2026-11-18T18:30:00Z",
  "scheda": {
    "titolo": "Core in dieci minuti",
    "descrizione": "Core e stabilità, senza attrezzi.",
    "focus": "Core e bacino",
    "obiettivo": "core",
    "sport": null,
    "esercizi": [
      {
        "idEsercizio": "core-dead-bug",
        "nome": "Dead bug",
        "icona": "figure.cooldown",
        "fase": "lavoro",
        "distretto": "core",
        "modalita": "reps",
        "serie": 3,
        "ripetizioni": 12,
        "secondi": 0,
        "recupero": 25,
        "attrezzo": "corpoLibero",
        "pesoKg": 0,
        "note": ""
      }
    ]
  }
}
```

Si importa da **Schede → + → Importa scheda**. Gli esercizi non più presenti in libreria vengono saltati: l'anteprima elenca i nomi mancanti prima di confermare.

---

## Dati, privacy e iCloud

- I dati stanno sul dispositivo e, se iCloud è attivo, nel **database privato** dell'utente: nessun server dell'app.
- In Apple Salute le sessioni si scrivono come allenamento e il respiro guidato come minuti di consapevolezza, solo se dai il permesso; l'app legge battito a riposo, variabilità, sonno, allenamenti e peso, e nient'altro.
- Il profilo (età, altezza, peso e infortuni) sta nelle preferenze del telefono e non passa da nessun server: generatore e consigli lo leggono senza uscire dal dispositivo.
- Sul simulatore il database resta locale: iCloud lì non c'è, e l'app non lo chiede (chiederlo la faceva fermare prima di partire).
- Se l'archivio non si apre, l'app parte con un database nuovo (`MobilitaECore2`) e quello delle versioni prima resta sul telefono intatto; il recupero dei dati vecchi arriva da Impostazioni → Archivio (vedi [Installazione](Docs/Installazione.md)).
- Le dimostrazioni online sono un catalogo pubblico di wger.de (CC BY-SA 4): l'immagine e il video arrivano da internet e la cache del catalogo resta sul telefono, fuori dal backup.
- Nessun account, nessun tracciamento, nessuna pubblicità. Le GIF restano nell'archivio dell'app e viaggiano con la sincronizzazione.
- Le notifiche sono locali: nessun server, si spengono dall'interruttore o dalle impostazioni di iOS.

Per installare su un dispositivo reale serve abilitare iCloud per l'App ID:

1. Su [developer.apple.com](https://developer.apple.com/account/resources/identifiers) abilita **iCloud → CloudKit** per l'identificativo dell'app.
2. Fra i contenitori deve esserci lo stesso dichiarato negli entitlement.
3. Firma con il tuo team in Xcode e installa: lo stato della sincronizzazione compare in **Impostazioni → iCloud**.

---

## Sviluppo

**Requisiti**: Xcode 16 o successivo, iPhone o iPad con iOS 17 o successivo, nessuna libreria di terze parti (SwiftUI, SwiftData, CloudKit, Swift Charts, PhotosUI, UserNotifications, WidgetKit, ActivityKit, HealthKit, App Intents).

**Build dell'IPA**: il workflow [`.github/workflows/ipa.yml`](.github/workflows/ipa.yml) compila per iPhone senza firma, crea `MobilitaECore.ipa`, lo allega alla release `ipa-build-…` con le note del file [`CHANGELOG.md`](CHANGELOG.md) e lo lascia anche come artefatto. Parte **da solo a ogni push** su `main`, tranne quando il commit tocca solo la documentazione, o a mano da **Actions → IPA → Run workflow**, dove si sceglie il runner macOS (`macos-15`, `macos-26`, `macos-15-intel`) e si possono saltare i test. Una sola run per volta: un push nuovo annulla quella rimasta in coda, così le richieste non si accumulano sui pochi runner macOS. I runner standard macOS di un repository pubblico sono gratuiti e illimitati, quindi le build non consumano la quota di 2.000 minuti al mese (quella vale per i repository privati).

**Test**: dopo la release, lo stesso job esegue i test dell'app (`xcodebuild test` con `-only-testing` e variante `SIDELOAD`) sul simulatore, con lo schema condiviso in `xcshareddata/xcschemes/Mobilità e Core.xcscheme` (uno schema generato non avrebbe l'azione di test). La suite copre profilo, generatore, piano di quattro settimane, consigli di recupero, routine di oggi, ripresa della sessione, sforzo per esercizio, settimana alleggerita, traguardi, movimenti e fisioterapista, piccoli muscoli, come stai oggi, calcolatore dischi, riepilogo della settimana, ritorno al carico, link di YouTube, CSV e cache dei modelli. Se un test fallisce la build è già pubblicata, ma il rosso resta visibile su GitHub. I test dell'interfaccia non girano in CI: chiedono un'app firmata e si fermano prima di partire. Da Xcode: Product → Test.

---

## Documentazione

- [Installazione](Docs/Installazione.md): l'IPA dalle release, SideStore, AltStore e Sideloadly, e cosa cambia con un Apple ID gratuito.
- [Distribuzione](Docs/Distribuzione.md): cosa c'è già, cosa serve per l'App Store o il sideload, le licenze e i servizi esterni gratuiti.
- [Note di ogni build](CHANGELOG.md): cosa è cambiato in ogni versione pubblicata.
- [Licenza](LICENSE) e [regole su dati e segnalazioni](SECURITY.md).
- [Esempio di scheda](Docs/Esempio-scheda.json): il file da importare in Schede.
- [Confronto con le app del settore](Docs/Confronto-app.md): cosa hanno le altre nove app, cosa c'è qui e cosa resta da fare, con le idee per andare oltre.

---

## Verifica manuale consigliata

- Al primo avvio: 114 esercizi nella Libreria e 15 schede predefinite (7 per obiettivo + 8 pacchetti sport).
- Primo avvio su un telefono senza dati: i cinque passi devono finire con i giorni scelti in Schede e con la scheda di oggi nel widget; «Rivedi il primo avvio» in Impostazioni deve salvare il profilo senza cambiare la settimana.
- Routine di oggi: in un giorno senza scheda la card deve comparire con 5, 10 e 15 minuti, «Cambiala» deve cambiare gli esercizi e «Inizia» deve aprire il player.
- Ripresa: avvia una scheda, fai due passi, chiudi l'app dal multitasking e riaprila: in Schede deve comparire «Sessione interrotta» con il tempo fatto, e «Riprendi» deve ripartire in pausa dallo stesso esercizio.
- Piano: genera «Quattro settimane» e salvalo; in Schede deve comparire «Settimana 1 di 4» e «Passa alla settimana 2» deve cambiare la scheda di oggi, il widget e il numero nella card.
- Aggiornamenti: in Impostazioni → Informazioni «Controlla aggiornamenti» deve mostrare la build pubblicata su GitHub con la data del controllo; con una build vecchia installata deve comparire anche la card in Schede.
- Azioni rapide: tieni premuta l'icona e scegli «Timer intervalli»: deve aprirsi il timer; ripeti con «Scheda di oggi» dopo aver chiuso l'app.
- Alleggerisci: assegna due giorni nella settimana in corso e premi «Alleggerisci i giorni che restano»: le schede diventate «leggera» devono avere una serie in meno, e il widget deve passare a quelle.
- Dati: in un'installazione di prova usa «Elimina tutti i dati»: Schede e Storico devono tornare con la libreria ricreata e nessuna sessione; il respiro di due minuti deve comparire in Salute come minuti di consapevolezza.
- Applica alla settimana: con una scheda in programma e almeno una sessione fatta, apri l'esercizio e premi «Applica alla settimana»: nel dettaglio della scheda serie e recupero devono cambiare.
- Sforzo per esercizio: in una sessione assegna 8 a un esercizio e riapri il suo dettaglio: il consiglio di «La prossima volta» deve usare quello sforzo.
- Condivisione: apri una sessione dallo Storico, tocca l'icona di condivisione e controlla l'immagine nell'anteprima.
- Widget piccolo: aggiungi «Scheda di oggi» in misura piccola; deve mostrare scheda, minuti e «Avvia», e il tocco deve aprire il player.
- Widget recupero: aggiungi «Recupero di oggi»; deve mostrare punteggio e consiglio e cambiare colore sotto 45.
- CSV: da Statistiche → «Esporta CSV» deve comparire il foglio di condivisione con un file `.csv` che inizia con `Data;Scheda;…`.
- Traguardi: in «Il tuo anno» (da Statistiche) la card deve mostrare i dieci obiettivi e sbloccare «La prima volta» dopo la prima sessione.
- Peso: con il peso registrato in Salute, apri Profilo e usa «Usa il peso di Salute»: il campo Peso deve aggiornarsi.
- Fisioterapista: nel Profilo metti «Ginocchia», «trazione da fare» e «spinta da evitare», poi genera la settimana: gli esercizi di sola spinta devono restare fuori e quelli di trazione devono venire per primi; in Libreria il filtro «Trazione» deve dare i rematori. Con le indicazioni ancora vuote il generatore deve aprire da solo le domande prima di comporre, e una scheda che lavora la zona deve avere «Adatta all'infortunio» acceso e avviarsi senza quegli esercizi.
- Comandi nella Live Activity: avvia una scheda, blocca lo schermo e premi «Pausa»: il tempo nel player deve fermarsi; «+15 s» deve allungare il recupero e «Salta il passo» deve passare al successivo.
- Profilo: metti «Ginocchia» fra i distretti da proteggere e genera la settimana: gli esercizi su quel distretto non devono comparire (tranne la mobilità), e i giorni devono partire dai valori del profilo.
- Calcolo dischi: apri una scheda, tocca un esercizio con i pesi e «Calcola i dischi»: con il bilanciere olimpico e 100 kg deve dire «25 + 15 kg» per lato e 100 kg in tutto; con 100 kg × 5 ripetizioni il massimo stimato deve dire 116,5 kg e il 60% 69,9 kg; nei record la stima deve comparire sotto il peso più alto, e nel dettaglio di una sessione sotto il peso migliore di ogni esercizio.
- Ritorno al carico: nelle indicazioni del fisioterapista «Ritorno al carico in tre tappe» parte dalla mobilità dolce, dal carico leggero o dal carico pieno secondo il fastidio, con la zona da proteggere fuori fino all'ultima tappa; «Inizia il ritorno» salva giorno e zona, e dice quando avanzare di una tappa o tornare indietro.
- Valutazione del movimento: apri «Valutazione», segna i cinque punteggi e aspetta quattro settimane: deve comparire la frase per rifare i test; «Ripeti i test» li deve svuotare, e sotto il punteggio il confronto con la volta prima.
- Confronto della tecnica: con un video tuo allegato, nel dettaglio dell'esercizio «Confronta con la dimostrazione» deve affiancare il tuo video e la dimostrazione e «Ricomincia entrambi» deve farli ripartire; senza dimostrazione deve comparire «Cerca la dimostrazione».
- Riepilogo della settimana: in Statistiche apri «La settimana»: deve mostrare sedute, minuti, i sette giorni e i distretti; «Condividi» deve dare un testo con minuti e distretti.
- Carico della prossima volta: con 100 kg × 5 in una sessione, apri l'esercizio che ha un carico: sotto il consiglio deve comparire «circa 81 kg» con i dischi per lato (bilanciere olimpico).
- Dimostrazioni: al primo avvio l'app cerca e salva da sola la dimostrazione di tutti gli esercizi che non ce l'hanno (prima in italiano, poi in inglese), e una volta salvate non serve internet; il giro si ripete una volta al mese, e in Impostazioni → Libreria «Scarica le dimostrazioni» lo rifà subito. Chi non ha una corrispondenza nel catalogo la cerca online o la aggiunge dall'editor.
- Zona sul corpo: in Profilo apri «Scegli sulla figura», passa a «Dietro» e tocca «Sovraspinato»: il riepilogo deve dire «Spalle», e con una scheda generata gli esercizi su quel distretto devono restare fuori.
- Come stai oggi: premi «Inizia» sulla scheda di oggi e rispondi «stanco» con fastidio 5: la seduta deve partire con una serie in meno, la card in Schede deve riportare le risposte e «Cambia come stai» deve riaprire le domande; con «malattia» la seduta deve diventare di recupero.
- Avvia una scheda: countdown, serie, recuperi, pausa, salto, riepilogo e voce nello Storico.
- Cerca la dimostrazione online di un esercizio e salvala: deve comparire nel player.
- Crea un esercizio personale e una scheda personalizzata, poi duplicala.
- Esporta una scheda e importala dopo aver cancellato la copia locale: l'anteprima deve elencare i mancanti.
- Storico: calendario del mese, dettaglio sessione, record e statistiche.
- Promemoria: attiva, scegli un orario a due minuti e metti l'app in background.

---

## Note

- Gli esercizi, le schede e i pacchetti sport sono scritti a mano: conviene rileggerli e adattarli al proprio programma.
- La tecnica dei 114 esercizi è una guida, non una consulenza: in caso di infortunio o dolore senti un professionista.
- Le dimostrazioni di wger.de hanno la licenza CC BY-SA 4: l'attribuzione (fonte e autore) compare nella card e nell'immagine salvata.

---

## Licenza

Il codice e i contenuti sono **tutti i diritti riservati**: pubblicati solo per consultazione, senza permesso di uso, copia, modifica o distribuzione. Il testo completo è in [`LICENSE`](LICENSE), le regole su dati e segnalazioni in [`SECURITY.md`](SECURITY.md).
