import { useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { useAppStore } from '@/stores/app-store'
import { id } from '@/lib/id'

export function DentistsPage() {
  const { dentists, upsertDentist, activeBranchId } = useAppStore()
  const [form, setForm] = useState({ fullName:'', specialty:'Odontología general', licenseNumber:'', room:'Consultorio 1', schedule:'Lun-Vie 08:00-14:00' })
  function submit(e:React.FormEvent){ e.preventDefault(); upsertDentist({ id:id('d'), organizationId:'org_1', branchId:activeBranchId, ...form, active:true }); setForm({ fullName:'', specialty:'Odontología general', licenseNumber:'', room:'Consultorio 1', schedule:'Lun-Vie 08:00-14:00' }) }
  return <div><PageHeader title="Odontólogos y personal" description="Administración de odontólogos y asignaciones." />
    <div className="grid gap-4 xl:grid-cols-[360px_1fr]"><Card><CardContent className="p-5"><form className="space-y-3" onSubmit={submit}><div className="font-medium">Nuevo odontólogo</div>
      {Object.entries({fullName:'Nombre',specialty:'Especialidad',licenseNumber:'Colegiatura',room:'Consultorio',schedule:'Horario'}).map(([k,l])=><div key={k} className="space-y-1"><Label>{l}</Label><Input value={(form as any)[k]} onChange={e=>setForm(f=>({...f,[k]:e.target.value}))} required={k!=='room'} /></div>)}
      <Button type="submit">Registrar</Button></form></CardContent></Card>
      <Card><CardContent className="p-5"><Table><THead><TR><TH>Nombre</TH><TH>Especialidad</TH><TH>Colegiatura</TH><TH>Consultorio</TH><TH>Horario</TH></TR></THead><TBody>{dentists.map(d=><TR key={d.id}><TD className="font-medium">{d.fullName}</TD><TD>{d.specialty}</TD><TD>{d.licenseNumber}</TD><TD>{d.room}</TD><TD>{d.schedule}</TD></TR>)}</TBody></Table></CardContent></Card></div></div>
}