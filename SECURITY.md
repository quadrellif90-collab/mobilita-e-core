# Sicurezza e dati

## Cosa non c'è nel repository

- Nessuna chiave API, nessun token, nessuna password: le chiavi delle integrazioni
  si inseriscono dentro l'app e restano nel **portachiavi dell'iPhone**
  (`Utils/ApiKeyManager.swift`), mai nei sorgenti, in un file `.plist` o nel file
  di backup.
- Nessun identificativo personale: niente email, nome dell'Apple ID, UDID del
  telefono, certificati di firma o team di sviluppo.
- Nessun dato di allenamento: libreria, schede e storico stanno sul dispositivo e,
  se iCloud è attivo, nel database privato dell'utente.

## Dove stanno i dati dell'app

| Dato | Dove |
| --- | --- |
| Libreria, schede, storico | SwiftData sul dispositivo, database privato su CloudKit se iCloud è attivo |
| Foto dei progressi e misure | Archivio dell'app, fuori dal file di backup e da CloudKit |
| Profilo (età, altezza, peso, infortuni) | Preferenze del telefono, fuori dal file di backup, da CloudKit e da ogni server |
| Chiave di Intervals e identificativo atleta | Portachiavi del dispositivo (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) |
| Salute: sessioni e respiro | Allenamento e minuti di consapevolezza, solo con il permesso di scrittura; battito a riposo, variabilità, sonno, allenamenti e peso si leggono e non lasciano il telefono |
| Dati del widget | App Group condiviso con l'estensione: solo titolo, minuti e stato della scheda di oggi |
| Backup completo | File esportato dall'utente, dove decide di salvarlo |

## Segnalare un problema

Apri una issue **senza dati sensibili** (niente chiavi, token, dati di salute né
screenshot con dati personali) oppure scrivi al proprietario del repository su
GitHub. Se una chiave è stata esposta, revocala subito dal servizio che l'ha
emessa — per Intervals: *Settings → Developer*, rigenera la chiave API — e poi
inserisci quella nuova in **Impostazioni → Integrazioni**.
