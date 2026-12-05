# Ministerio Multimedia

## Conectar Supabase

1. En Supabase, abre **Project Settings > API Keys** y copia el **Project URL** y la **Publishable key** (`sb_publishable_...`). Si tu proyecto solo muestra las claves heredadas, usa `anon` en lugar de `service_role`.
2. Coloca esos dos valores en `.env`:

   ```env
   SUPABASE_URL=https://tu-proyecto.supabase.co
   SUPABASE_PUBLISHABLE_KEY=sb_publishable_tu_clave
   ```

3. En Supabase, abre **SQL Editor**, pega el contenido de `supabase-setup.sql` y ejecútalo. Crea las tablas compartidas (`multimedia_tasks` y `multimedia_checklist`), las políticas RLS y las ocho tareas iniciales.
4. En **Authentication > Settings**, desactiva los registros públicos. En **Authentication > Users**, invita por correo únicamente a las tres personas del equipo y completa la invitación desde cada buzón.
5. Desde esta carpeta, inicia la web:

   ```powershell
   node server.js
   ```

6. Abre `http://127.0.0.1:4174`.

La aplicación usa el inicio de sesión por correo y contraseña de Supabase Auth. Todo se guarda en la nube: las tareas en `public.multimedia_tasks` y el avance de todas las listas de verificación (prioridades, reuniones, compras, logística) en `public.multimedia_checklist`. Al iniciar sesión se sube el estado guardado en el dispositivo y desde ese punto cada casilla se sincroniza con Supabase en cuanto se marca. Sin sesión, las casillas siguen funcionando localmente en el dispositivo. La barra superior muestra el estado de sincronización (local, nube, en vivo o error).

El último bloque de `supabase-setup.sql` agrega ambas tablas a la publicación `supabase_realtime` para que los cambios aparezcan en vivo en todos los dispositivos conectados. Si no lo ejecutas, la app sigue funcionando y sincroniza al recargar.

`.env` está excluido de Git. La clave `service_role` y cualquier clave `secret` nunca deben ponerse en el navegador ni compartirse.
