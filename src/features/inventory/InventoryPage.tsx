import { useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Table, TBody, TD, TH, THead, TR } from '@/components/ui/table'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Select } from '@/components/ui/select'
import { useAppStore } from '@/stores/app-store'
import { useAuthStore } from '@/stores/auth-store'
import { Badge } from '@/components/ui/badge'

export function InventoryPage() {
  const { inventory, inventoryMovements, addInventoryMovement } = useAppStore()
  const user = useAuthStore(s=>s.user)!
  const [itemId, setItemId] = useState(inventory[0]?.id ?? '')
  const [qty, setQty] = useState(1)
  const [type, setType] = useState<'in'|'out'>('out')
  function move(){ if(!itemId||qty<=0) return; addInventoryMovement({ itemId, type, quantity: qty, reason: type==='in'?'Reposición':'Uso en atención', actor: user.fullName }) }
  return <div className="space-y-4"><PageHeader title="Inventario" description="Control de insumos, stock y movimientos." />
    <Card><CardContent className="p-4 flex flex-wrap gap-2 items-end"><div><div className="text-sm font-medium mb-1">Ítem</div><Select value={itemId} onChange={e=>setItemId(e.target.value)}>{inventory.map(i=><option key={i.id} value={i.id}>{i.name}</option>)}</Select></div><div><div className="text-sm font-medium mb-1">Tipo</div><Select value={type} onChange={e=>setType(e.target.value as any)}><option value="in">Entrada</option><option value="out">Salida</option></Select></div><div><div className="text-sm font-medium mb-1">Cantidad</div><Input type="number" min={1} value={qty} onChange={e=>setQty(Number(e.target.value))} className="w-28" /></div><Button onClick={move}>Registrar movimiento</Button></CardContent></Card>
    <div className="grid gap-4 xl:grid-cols-2"><Card><CardHeader><CardTitle>Stock</CardTitle></CardHeader><CardContent><Table><THead><TR><TH>Ítem</TH><TH>Categoría</TH><TH>Stock</TH><TH>Mínimo</TH></TR></THead><TBody>{inventory.map(i=><TR key={i.id}><TD>{i.name}</TD><TD>{i.category}</TD><TD><Badge variant={i.stock<=i.minStock?'danger':'success'}>{i.stock} {i.unit}</Badge></TD><TD>{i.minStock}</TD></TR>)}</TBody></Table></CardContent></Card>
    <Card><CardHeader><CardTitle>Movimientos</CardTitle></CardHeader><CardContent><Table><THead><TR><TH>Fecha</TH><TH>Ítem</TH><TH>Tipo</TH><TH>Cant.</TH><TH>Actor</TH></TR></THead><TBody>{inventoryMovements.slice(0,20).map(m=>{ const it=inventory.find(i=>i.id===m.itemId); return <TR key={m.id}><TD>{new Date(m.createdAt).toLocaleString()}</TD><TD>{it?.name ?? m.itemId}</TD><TD>{m.type==='in'?'Entrada':'Salida'}</TD><TD>{m.quantity}</TD><TD>{m.actor}</TD></TR>})}</TBody></Table></CardContent></Card></div></div>
}