import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  pi.on("before_agent_start", (event) => {
    const local = new Date().toLocaleString("en-GB", {
      weekday: "long",
      year: "numeric",
      month: "long",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit",
      timeZoneName: "short",
    });
    const zone = Intl.DateTimeFormat().resolvedOptions().timeZone;
    return { systemPrompt: `${event.systemPrompt}\n\nNow: ${local} (${zone})` };
  });
}
