import { test } from 'node:test'
import assert from 'node:assert/strict'
import { parseAccountPage, fetchActiveAccounts, eligibleTargets, matchingAccounts } from '../src/modern/accountOptions.js'

const row = (n, currency = 'PLN', status = 'A') => ({
  MA_ACCOUNT_ID: 'A' + String(n).padStart(12, '0'),
  MA_CUSTOMER_ID: 'C000000000001 ', MA_IBAN: 'PL TEST ' + n,
  MA_CURRENCY: currency + ' ', MA_STATUS: status,
})
const page = (rows, next = '', wrapped = true) => ({ MBLACCCA: {
  MA_RESULT_CODE: '0000', MA_RETURNED_COUNT: rows.length, MA_HAS_MORE: next ? 'Y' : 'N', MA_NEXT_ID: next,
  MA_ACCOUNTS: wrapped ? { MA_ACCOUNT: [...rows, {}] } : [...rows, {}],
}})

test('reads nested and direct Swagger rows; ignores padded COBOL occurrences', () => {
  for (const wrapped of [true, false]) {
    const out = parseAccountPage(page([row(1)], '', wrapped))
    assert.equal(out.accounts.length, 1)
    assert.equal(out.accounts[0].currency, 'PLN')
    assert.equal(out.accounts[0].customer, 'C000000000001')
  }
})

test('loads all pages and excludes inactive accounts; same currency targets only', async () => {
  const calls = []
  const cursor = row(10).MA_ACCOUNT_ID
  const get = async (path) => {
    calls.push(path)
    return path.includes('?') ? page([row(11, 'EUR'), row(12), row(13, 'PLN', 'I')]) : page(
      Array.from({length: 10}, (_, i) => row(i + 1, i === 1 ? 'EUR' : 'PLN')), cursor)
  }
  const accounts = await fetchActiveAccounts(get)
  assert.deepEqual(calls, ['/api/zos/accounts', '/api/zos/accounts?after=' + cursor])
  assert.equal(accounts.length, 12)
  const targets = eligibleTargets(accounts, row(1).MA_ACCOUNT_ID)
  assert.ok(targets.every(account => account.currency === 'PLN' && account.id !== row(1).MA_ACCOUNT_ID))
  assert.ok(targets.some(account => account.id === row(12).MA_ACCOUNT_ID))
  assert.deepEqual(eligibleTargets(accounts, ''), [])
})

test('search by currency or IBAN and preserve the selected option', () => {
  const accounts = parseAccountPage(page([row(1), row(2, 'EUR')])).accounts
  assert.deepEqual(matchingAccounts(accounts, 'eur', '').map(row => row.currency), ['EUR'])
  assert.deepEqual(matchingAccounts(accounts, 'TEST 2', accounts[0].id), accounts)
})

test('rejects Db2 errors and incomplete or repeated page cursors', async () => {
  assert.throws(() => parseAccountPage({ MBLACCCA: { MA_RESULT_CODE: '9999', MA_ERROR_TEXT: 'DB2 ERROR' } }), /DB2 ERROR/)
  assert.throws(() => parseAccountPage({ MBLACCCA: { MA_RESULT_CODE: '0000', MA_RETURNED_COUNT: 3, MA_ACCOUNTS: [] } }), /Incomplete/)
  await assert.rejects(() => fetchActiveAccounts(async () => page([row(1)], row(1).MA_ACCOUNT_ID)), /repeated/)
})

test('keeps real balances when available and distinguishes missing from zero', () => {
  const amounts = [undefined, 0, '123.45', '-5.50', '']
  const rows = amounts.map((balance, i) => ({ ...row(i+1), MA_BALANCE: balance, MA_OVERDRAFT: '20.00', MA_BLOCKED: 0 }))
  const accounts = parseAccountPage(page(rows)).accounts
  assert.deepEqual(accounts.map(account => account.balance), [null, 0, 123.45, -5.5, null])
  assert.equal(accounts[0].overdraft, 20)
  assert.equal(accounts[0].blocked, 0)
})
