# Installare l'app sull'iPhone

L'app non passa dall'App Store: si installa sul telefono e si aggiorna sopra la versione che hai già, senza disinstallarla e senza perdere i dati (schede, esercizi personali, storico, misure, foto, chiave di Intervals).

Cosa è cambiato in ogni versione è in [`CHANGELOG.md`](../CHANGELOG.md); il resto dell'app è in [`README.md`](../README.md), e il confronto con le altre app del settore è in [`Confronto-app.md`](Confronto-app.md).

**Aggiornare.** Aprendo Impostazioni (o con «Controlla aggiornamenti», al massimo una volta al giorno) l'app legge l'ultima release del repository pubblico e, se è più recente, lo segnala in fondo a Schede e in Impostazioni → Informazioni con il link per scaricare l'IPA. Il controllo non richiede un account e non manda nessun dato.

## Se l'app non si apre

1. Reinstalla l'IPA sopra la versione che hai.
2. Se ancora non si apre, l'app parte con un **archivio nuovo** (`MobilitaECore2`): quello delle versioni prima, che non si apriva più, resta sul telefono intatto.
3. Il recupero dei dati dell'archivio vecchio arriva con la build dopo, da **Impostazioni → Archivio**. Se l'app parte vuota, non è un problema: schede, storico e misure sono nel file vecchio.

Ci sono due strade.

## A. Link di installazione Milq (consigliata)

1. Registra il tuo iPhone su [account.milq.ai](https://account.milq.ai?view=publishing).
2. Chiedi il link: la build viene compilata e firmata con il tuo account e arriva un link da aprire dall'iPhone.
3. Apri il link dal telefono e conferma l'installazione.

Per aggiornare: ogni nuova versione ha un nuovo link; aprendolo si installa sopra la precedente, con lo stesso identificativo dell'app, e i dati restano dove sono.

## B. Sideload con Sideloadly o AltStore

Serve un computer (Mac o Windows) e il tuo Apple ID. La firma avviene sul computer, mai qui in chat.

Serve **iOS 17 o successivo**: l'app non si installa su un telefono più vecchio.

### Ottenere il file .ipa

- Dal repository su GitHub: **Releases** → l'ultima `ipa-build-…` → `MobilitaECore.ipa`, il file si scarica direttamente in File. In alternativa la scheda **Actions** → **IPA**: quando la build è verde, l'artefatto **MobilitaECore** contiene lo stesso `.ipa` dentro uno zip da scompatare.
- Il workflow **IPA** parte **da solo** a ogni push su `main` (tranne i commit che toccano solo la documentazione), oppure a mano da **Actions → IPA → Run workflow**, dove scegli il runner macOS e puoi saltare i test. Se l'esecuzione resta in coda o viene annullata («The job was not acquired by Runner of type hosted»), lancia a mano e scegli un'altra voce di **Runner macOS** (`macos-26` o `macos-15-intel`): le immagini hanno code diverse e il file prodotto è identico.
- La quota di **2.000 minuti al mese** vale per i repository privati: questo repository è pubblico, e i runner standard macOS (`macos-15`, `macos-26`, `macos-15-intel`) sono gratuiti e illimitati. Se GitHub segnala la quota finita, l'uso è di altri repository privati: controlla [github.com/settings/billing](https://github.com/settings/billing) (uso incluso, limiti di spesa, budget) e tieni le build dell'app su questo repository pubblico.
- Con un Mac e Xcode: `Product → Archive`, poi `Distribute App → Custom → Copy` e dal pacchetto `Products/Applications` crei la cartella `Payload` con dentro `Mobilità e Core.app`, e la comprimi in `.zip` rinominandola `.ipa`.

Il file prodotto dalla build automatica **non è firmato**: la firma la mette Sideloadly o AltStore con il tuo Apple ID.

### Firmare e installare

1. Installa Sideloadly (sideloadly.io) o AltStore (altstore.io) sul computer e collega l'iPhone via cavo.
2. Trascina `MobilitaECore.ipa`, inserisci il tuo Apple ID e avvia: al primo utilizzo bisogna autorizzare il computer sull'iPhone in **Impostazioni → Generali → VPN e gestione dispositivo**.
3. L'app compare sulla schermata Home.

Per aggiornare: ripeti l'installazione con il nuovo `.ipa` sopra quella che hai già, con lo stesso Apple ID e lo stesso identificativo dell'app: i dati restano. AltStore ha anche **Refresh** che rinnova la firma senza reinstallare l'app.

### Cosa cambia con un Apple ID gratuito

- La firma dura **7 giorni**: dopo, l'app non si apre finché non la firmi di nuovo (AltStore la rinnova da solo se aperto periodicamente).
- Il file nelle **Releases** è già la variante per il sideload: **non chiede iCloud, Apple Salute né App Group**, così un Apple ID gratuito lo firma e lo installa. In cambio i dati restano solo sul telefono (niente sincronizzazione), Salute non si collega e il widget mostra il segnaposto finché la libreria non è sul telefono.
- Con un **Apple Developer Program** a pagamento posso compilare la variante completa con iCloud e Salute: chiedila e ti do quel file.

## Note

- I dati stanno nell'archivio dell'app: finché l'identificativo dell'app resta lo stesso e si installa sopra, non si perdono.
- Se iCloud è attivo, al primo avvio l'app allinea libreria, schede e storico con il tuo database privato.
- Le chiavi esterne (per esempio Intervals) stanno nel portachiavi dell'app e restano tra un aggiornamento e l'altro.
