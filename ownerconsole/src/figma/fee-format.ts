export const formatFee = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', minimumFractionDigits: 0, maximumFractionDigits: 2 })
/** Fee in rupees from the API's paise. */
export const feeOf = (plan: Record<string, any>): number => plan.pricePaise / 100
