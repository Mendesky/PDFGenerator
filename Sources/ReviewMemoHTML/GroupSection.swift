//
//  GroupSection.swift
//  PDFGenerator
//
//  集團主表、收入結構比較與送審原因（規格 6.1～6.3、7.3）。
//  主表一家公司佔一個年度一列（已設立兩列、新設立一列），其餘欄跨列；手寫欄留白。
//  收入結構比較在左、送審原因在右；不印收入結構比較時（二選一方案）送審原因改成整列寬。
//

enum GroupSection {
    /// 收入結構比較第一欄：「記帳＋扣繳＋結算(×14)」11em ≈ 54.3mm，加內距一行放得下（2026-12-23 集團成交版加寬）。
    static let structureLabelColumnMM = 57.0
    static let splitGapMM = 4.0
    /// 主表佔的列多（3 家以上，每家兩個年度）時，簽核區改用緊湊高度，一般案件才能維持一頁（規格 14.4：集團 4 家以內一頁）。
    static let compactFromCompanyCount = 3

    // MARK: 主表

    /// 主表的表頭與欄寬，一個表頭一欄；成交版不印判定欄（2026-12-23 使用者），讓出的寬度給公司名稱。
    /// 欄寬下限：表頭每一行放得進（「前手或目前」5em → 26mm，「調整增減」與判定「低於底價」4em → 21mm），
    /// 年度「115預估」19mm、營收 9 位數 28mm；剩下的給公司名稱（中文可換行）。
    static func mainColumns(isDealClose: Bool) -> [(header: String, widthMM: Double)] {
        let headers: [String] = ["序", "公司名稱", CompanySection.industryHeader, "年度", "營收", "營收\n變動", "全年標準\n公費"]
            + (isDealClose
                ? ["前手或目前\n公費", "前手\n折數", "立案全年\n公費", "立案\n折數", "成交全年\n公費", "成交\n折數"]
                : ["前手或目前\n全年公費", "前手\n折數", "報價後\n全年公費", "報價\n折數", "調整增減\n金額", "判定"])
            + ["審核\n層級"]
        let widths: [Double] = isDealClose
            ? [8, 36, 29, 20, 27, 13, 25, 26, 12, 25, 12, 25, 12, 17]
            : [8, 28, 29, 19, 28, 14, 26, 26, 12, 26, 12, 21, 21, 17]
        return Array(zip(headers, widths))
    }

    static func mainTable(_ body: GroupBody) -> Markup.N {
        let isDealClose = body.kind == .dealClose
        let columns = mainColumns(isDealClose: isDealClose)

        var rows = body.companies.flatMap { companyRows($0, isDealClose: isDealClose, isTotal: false) }
        if let total = body.total {
            rows += companyRows(total, isDealClose: isDealClose, isTotal: true)
        }
        return Markup.el("table", class: "rm-group", [
            Markup.colgroup(columns.map(\.widthMM)),
            Markup.el("thead", [Markup.el("tr", columns.map { Markup.th($0.header) })]),
            Markup.el("tbody", rows),
        ])
    }

    private static func companyRows(_ company: GroupCompanyRow, isDealClose: Bool, isTotal: Bool) -> [Markup.N] {
        let span = max(company.years.count, 1)
        return company.years.enumerated().map { index, year -> Markup.N in
            var cells: [Markup.N] = []
            if index == 0 {
                if isTotal {
                    cells.append(Markup.th("合計", colspan: 3, rowspan: span))
                } else {
                    cells += [
                        Markup.td(company.sequence, rowspan: span),
                        Markup.td(company.name, rowspan: span),
                        Markup.td("\(company.industry)\n\(company.filing)", rowspan: span),
                    ]
                }
            }
            cells.append(Markup.td(year.year))
            cells += [Markup.td(year.revenue)].compactMap { $0 }
            if index == 0 {
                cells += [Markup.td(company.revenueChange, centered: true, rowspan: span)].compactMap { $0 }
                cells += [Markup.td(company.standardTotal, rowspan: span)].compactMap { $0 }
                cells += [Markup.td("", rowspan: span), Markup.td("", rowspan: span)]   // 前手或目前、前手折數：手寫
                for quote in company.quotes {
                    cells += [Markup.td(quote.total, rowspan: span), Markup.td(quote.ratio, rowspan: span)].compactMap { $0 }
                }
                if !isDealClose {
                    cells.append(Markup.td("", rowspan: span))                          // 調整增減金額：手寫
                    cells.append(Markup.td(company.verdict ?? "", rowspan: span))         // 判定：只有立案版
                }
                cells.append(Markup.td(company.reviewLevel, rowspan: span))
            }
            return Markup.el("tr", class: isTotal ? "rm-total" : nil, cells)
        }
    }

    // MARK: 收入結構比較＋送審原因

    static func structureAndReasons(_ body: GroupBody, reasons: [String]) -> Markup.N {
        guard let structure = body.revenueStructure else { return ReasonSection.block(reasons) }
        let isDealClose = body.kind == .dealClose
        let widths: [Double] = isDealClose
            ? [structureLabelColumnMM, 22, 20, 22, 22, 20, 14]
            : [structureLabelColumnMM, 24, 22, 24, 22, 16]
        let structureWidth = widths.reduce(0, +)
        let headers = ["項目", "標準公費", "目前"] + (isDealClose ? ["立案", "成交"] : ["報價後"]) + ["差額", "變動"]

        func row(_ row: RevenueStructure.Row, isTotal: Bool) -> Markup.N {
            var cells: [Markup.N] = [isTotal ? Markup.th("合計") : Markup.td(row.label, class: "rm-left rm-nowrap")]
            cells += [Markup.td(row.standard)].compactMap { $0 }
            cells.append(Markup.td(""))                                   // 目前：手寫
            cells += row.quotes.compactMap { Markup.td($0) }
            cells += [Markup.td(""), Markup.td("")]                       // 差額、變動：手寫
            return Markup.el("tr", class: isTotal ? "rm-total" : nil, cells)
        }

        let table = Markup.el("div", class: "rm-label", [.text("收入結構比較（全年）")])
        let structureTable = Markup.el("table", class: "rm-structure", [
            Markup.colgroup(widths),
            Markup.el("thead", [Markup.el("tr", headers.map { Markup.th($0) })]),
            Markup.el("tbody", structure.rows.map { row($0, isTotal: false) } + [row(structure.total, isTotal: true)]),
        ])
        return Markup.el("table", class: "rm-split", [
            Markup.colgroup([structureWidth, splitGapMM, FeeTableLayout.contentWidthMM - structureWidth - splitGapMM]),
            Markup.el("tbody", [Markup.el("tr", [
                Markup.cell("td", [table, structureTable], class: "rm-split-cell", colspan: 1, rowspan: 1),
                Markup.cell("td", [], class: "rm-split-cell", colspan: 1, rowspan: 1),
                Markup.cell("td", [ReasonSection.block(reasons)], class: "rm-split-cell", colspan: 1, rowspan: 1),
            ])]),
        ])
    }
}
