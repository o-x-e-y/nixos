import { AsyncLocalStorage } from "node:async_hooks";
import { lookup } from "node:dns/promises";
import { BlockList, isIP } from "node:net";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import quiverFetch from "@quiver@";

type Tool = Parameters<ExtensionAPI["registerTool"]>[0];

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

// Web agents run inside the main pi process, and each one loads this file
// again, so the guard is installed once and only checks requests made inside
// `guarded`: the fetch tool's. The rest of pi, such as its model calls to
// the model server, goes straight through.
const guarded: AsyncLocalStorage<true> = ((globalThis as any)[Symbol.for("nixos.pi.web-fetch")] ??= (() => {
  const store = new AsyncLocalStorage<true>();
  const unguarded = globalThis.fetch;
  // fetch follows redirects itself, so a public URL could redirect inward:
  // follow them here instead and check every hop.
  globalThis.fetch = async (input, init) => {
    if (!store.getStore()) return unguarded(input, init);
    let url = new URL(input instanceof Request ? input.url : String(input));
    for (let hop = 0; hop < 10; hop++) {
      await assertPublic(url);
      const response = await unguarded(url, { ...init, redirect: "manual" });
      const location = response.headers.get("location");
      if (response.status < 300 || response.status >= 400 || !location) return response;
      url = new URL(location, url);
    }
    throw new Error("Too many redirects");
  };
  return store;
})());

// pi-quiver's fetch tool with only a URL to give: no POST, headers or body a
// page could talk the agent into.
export default function (pi: ExtensionAPI) {
  let quiver: Tool | undefined;
  quiverFetch({ registerTool: (tool: Tool) => (quiver = tool) } as unknown as ExtensionAPI);
  if (!quiver) throw new Error("pi-quiver's fetch extension registered no tool");
  const tool = quiver;

  pi.registerTool({
    ...tool,
    description:
      "Fetch a URL with a GET request. HTML is converted to Markdown. A long page or a binary file is saved to a file and only its path and a preview come back: grep the file, or read it with an offset and limit.",
    parameters: Type.Object({
      url: Type.String({ description: "Absolute http(s) URL" }),
    }),
    // With headers set, quiver fetches GitHub links over HTTP instead of
    // through gh, which would use the user's token. This one is what it
    // sends anyway.
    execute: (toolCallId, params, signal, onUpdate, ctx) =>
      guarded.run(true, () =>
        tool.execute(
          toolCallId,
          { url: params.url, headers: { "accept-language": "en-US,en;q=0.5" } },
          signal,
          onUpdate,
          ctx,
        ),
      ),
  });
}
