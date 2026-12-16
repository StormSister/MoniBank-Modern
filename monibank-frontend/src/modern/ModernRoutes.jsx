import { Navigate, Route, Routes } from 'react-router-dom'
import ModernDashboard from './ModernDashboard.jsx'
import ModernResourcePage from './ModernResourcePage.jsx'
import ModernStatements from './ModernStatements.jsx'
import ModernDailyReports from './ModernDailyReports.jsx'

export default function ModernRoutes({ integrationEnabled, writesEnabled }) {
  return <Routes>
    <Route index element={<Navigate to="dashboard" replace />} />
    <Route path="dashboard" element={<ModernDashboard integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="customers" element={<ModernResourcePage key="customers" kind="customers" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="accounts" element={<ModernResourcePage key="accounts" kind="accounts" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="cards" element={<ModernResourcePage key="cards" kind="cards" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="cash-desk" element={<ModernResourcePage key="cash-desk" kind="cash-desk" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="transactions" element={<ModernResourcePage key="transactions" kind="transactions" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="statements" element={<ModernStatements integrationEnabled={integrationEnabled} />} />
    <Route path="transfers" element={<ModernResourcePage key="transfers" kind="transfers" integrationEnabled={integrationEnabled} writesEnabled={writesEnabled} />} />
    <Route path="reports" element={<ModernDailyReports integrationEnabled={integrationEnabled} />} />
    <Route path="*" element={<Navigate to="dashboard" replace />} />
  </Routes>
}
