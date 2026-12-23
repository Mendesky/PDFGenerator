//
//  CompanySection.swift
//  PDFGenerator
//
//  單家公司資料表（規格 5.1）：一個年度一列；公司名稱、行業別、變動欄跨列。
//  資產總額（或資本額）與進項只在第一列，其餘列由呼叫端給 `.blank`。
//

enum CompanySection {
    /// 行業別欄的表頭，單家與集團共用。「申報/有無成本」一行要 6.5em ≈ 33.3mm，比欄寬（單家 30、集團 29）寬，
    /// 所以在「/」後面換行；單家表頭本來就三行高，集團不必為它縮窄公司名稱欄。
    static let industryHeader = "行業別\n申報/\n有無成本"
    static let columnWidthsMM: [Double] = [30, 30, 20, 27, 15, 32, 14, 18, 18, 31, 18, 13, 21]
    /// 第一列跨兩列的表頭（第 6、7 欄由 `CompanyTable.capitalLabel`、`capitalChangeLabel` 給）與憑證量底下的子表頭。
    static let leadingHeaders = ["公司名稱", industryHeader, "年度", "營收", "營收\n變動"]
    static let evidenceHeaders = ["銷項", "零稅率", "進項", "小計", "變動", "長投／\n投資抵減"]

    static func table(_ company: CompanyTable) -> Markup.N {
        let span = max(company.years.count, 1)
        let header = Markup.el("thead", [
            Markup.el("tr", (leadingHeaders + [company.capitalLabel, company.capitalChangeLabel]).map { Markup.th($0, rowspan: 2) }
                + [Markup.th("憑證量（依 401，張）期間：　月～　月", colspan: evidenceHeaders.count)]),
            Markup.el("tr", evidenceHeaders.map { Markup.th($0) }),
        ])
        let rows = company.years.enumerated().map { index, year -> Markup.N in
            var cells: [Markup.N] = []
            if index == 0 {
                cells += [
                    Markup.td("\(company.name)\n\(company.businessId)", rowspan: span),
                    Markup.td("\(company.industry)\n\(company.filing)", rowspan: span),
                ]
            }
            cells.append(Markup.td(year.year))
            cells += [Markup.td(year.revenue)].compactMap { $0 }
            if index == 0 { cells += [Markup.td(company.revenueChange, centered: true, rowspan: span)].compactMap { $0 } }
            cells += [Markup.td(year.capital)].compactMap { $0 }
            if index == 0 { cells.append(Markup.td("", rowspan: span)) }   // 資產變動：手寫
            cells += [Markup.td(""), Markup.td("")]                          // 銷項、零稅率：手寫
            cells += [Markup.td(year.purchaseEvidence)].compactMap { $0 }
            cells.append(Markup.td(""))                                      // 小計：手寫
            if index == 0 { cells += [Markup.td("", rowspan: span), Markup.td("", rowspan: span)] }   // 變動、長投／投資抵減：手寫
            return Markup.el("tr", cells)
        }
        return Markup.el("table", class: "rm-company", [
            Markup.colgroup(columnWidthsMM),
            header,
            Markup.el("tbody", rows),
        ])
    }
}
