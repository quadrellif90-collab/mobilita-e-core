# Note di ogni build

Il workflow `.github/workflows/ipa.yml` prende da qui la sezione della build che sta
pubblicando e la usa come note della release. Se la sezione di quella build non c'è,
usa il messaggio dell'ultimo commit.

## Build 69

### Pronto per distribuire

- **Privacy manifest**: `PrivacyInfo.xcprivacy` dentro l'app dichiara che non si
  raccoglie niente e non si traccia nessuno, e perché si usano le preferenze e le
  date dei file. È il file che Apple chiede per l'App Store, e ora è nell'app.
- **Analisi di sicurezza del codice**: CodeQL su Swift una volta a settimana e a
  mano (`.github/workflows/codeql.yml`), gratis sul repository pubblico; non
  parte a ogni push, così il runner macOS resta alla build dell'IPA.
- **Aggiornamenti delle azioni**: Dependabot mensile su `checkout`, `cache`,
  `upload-artifact` e `codeql-action`.
- **Dimostrazioni**: il giro automatico non ripete il catalogo a ogni avvio
  quando non ha trovato niente (riprova dopo una settimana), e scrive sempre la
  data dell'ultimo tentativo.
- **Accessibilità**: «Impostazioni» in Schede ha la sua etichetta per VoiceOver,
  come le altre icone della barra.
- Nuova guida [Distribuzione](Docs/Distribuzione.md): cosa manca per l'App Store
  (99 $/anno), cosa serve per il sideload, le licenze e i servizi esterni usati,
  tutti gratuiti.

## Build 68

### Il link di YouTube si controlla prima di usarlo

- L'id di YouTube sono undici caratteri fra lettere, cifre, trattino e trattino
  basso: un testo incollato con altri caratteri viene scartato, così l'indirizzo
  del lettore e la copertina restano quelli giusti.
- Il controllo vale per tutti i modi di scrivere un link (youtu.be, watch?v=,
  shorts, embed, live) e per il player, la copertina e «Apri su YouTube»: il testo
  incollato non può aggiungere pezzi all'indirizzo (correzione di sicurezza).
- Corretto un errore di compilazione del consiglio con il carico su Xcode 26.4
  (una variabile con lo stesso nome della funzione): la build 68 si pubblica come
  prima, e il codice compila anche lì.

## Build 67

### Il ritorno al carico in tre tappe

- Nelle indicazioni del fisioterapista c'è «Ritorno al carico in tre tappe»:
  dal fastidio indicato si parte dalla **mobilità dolce** (sopra sette), dal
  **carico leggero** (da quattro a sei) o dal **carico pieno** (sotto quattro),
  con la zona da proteggere fuori fino all'ultima tappa.
- «Inizia il ritorno» salva il giorno e la zona nelle preferenze; la card dice
  da quante settimane va avanti e quando avanzare di una tappa (fastidio sotto
  quattro per una settimana) o tornare indietro; «Ricomincia il ritorno» lo
  azzera.
- La scheda della settimana non cambia da sola: il ritorno dice cosa fare, e sei
  tu a decidere quando avanzare.

## Build 66

### Il ri-test del movimento ogni quattro settimane

- La valutazione del movimento ora tiene lo storico: quando completi i cinque
  test, la volta resta salvata (una per giorno, le ultime otto), e in
  Impostazioni → Dati si azzera con «Elimina tutti i dati».
- Se l'ultima valutazione è più vecchia di quattro settimane, la schermata lo
  dice con la data e la frase per rifare i test; «Ripeti i test» li svuota senza
  perdere lo storico.
- Sotto il punteggio compare il confronto con la volta prima («7 punti in più
  rispetto a quattro settimane fa») e quante valutazioni sono salvate.

## Build 65

### Il confronto della tecnica

- Nel dettaglio dell'esercizio, sotto «Video dal dispositivo», «Confronta con la
  dimostrazione» mette affiancati il tuo video breve e la dimostrazione:
  partono insieme, e «Ricomincia entrambi» li fa ripartire insieme.
- Se la dimostrazione non c'è, si può cercarla nel catalogo libero (prima in
  italiano, poi in inglese) e resta nell'esercizio; se non c'è nemmeno lì, resta
  la GIF che aggiungi dall'editor.
- Tutto resta sul telefono: il confronto non carica niente e non serve internet.

## Build 64

### Il riepilogo della settimana

- In Statistiche c'è «La settimana»: sedute, minuti, serie, i sette giorni
  allenati, i distretti più lavorati, il fastidio medio e il distretto con il
  fastidio più alto, con il confronto ai minuti della settimana prima.
- Due barre dicono quanto ti sei avvicinato agli obiettivi della settimana
  (sedute e minuti); il verdetto e il consiglio per la settimana dopo stanno in
  una riga («Obiettivo raggiunto: puoi salire di poco…»), e «Condividi» manda il
  riepilogo come testo.
- Le frecce in alto cambiano settimana, fino a quella di oggi: il calcolo resta
  sul telefono e viene dalle sessioni e dagli obiettivi che hai.

## Build 63

### Il carico in chili per «la prossima volta»

- Nel dettaglio dell'esercizio, quando lo storico ha un peso, sotto il consiglio
  compare **«circa 81 kg · 25 + 5 + 0,5 kg per lato»**: il carico viene dalla
  stima del massimo (Epley) e dalle ripetizioni della prossima volta, con le
  percentuali (100%…60%), arrotondato in basso ai dischi del bilanciere
  olimpico che si possono mettere davvero.
- Chiude il cerchio fra stima del massimo, dischi e progressione: le serie e le
  ripetizioni restano quelle del consiglio, il carico si aggiunge.
- Senza un peso nello storico il consiglio resta come prima, senza carico.

## Build 62

### Le dimostrazioni arrivano da sole

- Al primo avvio l'app cerca e salva da sola la dimostrazione di tutti gli
  esercizi che non ce l'hanno, dal catalogo libero, prima in italiano e poi in
  inglese: non serve premere niente, e dopo non serve internet.
- Il giro si ripete da solo una volta al mese e parte in secondo piano dopo la
  libreria; se l'app si chiude a metà, riprende al prossimo avvio.
- In Impostazioni → Libreria resta «Scarica le dimostrazioni» per rifarlo subito.

## Build 61

### Le dimostrazioni di tutti gli esercizi in un tocco

- In Impostazioni → Libreria c'è **«Scarica le dimostrazioni»**: cerca nel
  catalogo libero la dimostrazione di **tutti gli esercizi** che non ce l'hanno,
  prima in italiano e poi in inglese, e la salva nell'esercizio (immagine o GIF).
- Il giro dice quante ne ha trovate («Dimostrazioni salvate: 87 nuove su 114
  esercizi senza»); una volta salvate non serve internet, e chi non ha una
  corrispondenza nel catalogo resta con la ricerca online e con YouTube.
- Le immagini sono di **wger.de (CC BY-SA 4)**, con autore e fonte: la nota in
  Impostazioni → Libreria lo dice, e ogni esercizio può comunque avere la GIF
  caricata dall'editor.

## Build 60

### La dimostrazione si cerca prima in italiano

- Il catalogo libero di wger.de veniva interrogato in **inglese** (`language=2`):
  i nomi italiani degli esercizi non trovavano quasi mai la loro dimostrazione,
  e sembrava che non ce ne fossero. L'italiano nel catalogo è la lingua 13
  (verificato su `wger.de/api/v2/language/`).
- Ora si cerca prima nel catalogo **italiano** e, se non c'è, in quello inglese:
  immagine, video, licenza e autore arrivano come prima, con l'attribuzione
  nella card e nella pagina dell'esercizio.
- Le dimostrazioni trovate restano in cache senza doppioni, e il catalogo si
  rinnova da sé una volta al mese.
- Le GIF non sono incluse nell'app: sono file da 0,1 a 15 MB ciascuno, con
  licenza CC BY-SA 4 e attribuzione obbligatoria, quindi arrivano online dal
  catalogo (o le aggiungi tu come GIF dell'esercizio).

## Build 59

### La build dell'IPA riparte a ogni push

- Il workflow **IPA** si avvia di nuovo **da solo a ogni push** su `main`: il
  repository è **pubblico**, e i runner standard macOS dei repository pubblici
  sono gratuiti e illimitati, quindi le build non consumano la quota di 2.000
  minuti (quella vale per i repository privati).
- Restano le altre difese: un commit che tocca solo `CHANGELOG.md`, `README.md`,
  `Docs/**`, `LICENSE` o `SECURITY.md` non avvia una build; una sola run per
  volta (un push nuovo annulla quella in coda); la compilazione riparte dai file
  già compilati; l'artefatto resta una settimana.
- Sui push i test dell'app girano da soli, dopo la release; lanciando a mano
  **Actions → IPA → Run workflow** si sceglie il runner macOS (`macos-15`,
  `macos-26`, `macos-15-intel`) e si possono saltare i test.
- Se GitHub rifiuta una run per la fatturazione o per un limite di spesa a zero,
  la causa è l'account (Settings → Billing), non questo repository pubblico:
  finché resta così, si avvia a mano e il file prodotto è identico.

### Il massimo stimato anche nel dettaglio della sessione

- Nel dettaglio di una sessione la stessa stima compare sotto il peso migliore
  di ogni esercizio, con le ripetizioni di quella sessione.
- I pesi con i decimali si scrivono con la **virgola italiana** («22,5 kg»), come i
  punteggi del fastidio: prima usciva il punto («22.5 kg»).
- Tolto `UIDeviceFamily` dall'`Info.plist`: iPhone e iPad li dichiara
  `TARGETED_DEVICE_FAMILY` nel progetto, e la compilazione non stampa più
  l'avviso «UIDeviceFamily key in the Info.plist will be overwritten».
- È la build 59 perché la 58 era già pubblicata senza questa riga: il numero
  cresce a ogni rilascio, e la release `ipa-build-59` arriva da sola con il push
  che la pubblica.

## Build 58

### I dischi sul bilanciere e il massimo stimato

- Nel dettaglio di una scheda, sotto il peso, «Calcola i dischi» dice quanti
  chili per lato servono: con il bilanciere scelto (olimpico, tecnico, EZ o
  nessuno), i dischi che hai (25, 20, 15, 10, 5, 2,5, 1,25, 0,5) e il totale
  con il bilanciere. Se il peso non si raggiunge lo dice, con quanti chili
  restano fuori; «Usa questo peso» lo scrive nella scheda.
- Nella stessa schermata il massimo per una ripetizione si stima da peso,
  ripetizioni e ripetizioni in riserva (Epley), con le percentuali del massimo
  e le ripetizioni che ci stanno a ogni gradino (100%…60%).
- Il calcolo resta sul telefono e non cambia serie né recuperi: solo il peso.
- Nei record, sotto il peso di ogni esercizio, «massimo stimato» stima il
  massimo per una ripetizione dal peso più alto fatto e dalle ripetizioni di
  quella volta: è una stima, non una prova massimale.

## Build 57

### La zona si sceglie sul corpo, fino ai piccoli muscoli

- La zona si sceglie sulla figura del corpo, davanti e dietro, invece che da un
  elenco: nei passi del primo avvio, nel Profilo, nelle indicazioni del
  fisioterapista e in «come stai oggi».
- Sulla figura ci sono anche i piccoli muscoli, uno per uno: i 36 più piccoli,
  dai deltoidi ai vasti, fino a quelli nascosti sotto gli altri (sovraspinato,
  ileopsoas, trasverso, soleo, plantare…), segnati come «nascosto».
- I piccoli muscoli si toccano sulla figura e si scelgono anche per nome sotto
  la figura: scegliendone uno resta scelta la sua zona, che è quella che conta
  per schede, generatore e protezione.
- Le indicazioni del fisioterapista e «come stai oggi» scrivono il piccolo
  muscolo nel riepilogo («Ginocchia · vasto mediale · fastidio 6 su 10»): le
  indicazioni già salvate restano, senza il piccolo muscolo.
- «Fatto» chiude la figura e torna alla schermata, «Togli tutto» azzera la zona.
- Le domande arrivano anche dal widget «Avvia», da Siri e da «Ripeti sessione»
  nello Storico: prima come stai, poi la seduta adatta; senza risposte non parte.
- Con malattia la seduta di recupero è davvero di recupero: nel player porta
  l'obiettivo del recupero infortuni, non quello della mobilità.
- «Elimina tutti i dati» azzera anche le indicazioni del fisioterapista e le
  risposte di «come stai oggi», come il resto dei dati.

## Build 56

### Come stai oggi, prima di ogni seduta

- Prima della prima seduta di ogni giorno l'app chiede come stai: come ti senti
  da «scarico» a «alla grande», il fastidio da 0 a 10 con la zona, se è cambiato
  qualcosa (meglio, peggio, un infortunio nuovo o una malattia), se serve una
  revisione del fisioterapista e una nota. Le domande tornano il giorno dopo.
- Le risposte cambiano la seduta di oggi: una giornata stanca, un fastidio da 4
  in su o un peggioramento tolgono una serie a ogni esercizio; sopra 7, con una
  giornata scarica o una malattia ne tolgono due.
- Con malattia, fastidio da 8 o un infortunio grave la scheda diventa una seduta
  di recupero: mobilità dolce e respiro, senza carico.
- In Schede la card «Come stai oggi» mostra le risposte e cosa cambia, con
  «Rispondi» oppure «Cambia come stai»; se serve una revisione del
  fisioterapista c'è anche il collegamento alle sue indicazioni.
- «Inizia» nella scheda di oggi, nella routine di oggi, nello scarico e nel
  dettaglio della scheda chiede prima come stai; con le domande già risposte si
  parte subito con l'adattamento del giorno.
- Se le domande si chiudono senza rispondere, la seduta non parte: si riprende
  dal pulsante, e le domande tornano.

## Build 55

### Il fisioterapista prima di generare

- Prima di comporre la settimana o il piano, se il fisioterapista non ha ancora
  indicato niente, il generatore apre lui le domande: zona, fastidio, movimenti da
  fare e da evitare. «Fatto» compone subito la settimana con le risposte, che
  nasce già senza gli esercizi che peggiorano l'infortunio.
- Le domande si riaprono quando vuoi con «Dal fisioterapista» nella card del
  generatore, che mostra il riepilogo di quello che c'è scritto; se non hai
  indicazioni premi «Fatto» e la settimana si compone come sempre.
- Il generatore evita la zona indicata, mette avanti i movimenti da fare e salta
  gli esercizi che fanno solo quelli da evitare, in una settimana come nel piano
  di quattro.
- La scheda che tocca la zona o i movimenti da evitare si apre già adattata:
  sopra l'inizio c'è il riepilogo di cosa toglie, e il riscaldamento porta con
  sé solo gli esercizi che restano, così la seduta non peggiora l'infortunio.
- Se togliendo gli esercizi la scheda resterebbe vuota, resta intera: meglio la
  scheda intera che una scheda senza niente.

## Build 54

### L'app parte con un archivio nuovo

- Il database dell'app ha un nome nuovo (`MobilitaECore2`): l'archivio delle
  versioni prima, che non si apriva più, non viene aperto all'avvio, quindi l'app
  parte. Il file vecchio resta sul telefono, intatto, accanto a quello nuovo.
- Il recupero dei dati dell'archivio vecchio arriva con la build dopo, da
  Impostazioni → Archivio.

## Build 53

### L'archivio che non si apre non ferma l'app

- Se l'archivio non si apre in nessun modo, l'app lo mette da parte con la data
  nel nome e ne crea uno nuovo: l'app parte lo stesso, e i dati vecchi restano
  accanto al nuovo invece di andare persi.
- In Impostazioni → Archivio c'è **«Ripristina l'archivio messo da parte»**: lo
  rimette al suo posto e lo dice; vale al prossimo avvio dell'app.
- Se nemmeno un archivio nuovo si apre, l'app parte vuota e lo scrive, senza
  chiudersi.

## Build 52

### Lo schema torna quello della build 48

- I movimenti degli esercizi non stanno più nei dati salvati: la tabella scritta
  a mano resta in `ExerciseMovements.json`, si legge una volta e resta in memoria
  ([MovementLibrary.swift](Mobilità%20e%20Core/Data/MovementLibrary.swift)).
- Così il database torna lo schema della build 48, quella che si apriva: un
  archivio aperto con la 49 o la 50 si riallinea da solo, e se non ci riesce
  l'app parte lo stesso con lo schema semplice o vuota in memoria.

## Build 51

### I comandi nella Live Activity

- La sessione in corso, nella schermata di blocco, ha tre pulsanti:
  **Pausa/Riprendi**, **Salta il passo** e **+15 s** di recupero. Il comando
  resta in un archivio condiviso e il player lo legge ogni quarto di secondo,
  senza aprire un'altra schermata.
- Se l'app è chiusa del tutto, i pulsanti la riaprono prima di eseguire il
  comando; con lo schermo spento iOS può sospendere l'app, quindi conviene
  provarli con l'app aperta o appena riportata in primo piano.

## Build 50

### iCloud solo dove c'è

- Sul simulatore l'app non chiede più il database iCloud, che lì non c'è: la
  richiesta faceva fermare l'app prima di partire, e con lei i test in CI
  finivano in errore. I dati restano nell'archivio locale del simulatore.
- In CI girano solo i test dell'app, in variante SIDELOAD: quelli
  dell'interfaccia chiedono un'app firmata e si fermavano prima di partire.

## Build 49

### Le indicazioni del fisioterapista

- Nel Profilo c'è **«Indicazioni del fisioterapista»**: la zona che fa male,
  il fastidio da 0 a 10, i **movimenti da fare** e quelli **da evitare**
  (trazione, spinta, allungamento, rotazione, stabilizzazione, respiro) e una
  nota, con il riepilogo di cosa ha chiesto.
- La zona indicata conta come distretto da proteggere: il generatore della
  settimana, il piano di quattro settimane e la routine di oggi la evitano, e la
  prossima seduta consigliata non la carica.
- I movimenti da fare mettono avanti gli esercizi che li contengono; quelli da
  evitare tolgono gli esercizi che fanno solo quelli. Ogni esercizio ha i suoi
  movimenti (scritti a mano, anche per una libreria già installata), il dettaglio
  li mostra e in Libreria c'è il filtro per movimento.

## Build 48

### L'app si apre di nuovo

- L'archivio non si apre più con un piano di migrazione vuoto: quel piano toglie
  a SwiftData la migrazione leggera, e un archivio scritto da una versione
  precedente dei modelli non si apriva, quindi l'app si chiudeva all'avvio.
- Se l'archivio non si apre lo stesso, l'app prova lo schema semplice e poi un
  archivio vuoto in memoria, e lo dice in Impostazioni → iCloud: meglio un'app
  senza dati di un'app che non parte.
- Il controllo degli aggiornamenti non parte più all'avvio: si fa aprendo
  Impostazioni → Informazioni, o con «Controlla aggiornamenti».

## Build 47

### Il widget del recupero

- Nuovo widget **«Recupero di oggi»**, in misura piccola e media: il punteggio
  da 0 a 100, il consiglio («Puoi spingere», «Una seduta normale», «Oggi meglio
  recuperare») e il colore che cambia con il punteggio.
- Il punteggio si aggiorna quando apri Schede e quando finisci una sessione, con
  lo stesso calcolo del dettaglio in Integrazioni.

## Build 46

### Più leggibile, anche con VoiceOver

- I numeri grandi dei record seguono la dimensione del testo di sistema invece
  di una misura fissa.
- I sette giorni nei record e i quadratini dei dodici mesi hanno una
  descrizione per VoiceOver: «lunedì, allenato» e «37 giorni allenati, serie
  attuale 4 giorni» invece di un grafico muto.

## Build 45

### Meno lavoro a ogni schermata

- Le schede e le sessioni non decodificano più il JSON dei blocchi e dei
  registri a ogni lettura: il risultato resta in una cache non salvata, che si
  riempie al primo accesso dopo l'avvio.
- Il risparmio si vede nelle liste lunghe — Schede, Storico, Statistiche — e
  nelle card che leggono gli stessi blocchi più volte; due test controllano che
  lettura e scrittura restino coerenti.

## Build 44

### Il peso da Apple Salute

- L'app legge anche il **peso** da Apple Salute: nel Profilo, se il valore è
  diverso da quello scritto, compare «Usa il peso di Salute: 72,5 kg» e con un
  tocco aggiorna il profilo.
- Il peso non entra nel calcolo del recupero: serve al profilo e ai consigli,
  e resta modificabile a mano.

## Build 43

### I traguardi

- In «Il tuo anno» c'è la card **«Traguardi»**: dieci obiettivi di lungo periodo
  (prima sessione, dieci, cinquanta, un'ora, dieci ore, cento serie, tre, sette
  e trenta giorni di fila, un obiettivo provato per ognuno dei sette), con la
  spunta quando sono raggiunti e «12 di 100 sessioni» quando mancano.
- Il conteggio è sulla storia intera, non sull'anno scelto; due test controllano
  la prima sessione e la storia vuota.

## Build 42

### Le sessioni in CSV

- In Statistiche → «Esporta i dati» c'è anche **«Esporta CSV»**: una riga per
  esercizio con data, scheda, obiettivo, distretto, durata, serie, ripetizioni,
  secondi, attrezzi, peso e i due sforzi, da aprire in un foglio di calcolo.
- I campi con il punto e virgola finiscono fra virgolette, così il file resta
  leggibile; un test controlla intestazione e virgolette.

## Build 41

### Il widget piccolo

- Il widget «Scheda di oggi» arriva anche nella misura **piccola**: nome della
  scheda, minuti e un pulsante «Avvia», con il tocco che apre il player come
  nelle altre misure.
- Nei giorni di riposo mostra «Riposo» e il prossimo allenamento; se il
  programma è vuoto dice di aprire l'app e assegnare una scheda.

## Build 40

### La sessione da condividere

- Nel dettaglio di una sessione c'è **«Condividi la sessione»**: un'immagine
  con titolo, data, minuti, serie, esercizi e distretto più sollecitato, da
  mandare a chi ti allena o tenere da parte.
- Se l'immagine non si può salvare, si condivide lo stesso riepilogo come testo.

## Build 39

### Lo sforzo di ogni esercizio

- Nello storico, nel dettaglio di una sessione, ogni esercizio ha un piccolo
  **sforzo da 1 a 10** (o «nessuno»): si segna dopo, quando serve, e resta
  dentro il registro della sessione.
- «La prossima volta» usa lo sforzo dell'esercizio quando c'è, altrimenti
  quello della sessione: il consiglio su serie e ripetizioni diventa più
  preciso.
- I registri vecchi, senza sforzo per esercizio, si leggono lo stesso: il campo
  è facoltativo e due test controllano la lettura del passato e il salvataggio.

## Build 38

### «Applica alla settimana»

- Nel dettaglio di un esercizio, accanto a «La prossima volta» c'è **«Applica
  alla settimana»**: scrive serie, ripetizioni o secondi e recupero nelle
  schede della settimana che usano quell'esercizio.
- Il pulsante dice quante schede aggiorna e, dopo il tocco, conferma quante ne
  ha cambiate; il widget rilegge i minuti della scheda di oggi.
- Le regole del consiglio di progressione ora portano anche i valori numerici,
  non solo il testo: due test controllano ripetizioni e secondi.

## Build 37

### Respiro in Salute e dati cancellabili

- Il respiro guidato si scrive in Salute come **minuti di consapevolezza**,
  oltre alla sessione nello storico: l'app chiede il permesso di scrittura per
  quel tipo di dato.
- In Impostazioni → Dati c'è **«Elimina tutti i dati»**: cancella schede,
  storico, misure e foto da questo telefono e dal database privato di iCloud,
  azzera programma, piano, punto di ripresa e profilo, e ricrea subito la
  libreria degli esercizi e le schede predefinite.

## Build 36

### Una settimana più leggera quando serve

- In «La settimana» c'è **«Alleggerisci i giorni che restano»**: le schede da
  oggi in avanti vengono copiate con una serie in meno e «leggera» nel titolo, e
  programma, widget e promemoria passano alle copie.
- Le schede originali non si toccano: si possono riassegnare a un giorno quando
  il recupero torna alto.
- Il pulsante compare solo nella settimana in corso e dice quanti giorni
  alleggerirà; un test in più controlla le copie e i giorni senza scheda.

## Build 35

### Azioni rapide e documentazione in app

- Tenendo premuta l'icona si aprono quattro azioni: **Scheda di oggi**,
  **Allenamento libero**, **Timer intervalli** e **Respiro guidato**; ognuna
  apre la schermata giusta, anche ad app chiusa.
- Impostazioni → Documentazione raccoglie le **note di ogni build**,
  l'**installazione**, il **repository** e la **segnalazione di un problema**,
  con i link al repository pubblico.

## Build 34

### Dati al sicuro e test in CI

- Lo schema SwiftData ha una versione dichiarata (v1) e un piano di
  migrazione: quando i modelli cambieranno, i dati sul telefono e su iCloud si
  potranno migrare invece di andare persi.
- La batteria di test dell'app non è più vuota: profilo (JSON e distretti da
  proteggere), generatore (distretti esclusi e serie per esperienza), piano di
  quattro settimane (quarta di scarico), consigli (recupero e soglia del
  dolore), routine di oggi e punto di ripresa della sessione.
- I test girano in un job separato del workflow: se un test fallisce si vede su
  GitHub, e l'IPA della build viene pubblicata lo stesso.

## Build 33

### Una build nuova si vede dall'app

- L'app chiede una volta al giorno a GitHub qual è l'ultima release del
  repository pubblico e la confronta con la build installata.
- In Impostazioni → Informazioni compaiono la versione, la build e, quando
  serve, «Build 34 disponibile» con il pulsante «Apri la release».
- Se c'è una build più nuova, in fondo a Schede compare una card
  «Aggiornamento disponibile» che apre la release: si scarica l'IPA e si
  installa sopra, senza perdere schede e storico.
- «Controlla aggiornamenti» forza il controllo e mostra la data dell'ultimo;
  nessun account e nessun dato personale, si legge solo la release pubblica.

## Build 32

### Piano di quattro settimane

- «Genera la settimana» ha ora due modi: **una settimana** o **quattro
  settimane**. Il piano fa salire il volume nelle prime tre — una serie in più
  dalla seconda, un esercizio in più nella terza — e chiude con la quarta di
  **scarico**, una serie per esercizio e meno esercizi.
- «Salva il piano» mette tutte le schede nelle tue e fa partire la prima
  settimana come programma; in Schede una card nuova dice a che settimana sei e
  con «Passa alla settimana 2» porta avanti programma, widget e promemoria.
- All'ultima settimana la card propone «Chiudi il piano»; salvare una singola
  settimana chiude il piano vecchio.

## Build 31

### Riprendi la sessione

- A ogni passo il player salva un punto di ripresa: scheda, passo raggiunto,
  serie e ripetizioni già fatte, tempo trascorso. Se iOS chiude l'app — o la
  chiudi tu — in Schede compare **«Sessione interrotta»** con «Riprendi» e
  «Scarta».
- La sessione ripresa riparte **in pausa** dal passo salvato, con le
  statistiche e il tempo già fatti; il tempo con l'app chiusa non entra nella
  durata.
- Il punto di ripresa sparisce quando la sessione si salva o si esce con «Esci
  senza salvare»; dopo un giorno non viene più proposto.

## Build 30

### Routine di oggi

- Quando il programma non ha una scheda per oggi — nessuna settimana salvata
  o giorno di riposo — in Schede compare **«Routine di oggi»**: 5, 10 o 15
  minuti con esercizi di mobilità, stretching e stabilità.
- La scelta segue il profilo: prima i distretti che fanno male nel diario
  delle ultime due settimane, poi le zone deboli della valutazione del
  movimento, poi quelli da proteggere, infine una rotazione sul giorno.
- «Cambiala» propone subito un'altra combinazione; «Inizia» apre il player e
  la sessione finisce nello storico con il nome «Routine di oggi», senza
  aggiungere una scheda alle tue.

## Build 29

### Primo avvio in cinque passi

- Al primo avvio l'app chiede obiettivo, esperienza, giorni e minuti,
  attrezzi e distretti da proteggere, e infine Apple Salute: con «Prepara la
  settimana» salva il profilo, compone la **prima settimana** e la mette in
  Schede e nel programma settimanale.
- Il widget della scheda di oggi si aggiorna subito con i giorni appena
  creati; i promemoria restano spenti finché non li accendi nelle
  impostazioni.
- Senza esercizi adatti agli attrezzi scelti il primo avvio lo dice e lascia
  continuare: la settimana si genera dopo da Schede → «+».
- «Salta» chiude il primo avvio e lascia i valori di partenza; profilo,
  attrezzi e protezione si cambiano da Impostazioni.
- In Impostazioni → Persona, «Rivedi il primo avvio» riapre i cinque passi:
  salva il profilo e gli attrezzi e non tocca la settimana.

## Build 28

### Profilo personale collegato a generatore e consigli

- **Profilo** in Impostazioni: età, altezza, peso, esperienza, giorni e minuti a
  settimana, obiettivo e **distretti da proteggere** per infortuni o fastidi.
- «Genera la settimana» parte dai giorni, dai minuti e dall'esperienza del
  profilo: il principiante ha un esercizio e una serie in meno, l'avanzato uno in
  più, e gli esercizi che lavorano i distretti da proteggere restano fuori,
  tranne la mobilità dolce.
- La prossima seduta consigliata, in Schede e in Integrazioni, sceglie fra le
  schede predefinite quella che non carica i distretti da proteggere e che dura
  quanto la seduta del profilo.
- Il profilo mostra i consigli: punteggio di recupero, giorni fatti negli ultimi
  sette, prossima seduta e avviso del diario del dolore. I dati di Apple Salute
  entrano solo con l'interruttore acceso.

## Build 27

### Sport in più, libreria sotto controllo

- Pacchetti predefiniti anche per **ciclismo, snowboard e canottaggio**: si
  aggiungono pure alle installazioni già avviate, perché ogni sport che non ha
  ancora il suo pacchetto lo riceve al primo avvio dopo l'aggiornamento.
- In Impostazioni una sezione **Libreria** mostra quanti esercizi e quante schede
  ci sono e offre **«Ricarica la libreria»**, che riporta l'esito o il problema se
  i file della libreria non si leggono.
- La dimostrazione online cerca **pagina per pagina** e si ferma alla prima che
  trova, invece di scaricare tutto il catalogo prima di rispondere.

## Build 26

### Una sola app da firmare

- L'IPA per il sideload non contiene più il widget: senza iCloud l'App Group non
  esiste e l'estensione impediva di rifirmare l'app con un identificativo nuovo,
  come fa SideStore con un Apple ID gratuito. L'app è un pacchetto unico e si
  installa anche quando SideStore cambia l'identificativo.

## Build 25

### Icona e avvio

- L'app ha un'icona vera (figura in teal con l'accento arancione): prima il
  pacchetto non aveva nessuna immagine e sullo schermo il posto restava vuoto.
- Nella variante per il sideload iCloud e Salute sono compilate fuori
  (`SIDELOAD`): l'app non chiede un contenitore CloudKit che senza iCloud non
  può esistere, quindi non si chiude più appena parte.

## Build 24

### Nome dell'app senza accenti nel file

- L'app dentro l'IPA ora si chiama `MobilitaECore` (e il widget `SchedaDiOggi`),
  senza accenti nel nome del file e della cartella: alcuni programmi di sideload
  rifiutano un'app con lettere accentate nel pacchetto. Sul telefono il nome resta
  «Mobilità e Core» e il widget «Scheda di oggi».

## Build 23

### Si installa da iOS 17 in su

- L'app ora ha come minimo iOS 17 invece di iOS 26: si installa anche su un
  telefono che non ha ancora iOS 26, e su iOS 26 funziona come prima.

## Build 22

### IPA per il sideload

- L'IPA delle release non chiede più iCloud, Apple Salute né App Group: un Apple ID
  gratuito la firma e la installa. I dati restano sul telefono, la sincronizzazione
  non c'è e il widget mostra il segnaposto.

## Build 21

### Build di passaggio

- Nessun cambiamento visibile: è la build in cui si è preparata la variante per
  il sideload, descritta nella 22. La sezione mancava nelle note.

## Build 20

### Dimostrazioni online

- La card «Dimostrazione online» nel dettaglio di un esercizio cerca l'immagine nel
  catalogo libero di **wger.de** (licenza CC BY-SA 4) e mostra fonte e autore,
  oppure propone la ricerca su YouTube se il nome non c'è. Nessun video da caricare.
- Il catalogo resta in cache sul telefono, fuori dal backup, e si rinnova ogni mese.
- «Guarda il video» riproduce l'mp4 in loop muto; «Salva nell'esercizio» copia
  l'immagine nell'esercizio.

## Build 19

### Ricerca della dimostrazione

- Se un esercizio non ha GIF né video, il dettaglio apre la ricerca su YouTube con il
  nome dell'esercizio.

## Build 18

### Tecnica per tutti

- Tecnica, errori comuni, respiro, più facile e più difficile scritti a mano per
  tutti e 114 gli esercizi della libreria, in quattro file letti all'avvio.
- I testi si cambiano dall'editor e non vengono sovrascritti se sono già scritti.

## Build 17

### Mappa del corpo e diario del dolore

- Una figura davanti e dietro con una zona per distretto, piena secondo i minuti
  lavorati negli ultimi 28 giorni, e il tocco che mostra minuti ed esercizi.
- Dal Diario del dolore la stessa mappa segna il fastidio medio per distretto.

### La prossima volta

- Nel dettaglio di un esercizio una card dice cosa fare la volta dopo, calcolata
  dalle ultime volte e dallo sforzo segnato a fine sessione.

### La costanza

- Dalle Statistiche i giorni di fila e il record, più i dodici mesi in quadratini con
  l'etichetta del mese, e «Condividi come immagine».

## Build 16

### Sessione in corso fuori dall'app

- Live Activity nella schermata di blocco e nella Dynamic Island: fase, esercizio,
  serie, tempo che scorre e prossimo esercizio; si chiude a fine sessione.

### Apple Salute

- Ogni sessione si scrive in Salute come allenamento, con il battito in diretta.

### Valutazione del movimento

- Cinque prove con punteggio da 0 a 100, barra di ogni zona, due zone da allenare
  nelle prossime quattro settimane e condivisione come testo.

### Genera la settimana

- Obiettivo, giorni e minuti: l'app compone i giorni con gli esercizi della libreria
  che usano solo gli attrezzi che hai, e «Salva come programma» li mette in Schede e
  nel programma settimanale.

### Voce che guida

- La voce di sistema dice esercizio, serie e recupero, abbassando la musica.

## Build 15

### Genera la settimana

- Dal «+» in Schede: obiettivo, giorni e minuti, con «Avvia il primo giorno».

## Build 14

### Widget e avvio rapido

- Widget della scheda di oggi nella schermata Home e di blocco, in linea, cerchio e
  riquadro, con il tocco che apre il player.
- Siri e i comandi rapidi aprono il player sulla scheda di oggi.

## Build 13

### Tecnica nell'esercizio

- Passi, errori comuni, respiro, più facile e più difficile nell'editor e nel dettaglio.

## Build 12

### La costanza, la mappa e i confronti

- Mesi in quadratini, mappa del corpo, confronto di due mesi, di due esercizi, di due
  sessioni, report del mese in PDF e statistiche per attrezzo.

## Build 11

### Il tuo anno, obiettivi, sfida e settimana

- Riepilogo dell'anno, obiettivi settimanali, sfida settimanale, la settimana in un
  colpo d'occhio, programma settimanale e promemoria dei giorni.

## Build 10

### Player, storico e progressi

- Player a schermo intero con countdown, intervalli, beep e vibrazione, timer a
  intervalli, respiro guidato, allenamento libero.
- Storico con calendario, dettaglio sessione, note, diario del dolore, foto, misure,
  record, progressi e confronti.

## Build 9

### Contenuti e schede

- Libreria di 114 esercizi, 7 schede predefinite e 5 pacchetti per sport, modalità
  circuito, schede personalizzate, importazione ed esportazione, ricerca e preferiti.

## Build 1 – 8

### Base

- Modelli SwiftData, player, libreria, schede, storico, statistiche, impostazioni,
  integrazioni con Apple Salute e Intervals.icu, sincronizzazione iCloud, backup
  completo, notifiche locali e interfaccia in italiano.
