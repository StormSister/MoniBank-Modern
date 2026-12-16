import { optionalNumber } from './dashboardData.js'
const text = value => String(value ?? '').trim()

export function validDate(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false
  const parsed = new Date(value + 'T00:00:00Z')
  return !Number.isNaN(parsed.getTime()) && parsed.toISOString().slice(0, 10) === value
}

export function parseStatement(response, criteria) {
  const page = response?.MBSTMCA
  if (!page || typeof page !== 'object') throw new Error('Statement response is missing its expected envelope.')
  if (text(page.SM_RESULT_CODE) !== '0000') {
    throw new Error(`Mainframe result ${text(page.SM_RESULT_CODE) || 'unknown'}: ${text(page.SM_ERROR_TEXT) || 'Statement unavailable'}${text(page.SM_SQLCODE_TEXT) ? ' (SQLCODE ' + text(page.SM_SQLCODE_TEXT) + ')' : ''}`)
  }
  if (text(page.SM_ACCOUNT_ID) !== criteria.accountId ||
    text(page.SM_FROM_DATE) !== criteria.fromDate || text(page.SM_TO_DATE) !== criteria.toDate) {
    throw new Error('Mainframe returned a statement for a different account or date range.')
  }
  const count = optionalNumber(page.SM_RETURNED_COUNT)
  if (!Number.isInteger(count) || count < 0 || count > 10) throw new Error('Invalid statement record count.')
  const group = page.SM_TRANSACTIONS
  const rows = Array.isArray(group) ? group : group?.SM_TRANSACTION
  if (count && (!Array.isArray(rows) || rows.length < count)) throw new Error('Incomplete statement transaction list.')
  const transactions = (Array.isArray(rows) ? rows : []).slice(0, count).map(row => ({
    id: text(row.SM_TXN_ID), type: text(row.SM_TXN_TYPE),
    direction: text(row.SM_DIRECTION), status: text(row.SM_STATUS),
    currency: text(row.SM_TXN_CURRENCY), amount: optionalNumber(row.SM_AMOUNT),
    balance: optionalNumber(row.SM_BALANCE_AFTER), detail: text(row.SM_DETAIL),
    source: text(row.SM_SOURCE_ID), requestId: text(row.SM_REQUEST_ID), timestamp: text(row.SM_CREATED_AT),
  }))
  if (transactions.some(row => !row.id)) throw new Error('Statement contains a missing transaction identifier.')
  const more = text(page.SM_HAS_MORE)
  if (more !== 'Y' && more !== 'N') throw new Error('Invalid statement pagination flag.')
  const next = more === 'Y' ? { startTs: text(page.SM_NEXT_TS), startId: text(page.SM_NEXT_ID) } : null
  if (next && (!count || !next.startTs || next.startTs.length > 26 || !/^[A-Za-z0-9]{1,13}$/.test(next.startId))) {
    throw new Error('Mainframe returned an invalid statement pagination cursor.')
  }
  return {
    currency: text(page.SM_CURRENCY), status: text(page.SM_ACCOUNT_STATUS),
    customer: text(page.SM_CUSTOMER_ID), iban: text(page.SM_IBAN),
    opening: optionalNumber(page.SM_OPENING_BAL), closing: optionalNumber(page.SM_CLOSING_BAL),
    credits: optionalNumber(page.SM_CREDIT_TOTAL), debits: optionalNumber(page.SM_DEBIT_TOTAL),
    creditCount: optionalNumber(page.SM_CREDIT_COUNT), debitCount: optionalNumber(page.SM_DEBIT_COUNT),
    transactions, next,
  }
}

export async function fetchStatementPage(get, criteria, cursor, signal) {
  const { accountId, fromDate, toDate } = criteria
  if (!/^[A-Za-z0-9]{1,13}$/.test(accountId) || !validDate(fromDate) || !validDate(toDate) || fromDate > toDate) {
    throw new Error('Select an account and a valid date range.')
  }
  const query = new URLSearchParams({ fromDate, toDate })
  if (cursor) {
    query.set('startTs', cursor.startTs)
    query.set('startId', cursor.startId)
  }
  const path = '/api/zos/accounts/' + encodeURIComponent(accountId) + '/statement?' + query
  const response = await get(path, { signal })
  return { ...parseStatement(response, criteria), path, response }
}
