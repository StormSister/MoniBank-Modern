// The dashboard reads only the existing Modern API contract. No sample values,
// currency conversions, or Legacy endpoints are used here.
export const CURRENCIES = ['PLN', 'EUR', 'USD']
export const RECENT_TRANSACTION_LIMIT = 5

const text = (value) => String(value ?? '').trim()
export const optionalNumber = (value) => {
  if (value == null || text(value) === '') return null
  const number = Number(value)
  return Number.isFinite(number) ? number : null
}

// The saved Swagger declares arrays directly; z/OS Connect has also been
// observed returning an enclosing COBOL group, e.g. ML_CUSTOMERS.ML_CUSTOMER.
function cobolRows(value) {
  if (Array.isArray(value)) return value
  if (!value || typeof value !== 'object') return null
  const nested = Object.values(value).filter(Array.isArray)
  return nested.length === 1 ? nested[0] : null
}

function envelope(response, name, prefix) {
  const data = response?.[name]
  if (!data || typeof data !== 'object' || Array.isArray(data)) {
    throw new Error(`Unexpected mainframe response: ${name} is missing.`)
  }
  const code = text(data[`${prefix}_RESULT_CODE`])
  if (code !== '0000') {
    const detail = text(data[`${prefix}_ERROR_TEXT`])
    const sqlcode = text(data[`${prefix}_SQLCODE_TEXT`])
    throw new Error(`Mainframe result ${code || 'unknown'}${detail ? `: ${detail}` : ''}${sqlcode ? ` (SQLCODE ${sqlcode})` : ''}`)
  }
  return data
}

function populatedRows(data, prefix, arrayKey) {
  const count = optionalNumber(data[`${prefix}_RETURNED_COUNT`])
  if (!Number.isInteger(count) || count < 0) throw new Error('Invalid returned record count from mainframe.')
  if (count === 0) return []
  const rows = cobolRows(data[arrayKey])
  if (!rows || rows.length < count) throw new Error('Mainframe record array does not match the returned count.')
  return rows.slice(0, count)
}

export function parseTransactions(response) {
  const data = envelope(response, 'MBATXNCA', 'AT')
  // LISTTXNA orders by TXN_CREATED_AT DESC, TXN_ID DESC. Only the first page
  // is needed: it fetches at most ten, and we show only the first five.
  return populatedRows(data, 'AT', 'AT_TRANSACTIONS')
    .filter(row => text(row?.AT_TXN_ID))
    .slice(0, RECENT_TRANSACTION_LIMIT)
    .map(row => ({
      id: text(row.AT_TXN_ID),
      account: text(row.AT_ACCOUNT_ID),
      type: text(row.AT_TXN_TYPE),
      direction: text(row.AT_DIRECTION),
      status: text(row.AT_STATUS),
      currency: text(row.AT_CURRENCY),
      amount: optionalNumber(row.AT_AMOUNT),
      balance: optionalNumber(row.AT_BALANCE_AFTER),
      detail: text(row.AT_DETAIL),
      timestamp: text(row.AT_CREATED_AT),
    }))
}

export function parseReportPage(response, expectedDate) {
  const data = envelope(response, 'MBDAYCA', 'DR')
  const date = text(data.DR_BUSINESS_DATE)
  if (date !== expectedDate) throw new Error('Mainframe returned a report for a different business date.')
  const reports = populatedRows(data, 'DR', 'DR_REPORTS')
    .filter(row => text(row?.DR_CURRENCY))
    .map(row => ({
      currency: text(row.DR_CURRENCY),
      state: text(row.DR_STATE),
      result: text(row.DR_RSLT_CODE),
      requestId: text(row.DR_REQUEST_ID),
      closedAt: text(row.DR_CLOSED_AT),
      operations: optionalNumber(row.DR_OP_COUNT),
      deposits: optionalNumber(row.DR_DP_COUNT),
      depositAmount: optionalNumber(row.DR_DP_AMOUNT),
      withdrawals: optionalNumber(row.DR_WD_COUNT),
      withdrawalAmount: optionalNumber(row.DR_WD_AMOUNT),
      interest: optionalNumber(row.DR_IN_COUNT),
      interestAmount: optionalNumber(row.DR_IN_AMOUNT),
      customers: optionalNumber(row.DR_CUST_COUNT),
      active: optionalNumber(row.DR_ACTIVE_COUNT),
      inactive: optionalNumber(row.DR_INACT_COUNT),
      newCustomers: optionalNumber(row.DR_NEW_COUNT),
    }))
  const next = text(data.DR_HAS_MORE) === 'Y' ? text(data.DR_NEXT_CURRENCY) : null
  if (next === '') throw new Error('Mainframe returned an invalid report cursor.')
  return { reports, next }
}

export async function fetchDailyReportDetails(get, date, signal) {
  const expectedDate = date.replaceAll('-', '')
  if (!/^\d{8}$/.test(expectedDate)) throw new Error('Choose a valid business date.')
  const reports = new Map()
  const pages = []
  const visited = new Set()
  let after = null
  // Expected three supported currencies fit on one five-row page. Follow a
  // valid cursor only if needed (e.g. the bank adds other currencies later).
  for (let page = 0; page < 8; page++) {
    const query = new URLSearchParams({ date: expectedDate })
    if (after) query.set('afterCurrency', after)
    const path = `/api/zos/reports/daily?${query}`
    const response = await get(path, { signal })
    pages.push({ path, response })
    const result = parseReportPage(response, expectedDate)
    for (const row of result.reports) reports.set(row.currency, row)
    if (!result.next) return { reports, pages }
    if (!/^[A-Z]{3}$/.test(result.next) || visited.has(result.next) || (after && result.next <= after)) {
      throw new Error('Mainframe returned a repeated or invalid report cursor.')
    }
    visited.add(result.next)
    after = result.next
  }
  throw new Error('Report pagination safety limit reached; the complete report could not be loaded.')
}

export async function fetchDailyReports(get, date, signal) {
  return (await fetchDailyReportDetails(get, date, signal)).reports
}

export function customerSnapshot(reports) {
  // DAYRPT queries MBANK.CUSTOMERS globally, not by currency. Never add the
  // same customer's counts three times. If batch runs disagree, select none.
  const rows = [...reports.values()].filter(row => row.state === 'C')
  if (!rows.length) return { snapshot: null, inconsistent: false }
  const fields = ['customers', 'active', 'inactive', 'newCustomers']
  const snapshot = Object.fromEntries(fields.map(key => [key, rows[0][key]]))
  const inconsistent = rows.some(row => fields.some(key => row[key] !== snapshot[key]))
  return { snapshot: inconsistent ? null : snapshot, inconsistent }
}

export function localDateString(date = new Date()) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}

export function previousBusinessDate(now = new Date()) {
  const date = new Date(now)
  date.setDate(date.getDate() - 1)
  return localDateString(date)
}

export function timestampParts(value) {
  const stamp = text(value)
  // Db2's CHAR(TIMESTAMP) is YYYY-MM-DD-HH.MM.SS.ffffff; accept ISO-style
  // and compact forms too. Keep the recorded time, without guessing a zone.
  const db2 = stamp.match(/^(\d{4})-(\d{2})-(\d{2})[-T ](\d{2})[.:](\d{2})/)
  const compact = stamp.match(/^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})\d{2}$/)
  const match = db2 || compact
  return match ? { date: `${match[3]}.${match[2]}.${match[1]}`, time: `${match[4]}:${match[5]}` } : { date: stamp || '—', time: '' }
}
