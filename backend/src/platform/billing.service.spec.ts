import { accessLevel, cyclePrice } from './billing.service';

describe('billing rules', () => {
  const plan = { monthlyPricePaise: 99_900, cycleDiscounts: { quarterly: 5, half_yearly: 10, annual: 20 } };
  it('prices a cycle with its discount', () => {
    expect(cyclePrice(plan, 'monthly')).toBe(99_900);
    expect(cyclePrice(plan, 'quarterly')).toBe(284_715);
    expect(cyclePrice(plan, 'annual')).toBe(959_040);
  });
  it('gives access by status and subscription state', () => {
    expect(accessLevel('active', 'trialing')).toBe('full');
    expect(accessLevel('active', 'past_due')).toBe('full');
    expect(accessLevel('active', 'grace')).toBe('read_only');
    expect(accessLevel('active', 'suspended')).toBe('blocked');
    expect(accessLevel('suspended', 'active')).toBe('blocked');
    expect(accessLevel('pending_approval', 'trialing')).toBe('blocked');
  });
});
