import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { ArrowRight, ChevronLeft, ChevronRight, RefreshCw, LockKeyhole, Banknote } from 'lucide-react'
import { Link } from 'react-router-dom'
import Button from '../components/ui/Button.jsx'
import Panel from '../components/ui/Panel.jsx'
import Notice from '../components/ui/Notice.jsx'
import FormField, { Input, Select } from '../components/ui/FormField.jsx'
import { apiGet, apiPost, apiPut, apiPatch } from '../lib/api.js'
import contract from './contract.json'
import AccountSelector from './AccountSelector.jsx'
import PostingReceipt from './PostingReceipt.jsx'
import { fetchAccountDirectory, fetchCustomerDirectory, eligibleTargets } from './accountOptions.js'
import { optionalNumber } from './dashboardData.js'
import { moneyText, statusText, typeText } from './readPresentation.js'

// Operation names, request envelopes, and field lengths are generated from the
// supplied Swagger. The UI must not alter an upstream CA_*, AA_*, etc. field.
const pages = {
  customers: {
    label: 'Customers', description: 'Db2 customer registry and status management',
    list: 'getMoniBank_LISTCUSC',
    actions: ['postMoniBank_ADDCUSTC', 'getCustomer', 'putMoniBank_SETCUSTC'],
    columns: ['ML_CUSTOMER_ID', 'ML_FIRST_NAME', 'ML_LAST_NAME', 'ML_COUNTRY', 'ML_STATUS'],
  },
  accounts: {
    label: 'Accounts', description: 'Db2 account registry and status management',
    list: 'getMoniBank_LISTACC',
    actions: ['postMoniBank_ADDACCTC', 'putMoniBank_SETACCTC'],
    columns: ['MA_ACCOUNT_ID', 'MA_CUSTOMER_ID', 'MA_IBAN', 'MA_TYPE', 'MA_CURRENCY', 'MA_BALANCE', 'MA_OVERDRAFT', 'MA_BLOCKED', 'MA_STATUS'],
  },
  cards: {
    label: 'Cards', description: 'Card issuance and limits',
    list: 'getMoniBank_LISTCARC',
    actions: ['postMoniBank_ADDCARDC', 'patchMoniBank_SETCARDC'],
    columns: ['LC_CARD_ID', 'LC_ACCOUNT_ID', 'LC_MASKED_NUMBER', 'LC_STATUS', 'LC_DAILY_LIMIT'],
  },
  'cash-desk': {
    label: 'Cash Desk', description: 'Deposit or withdraw funds from an active account',
    actions: ['postMoniBank_POSTTXNC'],
  },
  transactions: {
    label: 'Transactions', description: 'Cross-account ledger and account transaction history',
    list: 'getMoniBank_LISTTXNA',
    actions: ['getMoniBank_LISTTXNC'],
    columns: ['AT_TXN_ID', 'AT_ACCOUNT_ID', 'AT_TXN_TYPE', 'AT_AMOUNT', 'AT_CURRENCY', 'AT_CREATED_AT'],
  },
  statements: {
    label: 'Account statements', description: 'Transaction history by account and date range',
    actions: ['getMoniBank_GETSTMT'],
  },
  transfers: {
    label: 'Transfers', description: 'Transfer funds between Db2 accounts',
    actions: ['postMoniBank_POSTTRFC'],
  },
  reports: {
    label: 'Daily reports', description: 'Read completed Db2 batch reports by business date',
    actions: ['getMoniBank_GETDAYRP'],
  },
}

// These are UI choices, NOT OpenAPI enums. Verify type/network codes with the
// current Modern COBOL before opening Modern to anonymous public writes.
const choices = {
  CA_COUNTRY: [['PL', 'Poland (PL)'], ['DE', 'Germany (DE)'], ['GB', 'United Kingdom (GB)'], ['US', 'United States (US)']],
  AA_CURRENCY: [['PLN', 'PLN'], ['EUR', 'EUR'], ['USD', 'USD']],
  AA_ACCOUNT_TYPE: [['ST', 'Standard (ST)'], ['OD', 'Overdraft (OD)']],
  AA_ACCOUNT_STATUS: [['A', 'Active'], ['I', 'Inactive']],
  CA_CUSTOMER_STATUS: [['A', 'Active'], ['I', 'Inactive']],
  CA_CARD_TYPE: [['D', 'Debit (D)'], ['C', 'Credit (C)']],
  CA_NETWORK: [['VS', 'Visa (VS)'], ['MC', 'Mastercard (MC)']],
  SC_CHANGE_STATUS: [['Y', 'Yes'], ['N', 'No']],
  SC_CHANGE_LIMIT: [['N', 'No'], ['Y', 'Yes']],
  SC_NEW_STATUS: [['A', 'Active'], ['I', 'Inactive']],
  CA_TXN_TYPE: [['DP', 'Deposit (DP)'], ['WD', 'Withdrawal (WD)']],
}

const actionLabels = {
  postMoniBank_ADDCUSTC: 'Add customer', getCustomer: 'Find customer',
  putMoniBank_SETCUSTC: 'Change customer status',
  postMoniBank_ADDACCTC: 'Open account', putMoniBank_SETACCTC: 'Change account status',
  postMoniBank_ADDCARDC: 'Issue card', patchMoniBank_SETCARDC: 'Change card status / limit',
  postMoniBank_POSTTXNC: 'Deposit / withdrawal', getMoniBank_LISTTXNC: 'Account transactions',
  getMoniBank_GETSTMT: 'Get statement', postMoniBank_POSTTRFC: 'Transfer',
  getMoniBank_GETDAYRP: 'Get daily report',
}

const submitLabels = {
  postMoniBank_ADDCUSTC: 'Create customer', getCustomer: 'Search registry',
  putMoniBank_SETCUSTC: 'Save customer status',
  postMoniBank_ADDACCTC: 'Create account', putMoniBank_SETACCTC: 'Save account status',
  postMoniBank_ADDCARDC: 'Create card', patchMoniBank_SETCARDC: 'Save card changes',
  getMoniBank_LISTTXNC: 'Load transactions', postMoniBank_POSTTRFC: 'Send transfer',
}
const labels = {
  ML_CUSTOMER_ID: 'Customer ID', MA_ACCOUNT_ID: 'Account ID', MA_CUSTOMER_ID: 'Customer ID',
  MA_IBAN: 'IBAN', MA_BALANCE: 'Current balance', MA_OVERDRAFT: 'Overdraft limit', MA_BLOCKED: 'Blocked funds',
  LC_CARD_ID: 'Card ID', LC_ACCOUNT_ID: 'Account ID', LC_DAILY_LIMIT: 'Daily limit',
  AT_TXN_ID: 'Transaction ID', AT_ACCOUNT_ID: 'Account ID', AT_TXN_TYPE: 'Operation', AT_CREATED_AT: 'Date & time',
  AA_CUSTOMER_ID: 'Customer ID', AA_BALANCE: 'Current balance', AA_OVERDRAFT: 'Overdraft limit', AA_BLOCKED: 'Blocked funds',
  CA_ACCOUNT_ID: 'Account ID', CA_NATIONAL_ID: 'National ID', CA_DATE_BIRTH: 'Date of birth',
  CA_CARD_TYPE: 'Card type', CA_EXPIRY: 'Expiry date', CA_DAILY_LIMIT: 'Daily limit',
  TF_AMOUNT: 'Amount', TF_DETAIL: 'Description (optional)',
  SC_NEW_LIMIT: 'New daily limit', SC_NEW_STATUS: 'New status',
  accountId: 'Account ID', customerId: 'Customer ID', cardId: 'Card ID',
}
const moneyFields = new Set(['MA_BALANCE', 'MA_OVERDRAFT', 'MA_BLOCKED', 'AA_BALANCE', 'AA_OVERDRAFT', 'AA_BLOCKED', 'LC_DAILY_LIMIT', 'AT_AMOUNT'])
function fieldLabel(name) {
  if (labels[name]) return labels[name]
  return name.replace(/^[A-Z]{2}_/, '').replaceAll('_', ' ').toLowerCase()
    .replace(/^./, (letter) => letter.toUpperCase())
}

function upstreamData(operationId, response) {
  const envelope = contract[operationId]?.response?.envelope
  if (!envelope || !response || typeof response !== 'object' || !(envelope in response)) {
    throw new Error(`Unexpected z/OS response envelope: expected ${envelope || operationId}`)
  }
  const data = response[envelope]
  if (data == null || typeof data !== 'object') throw new Error(`Invalid ${envelope} response`)
  return data
}

function resultProblem(data) {
  const codeField = Object.keys(data).find((key) => key.endsWith('_RESULT_CODE'))
  const code = codeField ? String(data[codeField]).trim() : ''
  const errorField = Object.keys(data).find((key) => key.endsWith('_ERROR_TEXT'))
  const message = errorField ? String(data[errorField] ?? '').trim() : ''
  return code && code !== '0000' ? `Mainframe result ${code}${message ? `: ${message}` : ''}` : null
}

function findArray(value) {
  if (!value || typeof value !== 'object') return []
  if (Array.isArray(value)) return value
  for (const item of Object.values(value)) {
    if (Array.isArray(item)) return item
    if (item && typeof item === 'object') {
      const nested = findArray(item)
      if (nested.length) return nested
    }
  }
  return []
}

function itemsFrom(data) {
  const rows = findArray(data)
  const countKey = Object.keys(data).find((key) => key.endsWith('_RETURNED_COUNT'))
  const count = countKey ? Number(data[countKey]) : rows.length
  return rows.slice(0, Number.isFinite(count) ? Math.max(0, count) : rows.length)
}

function listCursor(operationId, data) {
  const mappings = {
    getMoniBank_LISTCUSC: ['ML', 'after'],
    getMoniBank_LISTACC: ['MA', 'after'],
    getMoniBank_LISTCARC: ['LC', 'timestamp'],
    getMoniBank_LISTTXNA: ['AT', 'timestamp'],
    getMoniBank_LISTTXNC: ['LT', 'timestamp'],
    getMoniBank_GETSTMT: ['SM', 'timestamp'],
    getMoniBank_GETDAYRP: ['DR', 'currency'],
  }
  const [prefix, kind] = mappings[operationId] || []
  if (!prefix || String(data[`${prefix}_HAS_MORE`] || '').trim() !== 'Y') return null
  if (kind === 'after') {
    const nextId = String(data[`${prefix}_NEXT_ID`] || '').trim()
    return nextId ? { after: nextId } : null
  }
  if (kind === 'currency') {
    const afterCurrency = String(data[`${prefix}_NEXT_CURRENCY`] || '').trim()
    return afterCurrency ? { afterCurrency } : null
  }
  const startTs = String(data[`${prefix}_NEXT_TS`] || '').trim()
  const startId = String(data[`${prefix}_NEXT_ID`] || '').trim()
  return startTs && startId ? { startTs, startId } : null
}

function queryString(params) {
  const search = new URLSearchParams()
  Object.entries(params).forEach(([key, value]) => { if (value !== '' && value !== undefined) search.set(key, value) })
  return search.size ? `?${search}` : ''
}

async function execute(operationId, params = {}, body, signal) {
  const spec = contract[operationId]
  if (!spec) throw new Error(`Unknown operation: ${operationId}`)
  const route = spec.path.replace(/\{([^}]+)\}/g, (_, name) => {
    const value = String(params[name] || '').trim()
    if (!/^[A-Za-z0-9]{1,13}$/.test(value)) throw new Error(`${name}: expected an alphanumeric ID (max. 13)`)
    return encodeURIComponent(value)
  })
  const query = Object.fromEntries(Object.keys(spec.parameters).map((key) => [key, params[key]]))
  const url = `/api/zos${route}${queryString(query)}`
  if (spec.method === 'GET') return apiGet(url, { signal })
  if (spec.method === 'POST') return apiPost(url, body, { signal })
  if (spec.method === 'PUT') return apiPut(url, body, { signal })
  if (spec.method === 'PATCH') return apiPatch(url, body, { signal })
  throw new Error('Unsupported method')
}

function ResultTable({ rows, columns }) {
  const keys = columns?.length ? columns : Object.keys(rows[0] || {}).slice(0, 7)
  if (!rows.length) return <p className="px-4 py-6 text-sm text-mb-muted">No records returned for this page.</p>
  return <div className="overflow-x-auto"><table className="w-full min-w-[620px] text-left text-sm">
    <thead><tr className="border-b border-mb-border text-xs text-mb-muted">
      {keys.map((key) => <th scope="col" className={`whitespace-nowrap px-4 py-3 font-medium ${moneyFields.has(key) ? 'text-right' : ''}`} key={key}>{fieldLabel(key)}</th>)}
    </tr></thead>
    <tbody>{rows.map((row, i) => <tr className="border-b border-mb-border/60 hover:bg-white/[.025]" key={i}>
      {keys.map((key) => {
        const value = String(row[key] ?? '').trim()
        return <td className={`whitespace-nowrap px-4 py-3 text-xs ${moneyFields.has(key) ? 'text-right font-mono tabular-nums text-mb-gold-light' : 'text-mb-text'}`} key={key}>
          {moneyFields.has(key) ? moneyText(optionalNumber(row[key]), row.MA_CURRENCY || row.AA_CURRENCY || row.AT_CURRENCY || '') :
            key.endsWith('_STATUS') && value ? statusText(value) : key === 'AT_TXN_TYPE' ? typeText(value) : value || '—'}
        </td>
      })}
    </tr>)}</tbody>
  </table></div>
}

function DataPreview({ data, operationId }) {
  if (!data) return null
  const records = itemsFrom(data)
  return <div className="space-y-3">
    {records.length > 0 && <ResultTable rows={records} />}
    <details className="rounded-lg border border-mb-border bg-mb-surface p-3">
      <summary className="cursor-pointer text-xs font-semibold text-mb-teal">Complete response (original z/OS field names)</summary>
      <pre className="mt-3 overflow-x-auto whitespace-pre-wrap break-all text-xs text-mb-muted">{JSON.stringify(contract[operationId]?.response?.envelope ? { [contract[operationId].response.envelope]: data } : data, null, 2)}</pre>
    </details>
  </div>
}

function ListSection({ operationId, columns, refresh }) {
  const [history, setHistory] = useState([{}])
  const [data, setData] = useState(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const params = history[history.length - 1]
  const load = useCallback(async (signal) => {
    setLoading(true); setError(''); setData(null)
    try {
      const response = await execute(operationId, params, undefined, signal)
      setData(upstreamData(operationId, response))
    } catch (exception) { if (exception.name !== 'AbortError') setError(exception.message) }
    finally { if (!signal.aborted) setLoading(false) }
  }, [operationId, params])
  useEffect(() => {
    const controller = new AbortController()
    load(controller.signal)
    return () => controller.abort()
  }, [load, refresh])
  const next = data && !resultProblem(data) && listCursor(operationId, data)
  return <Panel title="Registry">
    <div className="flex flex-wrap items-center justify-between gap-3 p-4">
      <p className="text-xs text-mb-muted">Page {history.length}. Results come directly from Db2 via CICS.</p>
      <Button onClick={() => { const controller = new AbortController(); load(controller.signal) }} disabled={loading}>
        <RefreshCw size={15} className={loading ? 'animate-spin' : ''} /> Refresh
      </Button>
    </div>
    {error && <div className="p-4"><Notice>{error}</Notice></div>}
    {data && resultProblem(data) && <div className="p-4"><Notice>{resultProblem(data)}</Notice></div>}
    {loading && <p className="px-4 pb-4 text-xs text-mb-muted">Loading from Modern Bank…</p>}
    {data && <ResultTable rows={itemsFrom(data)} columns={columns} />}
    {operationId === 'getMoniBank_LISTACC' && data && itemsFrom(data).length > 0 &&
      itemsFrom(data).some(row => optionalNumber(row.MA_BALANCE) == null) &&
      <p className="px-4 pt-3 text-xs text-mb-muted">A dash means the account API did not return that amount. It is not a zero balance.</p>}
    <div className="flex items-center justify-end gap-3 p-4">
      <Button disabled={history.length <= 1 || loading} onClick={() => { setHistory((all) => all.slice(0, -1)); setData(null) }}>
        <ChevronLeft size={15} /> Previous
      </Button>
      <Button disabled={!next || loading} onClick={() => { setHistory((all) => [...all, next]); setData(null) }}>
        Next <ChevronRight size={15} />
      </Button>
    </div>
  </Panel>
}

function ActionForm({ operationId, onSuccess, integrationEnabled, writesEnabled }) {
  const operation = contract[operationId]
  const canSubmit = integrationEnabled && (operation.method === 'GET' || writesEnabled)
  const cash = operationId === 'postMoniBank_POSTTXNC'
  const transfer = operationId === 'postMoniBank_POSTTRFC'
  const moneyOperation = cash || transfer
  const openAccount = operationId === 'postMoniBank_ADDACCTC'
  const issueCard = operationId === 'postMoniBank_ADDCARDC'
  const needsDirectory = moneyOperation || openAccount || issueCard
  const directoryField = name => (openAccount && name === 'AA_CUSTOMER_ID') ||
    ((cash || issueCard) && name === 'CA_ACCOUNT_ID') || (transfer && ['TF_FROM_ACCOUNT', 'TF_TO_ACCOUNT'].includes(name))
  const registryNoun = openAccount ? 'customers' : 'accounts'
  const bodyFields = Object.fromEntries(Object.entries(operation.body?.fields || {})
    .filter(([name]) => !moneyOperation || !['CA_REQUEST_ID', 'TF_REQUEST_ID', 'CA_TXN_SOURCE_ID'].includes(name)))
  const pathFields = [...operation.path.matchAll(/\{([^}]+)\}/g)].map((m) => m[1])
  const entries = [...pathFields.map((name) => [name, { type: 'string', maxLength: 13 }, 'path']),
    ...Object.entries(operation.parameters).map(([name, spec]) => [name, { type: 'string', maxLength: spec.maxLength, required: spec.required }, 'query']),
    ...Object.entries(bodyFields).map(([name, spec]) => [name, spec, 'body'])]
  const initial = useMemo(() => Object.fromEntries(entries.map(([name, spec]) => [name,
    choices[name]?.[0]?.[0] || ''])), [operationId]) // eslint-disable-line react-hooks/exhaustive-deps
  const [values, setValues] = useState(initial)
  const [pending, setPending] = useState(false)
  const inFlight = useRef(false)
  const [accountState, setAccountState] = useState({ status: 'idle', rows: [], error: '' })
  const [accountRefresh, setAccountRefresh] = useState(0)
  const [uncertain, setUncertain] = useState(false)
  const activeAccounts = accountState.rows
  const targets = eligibleTargets(activeAccounts, values.TF_FROM_ACCOUNT)
  const selectedAccount = activeAccounts.find(row => row.id === (cash || issueCard ? values.CA_ACCOUNT_ID : values.TF_FROM_ACCOUNT))
  const selectedCustomer = openAccount ? accountState.rows.find(row => row.id === values.AA_CUSTOMER_ID) : null
  const accountsValid = !needsDirectory || accountState.status === 'ready' &&
    (openAccount ? !!selectedCustomer : !!selectedAccount && (!transfer || targets.some(row => row.id === values.TF_TO_ACCOUNT)))
  useEffect(() => {
    if (!needsDirectory || !integrationEnabled) {
      setAccountState({ status: 'idle', rows: [], error: '' })
      return
    }
    const controller = new AbortController()
    setAccountState({ status: 'loading', rows: [], error: '' })
    const fetchDirectory = openAccount ? fetchCustomerDirectory : fetchAccountDirectory
    fetchDirectory(apiGet, controller.signal, { activeOnly: true }).then(({ rows, warning }) => {
      if (!controller.signal.aborted) {
        setAccountState({ status: 'ready', rows, error: '', warning })
        setValues(old => {
          const next = { ...old }
          if ((cash || issueCard) && !rows.some(row => row.id === old.CA_ACCOUNT_ID)) next.CA_ACCOUNT_ID = ''
          if (openAccount && !rows.some(row => row.id === old.AA_CUSTOMER_ID)) next.AA_CUSTOMER_ID = ''
          if (transfer) {
            if (!rows.some(row => row.id === old.TF_FROM_ACCOUNT)) next.TF_FROM_ACCOUNT = ''
            if (!eligibleTargets(rows, next.TF_FROM_ACCOUNT).some(row => row.id === old.TF_TO_ACCOUNT)) next.TF_TO_ACCOUNT = ''
          }
          return next
        })
      }
    }).catch(exception => {
      if (!controller.signal.aborted) setAccountState({ status: 'error', rows: [], error: exception.message })
    })
    return () => controller.abort()
  }, [needsDirectory, cash, transfer, openAccount, issueCard, integrationEnabled, accountRefresh])

  const [error, setError] = useState('')
  const [data, setData] = useState(null)
  const [pageHistory, setPageHistory] = useState([])
  const set = (name, value) => {
    setValues(old => {
      const updated = { ...old, [name]: value }
      if (name === 'TF_FROM_ACCOUNT' && !eligibleTargets(activeAccounts, value).some(row => row.id === old.TF_TO_ACCOUNT)) {
        updated.TF_TO_ACCOUNT = ''
      }
      return updated
    })
    setPageHistory([])
    setData(null)
  }
  const [pagePending, setPagePending] = useState(false)
  const nextPage = async () => {
    const current = pageHistory.at(-1)
    if (!current || pagePending || pending) return
    const cursor = listCursor(operationId, current.result)
    if (!cursor) return
    setPagePending(true); setError('')
    try {
      const params = { ...current.params, ...cursor }
      const result = upstreamData(operationId, await execute(operationId, params))
      const issue = resultProblem(result)
      if (issue) { setError(issue); return }
      setPageHistory((previous) => [...previous, { params, result }])
      setData(result)
    } catch (exception) { setError(exception.message) }
    finally { setPagePending(false) }
  }
  const previousPage = () => {
    if (pagePending || pageHistory.length <= 1) return
    const previous = pageHistory.slice(0, -1)
    setPageHistory(previous)
    setData(previous.at(-1).result)
    setError('')
  }
  const submit = async (event) => {
    event.preventDefault(); if (inFlight.current || pending || !canSubmit || !accountsValid || uncertain) return
    inFlight.current = true
    let dispatched = false
    setPending(true); setError(''); setData(null); setPageHistory([])
    try {
      for (const [name, spec, source] of entries) {
        if ((source === 'path' || spec.required || (source === 'body' && !['CA_TXN_SOURCE_ID', 'CA_TXN_DETAIL', 'TF_DETAIL', 'SC_NEW_LIMIT', 'SC_NEW_STATUS'].includes(name)))
          && !String(values[name] ?? '').trim()) throw new Error(`Please complete: ${fieldLabel(name)}`)
        if (spec.maxLength && String(values[name] || '').length > spec.maxLength) throw new Error(`${name} is too long (max ${spec.maxLength})`)
      }
      if (operationId === 'patchMoniBank_SETCARDC') {
        if (values.SC_CHANGE_STATUS === 'N' && values.SC_CHANGE_LIMIT === 'N')
          throw new Error('Choose at least one card property to update')
        if (values.SC_CHANGE_LIMIT === 'Y' && values.SC_NEW_LIMIT === '')
          throw new Error('Daily limit is required when changing the limit')
      }
      for (const [name, spec, source] of entries) {
        if (source === 'body' && (spec.type === 'number' || spec.type === 'integer') && values[name] !== '') {
          const amount = Number(values[name])
          if (!Number.isFinite(amount) || amount < 0 || (!name.includes('LIMIT') && amount === 0))
            throw new Error(`${fieldLabel(name)} must be positive`)
          if (name.includes('AMOUNT') && !/^\d+(?:\.\d{1,2})?$/.test(String(values[name])))
            throw new Error(`${fieldLabel(name)} accepts at most two decimal places`)
        }
      }
      const params = Object.fromEntries(entries.filter(([, , source]) => source !== 'body').map(([name]) => [name, values[name]]))
      const payload = operation.body ? { [operation.body.envelope]: Object.fromEntries(
        entries.filter(([name, , source]) => source === 'body' && values[name] !== ''
          && !(operationId === 'patchMoniBank_SETCARDC' && ((name === 'SC_NEW_STATUS' && values.SC_CHANGE_STATUS === 'N')
            || (name === 'SC_NEW_LIMIT' && values.SC_CHANGE_LIMIT === 'N'))))
          .map(([name, spec]) => [name, spec.type === 'number' || spec.type === 'integer' ? Number(values[name]) : values[name]])
      ) } : undefined
      if (operation.body && !Object.keys(payload[operation.body.envelope]).length) throw new Error('Request body is empty')
      dispatched = true
      const response = await execute(operationId, params, payload)
      const result = upstreamData(operationId, response)
      setData(result)
      const issue = resultProblem(result)
      const resultCode = Object.keys(result).find(key => key.endsWith('_RESULT_CODE'))
      if (moneyOperation && (!resultCode || !String(result[resultCode]).trim())) throw new Error('Missing mainframe transaction result code.')
      if (issue) {
        setError(issue)
        if (moneyOperation && /DUPLICATE REQUEST|DUPLICATE.*TXN ID/i.test(issue)) setUncertain(true)
      } else {
        if (moneyOperation) {
          const ids = cash ? [result.CA_TXN_ID] : [result.TF_DEBIT_TXN_ID, result.TF_CREDIT_TXN_ID]
          if (ids.some(id => !/^T[0-9]{12}$/.test(String(id || '').trim())) || (transfer && ids[0] === ids[1])) {
            throw new Error('Mainframe reported success without valid transaction IDs.')
          }
        }
        if (operation.method === 'GET') setPageHistory([{ params, result }])
        onSuccess?.()
        // A successful posting is a receipt, not a pre-filled duplicate operation.
        if (moneyOperation) {
          setValues(old => ({ ...old, [cash ? 'CA_TXN_AMOUNT' : 'TF_AMOUNT']: '' }))
          setAccountRefresh(n => n + 1)
        }
      }
    } catch (exception) {
      setError(exception.message)
      // No automatic resend: Java creates a new request ID for each POST.
      // A transport failure may conceal a successful commit.
      if (moneyOperation && dispatched && exception.status !== 400) setUncertain(true)
    } finally { setPending(false); inFlight.current = false }
  }
  const renderField = ([name, spec, source]) => {
        const accountField = directoryField(name)
        const id = `modern-${operationId}-${name}`
        if (accountField) return <AccountSelector key={name} id={id} className="min-w-0"
          entity={openAccount ? 'customer' : 'account'} label={openAccount ? 'Customer' : cash || issueCard ? 'Active account' : name === 'TF_FROM_ACCOUNT' ? 'Source account' : 'Destination account'}
          accounts={name === 'TF_TO_ACCOUNT' ? targets : activeAccounts}
          value={values[name] || ''} onChange={value => set(name, value)}
          loading={accountState.status === 'loading'}
          disabled={!integrationEnabled || accountState.status !== 'ready' || (name === 'TF_TO_ACCOUNT' && !selectedAccount)}
          placeholder={name === 'TF_TO_ACCOUNT' ? (selectedAccount ? 'No other active account in this currency' : 'Choose source account first') : openAccount ? 'No active customers available' : 'No active accounts available'} />
        const allowed = choices[name]
        return <FormField key={name} id={`modern-${operationId}-${name}`} label={moneyOperation ? ({ CA_TXN_TYPE: 'Operation', CA_TXN_AMOUNT: 'Amount', CA_TXN_DETAIL: 'Description (optional)', TF_DETAIL: 'Description (optional)' }[name] || fieldLabel(name)) : fieldLabel(name)} hint={name.includes('AMOUNT') && selectedAccount ? `Currency: ${selectedAccount.currency}` : ''}>
          {allowed ? <Select id={`modern-${operationId}-${name}`} value={values[name] || ''} onChange={(e) => set(name, e.target.value)}>
            {allowed.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
          </Select> : <Input id={`modern-${operationId}-${name}`}
            inputMode={spec.type === 'number' ? 'decimal' : 'text'}
            type={spec.type === 'number' ? 'number' : 'text'}
            step={spec.type === 'number' ? '0.01' : undefined}
            min={spec.type === 'number' && name.includes('AMOUNT') ? '0.01' : undefined}
            maxLength={spec.maxLength} autoComplete="off"
            placeholder={name === 'date' ? 'YYYYMMDD' : name === 'CA_EXPIRY' ? 'YYYYMM' : name.includes('DATE') || name === 'fromDate' || name === 'toDate' ? 'YYYY-MM-DD' : undefined}
            value={values[name] ?? ''} onChange={(e) => set(name, e.target.value)} />}
        </FormField>
  }
  return <form onSubmit={submit} className="space-y-5 p-4 sm:p-5">
    {integrationEnabled && operation.method !== 'GET' && !writesEnabled && <div role="status" className="flex items-start gap-3 rounded-lg border border-mb-gold/25 bg-mb-gold/8 p-3 text-sm text-mb-gold-light">
      <LockKeyhole className="mt-0.5 shrink-0" size={17}/><div><strong>Read-only mode</strong><p className="mt-0.5 text-xs text-mb-muted">You can browse accounts and prepare the form, but changes cannot be submitted while server writes are disabled.</p></div>
    </div>}
    {needsDirectory && <div className="flex flex-wrap items-center justify-between gap-2">
      <p className="text-sm text-mb-muted">
        {accountState.status === 'loading' ? `Loading active ${registryNoun} from Db2…` : accountState.status === 'ready'
          ? `${accountState.rows.length} active ${registryNoun} available` : `Active ${registryNoun}`}
      </p>
      <Button type="button" disabled={!integrationEnabled || pending || uncertain || accountState.status === 'loading'} onClick={() => setAccountRefresh(n => n + 1)}><RefreshCw size={15}/> Refresh {registryNoun}</Button>
    </div>}
    {needsDirectory && accountState.error && <Notice>{accountState.error}</Notice>}
    {needsDirectory && accountState.warning && <p role="status" className="text-xs text-mb-muted">{accountState.warning}</p>}
    {needsDirectory && accountState.status === 'ready' && !accountState.rows.length && <Notice>No active {registryNoun} are available.</Notice>}
    <fieldset disabled={pending || uncertain} className="min-w-0">
      {needsDirectory ? <div className="space-y-5">
        <div className={`grid gap-3 ${transfer ? 'lg:grid-cols-2' : 'max-w-3xl'}`}>
          {entries.filter(([name]) => directoryField(name)).map(entry =>
            <div key={entry[0]} className="min-w-0 rounded-xl border border-mb-border bg-mb-ink/35 p-4">
              {renderField(entry)}
            </div>)}
        </div>
        <div className={`grid gap-4 ${transfer ? 'sm:grid-cols-[minmax(0,1fr)_minmax(0,2fr)]' : 'sm:grid-cols-2 lg:grid-cols-3'}`}>
          {entries.filter(([name]) => !directoryField(name)).map(renderField)}
        </div>
      </div> : <div className="grid min-w-0 gap-4 sm:grid-cols-2 xl:grid-cols-3">{entries.map(renderField)}</div>}
    </fieldset>
    {transfer && selectedAccount && accountState.status === 'ready' && !targets.length && <Notice>No other active account uses {selectedAccount.currency}. Choose a source account that has another active account in the same currency.</Notice>}
    <div className="flex flex-wrap items-center justify-between gap-3 border-t border-mb-border pt-4">
      <details className="max-w-2xl text-xs text-mb-muted">
        <summary className="cursor-pointer font-medium text-mb-teal">Technical details</summary>
        <p className="mt-2 font-mono">{operation.method} /api/zos{operation.path}</p>
        {moneyOperation && <p className="mt-1 leading-relaxed">Java generates the 8-character request ID. COBOL creates ledger transaction IDs using the Db2 sequence. Expand the response after a successful operation to inspect them.</p>}
      </details>
      <Button type="submit" variant="primary" className="min-w-40" disabled={pending || !canSubmit || !accountsValid || uncertain || (moneyOperation && !values[cash ? 'CA_TXN_AMOUNT' : 'TF_AMOUNT'])}>{pending ? 'Sending…' : cash ? (values.CA_TXN_TYPE === 'WD' ? 'Withdraw funds' : 'Deposit funds') : submitLabels[operationId] || actionLabels[operationId]} <ArrowRight size={15} /></Button>
    </div>
    {error && <Notice>{error}</Notice>}
    {uncertain && <Notice>
      The posting outcome may be uncertain. Check the transaction history before starting another operation. Do not resubmit blindly.
      <div className="mt-2"><Button type="button" onClick={() => { setUncertain(false); setValues({ ...initial }); setError(''); setData(null); setAccountRefresh(n => n + 1) }}>I checked the history — start a new operation</Button></div>
    </Notice>}
    {moneyOperation && data && !error && <Notice tone="success">
      {cash ? `Transaction completed: ${String(data.CA_TXN_ID || '').trim()}` :
        `Transfer completed · Debit: ${String(data.TF_DEBIT_TXN_ID || '').trim()} · Credit: ${String(data.TF_CREDIT_TXN_ID || '').trim()}`}
    </Notice>}
    {moneyOperation && data && !error && <PostingReceipt cash={cash} data={data}/>}
    {data && <DataPreview data={data} operationId={operationId} />}
    {pageHistory.length > 0 && <div className="flex items-center justify-end gap-3">
      <span className="text-xs text-mb-muted">Page {pageHistory.length}</span>
      <Button type="button" disabled={pagePending || pageHistory.length === 1} onClick={previousPage}>
        <ChevronLeft size={15} /> Previous
      </Button>
      <Button type="button" disabled={pagePending || !listCursor(operationId, pageHistory.at(-1).result)} onClick={nextPage}>
        {pagePending ? 'Loading…' : 'Next'} <ChevronRight size={15} />
      </Button>
    </div>}
  </form>
}

export default function ModernResourcePage({ kind, integrationEnabled, writesEnabled }) {
  const config = pages[kind]
  const [selected, setSelected] = useState(config.actions[0])
  const [refresh, setRefresh] = useState(0)
  // Key on operation avoids retaining data from a different request contract.
  return <div className="mx-auto max-w-[1220px] space-y-5">
    <div className="flex flex-wrap items-end justify-between gap-4">
      <div>
        <p className="text-xs font-medium uppercase tracking-[.16em] text-mb-gold-light">Modern Bank · CICS / Db2</p>
        <h1 className="mt-1 text-2xl font-semibold tracking-tight text-mb-text">{config.label}</h1>
        <p className="mt-1 text-sm text-mb-muted">{config.description}</p>
      </div>
      {kind === 'transactions' && <Link to="/modern/cash-desk" className="inline-flex min-h-10 items-center gap-2 rounded-lg border border-mb-gold bg-mb-gold px-4 py-2 text-sm font-semibold text-mb-ink transition hover:bg-mb-gold-light focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-mb-gold"><Banknote size={18}/> Cash Desk <ArrowRight size={15}/></Link>}
    </div>
    {config.list && integrationEnabled && <ListSection operationId={config.list} columns={config.columns} refresh={refresh} />}
    {!integrationEnabled && <Notice>Modern integration is disabled or the backend is unavailable. Check the backend integration configuration before requesting data.</Notice>}
    <Panel title={kind === 'transfers' ? 'New transfer' : kind === 'cash-desk' ? 'Deposit or withdrawal' : kind === 'transactions' ? 'Account transaction history' : `${config.label} operations`}
      action={config.actions.length > 1 ? <div className="flex min-w-0 max-w-[65%] items-center gap-2">
        <label htmlFor="operation-choice" className="hidden text-xs text-mb-muted sm:block">Action</label>
        <Select id="operation-choice" aria-label="Select operation" className="min-w-0" value={selected} onChange={event => setSelected(event.target.value)}>
          {config.actions.map(operation => <option key={operation} value={operation}>{actionLabels[operation]}</option>)}
        </Select>
      </div> : undefined}>
      <ActionForm key={selected} operationId={selected} integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} onSuccess={() => setRefresh((n) => n + 1)} />
    </Panel>
  </div>
}
