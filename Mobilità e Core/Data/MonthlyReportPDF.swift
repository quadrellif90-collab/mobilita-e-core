//
//  MonthlyReportPDF.swift
//  Mobilità e Core
//

import Foundation
import UIKit

/// Il PDF impaginato del report mensile: riepilogo, confronto, distretto,
/// grafico dei minuti a settimana e tabella delle sessioni.
enum MonthlyReportPDF {
    private static let pageWidth: CGFloat = 595
    private static let pageHeight: CGFloat = 842
    private static let margin: CGFloat = 42

    static func makeFile(report: MonthlyReport) -> URL? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"

        let name = "MobilitaECore-Report-\(formatter.string(from: report.monthStart)).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        )

        do {
            try renderer.writePDF(to: url) { context in
                context.beginPage()
                draw(report: report)
            }
            return url
        } catch {
            return nil
        }
    }

    // MARK: - Disegno

    private static func draw(report: MonthlyReport) {
        let width = pageWidth - margin * 2
        var y = margin

        y = text("Mobilità e Core", at: y, font: .systemFont(ofSize: 11, weight: .semibold), color: accent)
        y = text("Report di \(MonthlyReport.monthTitle(report.monthStart))", at: y + 6, font: .systemFont(ofSize: 24, weight: .bold), color: .label)
        y += 10

        y = text(
            "\(report.sessions.count) sessioni · \(report.minutes) minuti · \(report.sets) serie",
            at: y,
            font: .systemFont(ofSize: 15, weight: .semibold),
            color: .label
        )
        y = text(
            "\(report.reps) ripetizioni · \(decimal(report.minutesPerSession)) minuti a sessione",
            at: y + 2,
            font: .systemFont(ofSize: 12),
            color: .secondaryLabel
        )
        y += 12
        rule(at: y, width: width)
        y += 18

        y = text("Confronto con il mese prima", at: y, font: .systemFont(ofSize: 14, weight: .bold), color: .label)
        if report.hasPreviousMonth {
            y = text(
                "Sessioni \(signed(report.comparison.sessions)) · minuti \(signed(report.comparison.minutes)) · minuti a sessione \(signedDecimal(report.comparison.minutesPerSession))",
                at: y + 2,
                font: .systemFont(ofSize: 12),
                color: .secondaryLabel
            )
        } else {
            y = text("Nessuna sessione nel mese prima.", at: y + 2, font: .systemFont(ofSize: 12), color: .secondaryLabel)
        }
        y += 18

        y = text("Distretto più allenato", at: y, font: .systemFont(ofSize: 14, weight: .bold), color: .label)
        if let district = report.topDistrict {
            y = text(
                "\(district.title) · \(Int((report.districtShare * 100).rounded()))% del tempo",
                at: y + 2,
                font: .systemFont(ofSize: 12),
                color: .secondaryLabel
            )
        } else {
            y = text("Nessun distretto registrato.", at: y + 2, font: .systemFont(ofSize: 12), color: .secondaryLabel)
        }
        y += 18

        y = text("Minuti a settimana", at: y, font: .systemFont(ofSize: 14, weight: .bold), color: .label)
        y += 10
        y = drawWeeks(report.weeklyMinutes, at: y, width: width)
        y += 20

        y = text("Le sessioni", at: y, font: .systemFont(ofSize: 14, weight: .bold), color: .label)
        y += 6

        for session in report.sessions.prefix(18) {
            if y > pageHeight - margin - 24 { break }
            let line = "\(MonthlyReport.dayText(session.startedAt)) · \(session.workoutTitle) · \(session.durationSeconds / 60) min · \(session.completedSets) serie"
            y = text(line, at: y, font: .systemFont(ofSize: 11), color: .label)
            y += 4
        }

        if report.sessions.count > 18 {
            y = text("e altre \(report.sessions.count - 18) sessioni nello storico.", at: y + 2, font: .systemFont(ofSize: 11), color: .secondaryLabel)
        }
        y += 16

        if !report.notes.isEmpty || report.averageEffort != nil {
            if y > pageHeight - margin - 70 {
                y = pageHeight - margin - 70
            }

            y = text("Note sulle sensazioni", at: y, font: .systemFont(ofSize: 14, weight: .bold), color: .label)
            if let effort = report.averageEffort {
                y = text("Sforzo medio \(decimal(effort)) su 10.", at: y + 2, font: .systemFont(ofSize: 11), color: .secondaryLabel)
            }
            for note in report.notes.prefix(3) {
                y = text("«\(note)»", at: y + 2, font: .systemFont(ofSize: 11), color: .secondaryLabel)
            }
            y += 12
        }

        _ = text(
            "Il PDF contiene grafici e tabelle del mese.",
            at: pageHeight - margin - 12,
            font: .systemFont(ofSize: 9),
            color: .secondaryLabel
        )
    }

    private static func drawWeeks(_ values: [Int], at y: CGFloat, width: CGFloat) -> CGFloat {
        let height: CGFloat = 90
        let barWidth = (width - 40) / CGFloat(max(1, values.count))
        let maximum = max(1, values.max() ?? 1)

        for (index, value) in values.enumerated() {
            let barHeight = height * CGFloat(value) / CGFloat(maximum)
            let x = margin + 20 + CGFloat(index) * barWidth

            UIColor.systemGray6.setFill()
            UIBezierPath(
                roundedRect: CGRect(x: x, y: y, width: barWidth - 8, height: height),
                cornerRadius: 4
            ).fill()

            accent.setFill()
            UIBezierPath(
                roundedRect: CGRect(x: x, y: y + height - barHeight, width: barWidth - 8, height: barHeight),
                cornerRadius: 4
            ).fill()

            let label = "Sett. \(index + 1)"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 8),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let size = (label as NSString).size(withAttributes: attributes)
            (label as NSString).draw(
                at: CGPoint(x: x + (barWidth - 8 - size.width) / 2, y: y + height + 4),
                withAttributes: attributes
            )
        }

        return y + height + 18
    }

    private static func rule(at y: CGFloat, width: CGFloat) {
        UIColor.systemGray4.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: width, height: 0.5)).fill()
    }

    @discardableResult
    private static func text(
        _ value: String,
        at y: CGFloat,
        font: UIFont,
        color: UIColor
    ) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let width = pageWidth - margin * 2
        let height = (value as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin],
            attributes: attributes,
            context: nil
        ).height

        (value as NSString).draw(
            with: CGRect(x: margin, y: y, width: width, height: ceil(height)),
            options: [.usesLineFragmentOrigin],
            attributes: attributes,
            context: nil
        )

        return y + ceil(height) + 4
    }

    // MARK: - Numeri

    private static var accent: UIColor {
        UIColor(red: 0.06, green: 0.42, blue: 0.42, alpha: 1)
    }

    private static func signed(_ value: Int) -> String {
        if value > 0 { return "+\(value)" }
        if value < 0 { return "−\(abs(value))" }
        return "0"
    }

    private static func signedDecimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == 0 { return "0" }
        return "\(rounded > 0 ? "+" : "−")\(decimal(abs(rounded)))"
    }

    private static func decimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10

        if rounded == rounded.rounded() {
            return "\(Int(rounded.rounded()))"
        }

        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
    }
}
