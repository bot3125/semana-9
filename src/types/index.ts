export type Role = 'ADMIN' | 'RECEPTIONIST' | 'DENTIST' | 'ASSISTANT' | 'PATIENT'
export type AppointmentStatus = 'scheduled' | 'confirmed' | 'waiting' | 'in_attention' | 'completed' | 'cancelled' | 'no_show'
export type QueueStatus = 'registered' | 'waiting' | 'called' | 'in_attention' | 'completed' | 'absent' | 'cancelled'
export type Priority = 'normal' | 'urgent' | 'emergency'

export interface Organization { id: string; name: string }
export interface Branch { id: string; organizationId: string; name: string; address?: string }
export interface Profile {
  id: string; organizationId: string; branchId?: string; role: Role; email: string; fullName: string;
  phone?: string; active: boolean; dentistId?: string;
}
export interface Patient {
  id: string; organizationId: string; branchId: string; code: string; documentId: string; firstName: string; lastName: string;
  birthDate: string; sex?: 'M' | 'F' | 'O'; phone?: string; email?: string; address?: string; emergencyContact?: string;
  medicalHistory?: string; allergies?: string; medications?: string; observations?: string; consentSigned: boolean; createdAt: string;
}
export interface Dentist {
  id: string; organizationId: string; branchId: string; profileId?: string; fullName: string; specialty: string; licenseNumber: string;
  room?: string; schedule: string; active: boolean;
}
export interface Appointment {
  id: string; organizationId: string; branchId: string; patientId: string; dentistId: string; room: string;
  startsAt: string; durationMinutes: number; reason: string; priority: Priority; status: AppointmentStatus; notes?: string; confirmation?: string;
}
export interface QueueTicket {
  id: string; organizationId: string; branchId: string; appointmentId?: string; patientId: string; dentistId: string; room: string;
  ticketNumber: number; arrivalAt: string; type: string; priority: Priority; status: QueueStatus; calledAt?: string; startedAt?: string; finishedAt?: string;
}
export interface QueueEvent { id: string; ticketId: string; action: string; actorId: string; actorName: string; at: string; detail?: string }
export interface Conversation { id: string; title: string; type: 'direct' | 'group'; memberIds: string[]; updatedAt: string }
export interface Message { id: string; conversationId: string; senderId: string; senderName: string; body: string; createdAt: string; readBy: string[]; attachmentName?: string }
export interface Notification { id: string; userId?: string; title: string; body: string; createdAt: string; read: boolean; type: string }
export interface MedicalRecordEntry { id: string; patientId: string; date: string; author: string; reason: string; diagnosis: string; treatment: string; evolution: string; observations?: string }
export interface ToothState { tooth: string; status: string; notes?: string }
export interface Odontogram { id: string; patientId: string; dentition: 'permanent' | 'temporary'; updatedAt: string; teeth: ToothState[] }
export interface Treatment { id: string; name: string; price: number; category: string }
export interface TreatmentPlanItem { treatmentId: string; status: 'pending' | 'completed'; discount: number }
export interface TreatmentPlan { id: string; patientId: string; items: TreatmentPlanItem[]; createdAt: string }
export interface Payment { id: string; patientId: string; amount: number; method: string; status: 'partial' | 'paid' | 'pending'; createdAt: string; concept: string }
export interface InventoryItem { id: string; name: string; category: string; stock: number; minStock: number; unit: string }
export interface InventoryMovement { id: string; itemId: string; type: 'in' | 'out'; quantity: number; reason: string; createdAt: string; actor: string }
export interface AuditLog { id: string; at: string; actor: string; action: string; entity: string; entityId: string; detail?: string }