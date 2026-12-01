import { beforeEach, describe, expect, it } from 'vitest'
import { useAppStore } from './app-store'
import { useAuthStore } from './auth-store'

const actor = { id: 'u_rec1', organizationId: 'org_1', branchId: 'br_1', role: 'RECEPTIONIST', email: 'r@x', fullName: 'Recep', active: true } as any

describe('queue store', () => {
  beforeEach(() => {
    localStorage.clear()
    useAppStore.persist.clearStorage()
    useAuthStore.persist.clearStorage()
  })

  it('calls next by priority then arrival', () => {
    const s = useAppStore.getState()
    useAppStore.setState({
      activeBranchId: 'br_1',
      queue: [
        { id:'q1', organizationId:'org_1', branchId:'br_1', patientId:'p_1', dentistId:'d_1', room:'1', ticketNumber:1, arrivalAt:'2026-01-01T08:10:00Z', type:'Control', priority:'normal', status:'waiting' },
        { id:'q2', organizationId:'org_1', branchId:'br_1', patientId:'p_2', dentistId:'d_1', room:'1', ticketNumber:2, arrivalAt:'2026-01-01T08:20:00Z', type:'Dolor', priority:'emergency', status:'waiting' },
      ] as any,
    })
    const r = useAppStore.getState().callNext(actor)
    expect(r.ok).toBe(true)
    const called = useAppStore.getState().queue.find(q => q.status === 'called')
    expect(called?.id).toBe('q2')
    expect(s.organization.name).toBeTruthy()
  })

  it('prevents invalid state transitions', () => {
    useAppStore.setState({ queue: [{ id:'q1', organizationId:'org_1', branchId:'br_1', patientId:'p_1', dentistId:'d_1', room:'1', ticketNumber:1, arrivalAt:new Date().toISOString(), type:'Control', priority:'normal', status:'waiting' }] as any })
    const r = useAppStore.getState().updateQueueTicket('q1', { status:'completed' }, actor, 'finish')
    expect(r.ok).toBe(false)
  })
})