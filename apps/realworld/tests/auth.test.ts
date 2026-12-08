import { loadShell } from "../../../plugins/omnishell/load-shell.ts";

Deno.test("RealWorld is read without a session, and its door offers guest and passkey without social credentials", async () => {
  const shell = await loadShell(new URL("../", import.meta.url).pathname, { inlineSeed: false }) as { auth: { required: boolean; mode: string; service: string; providers?: unknown[] }; routes: {access?: string; screen: string}[] };
  if (shell.auth.required !== false || shell.auth.mode !== "passkey" || shell.auth.service !== "/auth") {
    throw new Error("a visitor reads without a session, and signs in through the passkey-capable local auth service");
  }
  const own = shell.routes.filter((r: { access?: string }) => r.access === "private").map((r: { screen: string }) => r.screen);
  if (own.join(",") !== "reading-list,editor,settings") {
    throw new Error(`the screens that are a reader's own stay out of the index, and no other: ${own}`);
  }
  if (shell.auth.providers?.length || JSON.stringify(shell).includes("CLIENT_SECRET")) {
    throw new Error("Cloudflare's door must not offer social providers or embed credentials");
  }
});
