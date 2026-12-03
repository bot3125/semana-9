import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Stethoscope } from 'lucide-react'
import { useAuthStore } from '@/stores/auth-store'
import { useAppStore } from '@/stores/app-store'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { supabase, supabaseConfigured } from '@/lib/supabase'

export function LoginPage() {
  const profiles = useAppStore(s => s.profiles)
  const login = useAuthStore(s => s.login)
  const navigate = useNavigate()
  const [email, setEmail] = useState('admin@sonrisas.local')
  const [password, setPassword] = useState('demo1234')
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(false)

  async function onSubmit(e: React.FormEvent) {
    e.preventDefault()
    setError(''); setLoading(true)
    try {
      if (supabaseConfigured && supabase) {
        const { data, error: err } = await supabase.auth.signInWithPassword({ email, password })
        if (err) throw err
        const profile = profiles.find(p => p.email.toLowerCase() === email.toLowerCase())
        if (!profile) throw new Error('Perfil no encontrado en la organización.')
        login({ ...profile, id: data.user?.id ?? profile.id })
      } else {
        const profile = profiles.find(p => p.email.toLowerCase() === email.toLowerCase())
        if (!profile || password.length < 4) throw new Error('Credenciales inválidas para el entorno de demostración.')
        login(profile)
      }
      navigate('/')
    } catch (err) {
      setError(err instanceof Error ? err.message : 'No se pudo iniciar sesión')
    } finally { setLoading(false) }
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-muted/30 p-4">
      <Card className="w-full max-w-md">
        <CardHeader className="text-center">
          <div className="mx-auto mb-2 flex h-12 w-12 items-center justify-center rounded-xl bg-primary/10 text-primary"><Stethoscope /></div>
          <CardTitle>OdontoSys</CardTitle>
          <CardDescription>Sistema integral de gestión odontológica</CardDescription>
        </CardHeader>
        <CardContent>
          <form className="space-y-4" onSubmit={onSubmit}>
            <div className="space-y-2"><Label htmlFor="email">Correo</Label><Input id="email" type="email" value={email} onChange={e => setEmail(e.target.value)} required /></div>
            <div className="space-y-2"><Label htmlFor="password">Contraseña</Label><Input id="password" type="password" value={password} onChange={e => setPassword(e.target.value)} required /></div>
            {error && <p className="text-sm text-destructive">{error}</p>}
            <Button className="w-full" disabled={loading}>{loading ? 'Ingresando...' : 'Iniciar sesión'}</Button>
          </form>
          <div className="mt-4 rounded-md bg-muted p-3 text-xs text-muted-foreground">
            <div className="font-medium text-foreground">
              {supabaseConfigured ? 'Supabase Auth conectado · credenciales demo' : 'Demo local (sin Supabase configurado)'}
            </div>
            <div>admin@sonrisas.local / demo1234</div>
            <div>recepcion1@sonrisas.local / demo1234</div>
            <div>dent1@sonrisas.local / demo1234</div>
          </div>
        </CardContent>
      </Card>
    </div>
  )
}