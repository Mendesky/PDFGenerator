//
//  FeeTableSection.swift
//  PDFGenerator
//
//  單家公費表（規格 5.2、5.3、7.2、第 10 節）。
//  一排：一張表三區並排（標準｜前手／目前｜實際報價），標準區沒有折數欄。
//  兩排：上排標準｜前手／目前，下排實際報價（成交是立案｜成交）；每排都有收費月份列，
//  標準區也有折數欄（印「－」），上下兩排欄寬一致。立案的下排只有一區，寬度同上排標準區、不撐滿整頁。
//

enum FeeTableSection {
    private struct Part {
        let section: FeeSection
        let isStandard: Bool
        let hasRatio: Bool
    }

    static func tables(_ table: FeeTable, arrangement: FeeTableArrangement) -> Markup.N {
        let serviceWidth = FeeTableLayout.serviceColumnWidthMM(for: table, arrangement: arrangement)
        let totalWidth = FeeTableLayout.totalColumnWidthMM(for: table, arrangement: arrangement)
        let sections = table.sections
        let groups: [[Part]]
        switch arrangement {
        case .sideBySide:
            groups = [sections.enumerated().map { Part(section: $1, isStandard: $0 == 0, hasRatio: $0 != 0) }]
        case .stacked:
            let parts = sections.enumerated().map { Part(section: $1, isStandard: $0 == 0, hasRatio: true) }
            groups = stride(from: 0, to: parts.count, by: 2).map { Array(parts[$0..<min($0 + 2, parts.count)]) }
        }
        return .group(groups.map { render($0, table: table, serviceWidth: serviceWidth, totalWidth: totalWidth) })
    }

    private static func render(_ parts: [Part], table: FeeTable, serviceWidth: Double, totalWidth: Double) -> Markup.N {
        let columns = table.serviceColumns
        var widths = [FeeTableLayout.planNameColumnMM]
        for part in parts {
            widths += Array(repeating: serviceWidth, count: columns.count) + [totalWidth]
            if part.hasRatio { widths.append(FeeTableLayout.ratioColumnMM) }
        }
        let tableWidth = widths.reduce(0, +)

        let head = Markup.el("thead", [
            Markup.el("tr", [Markup.th("規劃名稱", rowspan: 2)] + parts.map { part in
                Markup.th(part.section.title, colspan: columns.count + 1 + (part.hasRatio ? 1 : 0))
            }),
            Markup.el("tr", parts.flatMap { part -> [Markup.N] in
                columns.map { Markup.th($0.title) }
                    + [Markup.th(part.isStandard ? "全年公費\n合計" : "合計")]
                    + (part.hasRatio ? [Markup.th("折數")] : [])
            }),
        ])

        var rows: [Markup.N] = table.planNames.enumerated().map { index, name in
            Markup.el("tr", [Markup.td(name, class: "rm-b")] + parts.flatMap { part -> [Markup.N] in
                guard index < part.section.rows.count else { return blankCells(part, columnCount: columns.count) }
                let row = part.section.rows[index]
                return row.services.compactMap { Markup.td($0) }
                    + [Markup.td(row.total, bold: true)].compactMap { $0 }
                    + ratioCell(row.ratio, part: part)
            })
        }

        if parts.contains(where: { $0.section.totals != nil }) {
            rows.append(Markup.el("tr", class: "rm-total", [Markup.th("合計")] + parts.flatMap { part -> [Markup.N] in
                let totals = part.section.totals
                return Array(repeating: Markup.td(""), count: columns.count)
                    + [Markup.td(totals?.total ?? .blank, bold: true)].compactMap { $0 }
                    + ratioCell(totals?.ratio, part: part)
            }))
        }

        if parts.allSatisfy({ $0.section.months != nil }) {
            rows.append(Markup.el("tr", [Markup.td("收費月份", class: "rm-b")] + parts.map { part in
                let span = columns.count + 1 + (part.hasRatio ? 1 : 0)
                switch part.section.months {
                case .text(let value)?: return Markup.td(value, class: "rm-left", colspan: span)
                default: return Markup.td("", colspan: span)
                }
            }))
        }

        let isFullWidth = abs(tableWidth - FeeTableLayout.contentWidthMM) < 0.5
        return Markup.el("table", class: "rm-fees", attributes: isFullWidth ? [] : [("style", "width: \(Markup.format(tableWidth))mm")], [
            Markup.colgroup(widths),
            head,
            Markup.el("tbody", rows),
        ])
    }

    /// 折數格：沒有折數欄不輸出；標準區（兩排時）印「－」。
    private static func ratioCell(_ ratio: Cell?, part: FeeTableSection.Part) -> [Markup.N] {
        guard part.hasRatio else { return [] }
        return [Markup.td(ratio ?? .notApplicable)].compactMap { $0 }
    }

    private static func blankCells(_ part: Part, columnCount: Int) -> [Markup.N] {
        Array(repeating: Markup.td(""), count: columnCount + 1 + (part.hasRatio ? 1 : 0))
    }
}
