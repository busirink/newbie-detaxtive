import type { DepartmentInfo, IncomeSourceInput, TaxCalcResult } from './types'

export const DEFAULT_TAX_THRESHOLD = 150_000
export const SHARED_40_1_2_EXPENSE_CAP = 100_000
export const MAX_CHECKLIST_ITEMS = 7

/**
 * คำนวณเงินได้สุทธิและสถานะการเสียภาษี
 * - รองรับรายได้หลายแหล่ง (multi-income)
 * - คุมเพดานค่าใช้จ่ายร่วม 100,000 บาทสำหรับกลุ่ม 40(1) และ 40(2)
 * - เงินได้สุทธิไม่ต่ำกว่า 0 บาท
 * - เกิน tax_threshold (> 150,000) จึงต้องเสียภาษี
 */
export function calculateCaseTax(
  sources: IncomeSourceInput[],
  personalAllowance: number,
  otherDeduction: number,
  threshold: number = DEFAULT_TAX_THRESHOLD,
): TaxCalcResult {
  const safeSources = sources.map((src) => ({
    ...src,
    gross_amount: Math.max(0, src.gross_amount || 0),
  }))

  const totalGrossIncome = safeSources.reduce((sum, s) => sum + s.gross_amount, 0)

  let shared4012RawExpense = 0
  let otherCappedExpense = 0

  for (const src of safeSources) {
    const rawExpense =
      src.calc_mode === 'percent'
        ? (src.gross_amount * Math.max(0, Math.min(100, src.calc_rate ?? 0))) / 100
        : Math.max(0, src.calc_amount ?? 0)

    if (src.expense_cap_group === '40_1_2') {
      shared4012RawExpense += rawExpense
    } else {
      const cap = src.calc_cap != null ? Math.max(0, src.calc_cap) : Number.POSITIVE_INFINITY
      otherCappedExpense += Math.min(rawExpense, cap)
    }
  }

  const shared4012Capped = Math.min(shared4012RawExpense, SHARED_40_1_2_EXPENSE_CAP)
  const totalExpenseDeduction = Math.round(shared4012Capped + otherCappedExpense)
  const safePersonal = Math.max(0, Math.round(personalAllowance || 0))
  const safeOther = Math.max(0, Math.round(otherDeduction || 0))

  const netIncome = Math.max(0, Math.round(totalGrossIncome - totalExpenseDeduction - safePersonal - safeOther))

  return {
    total_gross_income: Math.round(totalGrossIncome),
    total_expense_deduction: totalExpenseDeduction,
    personal_allowance: safePersonal,
    other_deduction: safeOther,
    net_income: netIncome,
    is_multi_income: safeSources.length > 1,
    is_taxable: netIncome > threshold,
  }
}

/**
 * แปลงยอดเงินปัจจุบันเป็นความกว้างแถบ (%) โดยวางธงแดง (150,000) คงที่ไว้ที่ 50%
 * - ช่วง 0 ถึง threshold -> 0% ถึง 50%
 * - ช่วงเกิน threshold -> 50% ถึง 100% โดยปรับ upper_span ตามรายได้เริ่มต้นเพื่อให้แถบลดลงชัดเจน
 */
export function mapAmountToBarPercent(
  currentAmount: number,
  totalGrossIncome: number,
  threshold: number = DEFAULT_TAX_THRESHOLD,
): number {
  const safeCurrent = Math.max(0, currentAmount)
  if (safeCurrent <= threshold) {
    return (safeCurrent / threshold) * 50
  }

  const upperSpan = Math.max(threshold, totalGrossIncome - threshold)
  const ratio = Math.min(1, (safeCurrent - threshold) / upperSpan)
  return 50 + ratio * 50
}

/**
 * จัดแผนกตามคะแนนความน่าเชื่อถือคงเหลือ
 */
export function getDepartment(credibility: number): DepartmentInfo {
  if (credibility >= 100) {
    return { key: 'special', label: 'แผนกสืบสวนคดีพิเศษ', approved: true }
  }
  if (credibility >= 80) {
    return { key: 'field', label: 'แผนกปฏิบัติการภาคสนาม', approved: true }
  }
  if (credibility >= 60) {
    return { key: 'evidence', label: 'แผนกรวบรวมหลักฐาน', approved: true }
  }
  return { key: 'intern', label: 'แผนกนักสืบภาษีฝึกงาน', approved: false }
}
