import { useState } from 'react'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { useAppStore } from '@/stores/app-store'
import { formatCurrency } from '@/lib/utils'
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer, CartesianGrid } from 'recharts'

export function DashboardPage() {
  const { patients, appointments, queue, payments, audit } = useAppStore()
  const [today] = useState(() => new Date().toLocaleDateString('en-CA'))
  const todayAppts = appointments.filter((a) => a.startsAt.slice(0, 10) === today)
  const waiting = queue.filter((q) => ['registered', 'waiting', 'called'].includes(q.status)).length
  const attended = queue.filter((q) => q.status === 'completed').length
  const income = payments.reduce((s, p) => s + p.amount, 0)
  const chart = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'].map((name, i) => ({ name, citas: 4 + i * 2, ingresos: 400 + i * 180 }))

  const cards = [
    ['Pacientes registrados', patients.length],
    ['Citas del día', todayAppts.length],
    ['Pendientes', appointments.filter((a) => ['scheduled', 'confirmed'].includes(a.status)).length],
    ['En espera', waiting],
    ['Atendidos', attended],
    ['Ingresos', formatCurrency(income)],
  ] as const

  return (
    <div className="space-y-6">
      <div><h1 className="text-2xl font-semibold">Dashboard</h1><p className="text-sm text-muted-foreground">Indicadores operativos de la clínica.</p></div>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-6">{cards.map(([label, value]) => <Card key={label}><CardHeader className="pb-2"><CardTitle className="text-sm font-medium text-muted-foreground">{label}</CardTitle></CardHeader><CardContent><div className="text-2xl font-semibold">{value}</div></CardContent></Card>)}</div>
      <div className="grid gap-4 xl:grid-cols-2">
        <Card><CardHeader><CardTitle>Atención semanal</CardTitle></CardHeader><CardContent className="h-72"><ResponsiveContainer width="100%" height="100%"><BarChart data={chart}><CartesianGrid strokeDasharray="3 3" /><XAxis dataKey="name" /><YAxis /><Tooltip /><Bar dataKey="citas" fill="var(--color-primary)" radius={[4, 4, 0, 0]} /></BarChart></ResponsiveContainer></CardContent></Card>
        <Card><CardHeader><CardTitle>Actividad reciente</CardTitle></CardHeader><CardContent className="space-y-3 text-sm">{audit.slice(0, 8).map((a) => <div key={a.id} className="flex justify-between gap-3 border-b pb-2 last:border-0"><div><div className="font-medium">{a.action}</div><div className="text-muted-foreground">{a.detail || a.entity}</div></div><div className="text-xs text-muted-foreground">{new Date(a.at).toLocaleString()}</div></div>)}</CardContent></Card>
      </div>
    </div>
  )
}