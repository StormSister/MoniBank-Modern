import { useState, useCallback } from 'react'
import { ArrowDownToLine, ArrowUpFromLine, Banknote, CalendarDays, CheckCircle2, CircleDollarSign, Database, RefreshCw, Users } from 'lucide-react'
import FormField, { Input } from '../components/ui/FormField.jsx'
import Button from '../components/ui/Button.jsx'
import Panel from '../components/ui/Panel.jsx'
import Notice from '../components/ui/Notice.jsx'
import { apiGet } from '../lib/api.js'
import { CURRENCIES, customerSnapshot, fetchDailyReportDetails, previousBusinessDate, localDateString } from './dashboardData.js'
import { countText, moneyText, stampText } from './readPresentation.js'
import useDashboardRead from './useDashboardRead.js'
import ReadDetails from './ReadDetails.jsx'

const currencyStyle = {
  PLN: { name: 'Polish zloty', symbol: 'zł', tone: 'text-mb-gold-light' },
  EUR: { name: 'Euro', symbol: '€', tone: 'text-mb-teal' },
  USD: { name: 'US dollar', symbol: '$', tone: 'text-sky-300' },
}
const metricGroups = [
  { title: 'Completed ledger postings', desc: 'All completed deposits, withdrawals, interest postings and transfer entries. A transfer creates two ledger postings.', key: 'operations', icon: Database },
  { title: 'Cash deposits — count', desc: 'Number of completed cash deposits on the selected business date.', key: 'deposits', icon: ArrowDownToLine },
  { title: 'Cash deposits — total amount', desc: 'Sum of cash deposit amounts in each currency.', key: 'depositAmount', money: true },
  { title: 'Cash withdrawals — count', desc: 'Number of completed cash withdrawals.', key: 'withdrawals', icon: ArrowUpFromLine },
  { title: 'Cash withdrawals — total amount', desc: 'Sum of cash withdrawal amounts, shown as a positive total.', key: 'withdrawalAmount', money: true },
  { title: 'Interest postings — count', desc: 'Number of completed interest entries.', key: 'interest', icon: CircleDollarSign },
  { title: 'Interest posted — total amount', desc: 'Sum of interest postings in each currency.', key: 'interestAmount', money: true },
]
const customerMetrics = [
  ['Total customers', 'customers', 'All customers in the registry when the batch ran.'],
  ['Active customers', 'active', 'Customers with active status at batch execution.'],
  ['Inactive customers', 'inactive', 'Customers with inactive status at batch execution.'],
  ['New customers', 'newCustomers', 'Customers created on the selected business date.'],
]

function StateCard({ currency, report, loading }) {
  const visual = currencyStyle[currency] || { name: currency, symbol: currency, tone: 'text-mb-teal' }
  const closed = report?.state === 'C'
  return <article className="mb-panel min-w-0 p-4">
    <div className="flex items-center gap-3">
      <span className={`grid size-12 shrink-0 place-items-center rounded-xl border border-mb-border bg-mb-surface text-xl font-semibold ${visual.tone}`}>{visual.symbol}</span>
      <div className="min-w-0 flex-1"><h2 className="font-semibold">{currency}</h2><p className="text-xs text-mb-muted">{visual.name}</p></div>
      <span className={`inline-flex items-center gap-1 text-xs font-medium ${closed ? 'text-mb-terminal' : 'text-mb-muted'}`}>
        {closed && <CheckCircle2 size={14}/>}
        {closed ? 'Closed' : report ? `State ${report.state || 'unknown'}` : loading ? 'Loading…' : 'No report'}
      </span>
    </div>
    <dl className="mt-4 grid gap-2 text-sm">
      {[
        ['Batch result', report?.result === 'OK' ? 'Successful (OK)' : report?.result || '—'],
        ['Closed at', report?.closedAt ? stampText(report.closedAt) : '—'],
        ['Batch reference', report?.requestId || '—'],
      ].map(([label, value]) => <div key={label} className="flex flex-wrap items-baseline justify-between gap-1 border-t border-mb-border/60 pt-2"><dt className="text-xs text-mb-muted">{label}</dt><dd className="text-right font-medium">{value}</dd></div>)}
    </dl>
  </article>
}

function Comparison({ reports, currencies }) {
  return <Panel title="Daily activity by currency">
    <div className="overflow-x-auto">
      <table className="w-full min-w-[690px] border-collapse text-sm">
        <thead className="bg-white/[.025] text-left"><tr>
          <th scope="col" className="p-4 font-medium text-mb-muted">Metric</th>
          {currencies.map(currency => <th scope="col" key={currency} className="p-4 text-right font-semibold">{currency}</th>)}
        </tr></thead>
        <tbody>{metricGroups.map(({ title, desc, key, icon: Icon, money }) =>
          <tr key={key} className="border-t border-mb-border">
            <th scope="row" className="max-w-[360px] px-4 py-3 text-left font-medium">
              <div className="flex items-center gap-2">{Icon && <Icon size={16} className="shrink-0 text-mb-teal"/>}{title}</div>
              <p className="mt-1 text-xs font-normal leading-relaxed text-mb-muted">{desc}</p>
            </th>
            {currencies.map(currency => <td key={currency} className="whitespace-nowrap px-4 py-3 text-right font-mono text-sm">{money ? moneyText(reports.get(currency)?.[key], currency) : countText(reports.get(currency)?.[key])}</td>)}
          </tr>)}</tbody>
      </table>
    </div>
    <p className="border-t border-mb-border p-4 text-xs leading-relaxed text-mb-muted">Transfer amounts are not separately reported by DAYRPT. Amounts in different currencies are never added together. A dash means no value was returned; zero means the batch recorded zero.</p>
  </Panel>
}

function Customers({ reports }) {
  const { snapshot, inconsistent } = customerSnapshot(reports)
  if (inconsistent || !snapshot) return <Panel title="Customer snapshot">
    <div className="space-y-3 p-4"><p className="text-sm text-mb-muted">{inconsistent ? 'The customer counts differ between saved currency reports. Individual snapshots are shown below; no combined total is calculated.' : 'No closed report is available for a global customer snapshot.'}</p>
      <div className="grid gap-3 md:grid-cols-3">{[...reports.values()].map(row => <div key={row.currency} className="rounded-lg border border-mb-border p-3"><h3 className="mb-2 font-semibold">{row.currency}</h3>{customerMetrics.map(([label, key]) => <div className="flex justify-between gap-2 py-1 text-xs" key={key}><span className="text-mb-muted">{label}</span><b>{countText(row[key])}</b></div>)}</div>)}</div>
    </div>
  </Panel>
  return <Panel title="Customer snapshot" action={<Users size={20} className="text-mb-gold-light"/>}>
    <div className="grid gap-3 p-4 sm:grid-cols-2 xl:grid-cols-4">
      {customerMetrics.map(([label, key, explanation]) => <div key={key} className="rounded-xl border border-mb-border bg-white/[.025] p-4">
        <p className="text-xs font-medium text-mb-muted">{label}</p><p className="mt-2 text-2xl font-semibold tabular-nums">{countText(snapshot[key])}</p><p className="mt-2 text-xs leading-relaxed text-mb-muted">{explanation}</p>
      </div>)}
    </div>
    <p className="mx-4 mb-4 text-xs leading-relaxed text-mb-muted">DAYRPT counts customers globally, not by account currency. The same snapshot may be saved in several currency rows, so these counts are displayed only once.</p>
  </Panel>
}

export default function ModernDailyReports({ integrationEnabled }) {
  const [date, setDate] = useState(previousBusinessDate)
  const [refresh, setRefresh] = useState(0)
  const load = useCallback(signal => fetchDailyReportDetails(apiGet, date, signal), [date])
  const query = useDashboardRead({ enabled: integrationEnabled && !!date, load, requestKey: date, refresh })
  const reports = query.error ? null : query.data?.reports
  const currencies = [...new Set([...CURRENCIES, ...(reports?.keys() || [])])]
  return <div className="mx-auto max-w-[1220px] space-y-5">
    <header className="flex flex-wrap items-center justify-between gap-4">
      <div className="flex items-center gap-3"><span className="grid size-12 place-items-center rounded-xl border border-mb-border bg-mb-gold/10 text-mb-gold-light"><Banknote size={25}/></span><div><h1 className="text-2xl font-semibold">Daily close reports</h1><p className="mt-1 text-sm text-mb-muted">Review completed batch reports stored in Db2.</p></div></div>
      <div className="flex items-end gap-2"><FormField id="report-date" label="Business date"><div className="relative"><CalendarDays className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-mb-gold-light" size={16}/><Input id="report-date" type="date" className="pl-10" value={date} max={localDateString()} onChange={event => setDate(event.target.value)} /></div></FormField>
        <Button type="button" disabled={!integrationEnabled || !date || query.loading} onClick={() => setRefresh(n => n + 1)}><RefreshCw size={16} className={query.loading ? 'animate-spin' : ''}/> Refresh</Button></div>
    </header>
    {!integrationEnabled && <Notice>Enable the Modern integration to read stored reports.</Notice>}
    {query.error && <Notice>{query.error}</Notice>}
    {query.loading && !reports && <p role="status" className="text-sm text-mb-muted">Loading saved daily reports…</p>}
    {reports && <><div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">{currencies.map(currency => <StateCard key={currency} currency={currency} report={reports.get(currency)} loading={query.loading}/>)}</div>
      {reports.size === 0 ? <Panel><p className="p-5 text-sm text-mb-muted">No saved daily-close report exists for this business date. Select another date. Reading this page does not run the batch.</p></Panel> : <>
        <Comparison reports={reports} currencies={currencies}/><Customers reports={reports}/>
      </>}
      <ReadDetails pages={query.data.pages}>DAYRPT writes the daily aggregates; GETDAYRP reads the already stored report via CICS and z/OS Connect. The JSON below preserves the original response, including unused fixed-size COBOL array slots. The main view displays only the returned records. The request makes no changes to Db2.</ReadDetails>
    </>}
  </div>
}
