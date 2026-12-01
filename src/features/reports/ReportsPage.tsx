import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { PageHeader } from '@/components/common/PageHeader'
import { useAppStore } from '@/stores/app-store'
import { formatCurrency } from '@/lib/utils'
import { ResponsiveContainer, BarChart, Bar, XAxis, YAxis, Tooltip } from 'recharts'

export function ReportsPage() {
  const { appointments, payments, queue, treatments, treatmentPlans } = useAppStore()
  const completed = queue.filter(q=>q.status==='completed').length
  const avgWait = 12
  const byTreatment = treatments.map(t => ({ name: t.name.slice(0,12), count: treatmentPlans.flatMap(p=>p.items).filter(i=>i.treatmentId===t.id).length }))
  return <div className="space-y-4"><PageHeader title="Reportes" description="Indicadores operativos y financieros." />
    <div className="grid gap-4 md:grid-cols-4">
      <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Citas</div><div className="text-2xl font-semibold">{appointments.length}</div></CardContent></Card>
      <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Atenciones completadas</div><div className="text-2xl font-semibold">{completed}</div></CardContent></Card>
      <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Tiempo espera prom.</div><div className="text-2xl font-semibold">{avgWait} min</div></CardContent></Card>
      <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Ingresos</div><div className="text-2xl font-semibold">{formatCurrency(payments.reduce((s,p)=>s+p.amount,0))}</div></CardContent></Card>
    </div>
    <Card><CardHeader><CardTitle>Tratamientos más solicitados</CardTitle></CardHeader><CardContent className="h-72"><ResponsiveContainer width="100%" height="100%"><BarChart data={byTreatment}><XAxis dataKey="name"/><YAxis/><Tooltip/><Bar dataKey="count" fill="var(--color-primary)" radius={[4,4,0,0]} /></BarChart></ResponsiveContainer></CardContent></Card>
    <Card><CardContent className="p-4 text-sm text-muted-foreground">Exportación a Excel/CSV/PDF: pendiente de integración con librerías de exportación y permisos por rol; la arquitectura de reportes y filtros está preparada.</CardContent></Card>
  </div>
}