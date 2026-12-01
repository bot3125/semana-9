# Supabase - Entrega

## Script único para SQL Editor

Ejecuta en **Supabase → SQL Editor** el archivo:

```text
supabase/ENTREGA_SUPABASE.sql
```

Es idempotente: puede ejecutarse más de una vez.

Incluye:

- Esquema completo y normalizado (multi-organización / multi-sucursal).
- Enums, claves primarias/foráneas, índices, constraints y timestamps.
- RLS habilitado en todas las tablas.
- Funciones helper `SECURITY DEFINER` para evitar recursión RLS.
- Políticas por rol (ADMIN, RECEPTIONIST, DENTIST, ASSISTANT).
- Bucket privado `clinical-files` y políticas de Storage.
- Publicación Realtime para cola, mensajes, citas y notificaciones.
- RPC atómica `call_next_queue_ticket` con `FOR UPDATE SKIP LOCKED`.
- Datos de demostración: 1 clínica, 2 sucursales, 13 usuarios, 5 odontólogos, 50 pacientes, 30 citas, 15 turnos, 10 tratamientos, 12 pagos, 20 movimientos, conversaciones y mensajes.

Al finalizar debe aparecer:

```text
OdontoSys setup completed
```

## Credenciales demo (solo desarrollo)

- `admin@sonrisas.local` / `demo1234`
- `recepcion1@sonrisas.local` / `demo1234`
- `dent1@sonrisas.local` / `demo1234`

## Producción

Antes de producción:

1. No ejecutar el bloque de datos demo.
2. Rotar contraseñas.
3. Revisar policies de Storage/Realtime.
4. Ejecutar pruebas de aislamiento entre organizaciones.
5. Configurar backups y monitoreo.

> Las migraciones en `migrations/` se conservan como historial. Para entrega y ejecución en SQL Editor usa `ENTREGA_SUPABASE.sql`.