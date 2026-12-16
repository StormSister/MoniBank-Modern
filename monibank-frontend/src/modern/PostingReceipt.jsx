import { optionalNumber } from './dashboardData.js'
import { moneyText, stampText, typeText, statusText } from './readPresentation.js'

const text = value => String(value ?? '').trim() || '—'

export default function PostingReceipt({ cash, data }) {
  const currency = cash ? data.CA_TXN_CURRENCY : data.TF_CURRENCY
  const money = value => moneyText(optionalNumber(value), currency?.trim())
  const rows = cash ? [
    ['Transaction ID', text(data.CA_TXN_ID)],
    ['Request reference (Java)', text(data.CA_REQUEST_ID)],
    ['Account', text(data.CA_ACCOUNT_ID)],
    ['Operation', typeText(data.CA_TXN_TYPE)],
    ['Amount', money(data.CA_TXN_AMOUNT)],
    ['Balance after', money(data.CA_TXN_BALANCE_AFTER)],
    ['Status', statusText(data.CA_TXN_STATUS)],
    ['Posted at', stampText(data.CA_TXN_CREATED_AT)],
    ['Description', text(data.CA_TXN_DETAIL)],
  ] : [
    ['Request reference (Java)', text(data.TF_REQUEST_ID)],
    ['Source account', text(data.TF_FROM_ACCOUNT)],
    ['Destination account', text(data.TF_TO_ACCOUNT)],
    ['Transfer amount', money(data.TF_AMOUNT)],
    ['Debit transaction ID', text(data.TF_DEBIT_TXN_ID)],
    ['Credit transaction ID', text(data.TF_CREDIT_TXN_ID)],
    ['Source balance after', money(data.TF_FROM_BALANCE)],
    ['Destination balance after', money(data.TF_TO_BALANCE)],
    ['Posted at', stampText(data.TF_CREATED_AT)],
    ['Description', text(data.TF_DETAIL)],
  ]
  return <section className="rounded-xl border border-mb-teal/25 bg-mb-teal/5 p-4">
    <h3 className="mb-3 text-sm font-semibold">Posting receipt</h3>
    <dl className="grid gap-x-6 gap-y-3 sm:grid-cols-2 lg:grid-cols-3">
      {rows.map(([label, value]) => <div key={label} className="min-w-0 border-b border-mb-border/60 pb-2"><dt className="text-xs text-mb-muted">{label}</dt><dd className="mt-1 break-words text-sm font-medium">{value}</dd></div>)}
    </dl>
    <p className="mt-3 text-xs leading-relaxed text-mb-muted">The request reference identifies the API request; the transaction ID identifies a completed ledger entry. A transfer has one request reference and two ledger entries.</p>
  </section>
}
