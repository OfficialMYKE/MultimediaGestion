# Ministerio Multimedia

## Conectar Supabase

1. En Supabase, abre **Project Settings > API Keys** y copia el **Project URL** y la **Publishable key** (`sb_publishable_...`). Si tu proyecto solo muestra las claves heredadas, usa `anon` en lugar de `service_role`.
2. Coloca esos dos valores en `.env`:

   ```env
   SUPABASE_URL=https://tu-proyecto.supabase.co
   SUPABASE_PUBLISHABLE_KEY=sb_publishable_tu_clave
   ```

3. En Supabase, abre **SQL Editor**, pega el contenido de `supabase-setup.sql` y ejecútalo. Crea la tabla compartida, las políticas RLS y las ocho tareas iniciales.
4. En **Authentication > Settings**, desactiva los registros públicos. En **Authentication > Users**, invita por correo únicamente a las tres personas del equipo y completa la invitación desde cada buzón.
5. Desde esta carpeta, inicia la web:

   ```powershell
   node server.js
   ```

6. Abre `http://127.0.0.1:4174`.

La aplicación usa el inicio de sesión por correo y contraseña de Supabase Auth. Las altas, lecturas, cambios de estado, ediciones y eliminaciones de tareas se guardan en la tabla `public.multimedia_tasks`. Las otras listas de organización conservan por ahora sus casillas locales.

`.env` está excluido de Git. La clave `service_role` y cualquier clave `secret` nunca deben ponerse en el navegador ni compartirse.
