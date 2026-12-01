import { useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Select } from '@/components/ui/select'
import { Label } from '@/components/ui/label'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { Button } from '@/components/ui/button'
import { useAppStore } from '@/stores/app-store'
import { useAuthStore } from '@/stores/auth-store'
import { id } from '@/lib/id'
import { formatDateTime } from '@/lib/utils'

export function ClinicalPage() {
  const { patients, records, upsertRecord } = useAppStore()
  const user = useAuthStore(s=>s.user)!
  const [patientId, setPatientId] = useState(patients[0]?.id ?? '')
  const [form, setForm] = useState({ reason:'', diagnosis:'', treatment:'', evolution:'', observations:'' })
  const patientRecords = records.filter(r=>r.patientId===patientId)
  function save(e:React.FormEvent){ e.preventDefault(); upsertRecord({ id:id('mr'), patientId, date:new Date().toISOString(), author:user.fullName, ...form }); setForm({ reason:'', diagnosis:'', treatment:'', evolution:'', observations:'' }) }
  return <div className="space-y-4"><PageHeader title="Historia clínica" description="Expediente digital con trazabilidad de registros." />
    <Card><CardContent className="p-4"><Label>Paciente</Label><Select value={patientId} onChange={e=>setPatientId(e.target.value)}>{patients.map(p=><option key={p.id} value={p.id}>{p.firstName} {p.lastName} - {p.code}</option>)}</Select></CardContent></Card>
    <div className="grid gap-4 xl:grid-cols-[360px_1fr]"><Card><CardHeader><CardTitle>Nueva entrada</CardTitle></CardHeader><CardContent><form className="space-y-3" onSubmit={save}>
      {Object.entries({reason:'Motivo',diagnosis:'Diagnóstico',treatment:'Tratamiento',evolution:'Evolución'}).map(([k,l])=><div key={k} className="space-y-1"><Label>{l}</Label><Input value={(form as any)[k]} onChange={e=>setForm(f=>({...f,[k]:e.target.value}))} required /></div>)}
      <div className="space-y-1"><Label>Observaciones</Label><Textarea value={form.observations} onChange={e=>setForm(f=>({...f,observations:e.target.value}))} /></div>
      <Button type="submit">Guardar entrada</Button></form></CardContent></Card>
      <Card><CardHeader><CardTitle>Entradas clínicas</CardTitle></CardHeader><CardContent className="space-y-3">{patientRecords.map(r=><div key={r.id} className="rounded-md border p-3 text-sm"><div className="flex justify-between gap-2"><div className="font-medium">{r.reason}</div><div className="text-xs text-muted-foreground">{formatDateTime(r.date)}</div></div><div className="text-muted-foreground">Autor: {r.author}</div><div><span className="font-medium">Dx:</span> {r.diagnosis}</div><div><span className="font-medium">Tx:</span> {r.treatment}</div><div><span className="font-medium">Evolución:</span> {r.evolution}</div></div>)}{patientRecords.length===0&&<div className="text-sm text-muted-foreground">Sin registros.</div>}</CardContent></Card></div></div>
}