import { useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Select } from '@/components/ui/select'
import { Button } from '@/components/ui/button'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { useAppStore } from '@/stores/app-store'
import { formatCurrency, formatDateTime } from '@/lib/utils'

export function BillingPage() {
  const { patients, payments, addPayment, addNotification } = useAppStore()
  const [form, setForm] = useState({ patientId: patients[0]?.id ?? '', amount: 100, method:'Efectivo', concept:'Consulta general', status:'paid' as const })
  function submit(e:React.FormEvent){ e.preventDefault(); addPayment(form as any); addNotification({ title:'Pago registrado', body:`${formatCurrency(form.amount)} - ${form.concept}`, type:'payment' }) }
  const total = payments.reduce((s,p)=>s+p.amount,0)
  return <div className="space-y-4"><PageHeader title="Pagos y finanzas" description="Registro de pagos, saldos y comprobantes internos." />
    <div className="grid gap-4 xl:grid-cols-[360px_1fr]"><Card><CardHeader><CardTitle>Registrar pago</CardTitle></CardHeader><CardContent><form className="space-y-3" onSubmit={submit}>
      <div className="space-y-1"><Label>Paciente</Label><Select value={form.patientId} onChange={e=>setForm(f=>({...f,patientId:e.target.value}))}>{patients.map(p=><option key={p.id} value={p.id}>{p.firstName} {p.lastName}</option>)}</Select></div>
      <div className="space-y-1"><Label>Monto (PEN)</Label><Input type="number" step="0.01" value={form.amount} onChange={e=>setForm(f=>({...f,amount:Number(e.target.value)}))} /></div>
      <div className="space-y-1"><Label>Método</Label><Select value={form.method} onChange={e=>setForm(f=>({...f,method:e.target.value}))}>{['Efectivo','Tarjeta','Transferencia','Yape','Plin'].map(m=><option key={m}>{m}</option>)}</Select></div>
      <div className="space-y-1"><Label>Concepto</Label><Input value={form.concept} onChange={e=>setForm(f=>({...f,concept:e.target.value}))} /></div>
      <Button type="submit">Registrar</Button></form><div className="mt-4 rounded-md bg-muted p-3 text-sm">Total registrado: <span className="font-semibold">{formatCurrency(total)}</span></div></CardContent></Card>
      <Card><CardHeader><CardTitle>Historial</CardTitle></CardHeader><CardContent><Table><THead><TR><TH>Fecha</TH><TH>Paciente</TH><TH>Concepto</TH><TH>Método</TH><TH>Monto</TH></TR></THead><TBody>{payments.map(p=>{ const pt=patients.find(x=>x.id===p.patientId); return <TR key={p.id}><TD>{formatDateTime(p.createdAt)}</TD><TD>{pt?`${pt.firstName} ${pt.lastName}`:'—'}</TD><TD>{p.concept}</TD><TD>{p.method}</TD><TD>{formatCurrency(p.amount)}</TD></TR>})}</TBody></Table></CardContent></Card></div></div>
}