import { existsSync, statSync } from "node:fs";
import { homedir } from "node:os";
import { resolve } from "node:path";
import { type ExtensionAPI, SessionManager } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  // pi's path completer only runs outside slash commands, so it gets the
  // argument as a line of its own.
  pi.on("session_start", (_event, ctx) => {
    ctx.ui.addAutocompleteProvider((current) => ({
      async getSuggestions(lines, cursorLine, cursorCol, options) {
        const arg = lines[cursorLine]?.slice(0, cursorCol).match(/^\s*\/cd\s+(.*)$/)?.[1];
        if (arg === undefined) return current.getSuggestions(lines, cursorLine, cursorCol, options);
        const result = await current.getSuggestions([arg], 0, arg.length, { ...options, force: true });
        const items = result?.items.filter((item) => item.label.endsWith("/"));
        return result && items?.length ? { ...result, items } : null;
      },
      applyCompletion: (lines, cursorLine, cursorCol, item, prefix) =>
        current.applyCompletion(lines, cursorLine, cursorCol, item, prefix),
      shouldTriggerFileCompletion: (lines, cursorLine, cursorCol) =>
        current.shouldTriggerFileCompletion?.(lines, cursorLine, cursorCol) ?? true,
    }));
  });

  pi.registerCommand("cd", {
    description: "Change the working directory and keep the conversation",
    handler: async (args, ctx) => {
      // Completion quotes paths with spaces.
      const arg = args.trim().replace(/^"(.*)"$/, "$1");
      const home = homedir();
      const target = resolve(ctx.cwd, arg === "" || arg === "~" ? home : arg.replace(/^~\//, `${home}/`));
      if (!statSync(target, { throwIfNoEntry: false })?.isDirectory()) {
        ctx.ui.notify(`Not a directory: ${target}`, "error");
        return;
      }
      const sessionFile = ctx.sessionManager.getSessionFile();
      if (!sessionFile) {
        ctx.ui.notify("/cd needs a saved session", "error");
        return;
      }
      await ctx.waitForIdle();

      // pi writes the session file at the first message, and opens a file
      // that isn't there yet in process.cwd().
      process.chdir(target);
      const next = existsSync(sessionFile)
        ? SessionManager.forkFrom(sessionFile, target)
        : SessionManager.create(target);
      await ctx.switchSession(next.getSessionFile()!);
    },
  });
}
