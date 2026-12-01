import type { Appointment, AuditLog, Branch, Conversation, Dentist, InventoryItem, InventoryMovement, MedicalRecordEntry, Message, Notification, Odontogram, Organization, Patient, Payment, Profile, QueueTicket, Treatment, TreatmentPlan } from '@/types'

const now = new Date()
const iso = (d: Date) => d.toISOString()
const day = (offset: number, hour: number, min = 0) => { const d = new Date(now); d.setDate(d.getDate() + offset); d.setHours(hour, min, 0, 0); return iso(d) }

export const seedOrganization: Organization = { id: 'org_1', name: 'Clínica Dental Sonrisas' }
export const seedBranches: Branch[] = [
  { id: 'br_1', organizationId: 'org_1', name: 'Sede Centro', address: 'Av. Principal 123, Lima' },
  { id: 'br_2', organizationId: 'org_1', name: 'Sede Norte', address: 'Jr. Los Olivos 456, Lima' },
]

export const seedProfiles: Profile[] = [
  { id: 'u_admin', organizationId: 'org_1', branchId: 'br_1', role: 'ADMIN', email: 'admin@sonrisas.local', fullName: 'Ana Administradora', active: true },
  { id: 'u_rec1', organizationId: 'org_1', branchId: 'br_1', role: 'RECEPTIONIST', email: 'recepcion1@sonrisas.local', fullName: 'Rosa Recepción', active: true },
  { id: 'u_rec2', organizationId: 'org_1', branchId: 'br_2', role: 'RECEPTIONIST', email: 'recepcion2@sonrisas.local', fullName: 'Luis Recepción', active: true },
  { id: 'u_den1', organizationId: 'org_1', branchId: 'br_1', role: 'DENTIST', email: 'dent1@sonrisas.local', fullName: 'Dra. Carla Pérez', active: true, dentistId: 'd_1' },
  { id: 'u_den2', organizationId: 'org_1', branchId: 'br_1', role: 'DENTIST', email: 'dent2@sonrisas.local', fullName: 'Dr. Marco Ríos', active: true, dentistId: 'd_2' },
  { id: 'u_den3', organizationId: 'org_1', branchId: 'br_2', role: 'DENTIST', email: 'dent3@sonrisas.local', fullName: 'Dra. Lucía Vega', active: true, dentistId: 'd_3' },
  { id: 'u_den4', organizationId: 'org_1', branchId: 'br_2', role: 'DENTIST', email: 'dent4@sonrisas.local', fullName: 'Dr. Pedro Silva', active: true, dentistId: 'd_4' },
  { id: 'u_den5', organizationId: 'org_1', branchId: 'br_1', role: 'DENTIST', email: 'dent5@sonrisas.local', fullName: 'Dra. Elena Mora', active: true, dentistId: 'd_5' },
  { id: 'u_as1', organizationId: 'org_1', branchId: 'br_1', role: 'ASSISTANT', email: 'asistente1@sonrisas.local', fullName: 'Marta Asistente', active: true },
  { id: 'u_as2', organizationId: 'org_1', branchId: 'br_1', role: 'ASSISTANT', email: 'asistente2@sonrisas.local', fullName: 'Jorge Asistente', active: true },
  { id: 'u_as3', organizationId: 'org_1', branchId: 'br_2', role: 'ASSISTANT', email: 'asistente3@sonrisas.local', fullName: 'Paula Asistente', active: true },
  { id: 'u_as4', organizationId: 'org_1', branchId: 'br_2', role: 'ASSISTANT', email: 'asistente4@sonrisas.local', fullName: 'Diego Asistente', active: true },
  { id: 'u_as5', organizationId: 'org_1', branchId: 'br_1', role: 'ASSISTANT', email: 'asistente5@sonrisas.local', fullName: 'Sofía Asistente', active: true },
]

export const seedDentists: Dentist[] = [
  { id: 'd_1', organizationId: 'org_1', branchId: 'br_1', profileId: 'u_den1', fullName: 'Dra. Carla Pérez', specialty: 'Odontología general', licenseNumber: 'COP-1001', room: 'Consultorio 1', schedule: 'Lun-Vie 08:00-14:00', active: true },
  { id: 'd_2', organizationId: 'org_1', branchId: 'br_1', profileId: 'u_den2', fullName: 'Dr. Marco Ríos', specialty: 'Endodoncia', licenseNumber: 'COP-1002', room: 'Consultorio 2', schedule: 'Lun-Vie 09:00-17:00', active: true },
  { id: 'd_3', organizationId: 'org_1', branchId: 'br_2', profileId: 'u_den3', fullName: 'Dra. Lucía Vega', specialty: 'Ortodoncia', licenseNumber: 'COP-1003', room: 'Consultorio 3', schedule: 'Mar-Sáb 10:00-18:00', active: true },
  { id: 'd_4', organizationId: 'org_1', branchId: 'br_2', profileId: 'u_den4', fullName: 'Dr. Pedro Silva', specialty: 'Cirugía oral', licenseNumber: 'COP-1004', room: 'Consultorio 4', schedule: 'Lun-Vie 08:00-16:00', active: true },
  { id: 'd_5', organizationId: 'org_1', branchId: 'br_1', profileId: 'u_den5', fullName: 'Dra. Elena Mora', specialty: 'Odontopediatría', licenseNumber: 'COP-1005', room: 'Consultorio 5', schedule: 'Lun-Vie 13:00-19:00', active: true },
]

const first = ['María','José','Luis','Ana','Carlos','Rosa','Jorge','Lucía','Miguel','Elena','Pedro','Carmen','Diego','Sofía','Andrés','Valeria','Ricardo','Patricia','Fernando','Gabriela','Hugo','Natalia','Raúl','Camila','Víctor']
const last = ['García','Rodríguez','Martínez','López','Gonzales','Pérez','Sánchez','Ramírez','Torres','Flores','Rivera','Gómez','Díaz','Vargas','Castillo']
export const seedPatients: Patient[] = Array.from({ length: 50 }, (_, i) => {
  const fn = first[i % first.length]; const ln = last[i % last.length]; const ln2 = last[(i + 3) % last.length]
  const birth = new Date(1965 + (i % 45), i % 12, (i % 28) + 1)
  return {
    id: `p_${i + 1}`, organizationId: 'org_1', branchId: i % 2 === 0 ? 'br_1' : 'br_2',
    code: `PAC-${String(i + 1).padStart(4, '0')}`, documentId: `DNI${String(10000000 + i)}`, firstName: fn, lastName: `${ln} ${ln2}`,
    birthDate: birth.toISOString().slice(0, 10), sex: i % 3 === 0 ? 'M' : i % 3 === 1 ? 'F' : 'O',
    phone: `9${String(10000000 + i).slice(0, 8)}`, email: `${fn.toLowerCase()}.${ln.toLowerCase()}${i}@paciente.local`,
    address: `Calle Ficticia ${i + 1}, Lima`, emergencyContact: `Contacto ${i + 1} - 900000${String(i).padStart(3, '0')}`,
    medicalHistory: i % 5 === 0 ? 'Hipertensión controlada' : 'Sin antecedentes relevantes', allergies: i % 7 === 0 ? 'Penicilina' : 'Ninguna',
    medications: i % 6 === 0 ? 'Losartán' : 'Ninguno', observations: 'Paciente ficticio para demostración.', consentSigned: i % 4 !== 0,
    createdAt: day(-(50 - i), 9),
  }
})

export const seedAppointments: Appointment[] = Array.from({ length: 30 }, (_, i) => {
  const status: Appointment['status'] = ['scheduled','confirmed','waiting','in_attention','completed','cancelled','no_show'][i % 7] as Appointment['status']
  const dentist = seedDentists[i % seedDentists.length]
  const patient = seedPatients[i % seedPatients.length]
  const start = day(i < 10 ? 0 : i < 20 ? 1 : -1, 8 + (i % 9), (i % 2) * 30)
  return {
    id: `a_${i + 1}`, organizationId: 'org_1', branchId: dentist.branchId, patientId: patient.id, dentistId: dentist.id, room: dentist.room || 'Consultorio 1',
    startsAt: start, durationMinutes: [30,45,60][i % 3], reason: ['Control','Dolor dental','Limpieza','Ortodoncia','Endodoncia'][i % 5],
    priority: i % 11 === 0 ? 'emergency' : i % 5 === 0 ? 'urgent' : 'normal', status, notes: 'Cita de demostración', confirmation: status === 'confirmed' ? 'Confirmada por teléfono' : undefined,
  }
})

export const seedQueue: QueueTicket[] = Array.from({ length: 15 }, (_, i) => {
  const ap = seedAppointments[i]
  const status: QueueTicket['status'] = ['waiting','waiting','called','in_attention','completed','registered','absent'][i % 7] as QueueTicket['status']
  return {
    id: `q_${i + 1}`, organizationId: 'org_1', branchId: ap.branchId, appointmentId: ap.id, patientId: ap.patientId, dentistId: ap.dentistId, room: ap.room,
    ticketNumber: i + 1, arrivalAt: day(0, 8, i * 10), type: ap.reason, priority: ap.priority, status,
    calledAt: ['called','in_attention','completed'].includes(status) ? day(0, 8, i * 10 + 5) : undefined,
    startedAt: ['in_attention','completed'].includes(status) ? day(0, 8, i * 10 + 8) : undefined,
    finishedAt: status === 'completed' ? day(0, 8, i * 10 + 35) : undefined,
  }
})

export const seedTreatments: Treatment[] = [
  { id: 't_1', name: 'Consulta general', price: 50, category: 'General' }, { id: 't_2', name: 'Profilaxis', price: 120, category: 'Prevención' },
  { id: 't_3', name: 'Resina simple', price: 150, category: 'Restauración' }, { id: 't_4', name: 'Endodoncia', price: 450, category: 'Endodoncia' },
  { id: 't_5', name: 'Extracción simple', price: 180, category: 'Cirugía' }, { id: 't_6', name: 'Corona porcelana', price: 900, category: 'Prótesis' },
  { id: 't_7', name: 'Ortodoncia mensual', price: 250, category: 'Ortodoncia' }, { id: 't_8', name: 'Radiografía', price: 60, category: 'Diagnóstico' },
  { id: 't_9', name: 'Blanqueamiento', price: 500, category: 'Estética' }, { id: 't_10', name: 'Sellantes', price: 80, category: 'Prevención' },
]

export const seedPayments: Payment[] = Array.from({ length: 12 }, (_, i) => ({
  id: `pay_${i + 1}`, patientId: seedPatients[i].id, amount: [50,120,150,450,180,250][i % 6], method: ['Efectivo','Tarjeta','Transferencia','Yape'][i % 4],
  status: i % 4 === 0 ? 'partial' : 'paid', createdAt: day(-i, 10 + (i % 5)), concept: seedTreatments[i % seedTreatments.length].name,
}))

export const seedInventory: InventoryItem[] = [
  { id: 'i_1', name: 'Guantes de látex', category: 'Descartables', stock: 120, minStock: 50, unit: 'caja' },
  { id: 'i_2', name: 'Mascarillas', category: 'Descartables', stock: 30, minStock: 40, unit: 'caja' },
  { id: 'i_3', name: 'Resina A2', category: 'Materiales', stock: 8, minStock: 5, unit: 'unidad' },
  { id: 'i_4', name: 'Anestesia local', category: 'Medicamentos', stock: 15, minStock: 10, unit: 'ampolla' },
  { id: 'i_5', name: 'Algodón', category: 'Descartables', stock: 200, minStock: 60, unit: 'paquete' },
  { id: 'i_6', name: 'Limas endodónticas', category: 'Instrumentos', stock: 12, minStock: 8, unit: 'kit' },
  { id: 'i_7', name: 'Eyectores', category: 'Descartables', stock: 18, minStock: 30, unit: 'paquete' },
  { id: 'i_8', name: 'Composite flow', category: 'Materiales', stock: 6, minStock: 4, unit: 'jeringa' },
]

export const seedInventoryMovements: InventoryMovement[] = Array.from({ length: 20 }, (_, i) => ({
  id: `im_${i + 1}`, itemId: seedInventory[i % seedInventory.length].id, type: i % 3 === 0 ? 'in' : 'out', quantity: (i % 5) + 1,
  reason: i % 3 === 0 ? 'Reposición' : 'Uso en atención', createdAt: day(-i, 11), actor: seedProfiles[i % 3].fullName,
}))

export const seedConversations: Conversation[] = [
  { id: 'c_1', title: 'Recepción / Dra. Carla Pérez', type: 'direct', memberIds: ['u_rec1','u_den1'], updatedAt: day(0, 9) },
  { id: 'c_2', title: 'Coordinación Centro', type: 'group', memberIds: ['u_admin','u_rec1','u_den1','u_as1'], updatedAt: day(0, 10) },
  { id: 'c_3', title: 'Recepción Norte / Dr. Pedro Silva', type: 'direct', memberIds: ['u_rec2','u_den4'], updatedAt: day(0, 11) },
]

export const seedMessages: Message[] = [
  { id: 'm_1', conversationId: 'c_1', senderId: 'u_rec1', senderName: 'Rosa Recepción', body: 'Dra. Carla, el paciente de las 9:00 ya llegó.', createdAt: day(0,8,55), readBy: ['u_rec1','u_den1'] },
  { id: 'm_2', conversationId: 'c_1', senderId: 'u_den1', senderName: 'Dra. Carla Pérez', body: 'Gracias, por favor indícale que pase en 5 minutos.', createdAt: day(0,8,56), readBy: ['u_den1'] },
  { id: 'm_3', conversationId: 'c_2', senderId: 'u_admin', senderName: 'Ana Administradora', body: 'Recordatorio: revisar stock de mascarillas.', createdAt: day(0,10,0), readBy: ['u_admin','u_rec1'] },
  { id: 'm_4', conversationId: 'c_3', senderId: 'u_rec2', senderName: 'Luis Recepción', body: 'Consultorio 4 disponible para el siguiente paciente.', createdAt: day(0,11,5), readBy: ['u_rec2'] },
]

export const seedNotifications: Notification[] = [
  { id: 'n_1', title: 'Nuevo turno', body: 'Se generó el turno PAC-0001.', createdAt: day(0,8,10), read: false, type: 'queue' },
  { id: 'n_2', title: 'Stock bajo', body: 'Mascarillas por debajo del stock mínimo.', createdAt: day(0,10,0), read: false, type: 'inventory' },
  { id: 'n_3', title: 'Pago registrado', body: 'Se registró un pago de S/ 150.00.', createdAt: day(0,11,0), read: true, type: 'payment' },
]

export const seedRecords: MedicalRecordEntry[] = seedPatients.slice(0, 12).map((p, i) => ({
  id: `mr_${i + 1}`, patientId: p.id, date: day(-i * 3, 10), author: seedDentists[i % 5].fullName,
  reason: ['Dolor', 'Control', 'Limpieza'][i % 3], diagnosis: ['Caries', 'Gingivitis', 'Evaluación sin hallazgos'][i % 3],
  treatment: ['Resina', 'Profilaxis', 'Observación'][i % 3], evolution: 'Evolución favorable. Registro ficticio.', observations: 'Sin complicaciones.',
}))

export const seedOdontograms: Odontogram[] = seedPatients.slice(0, 8).map((p, i) => ({
  id: `og_${i + 1}`, patientId: p.id, dentition: 'permanent', updatedAt: day(-i, 12),
  teeth: [{ tooth: '11', status: i % 2 === 0 ? 'caries' : 'healthy', notes: '' }, { tooth: '16', status: 'restoration', notes: 'Resina antigua' }, { tooth: '46', status: i % 3 === 0 ? 'endodontics' : 'healthy' }],
}))

export const seedTreatmentPlans: TreatmentPlan[] = seedPatients.slice(0, 8).map((p, i) => ({
  id: `tp_${i + 1}`, patientId: p.id, createdAt: day(-i, 9), items: [{ treatmentId: seedTreatments[i % 10].id, status: i % 2 === 0 ? 'pending' : 'completed', discount: 0 }, { treatmentId: seedTreatments[(i + 1) % 10].id, status: 'pending', discount: i % 3 === 0 ? 10 : 0 }],
}))

export const seedAudit: AuditLog[] = [
  { id: 'al_1', at: day(0,8,0), actor: 'Ana Administradora', action: 'SEED', entity: 'system', entityId: 'org_1', detail: 'Datos de demostración cargados.' },
]