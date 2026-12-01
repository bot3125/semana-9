import { useMemo, useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { Select } from '@/components/ui/select'
import { Button } from '@/components/ui/button'
import { useAppStore } from '@/stores/app-store'
import { formatCurrency } from '@/lib/utils'
import { id } from '@/lib/id'

export function TreatmentsPage() {
  const { treatments, patients, treatmentPlans, upsertTreatmentPlan } = useAppStore()
  const [patientId, setPatientId] = useState(patients[0]?.id ?? '')
  const plan = treatmentPlans.find(p=>p.patientId===patientId)
  const total = useMemo(()=> (plan?.items ?? []).reduce((s,it)=>{ const t=treatments.find(x=>x.id===it.treatmentId); return s + (t?.price ?? 0) * (1 - it.discount/100) },0),[plan,treatments])
  function add(treatmentId:string){ const base = plan ?? { id:id('tp'), patientId, createdAt:new Date().toISOString(), items:[] }; upsertTreatmentPlan({ ...base, items:[...base.items,{ treatmentId, status:'pending', discount:0 }] }) }
  function toggle(idx:number){ if(!plan) return; const items = plan.items.map((it,i)=> i===idx ? { ...it, status: (it.status==='pending' ? 'completed' : 'pending') as 'pending' | 'completed' } : it); upsertTreatmentPlan({...plan, items}) }
  return <div className="space-y-4"><PageHeader title="Tratamientos y presupuestos" description="Catálogo, planes de tratamiento y seguimiento." />
    <div className="grid gap-4 xl:grid-cols-2"><Card><CardHeader><CardTitle>Catálogo</CardTitle></CardHeader><CardContent><Table><THead><TR><TH>Tratamiento</TH><TH>Categoría</TH><TH>Precio</TH><TH></TH></TR></THead><TBody>{treatments.map(t=><TR key={t.id}><TD>{t.name}</TD><TD>{t.category}</TD><TD>{formatCurrency(t.price)}</TD><TD><Button size="sm" variant="outline" onClick={()=>add(t.id)}>Agregar</Button></TD></TR>)}</TBody></Table></CardContent></Card>
    <Card><CardHeader><CardTitle>Plan de tratamiento</CardTitle></CardHeader><CardContent className="space-y-3"><Select value={patientId} onChange={e=>setPatientId(e.target.value)}>{patients.map(p=><option key={p.id} value={p.id}>{p.firstName} {p.lastName}</option>)}</Select>
      <div className="space-y-2">{(plan?.items ?? []).map((it,idx)=>{ const t=treatments.find(x=>x.id===it.treatmentId); return <div key={idx} className="flex items-center justify-between rounded-md border p-2 text-sm"><div><div className="font-medium">{t?.name}</div><div className="text-muted-foreground">{it.status} · desc {it.discount}%</div></div><div className="flex items-center gap-2"><span>{formatCurrency((t?.price??0)*(1-it.discount/100))}</span><Button size="sm" variant="ghost" onClick={()=>toggle(idx)}>Alternar</Button></div></div>})}{(!plan||plan.items.length===0)&&<div className="text-sm text-muted-foreground">Sin ítems.</div>}</div>
      <div className="border-t pt-2 text-right font-semibold">Total: {formatCurrency(total)}</div>
    </CardContent></Card></div></div>
}