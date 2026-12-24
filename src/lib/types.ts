export type ExpenseCalcMode = 'percent' | 'fixed'
export type ExpenseCapGroup = '40_1_2' | null
export type EvidenceCategory = 'expense' | 'personal_allowance' | 'other_deduction'
export type DepartmentKey = 'special' | 'field' | 'evidence' | 'intern'

export interface IncomeSourceInput {
  income_type: string
  gross_amount: number
  calc_mode: ExpenseCalcMode
  calc_rate?: number
  calc_cap?: number
  calc_amount?: number
  expense_cap_group?: ExpenseCapGroup
}

export interface TaxCalcResult {
  total_gross_income: number
  total_expense_deduction: number
  personal_allowance: number
  other_deduction: number
  net_income: number
  is_multi_income: boolean
  is_taxable: boolean
}

export interface DepartmentInfo {
  key: DepartmentKey
  label: string
  approved: boolean
}

export interface GameSettings {
  cheat_sheet_text: string
  tax_bracket_image_url: string | null
  nit_policy_text: string
  reference_text: string
  tax_threshold: number
}

export interface EvidenceCardPublic {
  slot_order: 1 | 2 | 3
  category: EvidenceCategory
  title: string
  description: string
  image_url: string | null
  deduction_amount: number
}

export interface GameCasePublic {
  id: string
  case_code: string
  client_name: string
  client_age: number
  client_occupation: string
  client_avatar_url: string | null
  question: string
  total_gross_income: number
  tax_threshold: number
  evidences: EvidenceCardPublic[]
}

export interface CaseReview {
  case_id: string
  case_code: string
  client_occupation: string
  client_avatar_url: string | null
  question: string
  total_gross_income: number
  total_expense_deduction: number
  personal_allowance: number
  other_deduction: number
  net_income: number
  tax_threshold: number
  is_taxable: boolean
  is_multi_income: boolean
  tax_form: string
  income_sources: Array<{
    income_type: string
    gross_amount: number
  }>
  tax_explanation: string
  filing_reason: string
  nit_policy_text: string
  reference_text: string
}

export interface ChecklistItem {
  id: string
  step_number: 1 | 2 | 3
  content: string
  sort_order: number
}

export interface ChecklistGroup {
  id: string
  name: string
  items: ChecklistItem[]
}

export interface StartGamePayload {
  session_id: string
  settings: GameSettings
  cases: GameCasePublic[]
}

export interface SubmitAnswerPayload {
  is_correct: boolean
  credibility_after: number
  review: CaseReview
}

export interface ReportInPayload {
  department: DepartmentInfo
  credibility: number
  correct_count: number
  total_time_sec: number
  reviews: CaseReview[]
  checklists: Array<{
    case_code: string
    group: ChecklistGroup
  }>
}
