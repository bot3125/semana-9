import { useMemo, useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Select } from '@/components/ui/select'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { Badge } from '@/components/ui/badge'
import { useAppStore } from '@/stores/app-store'
import { useAuthStore } from '@/stores/auth-store'
import { id } from '@/lib/id'
import { formatDateTime } from '@/lib/utils'
import type { AppointmentStatus } from '@/types'

export function AppointmentsPage() {
  const { patients, dentists, appointments, upsertAppointment, addQueueTicket, activeBranchId, addNotification } = useAppStore()
  const user = useAuthStore(s=>s.user)
  const [form, setForm] = useState(() => ({ patientId: patients[0]?.id ?? '', dentistId: dentists[0]?.id ?? '', startsAt: new Date().toISOString().slice(0,16), durationMinutes: 30, reason: 'Control', status: 'scheduled' as AppointmentStatus, room: dentists[0]?.room ?? 'Consultorio 1' }))
  const list = useMemo(()=>appointments.filter(a=>a.branchId===activeBranchId).sort((a,b)=>a.startsAt.localeCompare(b.startsAt)),[appointments,activeBranchId])
  const conflict = (startsAt: string, dentistId: string, ignore?: string) => {
    const s = new Date(startsAt).getTime(); return appointments.some(a => a.id!==ignore && a.dentistId===dentistId && a.status!=='cancelled' && Math.abs(new Date(a.startsAt).getTime()-s) < 30*60000)
  }
  function save(e: React.FormEvent) {
    e.preventDefault();
    if (conflict(form.startsAt, form.dentistId)) return alert('Conflicto de horario para el odontólogo.')
    const ap = { id: id('a'), organizationId:'org_1', branchId: activeBranchId, patientId: form.patientId, dentistId: form.dentistId, room: form.room, startsAt: new Date(form.startsAt).toISOString(), durationMinutes: Number(form.durationMinutes), reason: form.reason, priority: 'normal' as const, status: form.status }
    upsertAppointment(ap); addNotification({ title:'Nueva cita', body:`Cita creada para ${form.startsAt}`, type:'appointment' })
  }
  function toQueue(apId: string) {
    const ap = appointments.find(a=>a.id===apId); if(!ap) return;
    const num = Math.max(0, ...useAppStore.getState().queue.map(q=>q.ticketNumber)) + 1
    addQueueTicket({ id:id('q'), organizationId:'org_1', branchId:ap.branchId, appointmentId:ap.id, patientId:ap.patientId, dentistId:ap.dentistId, room:ap.room, ticketNumber:num, arrivalAt:new Date().toISOString(), type:ap.reason, priority:ap.priority, status:'waiting' })
    addNotification({ title:'Nuevo turno', body:`Turno #${num} generado`, type:'queue' })
  }
  return <div><PageHeader title="Citas" description="Programación y control de citas." />
    <div className="grid gap-4 xl:grid-cols-[360px_1fr]">
      <Card><CardContent className="p-5"><form className="space-y-3" onSubmit={save}>
        <div className="font-medium">Nueva cita</div>
        <div className="space-y-1"><Label>Paciente</Label><Select value={form.patientId} onChange={e=>setForm(f=>({...f,patientId:e.target.value}))}>{patients.map(p=><option key={p.id} value={p.id}>{p.firstName} {p.lastName}</option>)}</Select></div>
        <div className="space-y-1"><Label>Odontólogo</Label><Select value={form.dentistId} onChange={e=>{const d=dentists.find(x=>x.id===e.target.value); setForm(f=>({...f,dentistId:e.target.value, room:d?.room ?? f.room}))}}>{dentists.map(d=><option key={d.id} value={d.id}>{d.fullName}</option>)}</Select></div>
        <div className="space-y-1"><Label>Inicio</Label><Input type="datetime-local" value={form.startsAt} onChange={e=>setForm(f=>({...f,startsAt:e.target.value}))} required /></div>
        <div className="space-y-1"><Label>Duración (min)</Label><Input type="number" value={form.durationMinutes} onChange={e=>setForm(f=>({...f,durationMinutes:Number(e.target.value)}))} /></div>
        <div className="space-y-1"><Label>Motivo</Label><Input value={form.reason} onChange={e=>setForm(f=>({...f,reason:e.target.value}))} /></div>
        <div className="space-y-1"><Label>Consultorio</Label><Input value={form.room} onChange={e=>setForm(f=>({...f,room:e.target.value}))} /></div>
        <Button type="submit">Crear cita</Button>
      </form></CardContent></Card>
      <Card><CardContent className="p-5"><Table><THead><TR><TH>Fecha</TH><TH>Paciente</TH><TH>Odontólogo</TH><TH>Estado</TH><TH></TH></TR></THead><TBody>{list.slice(0,40).map(a=>{const p=patients.find(x=>x.id===a.patientId); const d=dentists.find(x=>x.id===a.dentistId); return <TR key={a.id}><TD>{formatDateTime(a.startsAt)}</TD><TD>{p?`${p.firstName} ${p.lastName}`:'—'}</TD><TD>{d?.fullName}<div className="text-xs text-muted-foreground">{a.room}</div></TD><TD><Badge variant={a.status==='completed'?'success':a.status==='cancelled'?'danger':'secondary'}>{a.status}</Badge></TD><TD className="flex gap-1"><Button size="sm" variant="outline" onClick={()=>toQueue(a.id)}>A cola</Button>{(user?.role==='ADMIN'||user?.role==='RECEPTIONIST')&&<Button size="sm" variant="ghost" onClick={()=>upsertAppointment({...a,status:'cancelled'})}>Cancelar</Button>}</TD></TR>})}</TBody></Table></CardContent></Card>
    </div></div>
}