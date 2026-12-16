import { useEffect, useState } from 'react'
import { NavLink, Navigate, Route, Routes } from 'react-router-dom'
import { ArrowUpRight, ArrowLeftRight, Banknote, BookOpen, CreditCard, Database, LayoutDashboard, ReceiptText, Users, Wallet } from 'lucide-react'
import Brand from './components/layout/Brand.jsx'
import ModernRoutes from './modern/ModernRoutes.jsx'
import { apiGet } from './lib/api.js'

const links = [
  ['Dashboard', 'dashboard', LayoutDashboard],
  ['Customers', 'customers', Users],
  ['Accounts', 'accounts', Wallet],
  ['Cards', 'cards', CreditCard],
  ['Cash Desk', 'cash-desk', Banknote],
  ['Transactions', 'transactions', ReceiptText],
  ['Transfers', 'transfers', ArrowLeftRight],
  ['Statements', 'statements', BookOpen],
  ['Daily reports', 'reports', Database],
]

export default function App() {
  const [status, setStatus] = useState(null)
  const [statusError, setStatusError] = useState(false)
  const legacyUrl = import.meta.env.VITE_LEGACY_URL || 'https://monibank.stormsister.eu/'
  useEffect(() => {
    const controller = new AbortController()
    const refresh = () => apiGet('/api/modern/status', { signal: controller.signal })
      .then(data => { if (!controller.signal.aborted) { setStatus(data); setStatusError(false) } })
      .catch(error => { if (error.name !== 'AbortError' && !controller.signal.aborted) { setStatus(null); setStatusError(true) } })
    refresh()
    const timer = setInterval(refresh, 15000)
    return () => { controller.abort(); clearInterval(timer) }
  }, [])
  const integrationEnabled = status?.integrationEnabled === true
  const writesEnabled = integrationEnabled && status?.writesEnabled === true
  return <div className="min-h-screen md:flex">
    <aside className="flex flex-col border-b border-mb-border bg-mb-surface md:sticky md:top-0 md:h-screen md:w-64 md:shrink-0 md:border-b-0 md:border-r">
      <div className="px-5 py-4"><Brand /><p className="mt-1 text-xs font-medium text-mb-gold-light">MODERN · IBM Z</p></div>
      <nav aria-label="Operator navigation" className="flex flex-wrap gap-1 px-3 pb-3 md:flex-col">
        {links.map(([label, path, Icon]) => <NavLink key={path} to={`/modern/${path}`} className={({ isActive }) =>
          `flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm transition ${isActive ? 'bg-mb-gold/12 text-mb-gold-light' : 'text-mb-muted hover:text-mb-text hover:bg-white/5'}`}>
          <Icon size={18}/>{label}
        </NavLink>)}
      </nav>
      <div className="mt-auto border-t border-mb-border p-3">
        <a href={legacyUrl} className="flex items-center justify-between rounded-lg border border-mb-border px-3 py-3 text-sm text-mb-text hover:border-mb-gold/50">
          Switch to Legacy <ArrowUpRight size={17}/>
        </a>
      </div>
    </aside>
    <div className="min-w-0 flex-1">
      <header className="flex min-h-16 flex-wrap items-center justify-between gap-2 border-b border-mb-border bg-mb-surface/75 px-5">
        <div className="flex items-center gap-2"><span className="text-sm font-semibold">Operator workspace</span><span className="rounded-full border border-mb-border px-2 py-1 text-xs text-mb-muted">Training demo</span></div>
        <div className="flex flex-wrap items-center gap-3 text-xs" aria-live="polite">
          <span className={integrationEnabled ? 'text-mb-teal' : 'text-mb-muted'}>{statusError ? 'Backend unavailable' : !status ? 'Checking backend…' : integrationEnabled ? 'Integration enabled' : 'Integration disabled'}</span>
          <span className={writesEnabled ? 'text-mb-gold-light' : 'text-mb-muted'}>{writesEnabled ? 'Writes enabled' : 'Writes disabled'}</span>
        </div>
      </header>
      <main className="p-4 sm:p-6">
        <Routes>
          <Route path="/modern/*" element={<ModernRoutes integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
          <Route path="*" element={<Navigate to="/modern/dashboard" replace />} />
        </Routes>
      </main>
    </div>
  </div>
}
