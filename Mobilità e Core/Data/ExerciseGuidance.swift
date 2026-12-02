//
//  ExerciseGuidance.swift
//  Mobilità e Core
//
//  Tecnica, errori comuni, respiro e versioni più facili o difficili.
//

import Foundation

/// Le indicazioni di un esercizio: come si esegue, cosa non fare, come respirare.
struct ExerciseGuidance {
    let steps: [String]
    let mistakes: [String]
    let breathing: String
    let easier: String
    let harder: String
    /// Vero quando le indicazioni sono generali per la categoria, non dell'esercizio.
    let isGeneric: Bool
}

/// Le indicazioni scritte a mano per l'esercizio, oppure quelle generali della categoria.
enum ExerciseGuidancePlanner {
    static func guidance(for exercise: Exercise) -> ExerciseGuidance {
        let fallback = general(for: exercise)
        let steps = lines(exercise.technique)
        let mistakes = lines(exercise.mistakes)

        return ExerciseGuidance(
            steps: steps.isEmpty ? fallback.steps : steps,
            mistakes: mistakes.isEmpty ? fallback.mistakes : mistakes,
            breathing: exercise.breathing.isEmpty ? fallback.breathing : exercise.breathing,
            easier: exercise.easierText.isEmpty ? fallback.easier : exercise.easierText,
            harder: exercise.harderText.isEmpty ? fallback.harder : exercise.harderText,
            isGeneric: steps.isEmpty || mistakes.isEmpty
        )
    }

    private static func lines(_ text: String) -> [String] {
        text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    // MARK: - Indicazioni generali

    private static func general(for exercise: Exercise) -> ExerciseGuidance {
        let hint = districtHint(exercise.district)

        switch exercise.category {
        case .mobilita:
            return ExerciseGuidance(
                steps: [
                    "Scalda la zona con 30 secondi di movimento leggero.",
                    "Entra nella posizione senza forzare: il respiro resta tranquillo.",
                    "Arriva al limite in 3–4 secondi e resta 20–30 secondi.",
                    hint,
                    "Esci lentamente, senza rimbalzare."
                ],
                mistakes: [
                    "Rimbalzi per cercare più ampiezza.",
                    "Trattieni il respiro per arrivare più lontano.",
                    "Spingi fino al fastidio forte invece del limite delicato."
                ],
                breathing: "Respiro lento dal naso: butta fuori l'aria mentre entri nella posizione.",
                easier: "Riduci l'ampiezza di un passo e resta meno tempo, senza rimbalzare.",
                harder: "Aggiungi 5–10 secondi per lato, non ampiezza: quella cresce con i mesi.",
                isGeneric: true
            )
        case .stabilita:
            return ExerciseGuidance(
                steps: [
                    "Trova l'allineamento di bacino, costole e testa.",
                    hint,
                    "Spingi verso il punto di sostegno senza perdere la linea.",
                    "Resta 20–30 secondi con il respiro regolare.",
                    "Esci lentamente e controlla se il bacino è rimasto stabile."
                ],
                mistakes: [
                    "Perdi l'allineamento del bacino.",
                    "Trattieni il respiro.",
                    "Fai più forza del necessario, così il corpo si irrigidisce."
                ],
                breathing: "Respiro regolare e basso: il core resta attivo, non bloccato.",
                easier: "Riduci il tempo e avvicina il punto di sostegno.",
                harder: "Allontana il punto di sostegno o allunga il tempo.",
                isGeneric: true
            )
        case .core:
            return ExerciseGuidance(
                steps: [
                    "Trova l'allineamento di bacino e costole.",
                    hint,
                    "Butta fuori l'aria e tieni il core attivo.",
                    "Resta 20–30 secondi senza inarcare la schiena.",
                    "Esci senza perdere la posizione."
                ],
                mistakes: [
                    "Inarchi la zona lombare.",
                    "Trattieni il respiro.",
                    "Spingi la pancia in fuori invece di tenere il core."
                ],
                breathing: "Butta fuori l'aria mentre stringi: entra piano dal naso.",
                easier: "Riduci il tempo o appoggia le ginocchia.",
                harder: "Allunga il tempo o togli l'appoggio.",
                isGeneric: true
            )
        case .tonificazione:
            return ExerciseGuidance(
                steps: [
                    "Trova la posizione di partenza con il corpo allineato.",
                    hint,
                    "Scendi o sali in 2–3 secondi controllando il movimento.",
                    "Resta in tensione 1–2 secondi, senza trattenere il respiro.",
                    "Torna su in 2 secondi, senza slancio."
                ],
                mistakes: [
                    "Usi lo slancio invece del controllo.",
                    "Perdi l'allineamento di bacino e costole.",
                    "Trattieni il respiro nella fase più faticosa."
                ],
                breathing: "Butta fuori l'aria nella fase più faticosa, entra mentre torni su.",
                easier: "Riduci le ripetizioni o usa più appoggio.",
                harder: "Aggiungi 2 ripetizioni o rallenta la discesa.",
                isGeneric: true
            )
        case .prevenzione:
            return ExerciseGuidance(
                steps: [
                    "Muoviti piano e ascolta la zona prima di iniziare.",
                    "Arriva solo dove non senti fastidio.",
                    hint,
                    "Resta poco, respirando con calma.",
                    "Fermati se il fastidio sale."
                ],
                mistakes: [
                    "Forzare oltre il fastidio.",
                    "Saltare il riscaldamento.",
                    "Continuare quando fa male: il dolore non è un obiettivo."
                ],
                breathing: "Respiro tranquillo, senza trattenere: se manca il fiato, riduci.",
                easier: "Riduci il tempo e l'ampiezza di un passo.",
                harder: "Aggiungi poco alla volta, solo se non senti fastidio.",
                isGeneric: true
            )
        case .stretching:
            return ExerciseGuidance(
                steps: [
                    "Entra nella posizione lentamente, senza molleggiare.",
                    hint,
                    "Resta 30 secondi respirando con calma.",
                    "Rilascia piano, senza rimbalzare."
                ],
                mistakes: [
                    "Rimbalzi per allungare di più.",
                    "Trattieni il respiro.",
                    "Spingi fino al dolore acuto."
                ],
                breathing: "Respiro lento e profondo: ogni espirazione rilascia un po' di più.",
                easier: "Riduci la tensione o usa un appoggio.",
                harder: "Aggiungi 10 secondi, non tensione.",
                isGeneric: true
            )
        case .recupero:
            return ExerciseGuidance(
                steps: [
                    "Muoviti piano, senza fretta e senza carico.",
                    hint,
                    "Resta nella posizione comoda, respirando con calma.",
                    "Fermati se senti fastidio e passa a un movimento più semplice."
                ],
                mistakes: [
                    "Cercare il carico prima del tempo.",
                    "Trattenere il respiro.",
                    "Ignorare il fastidio che sale."
                ],
                breathing: "Respiro tranquillo: se manca il fiato, il movimento è troppo.",
                easier: "Riduci il tempo e l'ampiezza.",
                harder: "Aggiungi poco alla volta, con calma.",
                isGeneric: true
            )
        }
    }

    private static func districtHint(_ district: MuscleDistrict) -> String {
        switch district {
        case .collo: return "Tieni le spalle basse e il mento leggermente indietro."
        case .spalle: return "Non alzare le spalle verso le orecchie."
        case .scapole: return "Porta le scapole indietro e in basso, senza inarcare."
        case .colonna: return "Allunga la colonna dal bacino alla testa."
        case .schiena: return "Mantieni il bacino neutro, senza inarcare."
        case .core: return "Espira e tieni il core attivo, senza gonfiare la pancia."
        case .glutei: return "Stringi i glutei senza muovere il bacino."
        case .anche: return "Tieni il bacino in linea con le spalle."
        case .ginocchia: return "Le ginocchia seguono la punta dei piedi."
        case .caviglie: return "Il peso resta sul centro del piede."
        case .piedi: return "Il piede resta appoggiato per intero."
        case .polsi: return "Il polso resta dritto, senza piegarlo."
        case .fullBody: return "Muoviti piano, senza fretta, dal basso verso l'alto."
        }
    }
}
