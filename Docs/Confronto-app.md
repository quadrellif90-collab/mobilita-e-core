# Confronto con le app del settore — dicembre 2026

Confronto fatto su nove app, dalle loro pagine ufficiali e dalle schede App
Store (dicembre 2026): **diario allenamenti** (Hevy, Strong, Fitbod, Alpha
Progression) e **mobilità e prevenzione** (GOWOD, Pliability, The Ready State,
Stretch Mode ex Movement Vault, Bend). Sostituisce l'analisi preparata prima di
iniziare a costruire, ormai superata dal lavoro fatto.

---

## 1. Dove siamo avanti

Cose che nessuna delle nove ha tutte insieme, e che l'app ha già:

- **Nessun account e nessun server**: i dati stanno sul dispositivo e nel
  database privato di iCloud. Solo Hevy ha una parte social, con account e cloud
  proprio.
- **Report del mese in PDF** impaginato, con grafici e note.
- **Confronti** tra due mesi, due esercizi, due sessioni, più il riepilogo
  dell'anno.
- **Diario del dolore e come stai oggi** che cambiano la scheda proposta:
  serie in meno, seduta di recupero, zona protetta, revisione del fisioterapista.
  Il Ready State ha la Pain Map, nessuna delle altre ha il diario che guida il
  piano.
- **Settimana di scarico** automatica ogni quattro settimane: la cita solo
  Alpha Progression, dentro il generatore Pro.
- **Riscaldamento mirato** sui distretti della scheda.
- **Widget «scheda di oggi»** (Home, schermata di blocco, Live Activity), Siri
  e comandi rapidi, con i comandi del player nella Live Activity.
- **Apple Salute** in lettura e in scrittura: le sessioni entrano come
  allenamento, il respiro guidato come minuti di consapevolezza.
- **Valutazione del movimento** con punteggio per zona e piano di quattro
  settimane.
- **Tecnica, errori comuni e respiro per tutti i 114 esercizi**, scritti a mano
  e modificabili.
- **Generatore di settimana e di piano di quattro settimane** su misura, con i
  distretti da proteggere e i movimenti da fare o da evitare.
- **Guida vocale** nel player con la voce di sistema.
- **Dimostrazione online** dal catalogo libero (prima in italiano, poi in
  inglese), scaricata da sola per tutti gli esercizi e conservata sul telefono.
- **Mappa del corpo con 36 piccoli muscoli**, anche nascosti, per scegliere la
  zona e i muscoli precisi.
- **Calcolatore dischi, 1RM e percentuali**, con la stima nei record e nel
  dettaglio della sessione.
- **Funziona senza rete e senza abbonamento**: tutte e nove sono in abbonamento
  (7–21 $/mese).
- **Backup completo su file**, esportazione e importazione delle schede,
  promemoria locali.

Il posizionamento che ne esce è chiaro: **l'app è più «clinica e metodica» dei
diari e più «da allenamento vero» delle app di mobilità**. I divari che restano
sono solo quelli che rendono credibile questo spazio, non quelli che portano a
somigliare a Hevy.

---

## 2. Standard di categoria

| Funzione | Diffusione nel settore | Noi |
| --- | --- | --- |
| Video o GIF inclusi per ogni esercizio | 9/9 | Catalogo libero in italiano scaricato da solo, più GIF scelta dall'editor |
| Timer di recupero come Live Activity | 3/9 | Sì, con i comandi del player |
| Dynamic Island durante la sessione | 1/9 | Sì |
| Scrittura degli allenamenti su Apple Salute | 6/9 (4/4 dei diari) | Sì, in scrittura |
| Battito cardiaco in diretta durante la sessione | 3/9 (via Watch) | Legge a riposo e variabilità; in diretta serve l'orologio |
| App Apple Watch | 5/9 | No (serve un target watchOS) |
| Valutazione iniziale del movimento | 4/5 delle app di mobilità | Sì, cinque prove con punteggio |
| Errori comuni e indicazioni tecniche | 2/9 | Sì, per tutti i 114 |
| Mappa del corpo (muscoli caldi, punti dolenti) | 2/9 | Sì, 36 piccoli muscoli e diario del dolore |
| Calcolatore dischi / 1RM / RIR | 3/9 (solo diari) | Sì, dischi, Epley e percentuali |
| Progressione automatica dei carichi | 2/9 | Sì, «la prossima volta» |
| Programma generato su misura | 8/9 | Sì, settimana e piano di quattro settimane |
| Streak e costanza visualizzata | 5/9 | Sì, con i quadratini dell'anno |
| Feed social, follower, classifiche | 1/9 pieno (Hevy) | No, e va bene così |

---

## 3. Cosa resta vero

### a) Video di dimostrazione inclusi nell'app
Tutte e nove dichiarano video o animazioni per esercizio: è l'aspettativa minima
di chi apre l'app. Oggi l'app ha il catalogo libero scaricato da sola, più la GIF
o il video caricati dall'editor, ma **non ha 114 file dentro l'app**.
**Costo vero**: non il codice, la **licenza dei contenuti** e il peso (0,1–15 MB
per file, 114 contenuti).

### b) Apple Watch e battito in diretta
Serve un target watchOS nuovo, che gli strumenti di questa app non sanno
aggiungere. Il Live Activity copre già il caso d'uso principale: vedere il
recupero senza toccare il telefono.

### c) Cose che non conviene fare
- **Feed social, follower, classifiche**: le ha solo Hevy, costano un backend e
  contraddicono il «nessun account, nessun server» che è il nostro vantaggio.
- **Nutrizione, calorie, diete**: fuori dal posizionamento.
- **Abbonamento e paywall**: senza App Store e senza contenuti a pagamento non ha
  senso.
- **Rincorrere Fitbod sull'AI in cloud**: la stessa cosa si fa con regole
  on-device e resta coerente con la privacy; il confronto va fatto sui contenuti
  (tecnica, errori, valutazione), non sul modello.
- **Localizzazione inglese** e **export FIT/TCX/Strava**: solo se l'app esce dal
  telefono di casa; Apple Salute copre già quasi tutto.

---

## 4. Idee per andare oltre (impatto / sforzo)

| Idea | Impatto | Sforzo | Note |
| --- | --- | --- | --- |
| **Carico in kg dalla stima**: «la prossima volta 3×8 al 70% = 80 kg», usando 1RM e dischi | Alto | 2–3 giorni | Chiude il cerchio fra progressione, dischi e record, senza cloud |
| **Confronto della tecnica**: registra il tuo video e affiancalo alla dimostrazione | Alto | fatto | Arrivato nella build 65: nel dettaglio dell'esercizio, «Confronta con la dimostrazione» |
| **Riepilogo della settimana** la domenica: minuti, distretti, fastidio, come stai, aderenza | Alto | fatto | Arrivato nella build 64, in Statistiche |
| **Ri-test del movimento** ogni quattro settimane con promemoria e confronto del punteggio | Medio | fatto | Arrivato nella build 66: storia delle valutazioni e confronto in «Valutazione» |
| **Ritorno al carico dopo l'infortunio**: tre tappe guidate dal fastidio e dalla zona protetta | Medio | 2–3 giorni | Riusa indicazioni del fisioterapista, check-in e diario del dolore |
| **Demo aggiornate**: gli esercizi nuovi hanno la dimostrazione al primo avvio | Basso | fatto | `DemoSync` lo fa già una volta al mese |

### Ordine consigliato

1. Carico in kg dalla stima (chiude il cerchio dei carichi).
2. Confronto della tecnica (il differenziatore più forte, dopo i contenuti).
3. Ritorno al carico dopo l'infortunio in tre tappe.

> Le idee della tabella sono tutte arrivate: video inclusi nell'app restano
> l'unico divario di contenuti (licenze e peso dei file, non codice).

---

## 5. Come si verifica

- `README.md` dice dove sta ogni funzione; `CHANGELOG.md` dice quando è
  arrivata.
- La verifica manuale in `README.md` elenca i passi per provare le funzioni
  principali, una per una.
- I test dell'app girano in CI a ogni push su `main` e dopo la release: se un
  test è rosso, la build è pubblicata ma il rosso resta visibile su GitHub.
