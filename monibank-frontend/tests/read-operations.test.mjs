import { test } from 'node:test'
import assert from 'node:assert/strict'
import { fetchAccountDirectory, matchingAccounts } from '../src/modern/accountOptions.js'
import { fetchDailyReportDetails } from '../src/modern/dashboardData.js'
import { fetchStatementPage, parseStatement, validDate } from '../src/modern/statementData.js'

const account = (i, status = 'A') => ({MA_ACCOUNT_ID:'A'+i,MA_CUSTOMER_ID:'C'+i,MA_CURRENCY:'PLN',MA_IBAN:'PL TEST '+i,MA_STATUS:status})
const accounts = {MBLACCCA:{MA_RESULT_CODE:'0000',MA_HAS_MORE:'N',MA_RETURNED_COUNT:2,MA_ACCOUNTS:{MA_ACCOUNT:[account(1),account(2,'I'),{}]}}}
const customerPage = (i, name, lastName, more='N') => ({MBLISTCA:{ML_RESULT_CODE:'0000',ML_HAS_MORE:more,ML_NEXT_ID:more==='Y'?'C'+i:'',ML_RETURNED_COUNT:1,ML_CUSTOMERS:{ML_CUSTOMER:[{ML_CUSTOMER_ID:'C'+i,ML_FIRST_NAME:name,ML_LAST_NAME:lastName},{}]}}})

test('customer names join by ID across separate customer pages; inactive accounts are retained for statements', async () => {
  const calls=[]
  const get=async path=>{calls.push(path);return path.includes('/accounts')?accounts:path.includes('after=')?customerPage(2,'JAN','KOWALSKI'):customerPage(1,'ŁUKASZ','ŻÓŁĆ','Y')}
  const directory=await fetchAccountDirectory(get)
  assert.equal(directory.rows.length,2)
  assert.equal(directory.rows[0].customerName,'ŁUKASZ ŻÓŁĆ')
  assert.equal(directory.rows[1].customerName,'JAN KOWALSKI')
  assert.deepEqual(matchingAccounts(directory.rows,'zolc lukasz','').map(row=>row.id),['A1'])
  assert.deepEqual(matchingAccounts(directory.rows,'kowalski','').map(row=>row.id),['A2'])
  assert.ok(calls.includes('/api/zos/customers?after=C1'))
  assert.equal((await fetchAccountDirectory(get,undefined,{activeOnly:true})).rows.length,1)
})

test('customer lookup failure preserves the real accounts and explicitly warns about missing names', async () => {
  const directory=await fetchAccountDirectory(async path=>{
    if(path.includes('/accounts'))return accounts
    throw new Error('customer API unavailable')
  })
  assert.equal(directory.rows.length,2)
  assert.equal(directory.rows[0].customerName,'')
  assert.match(directory.warning,/names are unavailable/)
})

const criteria={accountId:'A2',fromDate:'2026-12-01',toDate:'2026-12-16'}
const txn={SM_TXN_ID:'T000000000001',SM_TXN_TYPE:'TR',SM_DIRECTION:'C',SM_STATUS:'C',SM_TXN_CURRENCY:'EUR',SM_AMOUNT:23.45,SM_BALANCE_AFTER:123.45,SM_REQUEST_ID:'ABC12345',SM_CREATED_AT:'2026-12-15-13.28.59.123456'}
const stmt=(rows=[txn],more='N')=>({MBSTMCA:{SM_RESULT_CODE:'0000',SM_ACCOUNT_ID:'A2',SM_FROM_DATE:criteria.fromDate,SM_TO_DATE:criteria.toDate,SM_RETURNED_COUNT:rows.length,SM_HAS_MORE:more,SM_NEXT_TS:txn.SM_CREATED_AT,SM_NEXT_ID:txn.SM_TXN_ID,SM_CURRENCY:'EUR',SM_ACCOUNT_STATUS:'I',SM_OPENING_BAL:100,SM_CREDIT_TOTAL:23.45,SM_DEBIT_TOTAL:0,SM_CLOSING_BAL:123.45,SM_CREDIT_COUNT:1,SM_DEBIT_COUNT:0,SM_TRANSACTIONS:{SM_TRANSACTION:[...rows,{}]}}})

test('statement retains actual summary and paging metadata, skips padding and keeps raw response',async()=>{
  const response=stmt([txn],'Y')
  const result=await fetchStatementPage(async path=>{assert.match(path,/\/accounts\/A2\/statement\?fromDate=2026-12-01&toDate=2026-12-16/);return response},criteria)
  assert.equal(result.opening,100);assert.equal(result.debits,0);assert.equal(result.closing,123.45)
  assert.equal(result.status,'I');assert.equal(result.transactions.length,1)
  assert.equal(result.transactions[0].requestId,'ABC12345')
  assert.deepEqual(result.next,{startTs:txn.SM_CREATED_AT,startId:txn.SM_TXN_ID})
  assert.equal(result.response,response)
  await fetchStatementPage(async path=>{assert.match(path,/startTs=2026-12-15-13.28.59.123456&startId=T000000000001/);return stmt()},criteria,result.next)
})

test('statement validation rejects wrong account/range, application errors and impossible dates',async()=>{
  assert.equal(validDate('2026-02-31'),false)
  assert.equal(validDate('2026-02-28'),true)
  assert.throws(()=>parseStatement(stmt(),{...criteria,accountId:'A3'}),/different account/)
  assert.throws(()=>parseStatement({MBSTMCA:{SM_RESULT_CODE:'9999',SM_ERROR_TEXT:'DB2 ERROR',SM_SQLCODE_TEXT:'-922'}},criteria),/DB2 ERROR.*-922/)
  await assert.rejects(fetchStatementPage(async()=>{throw new Error('unexpected network')},{...criteria,fromDate:'2027-01-01'}),/valid date range/)
})

test('saved reports keep complete response and batch metadata, follow all pages',async()=>{
  const row=(currency)=>({DR_CURRENCY:currency,DR_STATE:'C',DR_RSLT_CODE:'OK',DR_REQUEST_ID:'20261215',DR_OP_COUNT:0})
  const first={MBDAYCA:{DR_RESULT_CODE:'0000',DR_BUSINESS_DATE:'20261215',DR_RETURNED_COUNT:3,DR_HAS_MORE:'Y',DR_NEXT_CURRENCY:'USD',DR_REPORTS:[row('EUR'),row('PLN'),row('USD')]}}
  const second={MBDAYCA:{DR_RESULT_CODE:'0000',DR_BUSINESS_DATE:'20261215',DR_RETURNED_COUNT:1,DR_HAS_MORE:'N',DR_REPORTS:{DR_REPORT:[row('ZAR'),{}]}}}
  const result=await fetchDailyReportDetails(async path=>path.includes('afterCurrency=')?second:first,'2026-12-15')
  assert.equal(result.reports.size,4)
  assert.equal(result.reports.get('PLN').requestId,'20261215')
  assert.equal(result.pages[0].response,first);assert.equal(result.pages[1].response,second)
})
