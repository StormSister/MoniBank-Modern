import { test } from 'node:test'
import assert from 'node:assert/strict'
import { parseTransactions, parseReportPage, fetchDailyReports, customerSnapshot, previousBusinessDate, timestampParts } from '../src/modern/dashboardData.js'

const sampleTxn = (i) => ({AT_TXN_ID:`T${i}`,AT_ACCOUNT_ID:'A1',AT_TXN_TYPE:'DP',AT_DIRECTION:'C',AT_STATUS:'C',AT_AMOUNT:123.45,AT_CURRENCY:'PLN',AT_BALANCE_AFTER:200,AT_CREATED_AT:'2026-12-15-13.28.59.123456'})
const envelope = (rows, count = rows.length) => ({MBATXNCA:{AT_RESULT_CODE:'0000',AT_RETURNED_COUNT:count,AT_TRANSACTIONS:rows}})
const report = (currency, overrides = {}) => ({DR_CURRENCY:currency,DR_STATE:'C',DR_OP_COUNT:0,DR_CUST_COUNT:3,DR_ACTIVE_COUNT:2,DR_INACT_COUNT:1,DR_NEW_COUNT:1,DR_DP_AMOUNT:200.1,...overrides})
const reportEnvelope = (rows, more = 'N', next = '', date = '20261215') => ({MBDAYCA:{DR_RESULT_CODE:'0000',DR_BUSINESS_DATE:date,DR_RETURNED_COUNT:rows.length,DR_REPORTS:{DR_REPORT:rows},DR_HAS_MORE:more,DR_NEXT_CURRENCY:next}})

test('LISTTXNA first page, preserves newest-first order and displays only five', () => {
  const rows = Array.from({length:10},(_,i)=>sampleTxn(10-i))
  const result = parseTransactions(envelope(rows))
  assert.equal(result.length,5)
  assert.deepEqual(result.map(row=>row.id),['T10','T9','T8','T7','T6'])
  assert.equal(result[0].amount,123.45)
})
test('COBOL wrapped arrays and padding',()=> {
  const result = parseTransactions({MBATXNCA:{AT_RESULT_CODE:'0000 ',AT_RETURNED_COUNT:2,AT_TRANSACTIONS:{AT_TRANSACTION:[sampleTxn(2),sampleTxn(1),{AT_TXN_ID:''}]}}})
  assert.equal(result.length,2)
  assert.deepEqual(parseTransactions(envelope([],0)),[])
})
test('HTTP 200 application fault is not an empty success',()=> {
  assert.throws(()=>parseTransactions({MBATXNCA:{AT_RESULT_CODE:'9999',AT_ERROR_TEXT:'DB2 ERROR',AT_SQLCODE_TEXT:'-922'}}),/9999.*-922/)
  assert.throws(()=>parseTransactions(envelope([sampleTxn(1)],2)),/count/)
})
test('separate report currency rows; zero distinguished from missing',()=> {
  const data = parseReportPage(reportEnvelope([report('PLN'),report('EUR'),report('USD')]),'20261215')
  assert.equal(data.reports.length,3); assert.equal(data.reports[0].operations,0); assert.equal(data.reports[0].withdrawalAmount,null)
  assert.throws(()=>parseReportPage(reportEnvelope([report('PLN')]),'20261216'),/different business date/)
})
test('global customer totals are displayed once, mismatches detected',()=> {
  let rows = parseReportPage(reportEnvelope([report('PLN'),report('EUR'),report('USD')]),'20261215').reports
  assert.deepEqual(customerSnapshot(new Map(rows.map(row=>[row.currency,row]))),{snapshot:{customers:3,active:2,inactive:1,newCustomers:1},inconsistent:false})
  rows[1].customers=4
  assert.deepEqual(customerSnapshot(new Map(rows.map(row=>[row.currency,row]))),{snapshot:null,inconsistent:true})
})
test('date parameter is YYYYMMDD and first page suffices',async()=> {
  const calls=[]
  const result=await fetchDailyReports(async url=>{calls.push(url);return reportEnvelope([report('PLN'),report('EUR'),report('USD')])},'2026-12-15')
  assert.deepEqual(calls,['/api/zos/reports/daily?date=20261215']);assert.equal(result.size,3)
})
test('follows valid currency cursor when necessary, skips repeat',async()=> {
  const urls=[]
  const result=await fetchDailyReports(async url=>{urls.push(url);return urls.length===1?reportEnvelope([report('EUR'),report('PLN')],'Y','PLN'):reportEnvelope([report('USD')])},'2026-12-15')
  assert.equal(result.size,3);assert.equal(urls[1],'/api/zos/reports/daily?date=20261215&afterCurrency=PLN')
  await assert.rejects(fetchDailyReports(async()=>reportEnvelope([report('PLN')],'Y','PLN'),'2026-12-15'),/repeated/)
})
test('missing batch rows are not synthetic reports; dates and timestamps retain local civil time', async()=> {
  const result=await fetchDailyReports(async()=>reportEnvelope([]),'2026-12-15')
  assert.equal(result.size,0)
  assert.equal(previousBusinessDate(new Date(2026,0,1,1,30)), '2025-12-31')
  assert.deepEqual(timestampParts('2026-12-15-13.28.59.123456'),{date:'15.12.2026',time:'13:28'})
})
