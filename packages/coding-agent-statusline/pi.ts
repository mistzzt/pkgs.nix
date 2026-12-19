import { execFile, type ChildProcess } from "node:child_process";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { truncateToWidth } from "@earendil-works/pi-tui";

function sessionCost(ctx: ExtensionContext): number {
  let total = 0;
  for (const entry of ctx.sessionManager.getEntries()) {
    const item = entry.type === "message" ? entry.message : entry;
    if ("usage" in item) total += item.usage?.cost.total ?? 0;
  }
  return total;
}

export default function statusline(pi: ExtensionAPI) {
  pi.on("session_start", (_event, ctx) => {
    if (ctx.mode !== "tui") return;

    ctx.ui.setFooter((tui, _theme, footer) => {
      const started = Date.parse(ctx.sessionManager.getHeader()?.timestamp ?? "") || Date.now();
      let line = "";
      let child: ChildProcess | undefined;
      let disposed = false;
      let lastRefresh = 0;
      let lastKey = "";

      // branch changes can repaint before the shell's git cache expires
      let retry: ReturnType<typeof setTimeout> | undefined;
      const unsubscribe = footer.onBranchChange(() => {
        clearTimeout(retry);
        retry = setTimeout(() => {
          lastKey = "";
          tui.requestRender();
        }, 6000);
      });

      function refresh() {
        if (disposed || child) return;
        const model = ctx.model?.id ?? "no-model";
        const level = pi.getThinkingLevel();
        const key = JSON.stringify([ctx.sessionManager.getLeafId(), model, level, ctx.cwd]);
        const now = Date.now();
        // pi repaints on each keystroke and streaming chunk. reuse the line until
        // session state changes or the shell renderer’s five-second git cache expires
        if (key === lastKey && now - lastRefresh < 5000) return;
        lastRefresh = now;
        lastKey = key;

        const usage = ctx.getContextUsage();
        const payload = {
          workspace: { current_dir: ctx.cwd },
          model: { display_name: model },
          effort: { level },
          context_window: {
            current_usage: { input_tokens: usage?.tokens ?? 0 },
            used_percentage: usage?.percent ?? 0,
          },
          cost: { total_cost_usd: sessionCost(ctx), total_duration_ms: Math.max(0, now - started) },
        };

        child = execFile("@statusline@", { timeout: 3000 }, (error, stdout) => {
          child = undefined;
          if (disposed) return;
          line = error ? "" : stdout.trimEnd().replace(/[\r\n\t]/g, " ");
          tui.requestRender();
        });
        // a renderer that exits before reading stdin can close the pipe early
        child.stdin?.on("error", () => {}).end(JSON.stringify(payload));
      }

      return {
        render(width) {
          refresh();
          const fallback = `[${ctx.model?.id ?? "no-model"}] ${pi.getThinkingLevel()}`;
          const lines = [truncateToWidth(line || fallback, width)];
          const statuses = [...footer.getExtensionStatuses().values()].join(" ").trim();
          if (statuses) lines.push(truncateToWidth(statuses.replace(/[\r\n\t]/g, " "), width));
          return lines;
        },
        invalidate() {},
        dispose() {
          disposed = true;
          unsubscribe();
          clearTimeout(retry);
          child?.kill();
        },
      };
    });
  });
}
