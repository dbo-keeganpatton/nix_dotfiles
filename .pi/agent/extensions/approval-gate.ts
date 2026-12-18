/**
 * Approval gate: prompts before risky tool calls, and blocks them when there
 * is no UI to ask on (print/RPC mode), so the default is deny.
 *
 * Prompts for:
 *   bash   destructive / privileged / network-pipe / publish commands (see RISKY)
 *   bash   commands that mention a protected path (see PROTECTED)
 *   read, write, edit   paths outside the project dir or inside PROTECTED
 *
 * Choices: Allow once, Allow for this session (this exact rule), Deny.
 * `/approvals` shows the rules approved this session; `/approvals reset` clears them.
 *
 * This is a speed bump against mistakes and prompt injection, not a sandbox:
 * a determined command can obfuscate around regexes. Pair it with bubblewrap.
 */

import { realpathSync } from "node:fs";
import { homedir } from "node:os";
import { isAbsolute, relative, resolve } from "node:path";
import { type ExtensionAPI, isToolCallEventType } from "@earendil-works/pi-coding-agent";

const HOME = homedir();

/** Paths that hold credentials or live system state. Relative to $HOME unless absolute. */
const PROTECTED = [
	".ssh",
	".gnupg",
	".aws",
	".kube",
	".netrc",
	".config/gh",
	".config/discord",
	".config/google-chrome",
	".config/chromium",
	".config/BraveSoftware",
	".mozilla",
	".zen",
	".pi/agent/auth.json",
	".claude",
	".bash_history",
	"/etc/shadow",
	"/etc/nixos",
	"/run/secrets",
];

const RISKY: { id: string; label: string; re: RegExp }[] = [
	{ id: "rm", label: "recursive/forced delete", re: /\brm\s+(-[a-zA-Z]*[rRf][a-zA-Z]*|--recursive|--force)\b/ },
	{ id: "git-destructive", label: "destructive git", re: /\bgit\s+(push\s+.*(--force|-f\b|--delete|\+\S)|reset\s+--hard|clean\s+-[a-z]*[fdx]|filter-branch|filter-repo|branch\s+-D|checkout\s+--\s|restore\s)/ },
	{ id: "git-push", label: "git push (publishes)", re: /\bgit\s+push\b/ },
	{ id: "sudo", label: "privilege escalation", re: /\b(sudo|doas|su|pkexec)\b/ },
	{ id: "nix-apply", label: "system rebuild", re: /\b(nixos-rebuild|nix-collect-garbage|nix\s+store\s+(gc|delete)|home-manager\s+switch)\b/ },
	{ id: "pipe-shell", label: "download piped to shell", re: /\b(curl|wget|fetch)\b[^;]*\|\s*(exec\s+|sudo\s+)*(\S*\/)?(ba|z|da|k)?sh\b/ },
	{ id: "eval-remote", label: "eval of remote/encoded content", re: /\b(eval|source|\.)\s.*(\$\(|<\(|`)\s*(curl|wget)|base64\s+(-d|--decode)[^|]*\|\s*(\S*\/)?(ba)?sh\b/ },
	{ id: "disk", label: "raw disk / filesystem", re: /\b(dd\s+.*of=|mkfs(\.\w+)?|fdisk|parted|wipefs|shred|blkdiscard)\b|>\s*\/dev\/(sd|nvme|vd)/ },
	{ id: "perm", label: "broad permission/ownership change", re: /\b(chmod|chown)\s+(-[a-zA-Z]*R|.*\s(\/|~)(\s|$))/ },
	{ id: "publish", label: "publish / upload", re: /\b(npm\s+publish|cargo\s+publish|gh\s+(release|repo\s+(delete|create)|gist\s+create)|twine\s+upload|docker\s+push)\b/ },
	{ id: "net-upload", label: "network upload", re: /\b(curl|wget)\b.*(\s-d\s|--data|-F\s|--form|--upload-file|-T\s|-X\s*(POST|PUT|DELETE|PATCH))|\b(nc|ncat|socat|scp|rsync)\b.*[@:]/ },
	{ id: "kill", label: "kill processes", re: /\b(pkill|killall|kill\s+-9|systemctl\s+(stop|disable|mask|restart|poweroff|reboot)|reboot|poweroff|shutdown)\b/ },
	{ id: "fork-bomb", label: "fork bomb", re: /:\(\)\s*\{\s*:\s*\|\s*:/ },
];

/** Expand ~ and $HOME and resolve to an absolute path. */
function resolvePath(p: string, cwd: string): string {
	let s = p.replace(/^@/, "");
	if (s === "~" || s.startsWith("~/")) s = HOME + s.slice(1);
	s = s.replace(/^\$HOME|^\$\{HOME\}/, HOME);
	const abs = isAbsolute(s) ? resolve(s) : resolve(cwd, s);
	return realOf(abs);
}

/** realpath of the longest existing prefix, so symlinks can't hide a target. */
function realOf(abs: string): string {
	let head = abs;
	let tail = "";
	for (;;) {
		try {
			return resolve(realpathSync(head), tail);
		} catch {
			const parent = resolve(head, "..");
			if (parent === head) return abs;
			tail = tail ? `${head.slice(parent.length + 1)}/${tail}` : head.slice(parent.length + 1);
			head = parent;
		}
	}
}

function protectedAbs(): string[] {
	return PROTECTED.map((p) => (isAbsolute(p) ? p : resolve(HOME, p)));
}

function isUnder(child: string, parent: string): boolean {
	const rel = relative(parent, child);
	return rel === "" || (!rel.startsWith("..") && !isAbsolute(rel));
}

/** Reason a file path needs approval, or undefined if it is fine. */
function pathConcern(p: string, cwd: string): { id: string; why: string } | undefined {
	const abs = resolvePath(p, cwd);
	cwd = realOf(cwd);
	for (const prot of protectedAbs()) {
		if (isUnder(abs, prot) || isUnder(abs, realOf(prot))) return { id: `path:${prot}`, why: `protected path ${abs}` };
	}
	if (!isUnder(abs, cwd) && !isUnder(abs, "/nix/store") && !isUnder(abs, "/tmp")) {
		return { id: "outside-project", why: `outside project dir: ${abs}` };
	}
	return undefined;
}

/** Protected paths mentioned in a shell command. */
function commandProtectedHit(raw: string): string | undefined {
	// drop quotes and backslashes so "$HOME"/.ssh and ~\/.ssh still match
	const cmd = raw.replace(/["'\\]/g, "");
	for (const prot of protectedAbs()) {
		const homeRel = prot.startsWith(HOME + "/") ? prot.slice(HOME.length + 1) : undefined;
		const variants = [prot, ...(homeRel ? [`~/${homeRel}`, `$HOME/${homeRel}`, `\${HOME}/${homeRel}`] : [])];
		if (variants.some((v) => cmd.includes(v))) return prot;
	}
	return undefined;
}

export default function (pi: ExtensionAPI) {
	/** Rule ids approved for the rest of this session. */
	const session = new Set<string>();

	async function ask(
		ctx: { hasUI: boolean; ui: { select: (t: string, o: string[]) => Promise<string | undefined> } },
		title: string,
		detail: string,
		ruleIds: string[],
	): Promise<{ block: true; reason: string } | undefined> {
		const pending = ruleIds.filter((r) => !session.has(r));
		if (pending.length === 0) return undefined;
		if (!ctx.hasUI) return { block: true, reason: `Blocked (no UI to approve): ${title}` };

		const choice = await ctx.ui.select(`${title}\n${detail}`, ["Allow once", "Allow for this session", "Deny"]);
		if (choice === "Allow once") return undefined;
		if (choice === "Allow for this session") {
			for (const r of pending) session.add(r);
			return undefined;
		}
		return { block: true, reason: `Denied by user: ${title}` };
	}

	pi.on("tool_call", async (event, ctx) => {
		if (isToolCallEventType("bash", event)) {
			const cmd = event.input.command;
			const hits = RISKY.filter((r) => r.re.test(cmd));
			const prot = commandProtectedHit(cmd);
			if (hits.length === 0 && !prot) return undefined;

			const ids = hits.map((h) => `bash:${h.id}`);
			if (prot) ids.push(`path:${prot}`);
			const why = [...hits.map((h) => h.label), ...(prot ? [`touches ${prot}`] : [])].join(", ");
			const shown = cmd.length > 400 ? cmd.slice(0, 400) + "…" : cmd;
			return ask(ctx, `Approve command? (${why})`, shown, ids);
		}

		if (isToolCallEventType("read", event) || isToolCallEventType("write", event) || isToolCallEventType("edit", event)) {
			const p = (event.input as { path?: string }).path;
			if (!p) return undefined;
			const concern = pathConcern(p, ctx.cwd);
			if (!concern) return undefined;
			return ask(ctx, `Approve ${event.toolName}? (${concern.why})`, p, [concern.id]);
		}

		return undefined;
	});

	pi.registerCommand("approvals", {
		description: "Show or reset rules approved for this session (/approvals reset)",
		handler: async (args, ctx) => {
			if (args.trim() === "reset") {
				session.clear();
				ctx.ui.notify("Session approvals cleared", "info");
				return;
			}
			ctx.ui.notify(session.size ? `Approved this session:\n${[...session].join("\n")}` : "No session approvals", "info");
		},
	});
}
