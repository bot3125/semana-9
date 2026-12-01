import { NavLink, Outlet, useNavigate } from 'react-router-dom'
import { Bell, Calendar, CircleDollarSign, ClipboardList, LayoutDashboard, LogOut, MessageSquare, Moon, Package, Settings, Stethoscope, Sun, Users, Activity, FileText } from 'lucide-react'
import { useEffect, useState } from 'react'
import { useAuthStore } from '@/stores/auth-store'
import { useAppStore } from '@/stores/app-store'
import { Button } from '@/components/ui/button'
import { Select } from '@/components/ui/select'
import { cn } from '@/lib/utils'

const nav = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard, roles: ['ADMIN','RECEPTIONIST','DENTIST','ASSISTANT'] },
  { to: '/patients', label: 'Pacientes', icon: Users, roles: ['ADMIN','RECEPTIONIST','DENTIST','ASSISTANT'] },
  { to: '/dentists', label: 'Personal', icon: Stethoscope, roles: ['ADMIN','RECEPTIONIST'] },
  { to: '/appointments', label: 'Citas', icon: Calendar, roles: ['ADMIN','RECEPTIONIST','DENTIST','ASSISTANT'] },
  { to: '/queue', label: 'Cola', icon: Activity, roles: ['ADMIN','RECEPTIONIST','DENTIST','ASSISTANT'] },
  { to: '/messages', label: 'Mensajes', icon: MessageSquare, roles: ['ADMIN','RECEPTIONIST','DENTIST','ASSISTANT'] },
  { to: '/clinical', label: 'Historia clínica', icon: FileText, roles: ['ADMIN','DENTIST','ASSISTANT'] },
  { to: '/treatments', label: 'Tratamientos', icon: ClipboardList, roles: ['ADMIN','RECEPTIONIST','DENTIST'] },
  { to: '/billing', label: 'Pagos', icon: CircleDollarSign, roles: ['ADMIN','RECEPTIONIST'] },
  { to: '/inventory', label: 'Inventario', icon: Package, roles: ['ADMIN','ASSISTANT'] },
  { to: '/reports', label: 'Reportes', icon: LayoutDashboard, roles: ['ADMIN'] },
  { to: '/settings', label: 'Configuración', icon: Settings, roles: ['ADMIN'] },
]

export function AppLayout() {
  const user = useAuthStore(s => s.user)
  const logout = useAuthStore(s => s.logout)
  const navigate = useNavigate()
  const notifications = useAppStore(s => s.notifications)
  const markRead = useAppStore(s => s.markNotificationRead)
  const branches = useAppStore(s => s.branches)
  const activeBranchId = useAppStore(s => s.activeBranchId)
  const setActiveBranch = useAppStore(s => s.setActiveBranch)
  const [dark, setDark] = useState(() => localStorage.getItem('theme') === 'dark')
  const unread = notifications.filter(n => !n.read).length

  useEffect(() => { document.documentElement.classList.toggle('dark', dark); localStorage.setItem('theme', dark ? 'dark' : 'light') }, [dark])
  if (!user) return null
  const items = nav.filter(i => i.roles.includes(user.role))

  return (
    <div className="min-h-screen bg-background text-foreground lg:grid lg:grid-cols-[260px_1fr]">
      <aside className="border-b bg-sidebar lg:min-h-screen lg:border-r lg:border-b-0">
        <div className="flex items-center justify-between px-5 py-4">
          <div><div className="text-lg font-semibold text-primary">OdontoSys</div><div className="text-xs text-muted-foreground">Gestión odontológica</div></div>
        </div>
        <nav className="flex gap-1 overflow-x-auto px-3 pb-3 lg:flex-col lg:overflow-visible">
          {items.map(({ to, label, icon: Icon }) => (
            <NavLink key={to} to={to} end={to === '/'} className={({ isActive }) => cn('flex items-center gap-2 rounded-md px-3 py-2 text-sm whitespace-nowrap', isActive ? 'bg-sidebar-accent text-sidebar-accent-foreground' : 'text-sidebar-foreground hover:bg-muted')}>
              <Icon size={16} /> {label}
            </NavLink>
          ))}
        </nav>
      </aside>
      <div className="min-w-0">
        <header className="sticky top-0 z-20 flex items-center justify-between border-b bg-background/95 px-4 py-3 backdrop-blur sm:px-6">
          <div className="text-sm text-muted-foreground">{user.fullName} · <span className="font-medium text-foreground">{user.role}</span></div>
          <div className="flex items-center gap-2">
            <Select value={activeBranchId} onChange={(e) => setActiveBranch(e.target.value)} className="h-9 w-[160px]">
              {branches.map((b) => <option key={b.id} value={b.id}>{b.name}</option>)}
            </Select>
            <Button variant="ghost" size="icon" onClick={() => setDark(d => !d)} aria-label="Tema">{dark ? <Sun size={16} /> : <Moon size={16} />}</Button>
            <details className="relative">
              <summary className="list-none"><span className="inline-flex h-9 w-9 cursor-pointer items-center justify-center rounded-md hover:bg-accent"><Bell size={16} />{unread > 0 && <span className="absolute -mt-5 ml-4 rounded-full bg-destructive px-1.5 text-[10px] text-white">{unread}</span>}</span></summary>
              <div className="absolute right-0 mt-2 w-80 rounded-lg border bg-popover p-2 shadow-lg">
                <div className="mb-2 px-2 text-sm font-medium">Notificaciones</div>
                <div className="max-h-72 space-y-1 overflow-auto">
                  {notifications.slice(0,8).map(n => <button key={n.id} onClick={() => markRead(n.id)} className={cn('w-full rounded-md p-2 text-left text-sm hover:bg-muted', !n.read && 'bg-accent/40')}><div className="font-medium">{n.title}</div><div className="text-xs text-muted-foreground">{n.body}</div></button>)}
                  {notifications.length === 0 && <div className="p-2 text-sm text-muted-foreground">Sin notificaciones.</div>}
                </div>
              </div>
            </details>
            <Button variant="outline" size="sm" onClick={() => { logout(); navigate('/login') }}><LogOut size={14} /> Salir</Button>
          </div>
        </header>
        <main className="p-4 sm:p-6"><Outlet /></main>
      </div>
    </div>
  )
}