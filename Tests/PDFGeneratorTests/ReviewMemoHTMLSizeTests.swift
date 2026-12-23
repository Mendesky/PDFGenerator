import Foundation
import Testing
@testable import PDFGenerator
@testable import ReviewMemoHTML

// 規格 11.2：PDFGenerator 把 HTML 當單一命令列參數（`--main=<html>`）傳給 python。
// Linux 單一參數上限 MAX_ARG_STRLEN＝131,072 bytes（含結尾 NUL）；macOS 沒有單一參數的上限，
// 所以本機跑得過不能當證明，這裡直接量 bytes。超過一半（65,536）要回報 PM，不自己改共用的傳參方式。

private let linuxSingleArgumentLimit = 131_072

/// 傳給 python 的每一個參數的 bytes（`--main=`、每個 `--stylesheet=`），與 PDFGenerator.generate 的組法相同。
private func argumentSizes(_ memo: ReviewMemo) -> (main: Int, largestStylesheet: Int) {
    let generator = PDFGenerator(mainHtml: ReviewMemoDocument(memo: memo))
    let main = "--main=\(generator.mainHtml)".utf8.count + 1
    let largestStylesheet = generator.stylesheets.map { "--stylesheet=\($0)".utf8.count + 1 }.max() ?? 0
    return (main, largestStylesheet)
}

@Test(arguments: [
    ("集團 10 家×3 規劃 立案 二選一", ReviewMemoFixtures.groupAtScale(companyCount: 10, plansPerCompany: 3, kind: .opening)),
    ("集團 10 家×3 規劃 成交 二選一", ReviewMemoFixtures.groupAtScale(companyCount: 10, plansPerCompany: 3, kind: .dealClose)),
    ("單家最壞", ReviewMemoFixtures.singleWorst),
])
func worstCaseHtmlFitsInOneLinuxCommandLineArgument(name: String, memo: ReviewMemo) {
    let sizes = argumentSizes(memo)
    print("審核單 HTML 大小｜\(name)｜--main= \(sizes.main) bytes｜最大的 --stylesheet= \(sizes.largestStylesheet) bytes｜上限 \(linuxSingleArgumentLimit)")

    #expect(sizes.main < linuxSingleArgumentLimit)
    #expect(sizes.largestStylesheet < linuxSingleArgumentLimit)
}
