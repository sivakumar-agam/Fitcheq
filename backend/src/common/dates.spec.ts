import { addDays, addMonths, financialYear, today } from './dates';

describe('dates', () => {
  it('clamps month ends', () => {
    expect(addMonths('2027-01-31', 1)).toBe('2027-02-28');
    expect(addMonths('2028-01-31', 1)).toBe('2028-02-29');
    expect(addMonths('2026-12-18', 3)).toBe('2027-03-18');
    expect(addMonths('2026-11-30', 12)).toBe('2027-11-30');
  });
  it('adds days across months', () => {
    expect(addDays('2026-12-30', 3)).toBe('2027-01-02');
  });
  it('uses the Indian financial year', () => {
    expect(financialYear('2026-03-31')).toBe('2025-26');
    expect(financialYear('2026-04-01')).toBe('2026-27');
    expect(financialYear('2026-12-18')).toBe('2026-27');
  });
  it('reads the date in India time', () => {
    expect(today(new Date('2026-12-18T19:00:00Z'))).toBe('2026-12-19');
  });
});
