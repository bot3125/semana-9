# OdontoSys - Sistema Integral de Gestión Odontológica

Aplicación web de gestión odontológica construida con **React + TypeScript + Vite + Tailwind + Zustand**, con arquitectura preparada para **Supabase (PostgreSQL, Auth, Realtime, Storage, RLS, Edge Functions)**.

> Estado: **MVP funcional desplegado en Vercel**, con autenticación real contra Supabase, datos demo, esquema SQL, RLS, Storage, Realtime y RPC atómica de cola ya ejecutados y verificados. El CRUD operativo del frontend todavía usa el store demo local.

## Funcionalidades implementadas

- **Autenticación demo** con roles y rutas protegidas; usa Supabase Auth cuando hay credenciales y cae a modo local si no.
- **Dashboard** con indicadores de pacientes, citas, cola, atenciones e ingresos.
- **Pacientes**: alta/edición/eliminación, búsqueda, validación de documento duplicado, edad calculada.
- **Odontólogos/Personal**: registro y listado de odontólogos con especialidad, colegiatura, consultorio y horario.
- **Citas**: creación, asignación de odontólogo/consultorio, detección básica de conflicto, cambio a cancelada, envío a cola.
- **Cola inteligente**: turnos, estados, llamar siguiente por prioridad/hora, iniciar/finalizar/ausente, guardas de transición, eventos/auditoría.
- **Mensajería interna**: conversaciones directas/grupales demo, envío, no leídos, marcado de lectura.
- **Historia clínica**: entradas por paciente con autor y fecha (trazabilidad en app; diseño SQL append-only).
- **Odontograma FDI**: dentición permanente, estados por pieza, guardado por paciente.
- **Tratamientos y presupuestos**: catálogo, plan por paciente, estado pendiente/completado, total con descuento.
- **Pagos**: registro, historial, total; moneda configurable (PEN por defecto). Sin integración de comprobantes electrónicos oficiales.
- **Inventario**: stock, mínimo, movimientos entrada/salida, alerta visual de stock bajo.
- **Reportes**: métricas básicas y gráfico de tratamientos; exportación marcada como pendiente.
- **Configuración**: estado de integración Supabase/WhatsApp/correo.
- **Seguridad UI**: rutas por rol, no se exponen secretos, `.env.example`.
- **SQL Supabase**: esquema inicial, RLS base, RPC `call_next_queue_ticket` con `FOR UPDATE SKIP LOCKED`.

## Arquitectura

- `src/app` router.
- `src/components` UI/layout/comunes.
- `src/features` módulos por dominio.
- `src/stores` Zustand (auth + app state persistido en local para demo).
- `src/data/seed.ts` datos ficticios.
- `src/lib` utilidades y cliente Supabase.
- `src/types` tipos de dominio.
- `supabase/migrations` SQL versionado.
- `src/test` pruebas Vitest.

## Base de datos (Supabase/PostgreSQL)

Migraciones incluidas:
- `0001_init.sql`: tablas, enums, índices, constraints, relaciones.
- `0002_rls.sql`: RLS habilitado, helpers `current_org_id/current_role`, políticas base, mensajes por membresía, historia clínica append-only.
- `0003_queue_rpc.sql`: operación atómica para llamar siguiente turno.

Tablas contempladas: organizations, branches, profiles, dentists, patients, appointments, queue_tickets, queue_events, conversations, conversation_members, messages, message_reads, notifications, medical_records, medical_record_entries, odontograms, odontogram_teeth, treatments, treatment_plans, treatment_plan_items, invoices, payments, inventory_items, inventory_movements, suppliers, audit_logs.

## Instalación

```bash
npm install
cp .env.example .env
npm run dev
```

## Variables de entorno

Ver `.env.example`. La app acepta `NEXT_PUBLIC_SUPABASE_URL` / `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` y también los alias `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY`. Sin credenciales Supabase, usa **modo demo local** con persistencia en navegador.

## Despliegue en Vercel

Producción actual: **https://odontosys-nine.vercel.app**

El proyecto incluye `vercel.json` con preset de Vite y fallback SPA.

```bash
npx vercel deploy --prod \
  --build-env NEXT_PUBLIC_SUPABASE_URL=TU_URL \
  --build-env NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=TU_PUBLISHABLE_KEY
```

Si no hay login, se puede crear un despliegue temporal con `--temporary`.

## Supabase

1. Crear proyecto Supabase.
2. Configurar `VITE_SUPABASE_URL` y `VITE_SUPABASE_ANON_KEY`.
3. Abrir **SQL Editor** y pegar/ejecutar el contenido completo de `supabase/ENTREGA_SUPABASE.sql`.
   - Es un script único, idempotente y re-ejecutable.
   - Crea esquema, enums, índices, RLS, políticas, Storage, Realtime, RPC atómica de cola y datos demo.
   - Crea usuarios Auth de demostración con contraseña `demo1234`.
   - **No ejecutar el bloque de datos demo en una base de producción real.**
4. Verificar al final del script el mensaje: `OdontoSys setup completed`.
5. Iniciar frontend con `npm run dev` y usar las credenciales demo.
6. Para producción: eliminar el bloque de datos demo, rotar contraseñas y revisar policies/auditoría.

## Credenciales demo local

Solo entorno local/demo, no producción:
- `admin@sonrisas.local` / `demo1234`
- `recepcion1@sonrisas.local` / `demo1234`
- `dent1@sonrisas.local` / `demo1234`

## Scripts

```bash
npm run dev
npm run build
npm run lint
npm run test
npm run test:e2e   # requiere playwright instalado/configurado
```

## Pruebas realizadas

- `npm run lint`: OK.
- `npm run test`: OK, 2 archivos / 5 pruebas.
- `npm run build`: OK (warning de chunk grande, no bloqueante).
- Login real en producción con Playwright: OK, sin errores de consola.
- Autenticación de producción contra Supabase: OK (`/auth/v1/token` → 200).
- Supabase remoto: 105 políticas RLS, bucket `clinical-files`, RPC de cola y 6 tablas en Realtime verificadas.

## Limitaciones / pendientes

- Supabase Auth está conectado y verificado; el CRUD de pacientes, citas, cola, etc. todavía usa el store demo local.
- Realtime/Storage/Edge Functions están configurados en SQL, pero falta conectarlos a la UI.
- Exportación de reportes Excel/CSV/PDF pendiente.
- El login E2E se validó con Playwright contra producción, pero aún no existe una suite E2E versionada en el repositorio.
- Para producción real: completar RLS por todas las tablas, auditoría clínica, cifrado/retención, backups y pruebas de concurrencia sobre Postgres.
