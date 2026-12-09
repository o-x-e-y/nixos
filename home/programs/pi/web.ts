import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { getAgentDir, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

const PROMPT = "@prompt@";
const SEARCH = "@search@";
const GUARD = "@guard@";

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "web",
    label: "Web",
    description:
      "Hand a question to an agent that searches the web and reads pages, and get a short answer with sources back. It doesn't see this conversation, so write a question that stands on its own, with every detail it needs.",
    parameters: Type.Object({
      question: Type.String({ description: "What the web agent should find out" }),
    }),
    async execute(_toolCallId, params, signal, _onUpdate, ctx) {
      const packages = join(getAgentDir(), "npm", "node_modules");
      const pages = join(tmpdir(), "pi-fetch");
      mkdirSync(pages, { recursive: true });
      const args = [
        process.argv[1],
        "--mode", "json",
        "--print",
        "--no-session",
        "--no-extensions",
        "--extension", SEARCH,
        "--extension", join(packages, "pi-quiver", "extensions", "fetch.ts"),
        "--extension", GUARD,
        "--no-skills",
        "--no-context-files",
        "--no-prompt-templates",
        "--no-mcp",
        "--tools", "web_search,fetch,read,grep",
        "--system-prompt", PROMPT,
      ];
      if (ctx.model) args.push("--model", `${ctx.model.provider}/${ctx.model.id}`);
      args.push(params.question);

      // fetch sends GitHub links through gh, which must not be logged in here.
      // The gh wrapper reads its token from GH_TOKEN_FILE.
      const { GH_TOKEN, GITHUB_TOKEN, GH_ENTERPRISE_TOKEN, GITHUB_ENTERPRISE_TOKEN, ...env } = process.env;

      const { answer, error } = await new Promise<{ answer: string; error?: string }>((resolve) => {
        const child = spawn(process.execPath, args, {
          cwd: pages,
          env: {
            ...env,
            SEARXNG_URL: "http://127.0.0.1:8888",
            PI_WEB_MODEL_URL: ctx.model?.baseUrl ?? "",
            GH_CONFIG_DIR: pages,
            GH_TOKEN_FILE: "/var/empty/gh-token",
          },
          stdio: ["ignore", "pipe", "pipe"],
          signal,
        });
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
          if (code !== 0) error ??= stderr.trim() || `web agent exited with code ${code}`;
          resolve({ answer, error });
        });
      });

      if (error) throw new Error(answer ? `${error}\n\n${answer}` : error);
      return { content: [{ type: "text", text: answer || "(the web agent gave no answer)" }], details: {} };
    },
  });
}
