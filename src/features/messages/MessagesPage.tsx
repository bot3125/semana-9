import { useMemo, useState } from 'react'
import { PageHeader } from '@/components/common/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { useAppStore } from '@/stores/app-store'
import { useAuthStore } from '@/stores/auth-store'
import { formatDateTime } from '@/lib/utils'
import { cn } from '@/lib/utils'

export function MessagesPage() {
  const user = useAuthStore(s=>s.user)!
  const { conversations, messages, addMessage, markConversationRead } = useAppStore()
  const mine = useMemo(()=>conversations.filter(c=>c.memberIds.includes(user.id)).sort((a,b)=>b.updatedAt.localeCompare(a.updatedAt)),[conversations,user.id])
  const [active, setActive] = useState(mine[0]?.id)
  const [text, setText] = useState('')
  const convMessages = messages.filter(m=>m.conversationId===active)
  const activeConv = conversations.find(c=>c.id===active)
  function send(e: React.FormEvent){ e.preventDefault(); if(!text.trim()||!active) return; addMessage({ conversationId: active, senderId: user.id, senderName: user.fullName, body: text.trim() }); setText('') }
  return <div><PageHeader title="Mensajería interna" description="Comunicación en tiempo real entre personal de la clínica." />
    <div className="grid gap-4 lg:grid-cols-[320px_1fr]">
      <Card><CardContent className="p-3 space-y-1">{mine.map(c=>{ const unread=messages.filter(m=>m.conversationId===c.id && !m.readBy.includes(user.id)).length; return <button key={c.id} onClick={()=>{setActive(c.id); markConversationRead(c.id,user.id)}} className={cn('w-full rounded-md p-3 text-left hover:bg-muted', active===c.id && 'bg-accent/50')}><div className="flex justify-between gap-2"><span className="font-medium">{c.title}</span>{unread>0&&<span className="rounded-full bg-primary px-2 text-xs text-primary-foreground">{unread}</span>}</div><div className="text-xs text-muted-foreground">{c.type==='group'?'Grupo':'Directo'}</div></button>})}</CardContent></Card>
      <Card><CardContent className="flex h-[60vh] flex-col p-4"><div className="mb-3 border-b pb-2 font-medium">{activeConv?.title ?? 'Selecciona una conversación'}</div><div className="flex-1 space-y-3 overflow-auto pr-1">{convMessages.map(m=><div key={m.id} className={cn('max-w-[80%] rounded-lg p-3 text-sm', m.senderId===user.id?'ml-auto bg-primary text-primary-foreground':'bg-muted')}><div className="mb-1 text-xs opacity-80">{m.senderName} · {formatDateTime(m.createdAt)}</div>{m.body}</div>)}</div><form onSubmit={send} className="mt-3 flex gap-2"><Input value={text} onChange={e=>setText(e.target.value)} placeholder="Escribe un mensaje..." /><Button type="submit">Enviar</Button></form></CardContent></Card>
    </div></div>
}