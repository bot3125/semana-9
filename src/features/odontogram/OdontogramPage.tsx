import { useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Select } from '@/components/ui/select'
import { Button } from '@/components/ui/button'
import { useAppStore } from '@/stores/app-store'
import { id } from '@/lib/id'
import { cn } from '@/lib/utils'

const PERMANENT = ['18','17','16','15','14','13','12','11','21','22','23','24','25','26','27','28','48','47','46','45','44','43','42','41','31','32','33','34','35','36','37','38']
const STATUS = ['healthy','caries','restoration','endodontics','crown','extraction','prosthesis','missing'] as const
const labels: Record<string,string> = { healthy:'Sano', caries:'Caries', restoration:'Restauración', endodontics:'Endodoncia', crown:'Corona', extraction:'Extracción', prosthesis:'Prótesis', missing:'Ausente' }
const colors: Record<string,string> = { healthy:'bg-emerald-500/15 border-emerald-500/40', caries:'bg-red-500/15 border-red-500/40', restoration:'bg-blue-500/15 border-blue-500/40', endodontics:'bg-violet-500/15 border-violet-500/40', crown:'bg-amber-500/15 border-amber-500/40', extraction:'bg-zinc-500/15 border-zinc-500/40', prosthesis:'bg-cyan-500/15 border-cyan-500/40', missing:'bg-rose-500/15 border-rose-500/40' }

export function OdontogramPage() {
  const { patients, odontograms, upsertOdontogram } = useAppStore()
  const [patientId, setPatientId] = useState(patients[0]?.id ?? '')
  const current = odontograms.find((o) => o.patientId === patientId)
  const [teeth, setTeeth] = useState<Record<string, string>>({})
  const [loadedFor, setLoadedFor] = useState<string | null>(null)

  if (loadedFor !== patientId) {
    const c = odontograms.find((o) => o.patientId === patientId)
    setLoadedFor(patientId)
    setTeeth(Object.fromEntries((c?.teeth ?? []).map((t) => [t.tooth, t.status])))
  }

  function setStatus(tooth: string, status: string) { setTeeth((t) => ({ ...t, [tooth]: status })) }
  function save() { upsertOdontogram({ id: current?.id ?? id('og'), patientId, dentition: 'permanent', updatedAt: new Date().toISOString(), teeth: Object.entries(teeth).map(([tooth, status]) => ({ tooth, status })) }) }

  return <div className="space-y-4"><PageHeader title="Odontograma" description="Odontograma digital con nomenclatura FDI." actions={<Button onClick={save}>Guardar odontograma</Button>} />
    <Card><CardContent className="p-4 space-y-2"><div className="text-sm font-medium">Paciente</div><Select value={patientId} onChange={(e) => setPatientId(e.target.value)}>{patients.map((p) => <option key={p.id} value={p.id}>{p.firstName} {p.lastName}</option>)}</Select></CardContent></Card>
    <Card><CardHeader><CardTitle>Dentición permanente (FDI)</CardTitle></CardHeader><CardContent><div className="grid grid-cols-4 gap-2 sm:grid-cols-8">{PERMANENT.map((tooth) => { const st = teeth[tooth] ?? 'healthy'; return <div key={tooth} className={cn('rounded-md border p-2 text-center', colors[st])}><div className="text-xs font-semibold">{tooth}</div><select className="mt-1 w-full bg-transparent text-[11px]" value={st} onChange={(e) => setStatus(tooth, e.target.value)}>{STATUS.map((s) => <option key={s} value={s}>{labels[s]}</option>)}</select></div> })}</div>
    <div className="mt-4 flex flex-wrap gap-2 text-xs">{STATUS.map((s) => <span key={s} className={cn('rounded-full border px-2 py-1', colors[s])}>{labels[s]}</span>)}</div></CardContent></Card></div>
}