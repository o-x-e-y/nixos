import { realpathSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve, sep } from "node:path";
import { isToolCallEventType, type ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Where long-pages.ts saves pages, and pi-web-access PDFs and GitHub repos.
const PAGES = ["pi-web-pages", "pi-web-pdf", "pi-github-repos"].map((dir) => join(tmpdir(), dir));

// The parameters that stay. `proxy` is the one that has to go: it may point
// into this machine or the local network, which pi-web-access only refuses for
// the page itself. Anything a later version adds is dropped too.
const PARAMETERS: Record<string, string[]> = {
  web_search: ["query", "queries", "numResults", "recencyFilter", "domainFilter"],
  fetch_content: ["url", "urls", "mode", "prompt"],
  get_search_content: [
    "responseId",
    "query",
    "queryIndex",
    "url",
    "urlIndex",
    "offset",
    "limit",
    "findText",
    "findMode",
  ],
};

const isWebUrl = (url: unknown) => typeof url === "string" && /^https?:\/\//i.test(url.trim());

// A cloned repo can hold a symlink to anywhere, so compare real paths.
function isPage(path: string) {
  try {
    const real = realpathSync(path);
    return PAGES.some((dir) => real === dir || real.startsWith(dir + sep));
  } catch {
    return false;
  }
}

// Pages are written by strangers and can steer the agent. Without this a page
// could have it read local files and send them out in a URL.
export default function (pi: ExtensionAPI) {
  pi.on("tool_call", (event, ctx) => {
    if (isToolCallEventType("read", event) || isToolCallEventType("grep", event)) {
      if (isPage(resolve(ctx.cwd, event.input.path ?? "."))) return;
      return { block: true, reason: `Only files that fetch_content saved under ${PAGES.join(" or ")} can be read.` };
    }

    const parameters = PARAMETERS[event.toolName];
    if (!parameters) return { block: true, reason: `${event.toolName} is not available here.` };
    const input = event.input as Record<string, unknown>;
    for (const name of Object.keys(input)) {
      if (!parameters.includes(name)) delete input[name];
    }

    // It also takes paths of local PDFs.
    if (event.toolName === "fetch_content") {
      const urls = [input.url, ...(Array.isArray(input.urls) ? input.urls : [])].filter((url) => url !== undefined);
      if (!urls.every(isWebUrl)) return { block: true, reason: "Only http(s) URLs can be fetched." };
    }
  });
}
