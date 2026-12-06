const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const root = __dirname;
const envPath = path.join(root, ".env");

if (fs.existsSync(envPath)) {
  for (const line of fs.readFileSync(envPath, "utf8").split(/\r?\n/)) {
    const match = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/);
    if (!match || match[1] in process.env) continue;
    const value = match[2].replace(
      /^(?:"([\s\S]*)"|'([\s\S]*)')$/,
      (_all, doubleQuoted, singleQuoted) => doubleQuoted ?? singleQuoted,
    );
    process.env[match[1]] = value;
  }
}

const port = Number(process.env.PORT || 4174);
const production = process.env.NODE_ENV === "production";
const host = process.env.HOST || (production ? "0.0.0.0" : "127.0.0.1");
const supabaseUrl = process.env.SUPABASE_URL || "";
const publishableKey = process.env.SUPABASE_PUBLISHABLE_KEY || "";

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error("PORT debe ser un número entre 1 y 65535.");
}

function legacyJwtRole(key) {
  const tokenParts = key.split(".");
  if (tokenParts.length !== 3) return "";
  try {
    return (
      JSON.parse(Buffer.from(tokenParts[1], "base64url").toString("utf8"))
        .role || ""
    );
  } catch {
    return "";
  }
}

function isServiceRoleKey(key) {
  return key.startsWith("sb_secret_") || legacyJwtRole(key) === "service_role";
}

let supabaseOrigin = "";
if (supabaseUrl) {
  const parsedUrl = new URL(supabaseUrl);
  if (production && parsedUrl.protocol !== "https:") {
    throw new Error("SUPABASE_URL debe usar HTTPS en producción.");
  }
  supabaseOrigin = parsedUrl.origin;
}

if (isServiceRoleKey(publishableKey)) {
  throw new Error("No uses una clave secret o service_role en el navegador.");
}

if (production && (!supabaseUrl || !publishableKey)) {
  throw new Error(
    "Configura SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY en el hosting.",
  );
}

if (
  production &&
  publishableKey &&
  !publishableKey.startsWith("sb_publishable_") &&
  legacyJwtRole(publishableKey) !== "anon"
) {
  throw new Error(
    "SUPABASE_PUBLISHABLE_KEY debe ser una Publishable key o la clave legacy anon.",
  );
}

const websocketOrigin = supabaseOrigin
  .replace(/^https:/, "wss:")
  .replace(/^http:/, "ws:");
const securityHeaders = {
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "strict-origin-when-cross-origin",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
  "Content-Security-Policy": [
    "default-src 'self'",
    "base-uri 'self'",
    "object-src 'none'",
    "frame-ancestors 'none'",
    "form-action 'self'",
    "script-src 'self'",
    "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com",
    "font-src 'self' https://fonts.gstatic.com data:",
    `connect-src 'self' ${supabaseOrigin} ${websocketOrigin}`,
    "img-src 'self' data: blob:",
  ].join("; "),
};
if (production) {
  securityHeaders["Strict-Transport-Security"] =
    "max-age=31536000; includeSubDomains";
}

const server = http.createServer((request, response) => {
  const pathname = new URL(request.url, "http://localhost").pathname;
  Object.entries(securityHeaders).forEach(([name, value]) => {
    response.setHeader(name, value);
  });

  if (request.method !== "GET" && request.method !== "HEAD") {
    response.writeHead(405, {
      "Content-Type": "text/plain; charset=utf-8",
      Allow: "GET, HEAD",
    });
    response.end("Método no permitido");
    return;
  }

  if (pathname === "/healthz") {
    response.writeHead(200, {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
    });
    response.end(JSON.stringify({ status: "ok" }));
    return;
  }

  if (pathname === "/config.js") {
    const config = {
      url: supabaseUrl,
      publishableKey,
    };
    response.writeHead(200, {
      "Content-Type": "application/javascript; charset=utf-8",
      "Cache-Control": "no-store",
    });
    if (request.method === "HEAD") response.end();
    else response.end(`window.APP_CONFIG = ${JSON.stringify(config)};`);
    return;
  }

  if (pathname === "/vendor/supabase.js") {
    response.writeHead(200, {
      "Content-Type": "text/javascript; charset=utf-8",
      "Cache-Control": "public, max-age=31536000, immutable",
    });
    if (request.method === "HEAD") response.end();
    else {
      fs.createReadStream(
        path.join(
          root,
          "node_modules",
          "@supabase",
          "supabase-js",
          "dist",
          "umd",
          "supabase.js",
        ),
      ).pipe(response);
    }
    return;
  }

  if (pathname !== "/" && pathname !== "/index.html") {
    response.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
    response.end("No encontrado");
    return;
  }

  const nonce = crypto.randomBytes(18).toString("base64");
  const pageHeaders = {
    "Content-Type": "text/html; charset=utf-8",
    "Cache-Control": "no-cache",
    "Content-Security-Policy": securityHeaders[
      "Content-Security-Policy"
    ].replace("script-src 'self'", `script-src 'self' 'nonce-${nonce}'`),
  };
  if (request.method === "HEAD") {
    response.writeHead(200, pageHeaders);
    response.end();
    return;
  }
  fs.readFile(path.join(root, "index.html"), "utf8", (error, html) => {
    if (error) {
      response.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
      response.end("No se pudo cargar la página");
      return;
    }
    const securedHtml = html.replace(
      /<script(?![^>]*\bsrc\s*=)([^>]*)>/gi,
      `<script$1 nonce="${nonce}">`,
    );
    response.writeHead(200, pageHeaders);
    response.end(securedHtml);
  });
});

server.listen(port, host, () => {
  console.log(
    `Ministerio Multimedia disponible en ${production ? "producción" : `http://127.0.0.1:${port}`}`,
  );
});

server.on("error", (error) => {
  console.error(`No se pudo iniciar el servidor: ${error.message}`);
  process.exitCode = 1;
});
