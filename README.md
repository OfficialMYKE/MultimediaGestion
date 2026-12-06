# Ministerio Multimedia

## Variables de entorno

La aplicación necesita solo estas dos variables de Supabase:

```env
SUPABASE_URL=https://tu-proyecto.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_tu_clave
```

Para desarrollo local, copia `.env.example` a `.env` y rellena esos valores. `.env` está excluido de Git. En producción, define las mismas dos variables en la configuración privada del hosting; no subas `.env`.

No se necesita `service_role`, una clave `secret`, una contraseña de base de datos ni un `DATABASE_URL` en la aplicación. La clave publicable se envía al navegador por diseño; RLS reserva las escrituras para sesiones autenticadas. El servidor rechaza claves secret/service_role en modo producción.

## Base de datos y acceso

1. En **Supabase → SQL Editor**, ejecuta todo `supabase-setup.sql`. Crea `multimedia_users`, tareas y checklist; activa RLS, añade un trigger que crea el perfil al registrarse y habilita Realtime cuando esté disponible. También crea perfiles para las cuentas Auth que ya existían.
2. En **Authentication → Sign In / Providers**, habilita Email y permite nuevos registros. Puedes mantener la confirmación de correo habilitada; la página informa a la persona que debe confirmarlo antes de iniciar sesión.
3. En **Authentication → URL Configuration**, configura **Site URL** con la URL HTTPS desplegada y añade la URL local de desarrollo a **Redirect URLs**. Para Render será, por ejemplo, `https://multimedia-gestion.onrender.com/**` cuando Render asigne el dominio.
4. Abre la página, elige **Crear cuenta** y completa nombre, correo y contraseña. El trigger crea el perfil automáticamente; después inicia sesión con esas credenciales.

La tabla `multimedia_users` guarda UUID de Auth, correo, nombre y rol; nunca almacena contraseñas. Toda cuenta registrada y autenticada puede usar el CRUD de tareas y listas. Si el proyecto Supabase se comparte con otras aplicaciones, cualquier usuario autenticado en ese mismo proyecto tendrá acceso a este espacio: usa un proyecto dedicado para este sitio. Para reducir registros automatizados, configura CAPTCHA en Supabase Auth antes de publicar el signup abierto.

## Desarrollo local

```powershell
npm start
```

Abre `http://127.0.0.1:4174`. El servidor lee `.env` local, sirve `/config.js` sin caché y ofrece `/healthz`. Las tareas y las casillas se comparten con Supabase al iniciar sesión; sin sesión las casillas siguen guardándose localmente.

## Producción en Render

El archivo `render.yaml` crea un servicio Node con TLS administrado y health check. Conecta el repositorio en Render y crea el Blueprint. En la configuración del servicio define `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` con los valores de **Supabase → Project Settings → API Keys**. Render proporciona `PORT`; no agregues una variable `PORT` manualmente. El plan `starter` es de pago y evita el ciclo de suspensión de un plan gratuito.

Después del primer despliegue, copia la URL HTTPS asignada por Render a **Supabase → Authentication → URL Configuration** como Site URL y Redirect URL. Comprueba `/healthz`, luego inicia sesión con una cuenta autorizada y prueba alta, edición, borrado y una casilla desde un segundo dispositivo.

Los datos están en Supabase y los archivos de `.env` no se publican. El servicio web no guarda contraseñas ni usa privilegios administrativos.
