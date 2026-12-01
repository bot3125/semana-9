import { create } from 'zustand'
import { persist } from 'zustand/middleware'
import { seedAppointments, seedAudit, seedBranches, seedConversations, seedDentists, seedInventory, seedInventoryMovements, seedMessages, seedNotifications, seedOdontograms, seedOrganization, seedPatients, seedPayments, seedProfiles, seedQueue, seedRecords, seedTreatmentPlans, seedTreatments } from '@/data/seed'
import { id } from '@/lib/id'
import type { Appointment, AuditLog, Conversation, Dentist, InventoryItem, InventoryMovement, MedicalRecordEntry, Message, Notification, Odontogram, Patient, Payment, Profile, QueueEvent, QueueTicket, Treatment, TreatmentPlan } from '@/types'

interface AppState {
  organization: typeof seedOrganization
  branches: typeof seedBranches
  profiles: Profile[]
  patients: Patient[]
  dentists: Dentist[]
  appointments: Appointment[]
  queue: QueueTicket[]
  queueEvents: QueueEvent[]
  conversations: Conversation[]
  messages: Message[]
  notifications: Notification[]
  records: MedicalRecordEntry[]
  odontograms: Odontogram[]
  treatments: Treatment[]
  treatmentPlans: TreatmentPlan[]
  payments: Payment[]
  inventory: InventoryItem[]
  inventoryMovements: InventoryMovement[]
  audit: AuditLog[]
  activeBranchId: string
  setActiveBranch: (id: string) => void
  upsertPatient: (p: Patient) => void
  removePatient: (id: string) => void
  upsertDentist: (d: Dentist) => void
  upsertAppointment: (a: Appointment) => void
  addQueueTicket: (t: QueueTicket) => void
  updateQueueTicket: (ticketId: string, patch: Partial<QueueTicket>, actor: Profile, action: string, detail?: string) => { ok: boolean; error?: string }
  callNext: (actor: Profile, dentistId?: string) => { ok: boolean; error?: string }
  addMessage: (m: Omit<Message, 'id' | 'createdAt' | 'readBy'>) => void
  markConversationRead: (conversationId: string, userId: string) => void
  addNotification: (n: Omit<Notification, 'id' | 'createdAt' | 'read'>) => void
  markNotificationRead: (id: string) => void
  addPayment: (p: Omit<Payment, 'id' | 'createdAt'>) => void
  addInventoryMovement: (m: Omit<InventoryMovement, 'id' | 'createdAt'>) => void
  upsertRecord: (r: MedicalRecordEntry) => void
  upsertOdontogram: (o: Odontogram) => void
  upsertTreatmentPlan: (p: TreatmentPlan) => void
  addAudit: (entry: Omit<AuditLog, 'id' | 'at'>) => void
}

export const useAppStore = create<AppState>()(
  persist(
    (set, get) => ({
      organization: seedOrganization,
      branches: seedBranches,
      profiles: seedProfiles,
      patients: seedPatients,
      dentists: seedDentists,
      appointments: seedAppointments,
      queue: seedQueue,
      queueEvents: [],
      conversations: seedConversations,
      messages: seedMessages,
      notifications: seedNotifications,
      records: seedRecords,
      odontograms: seedOdontograms,
      treatments: seedTreatments,
      treatmentPlans: seedTreatmentPlans,
      payments: seedPayments,
      inventory: seedInventory,
      inventoryMovements: seedInventoryMovements,
      audit: seedAudit,
      activeBranchId: 'br_1',
      setActiveBranch: (activeBranchId) => set({ activeBranchId }),
      addAudit: (entry) => set((s) => ({ audit: [{ id: id('al'), at: new Date().toISOString(), ...entry }, ...s.audit].slice(0, 500) })),
      upsertPatient: (p) => set((s) => ({ patients: s.patients.some((x) => x.id === p.id) ? s.patients.map((x) => (x.id === p.id ? p : x)) : [p, ...s.patients] })),
      removePatient: (pid) => set((s) => ({ patients: s.patients.filter((p) => p.id !== pid) })),
      upsertDentist: (d) => set((s) => ({ dentists: s.dentists.some((x) => x.id === d.id) ? s.dentists.map((x) => (x.id === d.id ? d : x)) : [d, ...s.dentists] })),
      upsertAppointment: (a) => set((s) => ({ appointments: s.appointments.some((x) => x.id === a.id) ? s.appointments.map((x) => (x.id === a.id ? a : x)) : [a, ...s.appointments] })),
      addQueueTicket: (t) => set((s) => ({ queue: [t, ...s.queue] })),
      updateQueueTicket: (ticketId, patch, actor, action, detail) => {
        const s = get()
        const ticket = s.queue.find((t) => t.id === ticketId)
        if (!ticket) return { ok: false, error: 'Turno no encontrado' }
        if (action === 'call' && !['registered', 'waiting', 'absent'].includes(ticket.status)) return { ok: false, error: 'El turno no puede ser llamado en su estado actual' }
        if (action === 'start' && ticket.status !== 'called') return { ok: false, error: 'El turno debe estar en estado llamado' }
        if (action === 'finish' && ticket.status !== 'in_attention') return { ok: false, error: 'El turno debe estar en atención' }
        set((state) => ({
          queue: state.queue.map((t) => (t.id === ticketId ? { ...t, ...patch } : t)),
          queueEvents: [{ id: id('qe'), ticketId, action, actorId: actor.id, actorName: actor.fullName, at: new Date().toISOString(), detail }, ...state.queueEvents].slice(0, 500),
          audit: [{ id: id('al'), at: new Date().toISOString(), actor: actor.fullName, action: `QUEUE_${action.toUpperCase()}`, entity: 'queue_ticket', entityId: ticketId, detail }, ...state.audit].slice(0, 500),
        }))
        return { ok: true }
      },
      callNext: (actor, dentistId) => {
        const s = get()
        const branch = s.activeBranchId
        const candidates = s.queue.filter((t) => t.branchId === branch && ['registered', 'waiting'].includes(t.status) && (!dentistId || t.dentistId === dentistId))
        const priorityRank: Record<string, number> = { emergency: 0, urgent: 1, normal: 2 }
        candidates.sort((a, b) => (priorityRank[a.priority] - priorityRank[b.priority]) || (new Date(a.arrivalAt).getTime() - new Date(b.arrivalAt).getTime()))
        const next = candidates[0]
        if (!next) return { ok: false, error: 'No hay pacientes en espera' }
        return get().updateQueueTicket(next.id, { status: 'called', calledAt: new Date().toISOString() }, actor, 'call', 'Llamado siguiente en cola')
      },
      addMessage: (m) => set((s) => {
        const msg: Message = { ...m, id: id('m'), createdAt: new Date().toISOString(), readBy: [m.senderId] }
        return { messages: [...s.messages, msg], conversations: s.conversations.map((c) => (c.id === m.conversationId ? { ...c, updatedAt: msg.createdAt } : c)) }
      }),
      markConversationRead: (conversationId, userId) => set((s) => ({ messages: s.messages.map((m) => (m.conversationId === conversationId && !m.readBy.includes(userId) ? { ...m, readBy: [...m.readBy, userId] } : m)) })),
      addNotification: (n) => set((s) => ({ notifications: [{ id: id('n'), createdAt: new Date().toISOString(), read: false, ...n }, ...s.notifications].slice(0, 200) })),
      markNotificationRead: (nid) => set((s) => ({ notifications: s.notifications.map((n) => (n.id === nid ? { ...n, read: true } : n)) })),
      addPayment: (p) => set((s) => ({ payments: [{ id: id('pay'), createdAt: new Date().toISOString(), ...p }, ...s.payments] })),
      addInventoryMovement: (m) => set((s) => {
        const movement: InventoryMovement = { id: id('im'), createdAt: new Date().toISOString(), ...m }
        return {
          inventoryMovements: [movement, ...s.inventoryMovements],
          inventory: s.inventory.map((it) => (it.id === m.itemId ? { ...it, stock: Math.max(0, it.stock + (m.type === 'in' ? m.quantity : -m.quantity)) } : it)),
        }
      }),
      upsertRecord: (r) => set((s) => {
        // Clinical records are append-only for traceability.
        if (s.records.some((x) => x.id === r.id)) return s
        return { records: [r, ...s.records] }
      }),
      upsertOdontogram: (o) => set((s) => ({ odontograms: s.odontograms.some((x) => x.id === o.id) ? s.odontograms.map((x) => (x.id === o.id ? o : x)) : [o, ...s.odontograms] })),
      upsertTreatmentPlan: (p) => set((s) => ({ treatmentPlans: s.treatmentPlans.some((x) => x.id === p.id) ? s.treatmentPlans.map((x) => (x.id === p.id ? p : x)) : [p, ...s.treatmentPlans] })),
    }),
    { name: 'odontosys-demo' },
  ),
)