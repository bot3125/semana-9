import { useMemo, useState } from 'react'
import { Plus, Search, Trash2 } from 'lucide-react'
import { PageHeader } from '@/components/common/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { useAppStore } from '@/stores/app-store'
import { calculateAge, formatDate } from '@/lib/utils'
import { id } from '@/lib/id'
import type { Patient } from '@/types'
import { useAuthStore } from '@/stores/auth-store'

const empty = { firstName: '', lastName: '', documentId: '', birthDate: '', phone: '', email: '', address: '', allergies: '', medicalHistory: '' }

export function PatientsPage() {
  const { patients, upsertPatient, removePatient, activeBranchId, addAudit } = useAppStore()
  const user = useAuthStore(s => s.user)
  const [q, setQ] = useState('')
  const [form, setForm] = useState(empty)
  const [editing, setEditing] = useState<string | null>(null)
  const filtered = useMemo(() => patients.filter(p => [p.firstName,p.lastName,p.documentId,p.code,p.email].join(' ').toLowerCase().includes(q.toLowerCase())), [patients,q])

  function submit(e: React.FormEvent) {
    e.preventDefault()
    const duplicate = patients.find(p => p.documentId === form.documentId && p.id !== editing)
    if (duplicate) return alert('Ya existe un paciente con ese documento.')
    const current = patients.find(p => p.id === editing)
    const patient: Patient = {
      id: editing ?? id('p'), organizationId: 'org_1', branchId: current?.branchId ?? activeBranchId,
      code: current?.code ?? `PAC-${String(patients.length + 1).padStart(4,'0')}`,
      documentId: form.documentId, firstName: form.firstName, lastName: form.lastName, birthDate: form.birthDate,
      phone: form.phone, email: form.email, address: form.address, allergies: form.allergies, medicalHistory: form.medicalHistory,
      consentSigned: current?.consentSigned ?? true, createdAt: current?.createdAt ?? new Date().toISOString(),
      observations: current?.observations ?? '',
    }
    upsertPatient(patient)
    addAudit({ actor: user?.fullName ?? 'Sistema', action: editing ? 'PATIENT_UPDATE' : 'PATIENT_CREATE', entity: 'patient', entityId: patient.id, detail: `${patient.firstName} ${patient.lastName}` })
    setForm(empty); setEditing(null)
  }

  return (
    <div>
      <PageHeader title="Pacientes" description="Registro, búsqueda y administración de pacientes." />
      <div className="grid gap-4 xl:grid-cols-[360px_1fr]">
        <Card><CardContent className="p-5"><form className="space-y-3" onSubmit={submit}>
          <div className="font-medium">{editing ? 'Editar paciente' : 'Nuevo paciente'}</div>
          {([['firstName','Nombres'],['lastName','Apellidos'],['documentId','Documento'],['birthDate','Nacimiento','date'],['phone','Teléfono'],['email','Correo','email'],['address','Dirección'],['allergies','Alergias'],['medicalHistory','Antecedentes']] as const).map(([k,label,type]) => (
            <div key={k} className="space-y-1"><Label>{label}</Label><Input type={type ?? 'text'} value={(form as any)[k]} onChange={e=>setForm(f=>({...f,[k]:e.target.value}))} required={['firstName','lastName','documentId','birthDate'].includes(k)} /></div>
          ))}
          <div className="flex gap-2"><Button type="submit"><Plus size={14}/> {editing ? 'Guardar' : 'Crear'}</Button>{editing && <Button type="button" variant="outline" onClick={()=>{setEditing(null);setForm(empty)}}>Cancelar</Button>}</div>
        </form></CardContent></Card>
        <Card><CardContent className="p-5">
          <div className="mb-4 flex items-center gap-2"><Search size={16} className="text-muted-foreground"/><Input placeholder="Buscar por nombre, documento, código..." value={q} onChange={e=>setQ(e.target.value)} /></div>
          <Table><THead><TR><TH>Código</TH><TH>Paciente</TH><TH>Documento</TH><TH>Edad</TH><TH>Contacto</TH><TH></TH></TR></THead>
            <TBody>{filtered.slice(0,30).map(p => <TR key={p.id}>
              <TD>{p.code}</TD><TD><button className="text-left font-medium hover:underline" onClick={()=>{setEditing(p.id); setForm({firstName:p.firstName,lastName:p.lastName,documentId:p.documentId,birthDate:p.birthDate,phone:p.phone??'',email:p.email??'',address:p.address??'',allergies:p.allergies??'',medicalHistory:p.medicalHistory??''})}}>{p.firstName} {p.lastName}</button><div className="text-xs text-muted-foreground">Registro {formatDate(p.createdAt)}</div></TD>
              <TD>{p.documentId}</TD><TD>{calculateAge(p.birthDate) ?? '—'}</TD><TD><div>{p.phone}</div><div className="text-xs text-muted-foreground">{p.email}</div></TD>
              <TD><Button variant="ghost" size="icon" onClick={()=>{ if(confirm('Eliminar paciente?')) { removePatient(p.id); addAudit({actor:user?.fullName??'Sistema',action:'PATIENT_DELETE',entity:'patient',entityId:p.id}) } }}><Trash2 size={14}/></Button></TD>
            </TR>)}</TBody></Table>
        </CardContent></Card>
      </div>
    </div>
  )
}