# Ministerio Multimedia

## Variables de entorno

La aplicación necesita solo estas dos variables de Supabase:

```env
SUPABASE_URL=https://tu-proyecto.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_tu_clave
```

Para desarrollo local, copia `.env.example` a `.env` y rellena esos valores. `.env` está excluido de Git. En producción, define las mismas dos variables en la configuración privada del hosting; no subas `.env`.

No se necesita `service_role`, una clave `secret`, una contraseña de base de datos ni un `DATABASE_URL` en la aplicación. La clave publicable se envía al navegador por diseño; RLS y la allowlist autorizan cada operación en Postgres. El servidor rechaza claves secret/service_role en modo producción.

## Base de datos y acceso

1. En **Supabase → SQL Editor**, ejecuta todo `supabase-setup.sql`. Crea `multimedia_users`, tareas y checklist; activa RLS, vincula perfiles a `auth.users`, añade triggers de auditoría e intenta habilitar Realtime. Si existe la allowlist antigua, migra las cuentas Auth que coincidan.
2. En **Authentication → Sign In / Providers**, habilita Email. Desactiva los registros públicos en los ajustes de Auth.
3. En **Authentication → Users**, invita solo a las tres cuentas del equipo y completa las invitaciones.
4. Después de invitar las cuentas, registra sus perfiles en SQL Editor. Sustituye los correos de ejemplo por los correos reales:

   ```sql
   insert into public.multimedia_users (id, email, display_name, role)
   select account.id, lower(account.email), team.display_name, team.role
   from (values
     (lower('correo-kevin@ejemplo.com'), 'Kevin Carrillo', 'leader'),
     (lower('correo-abigail@ejemplo.com'), 'Abigail Bautista', 'member'),
     (lower('correo-michael@ejemplo.com'), 'Michael Multimedia', 'member')
   ) as team(email, display_name, role)
   join auth.users as account on lower(account.email) = team.email
   on conflict (id) do update
     set email = excluded.email,
         display_name = excluded.display_name,
         role = excluded.role,
         is_active = true;
   ```

5. Si un miembro deja el equipo, establece `is_active = false` en `public.multimedia_users`; esto revoca su acceso a las tablas.
6. En **Authentication → URL Configuration**, configura **Site URL** con la URL HTTPS desplegada y añade la URL local de desarrollo a **Redirect URLs**. Para Render será, por ejemplo, `https://multimedia-gestion.onrender.com/**` cuando Render asigne el dominio.

`multimedia_users` guarda solo el UUID de Auth, correo, nombre, rol y estado activo; nunca guarda contraseñas. El login valida el correo y contraseña con Supabase Auth y después busca el perfil por `auth.uid()`. Los miembros solo pueden leer su propio perfil; el rol `anon` no tiene permisos en las tablas. Todas las políticas de tareas y checklist exigen un perfil activo.

## Desarrollo local

```powershell
npm start
```

Abre `http://127.0.0.1:4174`. El servidor lee `.env` local, sirve `/config.js` sin caché y ofrece `/healthz`. Las tareas y las casillas se comparten con Supabase al iniciar sesión; sin sesión las casillas siguen guardándose localmente.

## Producción en Render

El archivo `render.yaml` crea un servicio Node con TLS administrado y health check. Conecta el repositorio en Render y crea el Blueprint. En la configuración del servicio define `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` con los valores de **Supabase → Project Settings → API Keys**. Render proporciona `PORT`; no agregues una variable `PORT` manualmente. El plan `starter` es de pago y evita el ciclo de suspensión de un plan gratuito.

Después del primer despliegue, copia la URL HTTPS asignada por Render a **Supabase → Authentication → URL Configuration** como Site URL y Redirect URL. Comprueba `/healthz`, luego inicia sesión con una cuenta autorizada y prueba alta, edición, borrado y una casilla desde un segundo dispositivo.

Los datos están en Supabase y los archivos de `.env` no se publican. El servicio web no guarda contraseñas ni usa privilegios administrativos.
