//
//  ReviewMemoStylesheet.swift
//  PDFGenerator
//
//  審核單的樣式，全部包在根節點 `.review-memo` 底下，不影響其他範本。
//  規格 3.1（2026-12-23）：全份黑字、最小 14pt、大標題 20pt；不用彩色，底色只用 #e6e6e6
//  （標題列、欄名格、合計列；極淺灰 #f2f2f2 公司的印表機印不出來）。
//
//  `@page` 只寫在這份範本自己的 <style>：pdf_generator.py 注入的 `@page {size: A4 portrait; ...}`
//  是 weasyprint 的 user stylesheet，文件內的 author stylesheet 會蓋過它（共用的 python 與 Swift 一行都不改）。
//  頁面邊界也在這裡寫死，所以呼叫端傳給 PDFGenerator 的 sideMargin 對這份範本沒有作用。
//
//  欄寬在 `FeeTableLayout` 定義（一排／兩排的判斷要用同一組數字）。
//

enum ReviewMemoStylesheet {
    static let boldFontFamily = "'特粗楷體', 華康標楷體, 標楷體-繁, 標楷體"

    static let css = """
    @page { size: A4 landscape; margin: 4mm 5mm; }
    .review-memo { font-family: 華康標楷體, 標楷體-繁, 標楷體; font-size: 14pt; color: #000; line-height: 1.15; }
    .review-memo .rm-title { font-family: \(boldFontFamily); font-weight: normal; font-size: 20pt; text-align: center; margin: 0 0 1mm 0; }
    .review-memo table { width: 100%; border-collapse: collapse; table-layout: fixed; margin: 0 0 1.5mm 0; }
    .review-memo th, .review-memo td { border: 0.5pt solid #000; padding: 0 0.5mm; vertical-align: middle; text-align: center; }
    .review-memo th { font-family: \(boldFontFamily); font-weight: normal; background: #e6e6e6; }
    .review-memo tr { break-inside: avoid; page-break-inside: avoid; }
    .review-memo thead tr:last-child th { border-bottom: 1.2pt solid #000; }
    .review-memo .rm-b { font-family: \(boldFontFamily); font-weight: normal; }
    .review-memo .rm-num { text-align: right; white-space: nowrap; }
    .review-memo .rm-merged { text-align: center; }
    .review-memo .rm-left { text-align: left; }
    .review-memo .rm-nowrap { white-space: nowrap; }
    .review-memo tr.rm-total td, .review-memo tr.rm-total th { background: #e6e6e6; font-family: \(boldFontFamily); font-weight: normal; border-top: 1.2pt solid #000; }
    .review-memo .rm-label { font-family: \(boldFontFamily); font-weight: normal; margin: 1mm 0 0.5mm 0; }
    .review-memo .rm-box { border: 0.5pt solid #000; padding: 0.5mm 1mm; min-height: 16mm; margin: 0 0 1.5mm 0; }
    .review-memo .rm-level { font-size: 16pt; }
    .review-memo table.rm-split, .review-memo td.rm-split-cell { border: none; padding: 0; vertical-align: top; text-align: left; }
    .review-memo td.rm-split-cell table { margin: 0; }
    .review-memo .rm-signoff { break-inside: avoid; page-break-inside: avoid; }
    .review-memo .rm-sign-space { height: 18mm; vertical-align: top; text-align: left; }
    .review-memo .rm-opinion { height: 12mm; vertical-align: top; text-align: left; }
    .review-memo .rm-footer { margin: 0.5mm 0 0 0; }
    .review-memo.rm-compact .rm-box { min-height: 10mm; }
    .review-memo.rm-compact .rm-sign-space { height: 12mm; }
    .review-memo.rm-compact .rm-opinion { height: 10mm; }
    """
}
