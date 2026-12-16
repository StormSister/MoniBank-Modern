import { timestampParts } from './dashboardData.js'

const number = new Intl.NumberFormat('en-GB', { maximumFractionDigits: 0 })
const money = new Intl.NumberFormat('en-GB', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
export const countText = value => value == null ? '—' : number.format(value)
export const moneyText = (value, currency) => value == null ? '—' : money.format(value) + (currency ? ' ' + currency : '')
export const stampText = value => {
  const { date, time } = timestampParts(value)
  return [date, time].filter(Boolean).join(' ')
}
export const typeText = type => ({ DP: 'Deposit', WD: 'Withdrawal', IN: 'Interest', TR: 'Transfer' })[type] || type || '—'
export const statusText = status => ({ A: 'Active', I: 'Inactive', C: 'Completed' })[status] || status || '—'
