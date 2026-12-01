import { describe, expect, it } from 'vitest'
import { calculateAge, formatCurrency, initials } from './utils'

describe('utils', () => {
  it('calculates age', () => {
    expect(calculateAge('2000-01-01')).toBeGreaterThan(20)
    expect(calculateAge('invalid')).toBeNull()
  })
  it('formats PEN currency', () => {
    expect(formatCurrency(120)).toMatch(/120|S\//)
  })
  it('creates initials', () => {
    expect(initials('Ana Maria Perez')).toBe('AM')
  })
})