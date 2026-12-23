//
//  ReviewMemo.swift
//  PDFGenerator
//
//  報價或調整公費審核單（A4 橫式）的輸入模型。
//
//  分工：呼叫端（OpportunityContext）負責業務規則與格式化——年度、四捨五入、千分位、民國日期、
//  「－」與留白、判定、送審原因都已算好，這裡收到的都是要印的字。本 target 只負責版面：
//  欄位排法、公費表一排或兩排（`FeeTableLayout`）、分頁、樣式。
//

import Foundation
// 對外 re-export Plot：消費端 `import ReviewMemoHTML` 即可取得 Renderable，不必另外宣告 Plot 相依。
@_exported import Plot

public struct ReviewMemo: Equatable, Sendable {
    public enum Body: Equatable, Sendable {
        case single(SingleCompanyBody)
        case group(GroupBody)
    }

    public let header: Header
    public let body: Body
    /// 送審原因，已排好，一行一條。
    public let reasons: [String]
    public let signature: Signature

    public init(header: Header, body: Body, reasons: [String], signature: Signature) {
        self.header = header
        self.body = body
        self.reasons = reasons
        self.signature = signature
    }
}

/// 表格裡的一格。
public enum Cell: Equatable, Sendable {
    /// 系統值（已格式化）。
    case text(String)
    /// 沒報、不適用：印「－」。
    case notApplicable
    /// 留白（要客服手寫的格子，或合計列不印的服務格）。
    case blank
    /// 合報：一組報價含多個服務。從這一欄開始合併 `span` 欄，只印組合價；`note` 印在下一行，例「（含 CTP）」「（含財簽）」。
    /// 金額本身不換行，`note` 可以換行。
    case merged(amount: String, note: String?, span: Int)
    /// 被前面 `merged` 合併掉的欄：不輸出 `<td>`。
    case spanned
    /// 不相鄰的合報被併入的欄：印「併入{服務名}」，例「併入記帳」。
    case absorbed(intoServiceName: String)
}

// MARK: - 抬頭

public struct Header: Equatable, Sendable {
    public enum Subject: Equatable, Sendable {
        /// 單家：設立狀態（已設立／非嘉威新設立／嘉威新設立）。
        case company(establishmentStatus: String)
        /// 集團：「{主要公司}等（N 家公司）」。
        case group(name: String)
    }

    public let subject: Subject
    public let firm: String
    public let applicant: String
    /// 民國 yyy/MM/dd。
    public let appliedOn: String
    /// 「第二級審核」或「第一級審核」。
    public let reviewLevel: String
    /// 判定簡稱；只有單家印在抬頭（集團印在主表）。
    public let verdict: String
    /// 核決人員，例「分所CPA／協理」。
    public let approver: String
    /// 「立案審核」或「成交審核」。
    public let reviewKind: String
    /// 送審編號，例「3F9A2C1E」。
    public let submissionCode: String

    public init(subject: Subject, firm: String, applicant: String, appliedOn: String, reviewLevel: String,
                verdict: String, approver: String, reviewKind: String, submissionCode: String) {
        self.subject = subject
        self.firm = firm
        self.applicant = applicant
        self.appliedOn = appliedOn
        self.reviewLevel = reviewLevel
        self.verdict = verdict
        self.approver = approver
        self.reviewKind = reviewKind
        self.submissionCode = submissionCode
    }
}

// MARK: - 單家

public struct SingleCompanyBody: Equatable, Sendable {
    public let company: CompanyTable
    public let fees: FeeTable

    public init(company: CompanyTable, fees: FeeTable) {
        self.company = company
        self.fees = fees
    }
}

/// 單家公司資料表（規格 5.1）。
public struct CompanyTable: Equatable, Sendable {
    /// 一個年度一列：已設立兩列（去年、今年預估），新設立與設立中一列。
    public struct YearRow: Equatable, Sendable {
        /// 例「114」「115預估」。
        public let year: String
        public let revenue: Cell
        /// 資產總額或資本額；只有第一列有值，其餘列 `.blank`。
        public let capital: Cell
        /// 進項區間；只有第一列有值，其餘列 `.blank`。
        public let purchaseEvidence: Cell

        public init(year: String, revenue: Cell, capital: Cell, purchaseEvidence: Cell) {
            self.year = year
            self.revenue = revenue
            self.capital = capital
            self.purchaseEvidence = purchaseEvidence
        }
    }

    public let name: String
    public let businessId: String
    public let industry: String
    /// 例「查帳/有成本」；沒有記帳服務時只有申報方式。
    public let filing: String
    public let years: [YearRow]
    /// 例「11%」；缺資料時 `.blank`。
    public let revenueChange: Cell
    /// 「資產總額」「實收資本額」「登記資本額」或「資本額」。
    public let capitalLabel: String
    /// 「資產變動」或「變動」。
    public let capitalChangeLabel: String

    public init(name: String, businessId: String, industry: String, filing: String, years: [YearRow],
                revenueChange: Cell, capitalLabel: String, capitalChangeLabel: String) {
        self.name = name
        self.businessId = businessId
        self.industry = industry
        self.filing = filing
        self.years = years
        self.revenueChange = revenueChange
        self.capitalLabel = capitalLabel
        self.capitalChangeLabel = capitalChangeLabel
    }
}

/// 公費表印的服務欄（規格 4.3：只印這四種）。
public enum ServiceColumn: Equatable, Sendable, CaseIterable {
    case accounting
    case taxAudit
    case financialAudit
    case reformFee

    var title: String {
        switch self {
        case .accounting: "記帳\n(單月)"
        case .taxAudit: "稅簽"
        case .financialAudit: "財簽"
        case .reformFee: "整理費"
        }
    }
}

/// 單家公費表（規格 5.2、7.2）。
public struct FeeTable: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// 立案：標準｜前手／目前｜實際報價。
        case opening
        /// 成交：一律兩排，標準｜前手／目前 ／ 立案報價｜成交報價。
        case dealClose
    }

    public let kind: Kind
    public let serviceColumns: [ServiceColumn]
    public let planNames: [String]
    /// 立案：[標準, 前手／目前, 實際報價]；成交：[標準, 前手／目前, 立案報價, 成交報價]。
    public let sections: [FeeSection]
    /// 印在公費表下方的註記，一行一條（例：成交時「立案折數以立案時的標準合計 222,000 計算」）；空＝不印。
    public let notes: [String]

    public init(kind: Kind, serviceColumns: [ServiceColumn], planNames: [String], sections: [FeeSection], notes: [String] = []) {
        self.kind = kind
        self.serviceColumns = serviceColumns
        self.planNames = planNames
        self.sections = sections
        self.notes = notes
    }
}

public struct FeeSection: Equatable, Sendable {
    public struct Row: Equatable, Sendable {
        /// 一欄一個，順序同 `FeeTable.serviceColumns`；被合併的欄是 `.spanned`。
        public let services: [Cell]
        public let total: Cell
        /// 折數；標準區是 nil（兩排時範本自己印「－」）。
        public let ratio: Cell?

        public init(services: [Cell], total: Cell, ratio: Cell?) {
            self.services = services
            self.total = total
            self.ratio = ratio
        }
    }

    public struct Totals: Equatable, Sendable {
        public let total: Cell
        public let ratio: Cell?

        public init(total: Cell, ratio: Cell?) {
            self.total = total
            self.ratio = ratio
        }
    }

    public let title: String
    /// 每個規劃一列，順序同 `FeeTable.planNames`。
    public let rows: [Row]
    /// 多規劃印合計時的合計列；nil＝不印合計列。
    public let totals: Totals?
    /// 收費月份那一格；nil＝整份都沒有記帳，不印收費月份列。
    public let months: Cell?

    public init(title: String, rows: [Row], totals: Totals?, months: Cell?) {
        self.title = title
        self.rows = rows
        self.totals = totals
        self.months = months
    }
}

// MARK: - 集團

public struct GroupBody: Equatable, Sendable {
    public let kind: FeeTable.Kind
    public let companies: [GroupCompanyRow]
    /// 集團合計列；nil＝不印（客服選二選一方案）。
    public let total: GroupCompanyRow?
    /// 收入結構比較；nil＝不印，送審原因改成整列寬。
    public let revenueStructure: RevenueStructure?
    /// 印在主表下方的註記，一行一條（例：「序1 立案折數以立案時的標準合計 222,000 計算」）；空＝不印。
    public let notes: [String]

    public init(kind: FeeTable.Kind, companies: [GroupCompanyRow], total: GroupCompanyRow?, revenueStructure: RevenueStructure?, notes: [String] = []) {
        self.kind = kind
        self.companies = companies
        self.total = total
        self.revenueStructure = revenueStructure
        self.notes = notes
    }
}

/// 集團主表的一家公司（或二選一時的一個規劃）；合計列也用這個型別（`sequence`、`name` 由範本忽略）。
public struct GroupCompanyRow: Equatable, Sendable {
    public struct YearRow: Equatable, Sendable {
        public let year: String
        public let revenue: Cell

        public init(year: String, revenue: Cell) {
            self.year = year
            self.revenue = revenue
        }
    }

    /// 報價金額與折數：立案一組（報價後），成交兩組（立案、成交）。
    public struct Quote: Equatable, Sendable {
        public let total: Cell
        public let ratio: Cell

        public init(total: Cell, ratio: Cell) {
            self.total = total
            self.ratio = ratio
        }
    }

    public let sequence: String
    /// 已含設立狀態與規劃名稱，例「晨光創意有限公司（嘉威新設立）」。
    public let name: String
    public let industry: String
    public let filing: String
    public let years: [YearRow]
    public let revenueChange: Cell
    public let standardTotal: Cell
    public let quotes: [Quote]
    public let verdict: String
    public let reviewLevel: String

    public init(sequence: String, name: String, industry: String, filing: String, years: [YearRow], revenueChange: Cell,
                standardTotal: Cell, quotes: [Quote], verdict: String, reviewLevel: String) {
        self.sequence = sequence
        self.name = name
        self.industry = industry
        self.filing = filing
        self.years = years
        self.revenueChange = revenueChange
        self.standardTotal = standardTotal
        self.quotes = quotes
        self.verdict = verdict
        self.reviewLevel = reviewLevel
    }
}

/// 收入結構比較（全年；規格 6.2、7.3）。
public struct RevenueStructure: Equatable, Sendable {
    public struct Row: Equatable, Sendable {
        /// 例「記帳＋扣繳＋結算(×14)」「稅簽」。
        public let label: String
        public let standard: Cell
        /// 立案一格（報價後），成交兩格（立案、成交）。
        public let quotes: [Cell]

        public init(label: String, standard: Cell, quotes: [Cell]) {
            self.label = label
            self.standard = standard
            self.quotes = quotes
        }
    }

    public let rows: [Row]
    public let total: Row

    public init(rows: [Row], total: Row) {
        self.rows = rows
        self.total = total
    }
}

// MARK: - 簽核區

public struct Signature: Equatable, Sendable {
    public enum SecondLevel: Equatable, Sendable {
        /// 留空手寫。
        case handwritten
        /// 第二級已同意：帶系統紀錄。`date` 例「115 年 12 月 11 日」；`note` 空時不印同意原因那行。
        case systemApproved(name: String, note: String?, date: String)
        /// 送審人自己有二級權限、二級被遮罩：簽名格印「（申請人具二級權限，免二級審核）」。
        case waivedForApplicant
    }

    public let secondLevel: SecondLevel
    /// 需要一級審核時有第一級欄（四欄），否則三欄。
    public let includesFirstLevel: Bool

    public init(secondLevel: SecondLevel, includesFirstLevel: Bool) {
        self.secondLevel = secondLevel
        self.includesFirstLevel = includesFirstLevel
    }
}
