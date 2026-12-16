import { useState, useCallback } from 'react'
import { ArrowDownToLine, ArrowUpFromLine, ChevronLeft, ChevronRight, FileText, RefreshCw, Wallet } from 'lucide-react'
import FormField, { Input } from '../components/ui/FormField.jsx'
import Button from '../components/ui/Button.jsx'
import Panel from '../components/ui/Panel.jsx'
import Notice from '../components/ui/Notice.jsx'
import { apiGet } from '../lib/api.js'
import { fetchAccountDirectory } from './accountOptions.js'
import AccountSelector from './AccountSelector.jsx'
import { localDateString } from './dashboardData.js'
import { fetchStatementPage, validDate } from './statementData.js'
import { countText, moneyText, stampText, statusText, typeText } from './readPresentation.js'
import useDashboardRead from './useDashboardRead.js'
import ReadDetails from './ReadDetails.jsx'

function Summary({ data }) {
  const metrics = [
    { title: 'Opening balance', value: data.opening, desc: 'Balance before the first day of the selected period.', icon: Wallet, tone: 'text-mb-gold-light' },
    { title: 'Total credits', value: data.credits, desc: 'Incoming funds across the entire period, including incoming transfers and interest.', count: data.creditCount, icon: ArrowDownToLine, tone: 'text-mb-terminal' },
    { title: 'Total debits', value: data.debits, desc: 'Outgoing funds across the entire period, including outgoing transfers and withdrawals.', count: data.debitCount, icon: ArrowUpFromLine, tone: 'text-mb-danger' },
    { title: 'Closing balance', value: data.closing, desc: 'Balance at the end of the last day of the selected period.', icon: Wallet, tone: 'text-mb-teal' },
  ]
  return <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
    {metrics.map(({ title, value, desc, count, icon: Icon, tone }) => <article key={title} className="mb-panel min-w-0 p-4">
      <div className="flex items-center gap-2 text-sm"><Icon size={18} className={tone}/><h3 className="font-medium">{title}</h3></div>
      <p className={`mt-3 break-words text-xl font-semibold tabular-nums ${tone}`}>{moneyText(value, data.currency)}</p>
      {count != null && <p className="mt-1 text-xs text-mb-muted">{countText(count)} completed {count === 1 ? 'posting' : 'postings'}</p>}
      <p className="mt-3 text-xs leading-relaxed text-mb-muted">{desc}</p>
    </article>)}
  </div>
}

function StatementTable({ data, pageNumber, onPrevious, onNext, loading, canNext }) {
  return <Panel title="Statement transactions" action={<span className="text-xs text-mb-muted">Page {pageNumber} · {data.transactions.length} {data.transactions.length === 1 ? 'record' : 'records'}</span>}>
    <div className="overflow-x-auto">
      <table className="w-full min-w-[790px] text-left text-sm">
        <thead className="border-b border-mb-border text-xs text-mb-muted"><tr>{['Date & time / ID', 'Operation', 'Description', 'Amount', 'Balance after', 'Status'].map(label => <th key={label} scope="col" className="whitespace-nowrap px-4 py-3 font-medium">{label}</th>)}</tr></thead>
        <tbody>
          {data.transactions.map(row => {
            const direction = row.direction === 'C' ? 'Credit' : row.direction === 'D' ? 'Debit' : row.direction || '—'
            const tone = row.direction === 'C' ? 'text-mb-terminal' : row.direction === 'D' ? 'text-mb-danger' : 'text-mb-text'
            return <tr key={row.id} className="border-b border-mb-border/60 hover:bg-white/[.025]">
              <td className="whitespace-nowrap px-4 py-3"><span>{stampText(row.timestamp)}</span><p className="mt-1 font-mono text-xs text-mb-muted">{row.id}</p></td>
              <td className="px-4 py-3"><div className="font-medium">{typeText(row.type)}</div><span className={`text-xs ${tone}`}>{direction}</span></td>
              <td className="max-w-[200px] break-words px-4 py-3">{row.detail || '—'}</td>
              <td className={`whitespace-nowrap px-4 py-3 font-mono ${tone}`}>{row.amount == null ? '—' : (row.direction === 'C' ? '+' : row.direction === 'D' ? '−' : '') + moneyText(row.amount, row.currency)}</td>
              <td className="whitespace-nowrap px-4 py-3 font-mono">{moneyText(row.balance, row.currency)}</td>
              <td className="px-4 py-3 text-xs">{statusText(row.status)}</td>
            </tr>
          })}
          {!data.transactions.length && <tr><td colSpan="6" className="p-6 text-center text-mb-muted">No completed transactions in this period.</td></tr>}
        </tbody>
      </table>
    </div>
    <div className="flex flex-wrap items-center justify-between gap-3 p-4">
      <p className="text-xs text-mb-muted">Newest first · up to ten ledger records per page. Summary totals apply to the entire date range.</p>
      <div className="flex gap-2"><Button type="button" disabled={pageNumber === 1 || loading} onClick={onPrevious}><ChevronLeft size={15}/> Previous</Button><Button type="button" disabled={!canNext || loading} onClick={onNext}>Next <ChevronRight size={15}/></Button></div>
    </div>
  </Panel>
}

export default function ModernStatements({ integrationEnabled }) {
  const [selected, setSelected] = useState('')
  const [fromDate, setFromDate] = useState(() => localDateString().slice(0, 8) + '01')
  const [toDate, setToDate] = useState(localDateString)
  const [accountRefresh, setAccountRefresh] = useState(0)
  const [statementRefresh, setStatementRefresh] = useState(0)
  const [criteria, setCriteria] = useState(null)
  const [history, setHistory] = useState([null])
  const [validation, setValidation] = useState('')
  const loadAccounts = useCallback(signal => fetchAccountDirectory(apiGet, signal), [])
  const accounts = useDashboardRead({ enabled: integrationEnabled, load: loadAccounts, requestKey: 'statement-accounts', refresh: accountRefresh })
  const rows = accounts.error ? [] : accounts.data?.rows || []
  const account = rows.find(row => row.id === selected)
  const cursor = history.at(-1)
  const requestKey = criteria ? JSON.stringify({ criteria, cursor }) : ''
  const load = useCallback(signal => fetchStatementPage(apiGet, criteria, cursor, signal), [criteria, cursor])
  const statement = useDashboardRead({ enabled: integrationEnabled && !!criteria, load, requestKey, refresh: statementRefresh })
  const data = statement.error ? null : statement.data
  const cursorRepeated = !!data?.next && history.some(page => page?.startTs === data.next.startTs && page?.startId === data.next.startId)

  const clearStatement = () => { setCriteria(null); setHistory([null]); setValidation('') }
  const changeAccount = value => { setSelected(value); clearStatement() }
  const changeFrom = value => { setFromDate(value); clearStatement() }
  const changeTo = value => { setToDate(value); clearStatement() }
  const submit = event => {
    event.preventDefault()
    if (!account || !integrationEnabled || statement.loading) return
    if (!validDate(fromDate) || !validDate(toDate) || fromDate > toDate) { setValidation('Choose a valid date range; the start must not be after the end.'); return }
    setValidation(''); setHistory([null]); setCriteria({ accountId: account.id, fromDate, toDate }); setStatementRefresh(n => n + 1)
  }
  const chosen = criteria ? rows.find(row => row.id === criteria.accountId) : null

  return <div className="mx-auto max-w-[1220px] space-y-5">
    <header className="flex items-center gap-3"><span className="grid size-12 place-items-center rounded-xl border border-mb-border bg-mb-gold/10 text-mb-gold-light"><FileText size={24}/></span><div><h1 className="text-2xl font-semibold">Account statements</h1><p className="mt-1 text-sm text-mb-muted">Read completed ledger activity and balances for a selected period.</p></div></header>
    {!integrationEnabled && <Notice>Enable the Modern integration to read statements.</Notice>}
    <Panel title="Find an account" action={<Button type="button" disabled={!integrationEnabled || accounts.loading} onClick={() => setAccountRefresh(n => n + 1)}><RefreshCw size={15} className={accounts.loading ? 'animate-spin' : ''}/> Refresh accounts</Button>}>
      <form className="space-y-4 p-4" onSubmit={submit}>
        <p className="text-xs text-mb-muted">Search by customer name or surname, account number, IBAN, customer ID, or currency. Historical statements can also be requested for inactive accounts.</p>
        {accounts.error && <Notice>{accounts.error}</Notice>}
        {!accounts.error && accounts.data?.warning && <p role="status" className="text-xs text-mb-muted">{accounts.data.warning}</p>}
        <div className="grid gap-4 lg:grid-cols-3">
          <AccountSelector id="statement-account" label="Account" accounts={rows} value={selected} onChange={changeAccount} disabled={!integrationEnabled || accounts.loading || !!accounts.error} loading={accounts.loading} placeholder="No accounts available"/>
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-1">
            <FormField id="statement-from" label="From date"><Input id="statement-from" type="date" required value={fromDate} max={localDateString()} onChange={event => changeFrom(event.target.value)}/></FormField>
            <FormField id="statement-to" label="To date"><Input id="statement-to" type="date" required value={toDate} min={fromDate} max={localDateString()} onChange={event => changeTo(event.target.value)}/></FormField>
          </div>
        </div>
        {validation && <Notice>{validation}</Notice>}
        <Button type="submit" variant="primary" disabled={!integrationEnabled || accounts.loading || !account || statement.loading || !fromDate || !toDate}><FileText size={16}/> {statement.loading ? 'Reading…' : 'Get statement'}</Button>
      </form>
    </Panel>
    {statement.error && <Notice>{statement.error}<div className="mt-2"><Button type="button" onClick={() => setStatementRefresh(n => n + 1)}>Try again</Button></div></Notice>}
    {statement.loading && !data && <p className="text-sm text-mb-muted" role="status">Reading the statement from Db2…</p>}
    {data && criteria && <>
      <Panel title="Statement overview">
        <div className="flex flex-wrap items-start justify-between gap-3 p-4">
          <div><h2 className="text-lg font-semibold">{chosen?.customerName || criteria.accountId}</h2><p className="mt-1 text-sm text-mb-muted">{criteria.accountId} · {data.currency} · {statusText(data.status)} account</p><p className="mt-1 break-all font-mono text-xs text-mb-muted">{data.iban || '—'} · Customer {data.customer || '—'}</p></div>
          <div className="text-sm text-mb-muted"><span className="block text-xs">Statement period (inclusive)</span><strong className="text-mb-text">{criteria.fromDate} — {criteria.toDate}</strong></div>
        </div>
      </Panel>
      <Summary data={data}/>
      {cursorRepeated && <Notice>The mainframe repeated a page cursor; further paging has been stopped.</Notice>}
      <StatementTable data={data} pageNumber={history.length} loading={statement.loading} canNext={!!data.next && !cursorRepeated}
        onPrevious={() => setHistory(previous => previous.slice(0, -1))} onNext={() => { if (data.next && !cursorRepeated) setHistory(previous => [...previous, data.next]) }}/>
      <ReadDetails pages={[{ path: data.path, response: data.response }]}>GETSTMT calculates period-wide balances and totals in Db2, then returns one page of completed ledger records. The request makes no changes. The raw response includes transaction IDs, request references, source identifiers, keyset paging values and unused COBOL array slots.</ReadDetails>
    </>}
  </div>
}
