import { mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const DIR = join(tmpdir(), "pi-web-pages");
const INLINE_CHARS = 32_000;
const START_CHARS = 3_000;
const HEADINGS = 80;

// Reading a long page takes the local model minutes, so it gets the start and
// the headings, and finds the rest with grep.
export default function (pi: ExtensionAPI) {
  pi.on("tool_result", (event) => {
    if (event.isError || (event.toolName !== "fetch_content" && event.toolName !== "get_search_content")) return;
    const text = event.content.map((part) => (part.type === "text" ? part.text : "")).join("\n");
    if (text.length <= INLINE_CHARS) return;

    mkdirSync(DIR, { recursive: true, mode: 0o700 });
    const file = join(DIR, `${event.toolCallId.replace(/\W/g, "")}-${Date.now()}.md`);
    writeFileSync(file, text, { mode: 0o600 });

    const lines = text.split("\n");
    // pi-web-access cuts a page at maxInlineContentChars, and keeps all of it.
    const { truncated, responseId } = (event.details ?? {}) as { truncated?: boolean; responseId?: string };
    const headings = lines.flatMap((line, i) => (/^#{1,6} /.test(line) ? [`${i + 1}: ${line.slice(0, 120)}`] : []));
    const preview = [
      `This page is long (${text.length} characters, ${lines.length} lines), so it was saved to ${file}. Use grep on that file, then read with an offset and limit.`,
      truncated &&
        responseId &&
        `The file ends before the page does. Search the whole page with get_search_content, responseId "${responseId}" and findText.`,
      `----- start -----\n${text.slice(0, START_CHARS)}`,
      headings.length > 0 && `----- headings (line: heading) -----\n${headings.slice(0, HEADINGS).join("\n")}`,
      headings.length > HEADINGS && `(${headings.length - HEADINGS} more headings: grep ^#)`,
    ];
    return {
      content: [
        { type: "text", text: preview.filter(Boolean).join("\n\n") },
        ...event.content.filter((part) => part.type !== "text"),
      ],
    };
  });
}
