# Mobilità e Core

App iOS per allenarsi con metodo: **mobilità, stabilità, core, prevenzione, tonificazione, recupero e stretching**, con schede già pronte, schede personali, esercizi tuoi e un player guidato a timer.

Nata per chi vuole un lavoro fatto bene sul movimento — non massa — con attenzione a stabilità, core, prevenzione degli infortuni e recupero, più pacchetti mirati per corsa, calcio, tennis, nuoto e sci.

---

## Funzioni

**Allenamento**
- Player a schermo intero con countdown prima di ogni esercizio, intervalli lavoro/riposo, serie, ripetizioni o durata, pausa, salto, beep e vibrazione nei secondi finali.
- Schermo sempre acceso durante la sessione.
- GIF di esecuzione per ogni esercizio, mostrata nel player con il timer (la GIF si allega dall'app).
- Riepilogo finale e salvataggio della sessione in storico.
- Allenamento libero: scegli gli esercizi al volo, imposta serie e recuperi, parti subito — senza creare una scheda.

**Contenuti**
- Libreria di 114 esercizi in italiano con distretto, categoria, obiettivi, istruzioni, icona e parametri predefiniti.
- 7 schede predefinite, una per obiettivo: mobilità, stabilità, core, recupero infortuni, prevenzione, tonificazione, cut.
- 5 pacchetti per sport (corsa, calcio, tennis, nuoto, sci) con riscaldamento, lavoro, defaticamento e stretching sui distretti sollecitati.
- Esercizi personali: creazione, modifica, eliminazione, icona e GIF.
- Schede personalizzate: editor completo con fasi, riordino dei blocchi, serie/ripetizioni/durata, recuperi, attrezzi e carichi.

**Storico e progressi**
- Storico per giorno con dettaglio di ogni sessione: esercizi, serie, ripetizioni, secondi lavorati, attrezzi e carichi.
- Calendario mensile dei giorni allenati con totali del mese.
- Record personali per esercizio: meglio, serie completate, tempo totale, ultima esecuzione.
- Statistiche con grafici settimanali e mensili di minuti, serie e ripetizioni, tempo per distretto, ripartizione per obiettivo e confronto tra settimane.
- Esportazione delle sessioni in un file di testo condivisibile.

**Altro**
- Sincronizzazione con il database privato di iCloud (SwiftData + CloudKit) con indicatore di stato nelle impostazioni.
- Esporta e importa una scheda come file leggibile, con anteprima e riepilogo degli esercizi mancanti prima di confermare.
- Promemoria settimanali come notifiche locali (giorni e orario).
- Interfaccia in italiano, nessun account, nessuna dipendenza esterna.

---

## Requisiti

- Xcode 26 o successivo (SDK iOS 26).
- iPhone o iPad con iOS 26.
- Nessuna libreria di terze parti: solo SwiftUI, SwiftData, CloudKit, Swift Charts, PhotosUI, UserNotifications.

## Avviare il progetto

1. Apri `Mobilità e Core.xcodeproj` in Xcode.
2. Scegli un simulatore iPhone e premi Run.
3. Al primo avvio l'app importa la libreria degli esercizi e crea le schede predefinite.

---

## Struttura

| Cartella | Contenuto |
| --- | --- |
| `Models/` | Modelli SwiftData (`Exercise`, `Workout`, `WorkoutSession`), `BlockPlan`, enumerazioni di dominio (distretti, categorie, obiettivi, fasi, sport, attrezzi). |
| `Data/` | Import della libreria `ExerciseLibrary.json`, schede predefinite e per sport, trasferimento delle schede, statistiche, promemoria, configurazione CloudKit. |
| `Engine/` | Macchina a stati del player (`WorkoutPlayer`, `PlanBuilder`) e feedback (suoni di sistema e vibrazioni). |
| `Views/` | Tutte le schermate: Schede, dettaglio scheda, editor, player, libreria, esercizi, storico, calendario, record, statistiche, impostazioni, promemoria, importazione. |
| `Resources/` | Libreria degli esercizi in JSON. |
| `Utils/` | `ApiKeyManager` del template (non usato per chiavi esterne). |

### Formato del file di scheda

L'esportazione produce un JSON leggibile (cartella temporanea, poi condiviso con il foglio di condivisione di iOS). Le chiavi sono in italiano:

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

Un esempio completo è in [`Docs/Esempio-scheda.json`](Docs/Esempio-scheda.json): si importa da **Schede → + → Importa scheda**.

All'importazione gli esercizi non più presenti in libreria vengono saltati: l'anteprima elenca i nomi mancanti e quanti esercizi verranno importati prima di confermare. Le fasi, i parametri, gli attrezzi, i carichi e le note vengono conservati; nome e icona degli esercizi vengono ripresi dalla libreria.

---

## Dati, privacy e iCloud

- I dati stanno sul dispositivo e, se iCloud è attivo, nel **database privato** dell'utente: nessun server dell'app.
- Nessun account, nessun tracciamento, nessuna pubblicità.
- Le GIF allegate restano nell'archivio dell'app e viaggiano con la sincronizzazione.
- Le notifiche sono locali: nessun server, si spengono dall'interruttore o dalle impostazioni di iOS.

Per installare su un dispositivo reale serve abilitare iCloud per l'App ID:

1. Su [developer.apple.com](https://developer.apple.com/account/resources/identifiers) abilita **iCloud → CloudKit** per l'identificativo dell'app.
2. Fra i contenitori deve esserci `iCloud.com.organizationName.Mobilit--e-Core` (lo stesso dichiarato negli entitlement).
3. Firma con il tuo team in Xcode e installa: lo stato della sincronizzazione compare in **Impostazioni → iCloud**.

Nel simulatore la sincronizzazione non è verificabile: serve un dispositivo con iCloud attivo, eventualmente due per controllare lo scambio dei dati.

---

## Verifica manuale consigliata

- Al primo avvio: 114 esercizi nella Libreria e 12 schede predefinite (7 per obiettivo + 5 pacchetti sport).
- Avvia una scheda: countdown, serie, recuperi, pausa, salto, riepilogo e voce nello Storico.
- Aggiungi una GIF a un esercizio e controlla che compaia nel player.
- Crea un esercizio personale e una scheda personalizzata, poi duplicala.
- Allenamento libero: scegli tre esercizi, modifica le serie, avvia e verifica la sessione salvata.
- Esporta una scheda, importala su un altro dispositivo o dopo aver cancellato la copia locale: l'anteprima deve elencare gli esercizi e segnalare gli eventuali mancanti.
- Storico: calendario del mese, dettaglio sessione, record e statistiche.
- Promemoria: attiva, scegli un orario a due minuti e metti l'app in background.

---

## Note

- Gli esercizi, le schede e i pacchetti sport sono scritti a mano: conviene rileggerli e adattarli al proprio programma.
- L'app non include GIF dimostrative: ogni esercizio mostra «Nessuna GIF» finché non ne alleghi una.
- Il contenuto delle schede è a scopo informativo; in caso di infortunio o dolore senti un professionista.
