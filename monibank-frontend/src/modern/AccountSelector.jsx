import { useState } from 'react'
import { ChevronDown, Search, X, Wallet } from 'lucide-react'
import FormField, { Input } from '../components/ui/FormField.jsx'
import { matchingAccounts } from './accountOptions.js'
import { moneyText } from './readPresentation.js'

const accountLabel = account => [account.customerName, account.id, account.currency].filter(Boolean).join(' · ')

export default function AccountSelector({ id, label, accounts, value, onChange, disabled, placeholder, loading, className = 'sm:col-span-2' }) {
  const [search, setSearch] = useState('')
  const [open, setOpen] = useState(false)
  const [highlight, setHighlight] = useState(-1)
  const selected = accounts.find(account => account.id === value)
  const options = matchingAccounts(accounts, search, '')
  const visible = open && !disabled && !loading && accounts.length > 0
  const listId = id + '-options'
  const active = highlight >= 0 && highlight < options.length ? options[highlight] : null
  const close = () => { setOpen(false); setSearch(''); setHighlight(-1) }
  const choose = account => {
    onChange(account.id)
    close()
  }
  const begin = () => {
    if (!disabled && accounts.length && !open) {
      setSearch('')
      setOpen(true)
      setHighlight(-1)
    }
  }
  const keyDown = event => {
    if (event.key === 'Escape') { event.preventDefault(); close(); return }
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault()
      if (!visible) { begin(); setHighlight(event.key === 'ArrowDown' ? 0 : options.length - 1); return }
      if (options.length) setHighlight(index => event.key === 'ArrowDown'
        ? Math.min(options.length - 1, index + 1) : index <= 0 ? options.length - 1 : index - 1)
    }
    if (event.key === 'Enter' && visible) {
      event.preventDefault()
      if (active) choose(active)
      else if (options.length === 1) choose(options[0])
    }
  }
  const emptyLabel = loading ? 'Loading accounts…' : !accounts.length ? placeholder || 'No accounts available' : 'Search by name, account ID, IBAN…'
  return <div className={`min-w-0 space-y-3 ${className}`}>
    <FormField id={id} label={label}>
      <div className="relative">
        <Search size={16} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-mb-muted"/>
        <Input id={id} role="combobox" aria-autocomplete="list" aria-expanded={visible}
          aria-controls={visible ? listId : undefined} aria-activedescendant={visible && active ? id + '-option-' + active.id : undefined}
          autoComplete="off" className="pl-10 pr-10"
          value={visible ? search : selected ? accountLabel(selected) : ''}
          placeholder={visible ? 'Search by name, account ID, IBAN or currency' : emptyLabel}
          disabled={disabled || loading || !accounts.length}
          onFocus={begin} onClick={begin} onBlur={close} onKeyDown={keyDown}
          onChange={event => {
            if (selected) onChange('')
            setSearch(event.target.value); setOpen(true); setHighlight(0)
          }}/>
        <ChevronDown size={16} className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-mb-muted"/>
      </div>
    </FormField>
    {visible && <ul role="listbox" aria-label={label + ' results'} id={listId}
      className="max-h-52 overflow-y-auto rounded-lg border border-mb-border bg-mb-surface p-1">
      {options.map((account, index) => <li key={account.id} role="option" aria-selected={account.id === value}
        id={id + '-option-' + account.id}
        className={`cursor-pointer rounded-md px-3 py-2.5 text-sm ${highlight === index || account.id === value ? 'bg-mb-gold/12 text-mb-gold-light' : 'hover:bg-white/5'}`}
        onMouseDown={event => event.preventDefault()} onClick={() => choose(account)} onMouseEnter={() => setHighlight(index)}>
        <div className="flex items-center justify-between gap-2"><span className="break-words font-medium">{account.customerName || account.id}</span><span className="shrink-0 text-xs text-mb-teal">{account.currency}</span></div>
        <div className="mt-1 break-all font-mono text-xs text-mb-muted">{account.id}{account.iban ? ' · ' + account.iban : ''}</div>
        {account.status === 'I' && <span className="text-xs text-mb-muted">Inactive account</span>}
      </li>)}
      {!options.length && <li className="px-3 py-3 text-xs text-mb-muted" role="presentation">No matching accounts.</li>}
    </ul>}
    {selected && !visible && <div className="rounded-lg border border-mb-border bg-mb-panel-soft/70 p-3">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0"><p className="break-words text-sm font-semibold">{selected.customerName || selected.id}</p>
          <p className="mt-1 break-all font-mono text-xs text-mb-muted">{selected.id} · {selected.currency}</p></div>
        <button type="button" aria-label={'Clear ' + label.toLowerCase()} disabled={disabled}
          onClick={() => { onChange(''); close() }} className="shrink-0 rounded p-1 text-mb-muted hover:text-mb-text disabled:opacity-40"><X size={15}/></button>
      </div>
      {selected.iban && <p className="mt-2 break-all font-mono text-xs text-mb-muted">{selected.iban}</p>}
      <div className="mt-3 flex flex-wrap items-center justify-between gap-2 border-t border-mb-border pt-3">
        <span className="flex items-center gap-1.5 text-xs text-mb-muted"><Wallet size={14}/> Current balance</span>
        <span className="font-mono text-sm font-semibold text-mb-gold-light">{selected.balance == null ? 'Not returned' : moneyText(selected.balance, selected.currency)}</span>
      </div>
    </div>}
  </div>
}
