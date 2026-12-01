import { createBrowserRouter, Navigate } from 'react-router-dom'
import { AppLayout } from '@/components/layout/AppLayout'
import { ProtectedRoute } from '@/components/common/ProtectedRoute'
import { LoginPage } from '@/features/auth/LoginPage'
import { DashboardPage } from '@/features/dashboard/DashboardPage'
import { PatientsPage } from '@/features/patients/PatientsPage'
import { DentistsPage } from '@/features/dentists/DentistsPage'
import { AppointmentsPage } from '@/features/appointments/AppointmentsPage'
import { QueuePage } from '@/features/queue/QueuePage'
import { MessagesPage } from '@/features/messages/MessagesPage'
import { ClinicalPage } from '@/features/clinical/ClinicalPage'
import { OdontogramPage } from '@/features/odontogram/OdontogramPage'
import { TreatmentsPage } from '@/features/treatments/TreatmentsPage'
import { BillingPage } from '@/features/billing/BillingPage'
import { InventoryPage } from '@/features/inventory/InventoryPage'
import { ReportsPage } from '@/features/reports/ReportsPage'
import { SettingsPage } from '@/features/settings/SettingsPage'

export const router = createBrowserRouter([
  { path: '/login', element: <LoginPage /> },
  {
    element: <ProtectedRoute />,
    children: [{
      element: <AppLayout />,
      children: [
        { index: true, element: <DashboardPage /> },
        { path: 'patients', element: <PatientsPage /> },
        { path: 'dentists', element: <ProtectedRoute roles={['ADMIN','RECEPTIONIST']} />, children:[{index:true, element:<DentistsPage/>}] },
        { path: 'appointments', element: <AppointmentsPage /> },
        { path: 'queue', element: <QueuePage /> },
        { path: 'messages', element: <MessagesPage /> },
        { path: 'clinical', element: <ProtectedRoute roles={['ADMIN','DENTIST','ASSISTANT']} />, children:[{index:true, element:<ClinicalPage/>}] },
        { path: 'odontogram', element: <ProtectedRoute roles={['ADMIN','DENTIST','ASSISTANT']} />, children:[{index:true, element:<OdontogramPage/>}] },
        { path: 'treatments', element: <TreatmentsPage /> },
        { path: 'billing', element: <ProtectedRoute roles={['ADMIN','RECEPTIONIST']} />, children:[{index:true, element:<BillingPage/>}] },
        { path: 'inventory', element: <ProtectedRoute roles={['ADMIN','ASSISTANT']} />, children:[{index:true, element:<InventoryPage/>}] },
        { path: 'reports', element: <ProtectedRoute roles={['ADMIN']} />, children:[{index:true, element:<ReportsPage/>}] },
        { path: 'settings', element: <ProtectedRoute roles={['ADMIN']} />, children:[{index:true, element:<SettingsPage/>}] },
        { path: '*', element: <Navigate to="/" replace /> },
      ],
    }],
  },
])