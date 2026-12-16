import { optionalNumber } from './dashboardData.js'

const text = (value) => String(value ?? '').trim()

// LISTACC returns a maximum of ten accounts per page and a keyset cursor.
export function parseAccountPage(response) {
  const page = response?.MBLACCCA
  if (!page || typeof page !== 'object') throw new Error('Invalid accounts response: MBLACCCA is missing.')
  if (text(page.MA_RESULT_CODE) !== '0000') {
    throw new Error(`Accounts could not be loaded: ${text(page.MA_ERROR_TEXT) || text(page.MA_RESULT_CODE) || 'Unknown mainframe result'}`)
  }
  const count = Number(page.MA_RETURNED_COUNT)
  if (page.MA_RETURNED_COUNT == null || text(page.MA_RETURNED_COUNT) === '' || !Number.isInteger(count) || count < 0 || count > 10) {
    throw new Error('Invalid account count returned by the mainframe.')
  }
  const group = page.MA_ACCOUNTS
  const rows = Array.isArray(group) ? group : group?.MA_ACCOUNT
  if (count > 0 && (!Array.isArray(rows) || rows.length < count)) {
    throw new Error('Incomplete account list returned by the mainframe.')
  }
  const accounts = (Array.isArray(rows) ? rows : []).slice(0, count).map(row => ({
    id: text(row?.MA_ACCOUNT_ID),
    customer: text(row?.MA_CUSTOMER_ID),
    iban: text(row?.MA_IBAN),
    currency: text(row?.MA_CURRENCY),
    status: text(row?.MA_STATUS),
    balance: optionalNumber(row?.MA_BALANCE),
    overdraft: optionalNumber(row?.MA_OVERDRAFT),
    blocked: optionalNumber(row?.MA_BLOCKED),
  }))
  if (accounts.some(row => !/^[A-Za-z0-9]{1,13}$/.test(row.id))) {
    throw new Error('Invalid account identifier returned by the mainframe.')
  }
  const hasMore = text(page.MA_HAS_MORE)
  if (hasMore !== 'Y' && hasMore !== 'N') throw new Error('Invalid accounts pagination flag.')
  const next = hasMore === 'Y' ? text(page.MA_NEXT_ID) : null
  if (hasMore === 'Y' && (!next || !count)) throw new Error('Missing accounts pagination cursor.')
  return { accounts, next }
}

export async function fetchAccounts(get, signal) {
  const accounts = new Map()
  const visited = new Set()
  let cursor = null
  // Do not silently show a partial list if the upstream cursor loops or
  // the demo's explicit 1,000-page safety limit is hit.
  for (let i = 0; i < 1000; i++) {
    const path = '/api/zos/accounts' + (cursor ? '?' + new URLSearchParams({ after: cursor }) : '')
    const { accounts: rows, next } = parseAccountPage(await get(path, { signal }))
    for (const row of rows) accounts.set(row.id, row)
    if (!next) return [...accounts.values()]
    if (!/^[A-Za-z0-9]{1,13}$/.test(next) || visited.has(next) || (cursor && next <= cursor)) throw new Error('Account pagination repeated or returned an invalid cursor.')
    visited.add(next)
    cursor = next
  }
  throw new Error('Too many account pages. The account list could not be loaded completely.')
}

export function eligibleTargets(accounts, sourceId) {
  const source = accounts.find(account => account.id === sourceId)
  return source ? accounts.filter(account => account.id !== source.id && account.currency === source.currency) : []
}

export async function fetchActiveAccounts(get, signal) {
  return (await fetchAccounts(get, signal)).filter(row => row.status === 'A' && row.currency)
}

// The customer registry exposes IDs and names. Join on MA_CUSTOMER_ID =
// ML_CUSTOMER_ID, never on a display name (names need not be unique).
export function parseCustomerPage(response) {
  const page = response?.MBLISTCA
  if (!page || typeof page !== 'object') throw new Error('Invalid customer list response.')
  if (text(page.ML_RESULT_CODE) !== '0000') throw new Error(text(page.ML_ERROR_TEXT) || 'Mainframe customer list error.')
  const count = Number(page.ML_RETURNED_COUNT)
  if (page.ML_RETURNED_COUNT == null || text(page.ML_RETURNED_COUNT) === '' || !Number.isInteger(count) || count < 0 || count > 10) {
    throw new Error('Invalid customer count.')
  }
  const group = page.ML_CUSTOMERS
  const rows = Array.isArray(group) ? group : group?.ML_CUSTOMER
  if (count > 0 && (!Array.isArray(rows) || rows.length < count)) throw new Error('Incomplete customer list.')
  const customers = (Array.isArray(rows) ? rows : []).slice(0, count).map(row => ({
    id: text(row?.ML_CUSTOMER_ID),
    firstName: text(row?.ML_FIRST_NAME), lastName: text(row?.ML_LAST_NAME),
    status: text(row?.ML_STATUS), country: text(row?.ML_COUNTRY),
  }))
  if (customers.some(row => !/^[A-Za-z0-9]{1,13}$/.test(row.id))) throw new Error('Invalid customer identifier.')
  const hasMore = text(page.ML_HAS_MORE)
  if (hasMore !== 'Y' && hasMore !== 'N') throw new Error('Invalid customer pagination flag.')
  const next = hasMore === 'Y' ? text(page.ML_NEXT_ID) : null
  if (hasMore === 'Y' && (!next || !count)) throw new Error('Missing customer pagination cursor.')
  return { customers, next }
}

async function fetchCustomers(get, signal) {
  const customers = new Map()
  const visited = new Set()
  let cursor = null
  for (let i = 0; i < 1000; i++) {
    const { customers: rows, next } = parseCustomerPage(await get('/api/zos/customers' + (cursor ? '?' + new URLSearchParams({ after: cursor }) : ''), { signal }))
    for (const row of rows) customers.set(row.id, row)
    if (!next) return customers
    if (!/^[A-Za-z0-9]{1,13}$/.test(next) || visited.has(next) || (cursor && next <= cursor)) throw new Error('Customer pagination repeated or returned an invalid cursor.')
    visited.add(next)
    cursor = next
  }
  throw new Error('Too many customer pages to complete the account name index.')
}

// Opening an account requires an existing active customer (ADDACCTC).
export async function fetchCustomerDirectory(get, signal, { activeOnly = false } = {}) {
  const customers = await fetchCustomers(get, signal)
  const rows = [...customers.values()]
    .filter(row => !activeOnly || row.status === 'A')
    .map(row => ({ ...row, customerName: [row.firstName, row.lastName].filter(Boolean).join(' ') }))
  return { rows, warning: '' }
}

export async function fetchAccountDirectory(get, signal, { activeOnly = false } = {}) {
  const [accounts, customerResult] = await Promise.all([
    fetchAccounts(get, signal),
    fetchCustomers(get, signal).then(customers => ({ customers, warning: '' })).catch(error => {
      if (signal?.aborted || error.name === 'AbortError') throw error
      return { customers: new Map(), warning: 'Customer names are unavailable. Search by account ID, IBAN, customer ID or currency until the customer registry is available.' }
    }),
  ])
  const rows = accounts.filter(row => !activeOnly || (row.status === 'A' && row.currency)).map(account => {
    const customer = customerResult.customers.get(account.customer)
    return { ...account, customerName: customer ? [customer.firstName, customer.lastName].filter(Boolean).join(' ') : '' }
  })
  return { rows, warning: customerResult.warning }
}

const normalize = value => text(value).toLocaleLowerCase('en').normalize('NFD')
  .replace(/\p{Diacritic}/gu, '').replaceAll('ł', 'l')

export function matchingAccounts(accounts, phrase, selectedId) {
  const terms = normalize(phrase).split(/\s+/).filter(Boolean)
  return accounts.filter(account => {
    if (account.id === selectedId || !terms.length) return true
    const haystack = normalize([account.id, account.iban, account.iban?.replace(/\s/g, ''), account.customer, account.customerName, account.currency, account.country].join(' '))
    return terms.every(term => haystack.includes(term))
  })
}
