import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

const SEARXNG = process.env.SEARXNG_URL ?? "http://127.0.0.1:8888";
const EXA = "https://mcp.exa.ai/mcp";
const RESULTS = 10;

type Result = { title: string; url: string; snippet: string };

const snippet = (text: string) => text.replace(/\s+/g, " ").trim().slice(0, 300);

async function searxng(query: string, signal?: AbortSignal): Promise<Result[]> {
  const url = new URL("/search", SEARXNG);
  url.searchParams.set("q", query);
  url.searchParams.set("format", "json");
  const response = await fetch(url, { signal });
  if (!response.ok) throw new Error(`SearXNG answered ${response.status}`);
  const { results } = (await response.json()) as { results: { title?: string; url?: string; content?: string }[] };
  return (
    results
      // Brave sometimes gives its own redirect paths (http:///go/v1/…), which
      // parse with "go" as the host, instead of the page's URL.
      .filter((result) => result.url && URL.canParse(result.url) && new URL(result.url).hostname.includes("."))
      .slice(0, RESULTS)
      .map((result) => ({ title: result.title || result.url!, url: result.url!, snippet: snippet(result.content ?? "") }))
  );
}

// Exa's hosted MCP server, which needs no account.
async function exa(query: string, signal?: AbortSignal): Promise<Result[]> {
  const response = await fetch(EXA, {
    method: "POST",
    headers: { "Content-Type": "application/json", Accept: "application/json, text/event-stream" },
    body: JSON.stringify({
      jsonrpc: "2.0",
      id: 1,
      method: "tools/call",
      params: { name: "web_search_exa", arguments: { query, numResults: RESULTS } },
    }),
    signal,
  });
  if (!response.ok) throw new Error(`Exa answered ${response.status}`);
  const body = await response.text();
  const data = body
    .split("\n")
    .filter((line) => line.startsWith("data:"))
    .map((line) => line.slice(5))
    .join("\n");
  const message = JSON.parse(data || body);
  const text: string = message.result?.content?.find((part: { type: string }) => part.type === "text")?.text ?? "";
  if (message.error || message.result?.isError) throw new Error(`Exa: ${message.error?.message ?? text}`);
  return text.split(/\n---+\n/).flatMap((block) => {
    // The highlights are page text, so only lines above them count as the
    // result's title and URL: a page can't forge a result of its own.
    const highlights = block.search(/^Highlights:/m);
    if (highlights < 0) return [];
    const header = block.slice(0, highlights);
    const title = header.match(/^Title:\s*(.+)$/m)?.[1];
    const url = header.match(/^URL:\s*(https?:\/\/\S+)$/m)?.[1];
    if (!title || !url) return [];
    return [{ title, url, snippet: snippet(block.slice(highlights).replace(/^Highlights:/, "")) }];
  });
}

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "web_search",
    label: "Web search",
    description: "Search the web. Returns titles, URLs and snippets.",
    parameters: Type.Object({ query: Type.String({ description: "Search query" }) }),
    async execute(_toolCallId, { query }, signal) {
      // SearXNG answers with no results when Google and Brave both refuse it.
      let source = "searxng";
      let results = await searxng(query, signal).catch(() => []);
      if (results.length === 0) {
        source = "exa";
        results = await exa(query, signal);
      }
      const text = results.length
        ? results.map((result, i) => `${i + 1}. ${result.title}\nURL: ${result.url}\n${result.snippet}`).join("\n\n")
        : "No results.";
      return { content: [{ type: "text", text }], details: { source } };
    },
  });
}
