import { spawn } from "node:child_process";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

const PROMPT = "@prompt@";

function now(): string {
  const date = new Date();
  const local = date.toLocaleString("en-GB", {
    weekday: "long",
    year: "numeric",
    month: "long",
    day: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    timeZoneName: "short",
  });
  return `${local} (${Intl.DateTimeFormat().resolvedOptions().timeZone})`;
}

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "calendar",
    label: "Calendar",
    description:
      "Hand a request to an agent that reads and writes the user's Google Calendar, and get its answer back. It doesn't see this conversation, so write a request that stands on its own: the dates, what to look up or change, and every detail it needs.",
    parameters: Type.Object({
      request: Type.String({ description: "What the calendar agent should find out or do" }),
    }),
    async execute(_toolCallId, params, signal, _onUpdate, ctx) {
      const args = [
        process.argv[1],
        "--mode", "json",
        "--print",
        "--no-session",
        "--no-extensions",
        "--extension", "builtin:mcp",
        "--no-skills",
        "--no-context-files",
        "--no-prompt-templates",
        "--tools", "mcp__gcal__*",
        "--system-prompt", PROMPT,
      ];
      if (ctx.model) args.push("--model", `${ctx.model.provider}/${ctx.model.id}`);
      args.push(`Now: ${now()}\n\n${params.request}`);

      const { answer, error } = await new Promise<{ answer: string; error?: string }>((resolve) => {
        const child = spawn(process.execPath, args, { cwd: ctx.cwd, stdio: ["ignore", "pipe", "pipe"], signal });
        let buffer = "";
        let stderr = "";
        let answer = "";
        let error: string | undefined;
        const readLine = (line: string) => {
          let event: any;
          try {
            event = JSON.parse(line);
          } catch {
            return;
          }
          if (event.type !== "message_end" || event.message?.role !== "assistant") return;
          const text = event.message.content?.filter((part: any) => part.type === "text").map((part: any) => part.text).join("\n");
          if (text) answer = text;
          error = event.message.errorMessage;
        };
        child.stdout.on("data", (data) => {
          const lines = (buffer + data.toString()).split("\n");
          buffer = lines.pop() ?? "";
          lines.forEach(readLine);
        });
        child.stderr.on("data", (data) => (stderr += data.toString()));
        child.on("error", (err) => resolve({ answer, error: err.message }));
        child.on("close", (code) => {
          readLine(buffer);
          if (code !== 0) error ??= stderr.trim() || `calendar agent exited with code ${code}`;
          resolve({ answer, error });
        });
      });

      if (error) throw new Error(answer ? `${error}\n\n${answer}` : error);
      return { content: [{ type: "text", text: answer || "(the calendar agent gave no answer)" }], details: {} };
    },
  });
}
