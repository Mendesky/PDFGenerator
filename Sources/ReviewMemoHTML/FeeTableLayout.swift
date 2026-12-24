//
//  FeeTableLayout.swift
//  PDFGenerator
//
//  單家公費表一排或兩排（規格第 10 節，2026-12-23）：字級一律 14pt，先試三區並排；
//  任何金額在 14pt 下放不進它的欄，就把實際報價換到下一排（成交一律兩排）。
//
//  欄寬（mm）在這裡與 `ReviewMemoStylesheet` 共用，改一邊要改另一邊。
//

import Foundation

enum FeeTableArrangement: Equatable, Sendable {
    /// 一排：標準｜前手／目前｜實際報價。
    case sideBySide
    /// 兩排：上排標準｜前手／目前，下排實際報價（成交是立案｜成交），下排欄寬同上排標準區。
    case stacked
}

enum FeeTableLayout {
    /// A4 橫式 297mm 扣掉左右邊界各 5mm。
    static let contentWidthMM = 287.0
    static let planNameColumnMM = 24.0
    static let totalColumnMM = 23.0
    static let ratioColumnMM = 13.0
    /// 儲存格左右內距共 1mm（stylesheet `padding: 0 0.5mm`），另留 0.2mm 給框線。
    static let cellChromeMM = 1.2
    /// 14pt 換算成 mm。
    static let emMM = 14.0 * 25.4 / 72.0

    /// 一段字在 14pt 下的寬度（em）。
    ///
    /// 字寬常數的量法（2026-12-23，weasyprint 66，字型是 OC Dockerfile 下載的「標楷體-繁.ttc」，一般字重；審核單全份不用粗體）：
    /// 以 14pt 排出 100 個同一個字的 `<span style="white-space: pre">`，讀 weasyprint 版面盒子的寬度除以 100，
    /// 並確認產出的 PDF 嵌入的字型就是標楷體（不是退回別的字型）。
    /// 結果：半形數字、逗號、`%`、空白是 0.5em，中文、全形符號、「–」是 1em。
    /// 只用來決定一排或兩排；實際有沒有放進格子，由 PDF 的壓線與疊字檢查（`ReviewMemoPDFTests`）把關。
    static func textWidthInEm(_ text: String) -> Double {
        text.unicodeScalars.reduce(0) { width, scalar in
            width + ((0x20...0x7E).contains(scalar.value) ? 0.5 : 1)
        }
    }

    /// 一格放不放得進寬 `columnSpanWidthMM` 的欄（合報時是合併後的總寬）。
    /// 合報看不換行的兩段：金額、計費方式註記（`billingNote`）；其他註記可以換行，不算。留白、被合併、「併入記帳」（中文可換行）都算放得下。
    static func fits(_ cell: Cell, columnSpanWidthMM: Double) -> Bool {
        let text: String
        switch cell {
        case .text(let value): text = value
        case .merged(let amount, let billingNote, _, _):
            text = [amount, billingNote ?? ""].max { textWidthInEm($0) < textWidthInEm($1) } ?? amount
        case .notApplicable: text = "－"
        case .blank, .spanned, .absorbed: return true
        }
        return textWidthInEm(text) * emMM + cellChromeMM <= columnSpanWidthMM
    }

    /// 合計欄寬度。一排固定 23mm（放不下就改兩排）；兩排時依最寬的合計加寬（例 8 位數），每排兩區同寬，上下才對齊。
    static func totalColumnWidthMM(for table: FeeTable, arrangement: FeeTableArrangement) -> Double {
        guard arrangement == .stacked else { return totalColumnMM }
        let totals = table.sections.flatMap { section in section.rows.map(\.total) + (section.totals.map { [$0.total] } ?? []) }
        let widest = totals.map { cell -> Double in
            guard case .text(let value) = cell else { return 0 }
            return textWidthInEm(value) * emMM + cellChromeMM
        }.max() ?? 0
        // 進位到 0.5mm，HTML 的欄寬好讀
        return max(totalColumnMM, (widest * 2).rounded(.up) / 2)
    }

    /// 一個服務欄的寬度：扣掉規劃名稱、合計、折數之後平分。
    static func serviceColumnWidthMM(for table: FeeTable, arrangement: FeeTableArrangement) -> Double {
        let serviceCount = Double(max(table.serviceColumns.count, 1))
        let totalWidth = totalColumnWidthMM(for: table, arrangement: arrangement)
        switch arrangement {
        case .sideBySide:
            // 三區都有合計；前手與實際有折數，標準沒有
            let fixed = planNameColumnMM + 3 * totalWidth + 2 * ratioColumnMM
            return (contentWidthMM - fixed) / (3 * serviceCount)
        case .stacked:
            // 一排兩區，兩區都有合計與折數（標準區折數印「－」，上下才對齊）
            let fixed = planNameColumnMM + 2 * (totalWidth + ratioColumnMM)
            return (contentWidthMM - fixed) / (2 * serviceCount)
        }
    }

    static func arrangement(for table: FeeTable) -> FeeTableArrangement {
        guard table.kind == .opening else { return .stacked }
        let serviceWidth = serviceColumnWidthMM(for: table, arrangement: .sideBySide)
        let allFit = table.sections.allSatisfy { section in
            let rowsFit = section.rows.allSatisfy { row in
                rowFits(row.services, serviceWidth: serviceWidth)
                    && fits(row.total, columnSpanWidthMM: totalColumnMM)
                    && (row.ratio.map { fits($0, columnSpanWidthMM: ratioColumnMM) } ?? true)
            }
            let totalsFit = section.totals.map {
                fits($0.total, columnSpanWidthMM: totalColumnMM) && ($0.ratio.map { fits($0, columnSpanWidthMM: ratioColumnMM) } ?? true)
            } ?? true
            return rowsFit && totalsFit
        }
        return allFit ? .sideBySide : .stacked
    }

    private static func rowFits(_ services: [Cell], serviceWidth: Double) -> Bool {
        services.allSatisfy { cell in
            if case .merged(_, _, _, let span) = cell {
                return fits(cell, columnSpanWidthMM: serviceWidth * Double(span))
            }
            return fits(cell, columnSpanWidthMM: serviceWidth)
        }
    }
}
