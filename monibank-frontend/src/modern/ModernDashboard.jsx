import { useCallback, useState } from 'react'
import { Link } from 'react-router-dom'
import {
  ArrowDownToLine, ArrowLeftRight, ArrowRight, ArrowUpFromLine, ArrowUpRight,
  Banknote, CalendarDays, CircleAlert, CircleDollarSign, Clock3,
  CreditCard, Database, FileText, Landmark, RefreshCw, ShieldCheck, UserRoundPlus, Users,
} from 'lucide-react'
import { apiGet } from '../lib/api.js'
import {
  CURRENCIES, RECENT_TRANSACTION_LIMIT, customerSnapshot, fetchDailyReports,
  localDateString, parseTransactions, previousBusinessDate, timestampParts,
} from './dashboardData.js'
import useDashboardRead from './useDashboardRead.js'
import './dashboard.css'

const currencyStyles = {
  PLN: { symbol: 'zł', name: 'Polish zloty', tone: 'gold' },
  EUR: { symbol: '€', name: 'Euro', tone: 'teal' },
  USD: { symbol: '$', name: 'US dollar', tone: 'blue' },
}
const count = new Intl.NumberFormat('en-GB', { maximumFractionDigits: 0 })
const amount = new Intl.NumberFormat('en-GB', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const numberText = (value) => value == null ? '—' : count.format(value)
const moneyText = (value) => value == null ? '—' : amount.format(value)
const reportDateText = (value) => value ? value.split('-').reverse().join('.') : '—'
const timeText = (date) => date ? date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : '—'

const quickActions = [
  { label: 'New customer', to: '/modern/customers', icon: UserRoundPlus, tone: 'teal' },
  { label: 'Open account', to: '/modern/accounts', icon: Landmark, tone: 'blue' },
  { label: 'Cash desk', to: '/modern/transactions', icon: Banknote, tone: 'green' },
  { label: 'Issue card', to: '/modern/cards', icon: CreditCard, tone: 'violet' },
  { label: 'Transfer', to: '/modern/transfers', icon: ArrowLeftRight, tone: 'gold' },
  { label: 'Statement', to: '/modern/statements', icon: FileText, tone: 'indigo' },
]

function Pill({ tone = 'muted', children, dot = false }) {
  return <span className={`modern-pill modern-pill--${tone}`}>{dot && <span className="modern-pill-dot" aria-hidden="true" />}{children}</span>
}

function InlineError({ query, retry, name }) {
  if (!query.error) return null
  return <div role="alert" className="modern-inline-error">
    <CircleAlert size={18} className="shrink-0" />
    <span className="min-w-0 flex-1"><b>{name} could not be refreshed.</b> {query.error}{query.data !== null ? ' Showing the last successful response.' : ''}</span>
    <button className="modern-text-button" onClick={retry} type="button">Retry</button>
  </div>
}

function Skeleton({ wide = false }) {
  return <span aria-hidden="true" className={`modern-skeleton ${wide ? 'modern-skeleton--wide' : ''}`} />
}

function ReportMetric({ icon: Icon, tone, label, value, total, currency, loading }) {
  return <div className="modern-report-line">
    <span className={`modern-icon modern-icon--${tone}`}><Icon size={16} strokeWidth={2} aria-hidden="true" /></span>
    <div className="modern-report-line-label"><span>{label}</span><small>{loading ? '…' : `${numberText(total)} postings`}</small></div>
    <div className="modern-report-line-value">{loading ? <Skeleton /> : <>{moneyText(value)} {value != null && <small>{currency}</small>}</>}</div>
  </div>
}

function ReportCard({ currency, report, loading, enabled, failed }) {
  const decoration = currencyStyles[currency]
  const closed = report?.state === 'C'
  const status = closed ? 'Closed' : report ? `State ${report.state || 'unknown'}` : loading ? 'Loading' : !enabled ? 'Not connected' : failed ? 'Unavailable' : 'No report'
  return <article className={`modern-report-card modern-report-card--${decoration.tone}`}>
    <div className="modern-currency-header">
      <div className={`modern-currency-mark modern-icon--${decoration.tone}`}>{decoration.symbol}</div>
      <div className="min-w-0"><h3>{currency}</h3><span>{decoration.name}</span></div>
      <Pill tone={closed ? 'success' : report ? 'warning' : 'muted'} dot={closed}>{status}</Pill>
    </div>
    <div className="modern-posting-count">
      <div><p>Completed ledger postings</p><strong>{loading && !report ? <Skeleton wide /> : numberText(report?.operations)}</strong></div>
      <CircleDollarSign aria-hidden="true" size={27} strokeWidth={1.5} className="modern-currency-emblem" />
    </div>
    <div className="modern-report-metrics">
      <ReportMetric icon={ArrowDownToLine} tone="green" label="Deposits" value={report?.depositAmount} total={report?.deposits} currency={currency} loading={loading && !report} />
      <ReportMetric icon={ArrowUpFromLine} tone="red" label="Withdrawals" value={report?.withdrawalAmount} total={report?.withdrawals} currency={currency} loading={loading && !report} />
      <ReportMetric icon={CircleDollarSign} tone="teal" label="Interest posted" value={report?.interestAmount} total={report?.interest} currency={currency} loading={loading && !report} />
    </div>
    <div className="modern-report-footnote">
      {report?.closedAt ? <><Clock3 size={12} /> Closed {timestampParts(report.closedAt).date} {timestampParts(report.closedAt).time}</> : loading ? 'Reading Db2 report…' : report ? 'Closure time not supplied' : 'No figures available for this date'}
    </div>
  </article>
}

function CustomerSummary({ reports }) {
  if (!reports?.size) return null
  const { snapshot, inconsistent } = customerSnapshot(reports)
  if (inconsistent) return <p className="modern-footnote">Customer snapshots differ between report rows; no combined customer total is displayed.</p>
  if (!snapshot) return null
  const metrics = [['Customers', snapshot.customers], ['Active', snapshot.active], ['Inactive', snapshot.inactive], ['New on business date', snapshot.newCustomers]]
  return <div className="modern-customer-summary">
    <div className="modern-customer-intro"><span className="modern-icon modern-icon--gold"><Users size={20} /></span><div><h3>Customer snapshot</h3><p>Global counts recorded by the batch</p></div></div>
    <dl>{metrics.map(([label, value]) => <div key={label}><dt>{label}</dt><dd>{numberText(value)}</dd></div>)}</dl>
  </div>
}

function transactionType(type) {
  return ({ DP: 'Deposit', WD: 'Withdrawal', IN: 'Interest', TR: 'Transfer' })[type] || type || 'Unknown'
}

function transactionStatus(status) {
  return ({ C: 'Completed', P: 'Pending', F: 'Failed' })[status] || status || 'Unknown'
}

function TransactionRow({ transaction }) {
  const debit = transaction.direction === 'D'
  const credit = transaction.direction === 'C'
  const tone = debit ? 'red' : credit ? 'green' : 'muted'
  const Icon = transaction.type === 'TR' ? ArrowLeftRight : transaction.type === 'IN' ? CircleDollarSign : debit ? ArrowUpFromLine : credit ? ArrowDownToLine : Banknote
  const stamp = timestampParts(transaction.timestamp)
  const signedAmount = transaction.amount == null ? '—' : `${debit ? '−' : credit ? '+' : ''}${moneyText(debit || credit ? Math.abs(transaction.amount) : transaction.amount)}`
  return <tr>
    <td className="modern-txn-date"><span>{stamp.date}</span>{stamp.time && <small>{stamp.time}</small>}</td>
    <td><span className="modern-txn-type"><span className={`modern-icon modern-icon--${tone}`}><Icon size={16} aria-hidden="true" /></span><b>{transactionType(transaction.type)}</b></span></td>
    <td><span className="modern-account-id">{transaction.account || '—'}</span><small className="modern-txn-id" title={transaction.id}>{transaction.id}</small></td>
    <td className="modern-txn-detail" title={transaction.detail}>{transaction.detail || '—'}</td>
    <td className={`modern-txn-money modern-txn-money--${tone}`}><b>{signedAmount}</b>{transaction.amount != null && <small>{transaction.currency}</small>}</td>
    <td className="modern-txn-money"><span>{moneyText(transaction.balance)}</span>{transaction.balance != null && <small>{transaction.currency}</small>}</td>
    <td><Pill tone={transaction.status === 'C' ? 'success' : transaction.status === 'F' ? 'danger' : 'warning'}>{transactionStatus(transaction.status)}</Pill></td>
  </tr>
}

function Transactions({ query, enabled, retry }) {
  return <section className="modern-dash-section modern-transactions" aria-labelledby="modern-recent-title" aria-busy={query.loading}>
    <div className="modern-section-heading modern-section-heading--table">
      <div className="modern-section-title"><span className="modern-icon modern-icon--teal"><ArrowLeftRight size={20} /></span><div><h2 id="modern-recent-title">Recent transactions</h2><p>Latest {RECENT_TRANSACTION_LIMIT} across all accounts</p></div></div>
      <div className="modern-section-controls"><span className="modern-updated"><Clock3 size={13} /> {query.loading ? 'Refreshing…' : query.updatedAt ? `Updated ${timeText(query.updatedAt)}` : 'Awaiting data'}</span><Link className="modern-section-link" to="/modern/transactions">All transactions <ArrowRight size={15} /></Link></div>
    </div>
    <InlineError query={query} retry={retry} name="Transactions" />
    <div className="modern-table-scroll">
      <table className="modern-ledger-table">
        <thead><tr>{['Date & time', 'Type', 'Account / transaction', 'Detail', 'Amount', 'Balance after', 'Status'].map(heading => <th scope="col" key={heading}>{heading}</th>)}</tr></thead>
        <tbody>
          {!enabled && <tr><td colSpan="7" className="modern-empty-table">Enable Modern integration to view transactions.</td></tr>}
          {enabled && query.loading && query.data == null && Array.from({ length: 5 }, (_, i) => <tr key={i}><td colSpan="7"><Skeleton wide /></td></tr>)}
          {enabled && !query.loading && query.data?.length === 0 && <tr><td colSpan="7" className="modern-empty-table">No transactions have been returned.</td></tr>}
          {enabled && query.error && query.data == null && <tr><td colSpan="7" className="modern-empty-table">Transaction data is unavailable.</td></tr>}
          {query.data?.map(transaction => <TransactionRow key={transaction.id} transaction={transaction} />)}
        </tbody>
      </table>
    </div>
  </section>
}

function QuickActions() {
  return <section className="modern-dash-section modern-quick-section" aria-labelledby="modern-quick-title">
    <div className="modern-section-heading"><h2 id="modern-quick-title">Quick actions</h2></div>
    <div className="modern-quick-grid">{quickActions.map(({ label, to, icon: Icon, tone }) => <Link key={to} to={to} className={`modern-quick-action modern-quick-action--${tone}`}><span className={`modern-icon modern-icon--${tone}`}><Icon size={24} strokeWidth={1.8} /></span><span>{label}</span><ArrowUpRight size={14} className="modern-quick-arrow" /></Link>)}</div>
  </section>
}

export default function ModernDashboard({ integrationEnabled = false, writesEnabled = false }) {
  const [businessDate, setBusinessDate] = useState(previousBusinessDate)
  const [transactionRefresh, setTransactionRefresh] = useState(0)
  const [reportRefresh, setReportRefresh] = useState(0)
  const loadTransactions = useCallback(async (signal) => parseTransactions(await apiGet('/api/zos/transactions', { signal })), [])
  const loadReports = useCallback(signal => fetchDailyReports(apiGet, businessDate, signal), [businessDate])
  const transactions = useDashboardRead({ enabled: integrationEnabled, load: loadTransactions, requestKey: 'transactions', refresh: transactionRefresh, interval: 60000 })
  const reports = useDashboardRead({ enabled: integrationEnabled && Boolean(businessDate), load: loadReports, requestKey: businessDate, refresh: reportRefresh })
  const refreshTransactions = () => setTransactionRefresh(value => value + 1)
  const refreshReports = () => setReportRefresh(value => value + 1)
  const refreshAll = () => { refreshTransactions(); refreshReports() }
  const busy = transactions.loading || reports.loading
  const readConfirmed = !transactions.error && transactions.updatedAt || !reports.error && reports.updatedAt
  const connectionTone = !integrationEnabled ? 'muted' : readConfirmed ? 'success' : transactions.error && reports.error ? 'danger' : 'warning'
  const connectionLabel = !integrationEnabled ? 'Integration disabled' : readConfirmed ? 'API read confirmed' : transactions.error && reports.error ? 'API unavailable' : 'Awaiting API response'
  const reportRows = reports.data
  const closedCount = CURRENCIES.filter(currency => reportRows?.get(currency)?.state === 'C').length

  return <div className="modern-dashboard">
    <section className="modern-dashboard-hero">
      <div className="modern-hero-content"><div className="modern-hero-icon"><Landmark size={28} strokeWidth={1.6} /></div><div><h1>Banking dashboard</h1><p>MoniBank Modern <span>·</span> IBM z/OS <span>·</span> CICS / Db2</p></div></div>
      <div className="modern-hero-controls"><div className="modern-hero-status"><Pill tone={connectionTone} dot>{connectionLabel}</Pill><span><ShieldCheck size={14} /> {writesEnabled ? 'Write operations enabled' : 'Read-only in Java'}</span></div><button type="button" className="modern-refresh-button" onClick={refreshAll} disabled={!integrationEnabled || busy}><RefreshCw size={17} className={busy ? 'animate-spin' : ''} /> Refresh</button></div>
    </section>
    {!integrationEnabled && <div role="status" className="modern-integration-notice"><CircleAlert size={18} /><span>Start the Modern backend and enable integration to load live bank data.</span></div>}
    <section className="modern-dash-section modern-reports" aria-labelledby="modern-reports-title" aria-busy={reports.loading}>
      <div className="modern-section-heading">
        <div className="modern-section-title"><span className="modern-icon modern-icon--gold"><Database size={20} /></span><div><h2 id="modern-reports-title">Daily close reports</h2><p>Business date {reportDateText(businessDate)}{reportRows ? ` · ${closedCount} of 3 currency reports closed` : ''}</p></div></div>
        <div className="modern-section-controls"><label className="modern-date-control"><CalendarDays size={16} /><span className="sr-only">Business date</span><input aria-label="Business date" type="date" value={businessDate} max={localDateString()} onChange={event => setBusinessDate(event.target.value)} /></label><Link className="modern-section-link" to="/modern/reports">Open reports <ArrowRight size={15} /></Link></div>
      </div>
      <InlineError query={reports} retry={refreshReports} name="Daily reports" />
      <div className="modern-currency-grid">
        {CURRENCIES.map(currency => <ReportCard key={currency} currency={currency} report={reportRows?.get(currency)} loading={reports.loading} enabled={integrationEnabled && Boolean(businessDate)} failed={Boolean(reports.error)} />)}
      </div>
      {integrationEnabled && !businessDate && <p className="modern-footnote">Choose a business date to view the batch reports.</p>}
      {reportRows?.size === 0 && <p role="status" className="modern-footnote">No batch report exists for this date. Choose an earlier business date or run the approved daily-close process separately.</p>}
      <CustomerSummary reports={reportRows} />
    </section>
    <Transactions query={transactions} enabled={integrationEnabled} retry={refreshTransactions} />
    <QuickActions />
  </div>
}
