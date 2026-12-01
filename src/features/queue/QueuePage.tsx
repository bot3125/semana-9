import { useMemo } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { useAppStore } from '@/stores/app-store'
import { useAuthStore } from '@/stores/auth-store'
import { formatDateTime } from '@/lib/utils'

const statusVariant: Record<string, any> = { waiting:'warning', registered:'secondary', called:'default', in_attention:'success', completed:'muted', absent:'danger', cancelled:'danger' }
const statusLabel: Record<string,string> = { registered:'Registrado', waiting:'Esperando', called:'Llamado', in_attention:'En atención', completed:'Finalizado', absent:'Ausente', cancelled:'Cancelado' }

export function QueuePage() {
  const { queue, patients, dentists, updateQueueTicket, callNext, activeBranchId } = useAppStore()
  const user = useAuthStore(s => s.user)!
  const items = useMemo(() => queue.filter(q => q.branchId === activeBranchId).sort((a,b)=>a.ticketNumber-b.ticketNumber), [queue, activeBranchId])
  const waiting = items.filter(i => ['registered','waiting'].includes(i.status))

  const act = (id: string, action: string, patch: any) => {
    const res = updateQueueTicket(id, patch, user, action)
    if (!res.ok) alert(res.error)
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Cola de atención" description="Gestión de turnos en tiempo real con control de estado." actions={<Button onClick={() => { const r = callNext(user); if (!r.ok) alert(r.error) }}>Llamar siguiente</Button>} />
      <div className="grid gap-4 md:grid-cols-4">
        <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">En espera</div><div className="text-2xl font-semibold">{waiting.length}</div></CardContent></Card>
        <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Llamados</div><div className="text-2xl font-semibold">{items.filter(i=>i.status==='called').length}</div></CardContent></Card>
        <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">En atención</div><div className="text-2xl font-semibold">{items.filter(i=>i.status==='in_attention').length}</div></CardContent></Card>
        <Card><CardContent className="p-4"><div className="text-sm text-muted-foreground">Finalizados</div><div className="text-2xl font-semibold">{items.filter(i=>i.status==='completed').length}</div></CardContent></Card>
      </div>
      <Card><CardHeader><CardTitle>Turnos</CardTitle></CardHeader><CardContent>
        <Table><THead><TR><TH>Turno</TH><TH>Paciente</TH><TH>Odontólogo</TH><TH>Prioridad</TH><TH>Estado</TH><TH>Llegada</TH><TH>Acciones</TH></TR></THead>
          <TBody>{items.map(t => { const p = patients.find(x=>x.id===t.patientId); const d = dentists.find(x=>x.id===t.dentistId); return (
            <TR key={t.id}>
              <TD className="font-medium">#{t.ticketNumber}</TD>
              <TD>{p ? `${p.firstName} ${p.lastName}` : t.patientId}<div className="text-xs text-muted-foreground">{t.type}</div></TD>
              <TD>{d?.fullName ?? '—'}<div className="text-xs text-muted-foreground">{t.room}</div></TD>
              <TD><Badge variant={t.priority==='emergency'?'danger':t.priority==='urgent'?'warning':'secondary'}>{t.priority}</Badge></TD>
              <TD><Badge variant={statusVariant[t.status]}>{statusLabel[t.status]}</Badge></TD>
              <TD>{formatDateTime(t.arrivalAt)}</TD>
              <TD><div className="flex flex-wrap gap-1">
                <Button size="sm" variant="outline" onClick={()=>act(t.id,'call',{status:'called',calledAt:new Date().toISOString()})}>Llamar</Button>
                <Button size="sm" variant="outline" onClick={()=>act(t.id,'start',{status:'in_attention',startedAt:new Date().toISOString()})}>Iniciar</Button>
                <Button size="sm" variant="outline" onClick={()=>act(t.id,'finish',{status:'completed',finishedAt:new Date().toISOString()})}>Finalizar</Button>
                <Button size="sm" variant="ghost" onClick={()=>act(t.id,'absent',{status:'absent'})}>Ausente</Button>
              </div></TD>
            </TR>) })}</TBody></Table>
      </CardContent></Card>
    </div>
  )
}