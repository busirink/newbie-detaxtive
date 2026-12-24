import { describe, expect, it } from 'vitest'
import { calculateCaseTax, getDepartment, mapAmountToBarPercent } from '@/lib/tax'

describe('calculateCaseTax', () => {
  it('calculates Case 1 (tutoring 40(2), 105,000 THB) accurately', () => {
    const result = calculateCaseTax(
      [
        {
          income_type: '40(2)',
          gross_amount: 105_000,
          calc_mode: 'percent',
          calc_rate: 50,
          expense_cap_group: '40_1_2',
        },
      ],
      60_000,
      0,
    )

    expect(result.total_gross_income).toBe(105_000)
    expect(result.total_expense_deduction).toBe(52_500)
    expect(result.net_income).toBe(0)
    expect(result.is_multi_income).toBe(false)
    expect(result.is_taxable).toBe(false)
  })

  it('caps combined 40(1) + 40(2) expenses at 100,000 THB for multi-income cases', () => {
    const result = calculateCaseTax(
      [
        {
          income_type: '40(1)',
          gross_amount: 150_000,
          calc_mode: 'percent',
          calc_rate: 50,
          expense_cap_group: '40_1_2',
        },
        {
          income_type: '40(2)',
          gross_amount: 120_000,
          calc_mode: 'percent',
          calc_rate: 50,
          expense_cap_group: '40_1_2',
        },
      ],
      60_000,
      0,
    )

    // raw expenses = 75,000 + 60,000 = 135,000 -> capped at 100,000
    expect(result.total_gross_income).toBe(270_000)
    expect(result.total_expense_deduction).toBe(100_000)
    expect(result.net_income).toBe(110_000)
    expect(result.is_multi_income).toBe(true)
    expect(result.is_taxable).toBe(false)
  })

  it('treats net_income === 150,000 as non-taxable and 150,001 as taxable', () => {
    const atBoundary = calculateCaseTax(
      [
        {
          income_type: '40(1)',
          gross_amount: 310_000,
          calc_mode: 'percent',
          calc_rate: 50,
          expense_cap_group: '40_1_2',
        },
      ],
      60_000,
      0,
    )
    expect(atBoundary.net_income).toBe(150_000)
    expect(atBoundary.is_taxable).toBe(false)

    const aboveBoundary = calculateCaseTax(
      [
        {
          income_type: '40(1)',
          gross_amount: 310_001,
          calc_mode: 'percent',
          calc_rate: 50,
          expense_cap_group: '40_1_2',
        },
      ],
      60_000,
      0,
    )
    expect(aboveBoundary.net_income).toBe(150_001)
    expect(aboveBoundary.is_taxable).toBe(true)
  })
})

describe('mapAmountToBarPercent', () => {
  it('places 150,000 THB red flag at exactly 50% and shrinks high incomes cleanly', () => {
    expect(mapAmountToBarPercent(0, 105_000)).toBe(0)
    expect(mapAmountToBarPercent(105_000, 105_000)).toBe(35)
    expect(mapAmountToBarPercent(150_000, 300_000)).toBe(50)
    expect(mapAmountToBarPercent(600_000, 600_000)).toBe(100)

    const shrunk = mapAmountToBarPercent(450_000, 600_000)
    expect(shrunk).toBeGreaterThan(50)
    expect(shrunk).toBeLessThan(100)
  })
})

describe('getDepartment', () => {
  it('maps credibility scores to the 4 departments and approval status', () => {
    expect(getDepartment(100)).toEqual({ key: 'special', label: 'แผนกสืบสวนคดีพิเศษ', approved: true })
    expect(getDepartment(80)).toEqual({ key: 'field', label: 'แผนกปฏิบัติการภาคสนาม', approved: true })
    expect(getDepartment(60)).toEqual({ key: 'evidence', label: 'แผนกรวบรวมหลักฐาน', approved: true })
    expect(getDepartment(40)).toEqual({ key: 'intern', label: 'แผนกนักสืบภาษีฝึกงาน', approved: false })
    expect(getDepartment(0)).toEqual({ key: 'intern', label: 'แผนกนักสืบภาษีฝึกงาน', approved: false })
  })
})
