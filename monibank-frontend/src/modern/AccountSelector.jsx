import { useState } from 'react'
import { Search } from 'lucide-react'
import FormField, { Input, Select } from '../components/ui/FormField.jsx'
import { matchingAccounts } from './accountOptions.js'

export default function AccountSelector({ id, label, accounts, value, onChange, disabled, placeholder, loading }) {
  const [search, setSearch] = useState('')
  const options = matchingAccounts(accounts, search, value)
  const selected = accounts.find(account => account.id === value)
  return <div className="space-y-2 sm:col-span-2">
    <FormField id={id + '-search'} label={label + ' search'}>
      <div className="relative">
        <Search size={16} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-mb-muted" />
        <Input id={id + '-search'} className="pl-10" value={search} disabled={disabled}
          placeholder="Name, surname, account ID, IBAN or currency" onChange={event => setSearch(event.target.value)} />
      </div>
    </FormField>
    <FormField id={id} label={label} hint={selected ? `${selected.customerName ? selected.customerName + ' · ' : ''}${selected.currency} · Customer ${selected.customer || '—'}${selected.iban ? ' · ' + selected.iban : ''}` : undefined}>
      <Select id={id} value={selected ? value : ''} disabled={disabled || !options.length} onChange={event => onChange(event.target.value)}>
        <option value="">{loading ? 'Loading accounts…' : !accounts.length ? placeholder : !options.length ? 'No matching accounts' : 'Select account…'}</option>
        {options.map(account => <option key={account.id} value={account.id}>{account.customerName ? account.customerName + ' · ' : ''}{account.id} · {account.currency}{account.status === 'I' ? ' · Inactive' : ''}{account.iban ? ' · ' + account.iban : ''}{!account.customerName && account.customer ? ' · ' + account.customer : ''}</option>)}
      </Select>
    </FormField>
  </div>
}
