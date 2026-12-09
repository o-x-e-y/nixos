import { lookup } from "node:dns/promises";
import { BlockList, isIP } from "node:net";
import { tmpdir } from "node:os";
import { join, resolve, sep } from "node:path";
import { isToolCallEventType, type ExtensionAPI } from "@earendil-works/pi-coding-agent";

const PAGES = join(tmpdir(), "pi-fetch");
const SEARXNG = new URL(process.env.SEARXNG_URL ?? "http://127.0.0.1:8888").origin;
const MODEL = process.env.PI_WEB_MODEL_URL ? new URL(process.env.PI_WEB_MODEL_URL).origin : undefined;

const internal = new BlockList();
for (const [network, prefix] of [
  ["0.0.0.0", 8],
  ["10.0.0.0", 8],
  ["100.64.0.0", 10],
  ["127.0.0.0", 8],
  ["169.254.0.0", 16],
  ["172.16.0.0", 12],
  ["192.168.0.0", 16],
  ["224.0.0.0", 3],
] as const) {
  internal.addSubnet(network, prefix, "ipv4");
}
for (const [network, prefix] of [
  ["::", 127],
  ["fc00::", 7],
  ["fe80::", 10],
] as const) {
  internal.addSubnet(network, prefix, "ipv6");
}

async function assertPublic(url: URL) {
  if (url.protocol !== "http:" && url.protocol !== "https:") throw new Error(`Blocked ${url.protocol} URL`);
  const host = url.hostname.replace(/^\[|\]$/g, "");
  const addresses = isIP(host) ? [{ address: host, family: isIP(host) }] : await lookup(host, { all: true });
  for (const { address, family } of addresses) {
    if (internal.check(address, family === 6 ? "ipv6" : "ipv4")) {
      throw new Error(`Blocked ${url.host}: it points into this machine or the local network`);
    }
  }
}

// Pages are written by strangers and can steer the agent. Without these
// checks a page could have it read local files and send them out in a fetch
// URL, or send requests to services on this machine and the local network.
export default function (pi: ExtensionAPI) {
  // fetch follows redirects itself, so a public URL could redirect inward:
  // follow them here instead and check every hop.
  const fetchOnce = globalThis.fetch;
  globalThis.fetch = async (input, init) => {
    let url = new URL(input instanceof Request ? input.url : String(input));
    const method = init?.method ?? (input instanceof Request ? input.method : "GET");
    // The agent's own calls: web_search to SearXNG, and the model.
    if (
      (url.origin === SEARXNG && method === "GET" && url.pathname === "/search") ||
      (url.origin === MODEL && method === "POST")
    ) {
      return fetchOnce(input, init);
    }
    for (let hop = 0; hop < 10; hop++) {
      await assertPublic(url);
      const response = await fetchOnce(url, { ...init, redirect: "manual" });
      const location = response.headers.get("location");
      if (response.status < 300 || response.status >= 400 || !location) return response;
      url = new URL(location, url);
    }
    throw new Error("Too many redirects");
  };

  pi.on("tool_call", (event, ctx) => {
    if (event.toolName === "fetch") {
      const { method, headers, body } = event.input as { method?: string; headers?: unknown; body?: unknown };
      if ((method && method !== "GET") || headers !== undefined || body !== undefined) {
        return { block: true, reason: "fetch may only make plain GET requests." };
      }
      return;
    }
    if (!isToolCallEventType("read", event) && !isToolCallEventType("grep", event)) return;
    const path = resolve(ctx.cwd, event.input.path ?? ".");
    if (path !== PAGES && !path.startsWith(PAGES + sep)) {
      return { block: true, reason: `Only pages that fetch saved under ${PAGES} can be read.` };
    }
  });
}
