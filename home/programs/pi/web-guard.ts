import { tmpdir } from "node:os";
import { join, resolve, sep } from "node:path";
import { isToolCallEventType, type ExtensionAPI } from "@earendil-works/pi-coding-agent";

const PAGES = join(tmpdir(), "pi-fetch");

// A page could tell the agent to read a local file and send it out in a fetch
// URL, so read and grep only reach the pages fetch saved.
export default function (pi: ExtensionAPI) {
  pi.on("tool_call", (event, ctx) => {
    if (!isToolCallEventType("read", event) && !isToolCallEventType("grep", event)) return;
    const path = resolve(ctx.cwd, event.input.path ?? ".");
    if (path !== PAGES && !path.startsWith(PAGES + sep)) {
      return { block: true, reason: `Only pages that fetch saved under ${PAGES} can be read.` };
    }
  });
}
