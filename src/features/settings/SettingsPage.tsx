import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { PageHeader } from '@/components/common/PageHeader'
import { useAppStore } from '@/stores/app-store'
import { supabaseConfigured } from '@/lib/supabase'

export function SettingsPage() {
  const { organization, branches, profiles } = useAppStore()
  return <div className="space-y-4"><PageHeader title="Configuración" description="Organización, sucursales, seguridad e integraciones." />
    <div className="grid gap-4 md:grid-cols-2">
      <Card><CardHeader><CardTitle>Organización</CardTitle></CardHeader><CardContent className="text-sm space-y-2"><div><span className="text-muted-foreground">Nombre:</span> {organization.name}</div><div><span className="text-muted-foreground">Sucursales:</span> {branches.map(b=>b.name).join(', ')}</div><div><span className="text-muted-foreground">Usuarios:</span> {profiles.length}</div></CardContent></Card>
      <Card><CardHeader><CardTitle>Integraciones</CardTitle></CardHeader><CardContent className="text-sm space-y-2"><div><span className="text-muted-foreground">Supabase:</span> {supabaseConfigured ? 'Configurado por variables de entorno' : 'Pendiente de configuración (.env)'}</div><div><span className="text-muted-foreground">WhatsApp:</span> Pendiente de configuración</div><div><span className="text-muted-foreground">Correo:</span> Pendiente de configuración</div><div><span className="text-muted-foreground">Comprobantes electrónicos:</span> No integrado con proveedor autorizado</div></CardContent></Card>
    </div></div>
}