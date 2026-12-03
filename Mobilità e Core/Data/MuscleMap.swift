//
//  MuscleMap.swift
//  Mobilità e Core
//
//  I piccoli muscoli, anche quelli nascosti sotto gli altri, sulla figura.
//

import Foundation

/// Dove si vede il piccolo muscolo sulla figura.
enum MuscleSide: String, Codable, CaseIterable, Identifiable, Hashable {
    case davanti, dietro, entrambe

    var id: String { rawValue }

    var title: String {
        switch self {
        case .davanti: return "davanti"
        case .dietro: return "dietro"
        case .entrambe: return "davanti e dietro"
        }
    }
}

/// Un piccolo muscolo del corpo: ognuno sta in un distretto, che è quello che
/// contano schede, generatore e protezione. Quelli profondi stanno sotto gli
/// altri muscoli e si sentono solo con movimenti precisi.
enum MuscleSpot: String, Codable, CaseIterable, Identifiable, Hashable {
    case sternocleidomastoideo = "sternocleidomastoideo"
    case scaleni = "scaleni"
    case trapezioSuperiore = "trapezio-superiore"
    case deltoideAnteriore = "deltoide-anteriore"
    case deltoidePosteriore = "deltoide-posteriore"
    case sovraspinato = "sovraspinato"
    case sottospinato = "sottospinato"
    case trapezioMedio = "trapezio-medio"
    case romboidi = "romboidi"
    case dentatoAnteriore = "dentato-anteriore"
    case multifido = "multifido"
    case quadratoLombi = "quadrato-lombi"
    case erettoriSpinali = "erettori-spinali"
    case trasverso = "trasverso"
    case rettoAddominale = "retto-addominale"
    case obliqui = "obliqui"
    case granDorsale = "gran-dorsale"
    case lombari = "lombari"
    case dentatoPosteriore = "dentato-posteriore"
    case ileopsoas = "ileopsoas"
    case piriforme = "piriforme"
    case adduttori = "adduttori"
    case gluteoMassimo = "gluteo-massimo"
    case gluteoMedio = "gluteo-medio"
    case gluteoMinimo = "gluteo-minimo"
    case flessoriPolso = "flessori-polso"
    case estensoriPolso = "estensori-polso"
    case pronatore = "pronatore"
    case vastoMediale = "vasto-mediale"
    case rettoFemorale = "retto-femorale"
    case ischiocrurali = "ischiocrurali"
    case tibialeAnteriore = "tibiale-anteriore"
    case soleo = "soleo"
    case peronei = "peronei"
    case estensoriDita = "estensori-dita"
    case plantare = "plantare"

    var id: String { rawValue }

    /// Il distretto a cui il piccolo muscolo appartiene.
    var district: MuscleDistrict {
        switch self {
        case .sternocleidomastoideo, .scaleni, .trapezioSuperiore:
            return .collo
        case .deltoideAnteriore, .deltoidePosteriore, .sovraspinato, .sottospinato:
            return .spalle
        case .trapezioMedio, .romboidi, .dentatoAnteriore:
            return .scapole
        case .multifido, .quadratoLombi, .erettoriSpinali:
            return .colonna
        case .trasverso, .rettoAddominale, .obliqui:
            return .core
        case .granDorsale, .lombari, .dentatoPosteriore:
            return .schiena
        case .ileopsoas, .piriforme, .adduttori:
            return .anche
        case .gluteoMassimo, .gluteoMedio, .gluteoMinimo:
            return .glutei
        case .flessoriPolso, .estensoriPolso, .pronatore:
            return .polsi
        case .vastoMediale, .rettoFemorale, .ischiocrurali:
            return .ginocchia
        case .tibialeAnteriore, .soleo, .peronei:
            return .caviglie
        case .estensoriDita, .plantare:
            return .piedi
        }
    }

    /// Dove si vede: davanti, dietro oppure su entrambe le viste.
    var side: MuscleSide {
        switch self {
        case .sternocleidomastoideo, .scaleni:
            return .davanti
        case .trapezioSuperiore, .sovraspinato, .dentatoAnteriore, .obliqui, .adduttori:
            return .entrambe
        case .deltoideAnteriore, .trasverso, .rettoAddominale, .ileopsoas,
             .flessoriPolso, .pronatore, .vastoMediale, .rettoFemorale,
             .tibialeAnteriore, .estensoriDita:
            return .davanti
        default:
            return .dietro
        }
    }

    /// I muscoli profondi, che stanno sotto gli altri e non si vedono.
    private static let deep: Set<MuscleSpot> = [
        .scaleni, .sovraspinato, .sottospinato, .romboidi, .dentatoAnteriore,
        .multifido, .quadratoLombi, .trasverso, .dentatoPosteriore, .ileopsoas,
        .piriforme, .gluteoMinimo, .pronatore, .ischiocrurali, .soleo, .plantare
    ]

    var isDeep: Bool {
        MuscleSpot.deep.contains(self)
    }

    /// "Vasto mediale", oppure "Soleo (nascosto)" quando sta in profondità.
    var title: String {
        switch self {
        case .sternocleidomastoideo: return "Sternocleidomastoideo"
        case .scaleni: return "Scaleni"
        case .trapezioSuperiore: return "Trapezio superiore"
        case .deltoideAnteriore: return "Deltoide anteriore"
        case .deltoidePosteriore: return "Deltoide posteriore"
        case .sovraspinato: return "Sovraspinato"
        case .sottospinato: return "Sottospinato"
        case .trapezioMedio: return "Trapezio medio"
        case .romboidi: return "Romboidi"
        case .dentatoAnteriore: return "Dentato anteriore"
        case .multifido: return "Multifido"
        case .quadratoLombi: return "Quadrato dei lombi"
        case .erettoriSpinali: return "Erettori spinali"
        case .trasverso: return "Trasverso dell'addome"
        case .rettoAddominale: return "Retto addominale"
        case .obliqui: return "Obliqui"
        case .granDorsale: return "Gran dorsale"
        case .lombari: return "Lombari"
        case .dentatoPosteriore: return "Dentato posteriore"
        case .ileopsoas: return "Ileopsoas"
        case .piriforme: return "Piriforme"
        case .adduttori: return "Adduttori"
        case .gluteoMassimo: return "Gluteo massimo"
        case .gluteoMedio: return "Gluteo medio"
        case .gluteoMinimo: return "Gluteo minimo"
        case .flessoriPolso: return "Flessori del polso"
        case .estensoriPolso: return "Estensori del polso"
        case .pronatore: return "Pronatore"
        case .vastoMediale: return "Vasto mediale"
        case .rettoFemorale: return "Retto femorale"
        case .ischiocrurali: return "Ischiocrurali"
        case .tibialeAnteriore: return "Tibiale anteriore"
        case .soleo: return "Soleo"
        case .peronei: return "Peronei"
        case .estensoriDita: return "Estensori delle dita"
        case .plantare: return "Plantare"
        }
    }

    /// "Vasto mediale (nascosto)" per i muscoli profondi.
    var label: String {
        isDeep ? "\(title) (nascosto)" : title
    }

    /// I piccoli muscoli di un distretto, nell'ordine della figura.
    static func spots(for district: MuscleDistrict) -> [MuscleSpot] {
        allCases.filter { $0.district == district }
    }
}

extension BodyMap {
    /// Dove sta il piccolo muscolo sulla figura: una posizione per lato, e
    /// nessuna quando non si vede da quella parte.
    static func spotParts(for spot: MuscleSpot, back: Bool) -> [BodyPart] {
        if back, spot.side == .davanti { return [] }
        if !back, spot.side == .dietro { return [] }

        guard let zone = zones.first(where: { $0.district == spot.district }) else { return [] }

        let parts = back ? zone.back : zone.front
        guard !parts.isEmpty else { return [] }

        let siblings = MuscleSpot.spots(for: spot.district)
        let index = siblings.firstIndex(of: spot) ?? 0
        let offsets = spotOffsets(count: siblings.count)
        let offset = offsets[min(index, offsets.count - 1)]

        return parts.map { shifted($0, by: offset) }
    }

    /// Il piccolo muscolo si dispone accanto alla zona del suo distretto: così
    /// i muscoli di un distretto restano insieme, senza toccare gli altri.
    private static func shifted(_ part: BodyPart, by offset: (x: Double, y: Double)) -> BodyPart {
        BodyPart(
            isRound: true,
            x: min(0.97, max(0.03, part.x + offset.x * part.width)),
            y: min(0.98, max(0.02, part.y + offset.y * part.height)),
            width: max(0.02, part.width * 0.55),
            height: max(0.02, part.height * 0.55)
        )
    }

    private static func spotOffsets(count: Int) -> [(x: Double, y: Double)] {
        switch count {
        case ...1: return [(0, 0)]
        case 2: return [(-0.5, 0), (0.5, 0)]
        case 3: return [(-0.5, -0.35), (0.5, -0.35), (0, 0.6)]
        case 4: return [(-0.5, -0.45), (0.5, -0.45), (-0.5, 0.5), (0.5, 0.5)]
        default: return [(-0.55, -0.5), (0.55, -0.5), (-0.55, 0.4), (0.55, 0.4), (0, 0.9)]
        }
    }
}
