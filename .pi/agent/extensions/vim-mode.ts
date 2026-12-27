/**
 * Vim mode for the pi prompt editor.
 *
 * Starts in INSERT mode. Esc goes to NORMAL mode (Esc in NORMAL still reaches
 * pi, so it aborts a running agent). Enter submits from either mode.
 * `/vim` toggles the whole thing off and on for the session.
 *
 * NORMAL mode:
 *   motions    h j k l  w b e  0 ^ $  gg G         (counts work: 3w, 2dd)
 *   insert     i a I A o O
 *   operators  d c y  + motion (dw, c$, y0, ...) or doubled (dd, cc, yy)
 *   shortcuts  x X D C s S  r{char}  p P  u
 *   visual     v (characterwise)  V (linewise); move with any motion, then
 *              d x (delete)  y (yank)  c s (change)  o (swap ends)  Esc / v / V (leave)
 *              D X (delete lines)  Y (yank lines)  C S (change lines)
 *              The selection is highlighted and the status label shows its size.
 *
 * Not implemented: redo, text objects, f/t, `.`, marks, ex commands.
 */

import { CustomEditor, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { decodeKittyPrintable, isKeyRelease, matchesKey, truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";

const LEFT = "\x1b[D";
const RIGHT = "\x1b[C";
const UP = "\x1b[A";
const DOWN = "\x1b[B";
const DELETE = "\x1b[3~";
const BACKSPACE = "\x7f";
const LINE_START = "\x01";
const LINE_END = "\x05";
const UNDO = "\x1f"; // ctrl+-

type Mode = "normal" | "insert" | "visual" | "visual-line";
type Operator = "d" | "c" | "y";

const segmenter = new Intl.Segmenter(undefined, { granularity: "grapheme" });
const graphemes = (s: string): string[] => Array.from(segmenter.segment(s), (x) => x.segment);

/** 0 = whitespace/newline, 1 = word character, 2 = punctuation. */
function charClass(ch: string | undefined): 0 | 1 | 2 {
	if (ch === undefined || /^\s$/u.test(ch)) return 0;
	return /^[\p{L}\p{N}_]$/u.test(ch) ? 1 : 2;
}

/** A snapshot of the buffer as grapheme cells, with the cursor as an offset into it. */
interface Buf {
	chars: string[];
	cursor: number;
}

const lineStart = (b: Buf, at: number): number => {
	let i = at;
	while (i > 0 && b.chars[i - 1] !== "\n") i--;
	return i;
};
/** Index of the newline ending the line (or chars.length). Exclusive end of the line's text. */
const lineEnd = (b: Buf, at: number): number => {
	let i = at;
	while (i < b.chars.length && b.chars[i] !== "\n") i++;
	return i;
};

/** Where `w` lands from the cursor. */
function wordForward(b: Buf, from: number): number {
	const n = b.chars.length;
	let i = from;
	const cls = charClass(b.chars[i]);
	if (cls !== 0) while (i < n && charClass(b.chars[i]) === cls) i++;
	while (i < n && charClass(b.chars[i]) === 0) i++;
	return i;
}

function wordBackward(b: Buf, from: number): number {
	let i = from;
	if (i > 0) i--;
	while (i > 0 && charClass(b.chars[i]) === 0) i--;
	const cls = charClass(b.chars[i]);
	while (i > 0 && charClass(b.chars[i - 1]) === cls) i--;
	return i;
}

/** Last character of the word at/after the cursor (inclusive position). */
function wordEnd(b: Buf, from: number): number {
	const n = b.chars.length;
	let i = Math.min(from + 1, n - 1);
	while (i < n - 1 && charClass(b.chars[i]) === 0) i++;
	const cls = charClass(b.chars[i]);
	while (i < n - 1 && charClass(b.chars[i + 1]) === cls) i++;
	return Math.max(i, 0);
}

function firstNonBlank(b: Buf, at: number): number {
	const end = lineEnd(b, at);
	let i = lineStart(b, at);
	while (i < end && charClass(b.chars[i]) === 0) i++;
	return i;
}

/** Last cell of the line a normal-mode cursor may rest on. */
const lastCell = (b: Buf, at: number): number => Math.max(lineStart(b, at), lineEnd(b, at) - 1);

interface LayoutRow {
	text: string;
	hasCursor: boolean;
	cursorPos?: number;
}

// #4A2D8C: the "selection" colour of the campfire pi theme and the kitty theme.
const SEL_ON = "\x1b[48;2;74;45;140m";
const SEL_OFF = "\x1b[49m";

class VimEditor extends CustomEditor {
	private mode: Mode = "insert";
	private count = "";
	private operator: Operator | undefined;
	private pendingG = false;
	private pendingReplace = false;
	private anchor = 0;
	private register: { text: string; linewise: boolean } = { text: "", linewise: false };

	// Undo grouping. The base editor records one undo step per key it receives, so a
	// vim command made of several keys (dw = 2 deletes) would otherwise need several
	// `u`s. We count the steps each command (or insert session) adds and undo them together.
	private undoGroups: number[] = [];
	private pendingGroup = 0;
	private insertBase = 0;

	constructor(...args: ConstructorParameters<typeof CustomEditor>) {
		super(...args);
		// The base render() builds its visible rows through a private layoutRows(); wrap it so
		// visual mode can paint the selection into the row text before the cursor is drawn.
		// If a pi update renames it, visual mode just loses its highlight instead of crashing.
		const self = this as any;
		if (typeof self.layoutRows === "function") {
			const base = self.layoutRows.bind(this) as (layout: { rows: unknown[] }, start: number, end: number, cursorRow: number) => LayoutRow[];
			self.layoutRows = (layout: { rows: unknown[] }, start: number, end: number, cursorRow: number) => {
				if (!this.isVisual()) return base(layout, start, end, cursorRow);
				// paintSelection walks rows from the first logical line, so paint them all, then slice.
				const all = this.paintSelection(base(layout, 0, layout.rows.length, cursorRow), self.lastWidth ?? 0);
				return all.slice(start, Math.min(end, layout.rows.length));
			};
		}
	}

	/** Colour the selected cells of each layout row. Rows come back in logical-line order. */
	private paintSelection(rows: LayoutRow[], width: number): LayoutRow[] {
		if (!this.isVisual()) return rows;
		const b = this.snapshot();
		const sel = this.selection(b);
		const lines = this.getLines();
		const out: LayoutRow[] = [];
		let r = 0;
		let base = 0; // cell offset of the current logical line in b.chars
		for (const line of lines) {
			const cells = Array.from(segmenter.segment(line), (x) => ({ seg: x.segment, at: x.index }));
			const lineEndCell = base + cells.length;
			const selFrom = Math.max(sel.start - base, 0);
			const selTo = Math.min(sel.end - base, cells.length);
			// The line break (or, linewise, the empty remainder) is shown as one highlighted blank.
			const paintBreak = sel.linewise
				? lineEndCell >= sel.start && base <= sel.end
				: lineEndCell >= sel.start && lineEndCell < sel.end;

			let pos = 0;
			let lastRow = false;
			do {
				const row = rows[r++];
				if (!row) break;
				const start = line === "" ? 0 : Math.max(line.indexOf(row.text, pos), pos);
				pos = start + row.text.length;
				lastRow = line.slice(pos).trim() === "";

				let text = "";
				let cursorPos = row.cursorPos;
				for (const [i, c] of cells.entries()) {
					if (c.at < start || c.at >= pos) continue;
					const isCursor = row.hasCursor && c.at - start === row.cursorPos;
					if (isCursor) cursorPos = text.length;
					text += !isCursor && i >= selFrom && i < selTo ? `${SEL_ON}${c.seg}${SEL_OFF}` : c.seg;
				}
				const cursorAtEnd = row.hasCursor && row.cursorPos !== undefined && row.cursorPos >= row.text.length;
				if (cursorAtEnd) cursorPos = text.length;
				if (lastRow && paintBreak && !cursorAtEnd && visibleWidth(row.text) < width) text += `${SEL_ON} ${SEL_OFF}`;
				out.push({ ...row, text, cursorPos });
			} while (!lastRow);
			base = lineEndCell + 1;
		}
		return out.length ? out : rows;
	}

	private undoLen(): number {
		// Private in the base class; a missing or changed field just degrades to one step per key.
		const stack = (this as unknown as { undoStack?: { length?: number } }).undoStack;
		return typeof stack?.length === "number" ? stack.length : 0;
	}

	private afterCommand(before: number): void {
		const added = Math.max(0, this.undoLen() - before);
		if (this.mode === "insert") {
			this.pendingGroup = added;
			this.insertBase = this.undoLen();
		} else if (added > 0) {
			this.undoGroups.push(added);
		}
	}

	private undoGroup(times: number): void {
		for (let i = 0; i < times; i++) this.send(UNDO, this.undoGroups.pop() ?? 1);
	}

	// ---- buffer helpers -------------------------------------------------

	private snapshot(): Buf {
		const lines = this.getLines();
		const { line, col } = this.getCursor();
		let cursor = 0;
		for (let i = 0; i < line; i++) cursor += graphemes(lines[i] ?? "").length + 1;
		cursor += graphemes((lines[line] ?? "").slice(0, col)).length;
		return { chars: graphemes(lines.join("\n")), cursor };
	}

	private send(seq: string, times = 1): void {
		for (let i = 0; i < times; i++) super.handleInput(seq);
	}

	/** Move the cursor by walking left/right, one cell per step (a newline is one cell). */
	private moveBy(delta: number): void {
		if (delta < 0) this.send(LEFT, -delta);
		else if (delta > 0) this.send(RIGHT, delta);
	}

	private moveTo(b: Buf, target: number): void {
		this.moveBy(target - b.cursor);
	}

	/** Delete [start, end) and remember it in the register. */
	private deleteRange(b: Buf, start: number, end: number, linewise: boolean): void {
		if (end <= start) return;
		this.register = { text: b.chars.slice(start, end).join(""), linewise };
		this.moveTo(b, start);
		this.send(DELETE, end - start);
	}

	private yankRange(b: Buf, start: number, end: number, linewise: boolean): void {
		if (end <= start && !linewise) return;
		this.register = { text: b.chars.slice(start, end).join(""), linewise };
	}

	// ---- state ----------------------------------------------------------

	private reset(): void {
		this.count = "";
		this.operator = undefined;
		this.pendingG = false;
		this.pendingReplace = false;
	}

	private isVisual(): boolean {
		return this.mode === "visual" || this.mode === "visual-line";
	}

	private exitVisual(): void {
		this.reset();
		this.mode = "normal";
	}

	/** Selected range [start, end) and whether it is linewise. */
	private selection(b: Buf): { start: number; end: number; linewise: boolean } {
		const lo = Math.min(this.anchor, b.cursor);
		const hi = Math.max(this.anchor, b.cursor);
		if (this.mode === "visual-line") return { start: lineStart(b, lo), end: lineEnd(b, hi), linewise: true };
		return { start: lo, end: Math.min(hi + 1, b.chars.length), linewise: false };
	}

	/** Delete whole lines [start, end) including one adjoining newline; registers them linewise. */
	private deleteLines(b: Buf, start: number, end: number): void {
		this.register = { text: b.chars.slice(start, end).join(""), linewise: true };
		if (end < b.chars.length) {
			this.moveTo(b, start);
			this.send(DELETE, end + 1 - start);
		} else if (start > 0) {
			this.moveTo(b, start - 1);
			this.send(DELETE, end - start + 1);
			this.send(LINE_START);
		} else {
			this.moveTo(b, start);
			this.send(DELETE, end - start);
		}
	}

	private visualKey(key: string): void {
		const b = this.snapshot();
		if ("hjklwbe0^$G".includes(key)) {
			this.applyMotion(key);
			return;
		}
		this.count = "";
		if (key === "g") {
			this.pendingG = true;
			return;
		}
		if (key === "o") {
			this.moveTo(b, this.anchor);
			this.anchor = b.cursor;
			return;
		}
		if (key === "v" || key === "V") {
			const target: Mode = key === "v" ? "visual" : "visual-line";
			if (this.mode === target) this.exitVisual();
			else this.mode = target;
			return;
		}

		// Capital operators act on whole lines in any visual mode.
		const upper = "DXYCS".includes(key);
		if (!upper && !"dxycs".includes(key)) return;
		const sel = this.selection(b);
		const linewise = sel.linewise || upper;
		const start = linewise ? lineStart(b, sel.start) : sel.start;
		const end = linewise ? lineEnd(b, Math.max(sel.start, sel.end - (sel.linewise ? 0 : 1))) : sel.end;
		const op = key.toLowerCase();
		this.exitVisual();

		if (op === "y") {
			this.yankRange(b, start, end, linewise);
			this.moveTo(b, start);
			return;
		}
		if (op === "c" || op === "s") {
			if (linewise) this.changeLinesRange(b, start, end);
			else this.deleteRange(b, start, end, false);
			this.enterInsert();
			return;
		}
		if (linewise) this.deleteLines(b, start, end);
		else this.deleteRange(b, start, end, false);
		this.clampCursor();
	}

	private changeLinesRange(b: Buf, start: number, end: number): void {
		this.register = { text: b.chars.slice(start, end).join(""), linewise: true };
		this.moveTo(b, start);
		this.send(DELETE, end - start);
	}

	private enterInsert(): void {
		this.reset();
		this.mode = "insert";
	}

	private enterNormal(): void {
		this.reset();
		this.mode = "normal";
		const added = this.pendingGroup + Math.max(0, this.undoLen() - this.insertBase);
		if (added > 0) this.undoGroups.push(added);
		this.pendingGroup = 0;
		// Vim steps the cursor back onto the last typed character.
		if (this.getCursor().col > 0) this.send(LEFT);
	}

	// ---- input ----------------------------------------------------------

	handleInput(raw: string): void {
		// With the kitty keyboard protocol Esc and printable keys can arrive as CSI-u
		// sequences ("\x1b[27u", "\x1b[105u"), not as raw bytes. Normalise them first.
		if (isKeyRelease(raw)) return;
		const isEsc = raw === "\x1b" || matchesKey(raw, "escape");
		const data = isEsc ? "\x1b" : (decodeKittyPrintable(raw) ?? raw);

		if (this.mode === "insert") {
			if (isEsc) this.enterNormal();
			else super.handleInput(raw);
			return;
		}

		// Escape: cancel a pending command first, otherwise let pi have it (abort agent).
		if (isEsc) {
			if (this.isVisual()) this.exitVisual();
			else if (this.count || this.operator || this.pendingG || this.pendingReplace) this.reset();
			else super.handleInput(raw);
			return;
		}

		const printable = data.length > 0 && data.codePointAt(0)! >= 0x20 && data.codePointAt(0) !== 0x7f;
		const isKey = printable && graphemes(data).length === 1 && data.length === 1;
		if (!isKey) {
			// Control keys, arrows, enter, bracketed paste: pi handles them. Stray
			// multi-byte printable input is dropped rather than typed into NORMAL mode.
			if (printable) return;
			this.reset();
			super.handleInput(raw);
			return;
		}

		if (this.pendingReplace) {
			this.pendingReplace = false;
			const before = this.undoLen();
			this.replaceChars(data, this.takeCount());
			this.afterCommand(before);
			return;
		}

		const before = this.undoLen();
		this.normalKey(data);
		if (data !== "u") this.afterCommand(before);
	}

	private takeCount(): number {
		const n = this.count ? Number.parseInt(this.count, 10) : 1;
		this.count = "";
		return Math.max(1, Math.min(n, 10000));
	}

	private normalKey(key: string): void {
		// Counts: 1-9 start one, 0 extends one.
		if (/[1-9]/.test(key) || (key === "0" && this.count)) {
			this.count += key;
			return;
		}

		if (this.pendingG) {
			this.pendingG = false;
			if (key === "g") this.applyMotion("gg");
			else this.reset();
			return;
		}

		if (this.isVisual()) {
			this.visualKey(key);
			return;
		}

		switch (key) {
			case "g":
				this.pendingG = true;
				return;
			case "r":
				this.pendingReplace = true;
				return;
			case "d":
			case "c":
			case "y":
				if (this.operator === key) {
					this.linewiseOperator(key);
				} else if (this.operator) {
					this.reset();
				} else {
					this.operator = key;
				}
				return;
		}

		if ("hjklwbe0^$G".includes(key)) {
			this.applyMotion(key);
			return;
		}

		// Everything below is not a motion, so a pending operator is void.
		if (this.operator) {
			this.reset();
			return;
		}

		const n = this.takeCount();
		const b = this.snapshot();
		switch (key) {
			case "v":
			case "V":
				this.anchor = b.cursor;
				this.mode = key === "v" ? "visual" : "visual-line";
				return;
			case "i":
				this.enterInsert();
				return;
			case "a":
				this.enterInsert();
				if (b.cursor < lineEnd(b, b.cursor)) this.send(RIGHT);
				return;
			case "I":
				this.enterInsert();
				this.moveTo(b, firstNonBlank(b, b.cursor));
				return;
			case "A":
				this.enterInsert();
				this.send(LINE_END);
				return;
			case "o":
				this.enterInsert();
				this.send(LINE_END);
				this.insertTextAtCursor("\n");
				return;
			case "O":
				this.enterInsert();
				this.send(LINE_START);
				this.insertTextAtCursor("\n");
				this.send(LEFT);
				return;
			case "x":
				this.deleteRange(b, b.cursor, Math.min(b.cursor + n, lineEnd(b, b.cursor)), false);
				this.clampCursor();
				return;
			case "X": {
				const start = Math.max(b.cursor - n, lineStart(b, b.cursor));
				this.deleteRange(b, start, b.cursor, false);
				return;
			}
			case "D":
				this.deleteRange(b, b.cursor, lineEnd(b, b.cursor), false);
				this.clampCursor();
				return;
			case "C":
				this.deleteRange(b, b.cursor, lineEnd(b, b.cursor), false);
				this.enterInsert();
				return;
			case "s":
				this.deleteRange(b, b.cursor, Math.min(b.cursor + n, lineEnd(b, b.cursor)), false);
				this.enterInsert();
				return;
			case "S":
				this.changeLines(b, n);
				return;
			case "p":
				this.paste(b, true, n);
				return;
			case "P":
				this.paste(b, false, n);
				return;
			case "u":
				this.undoGroup(n);
				this.clampCursor();
				return;
			default:
				return; // unmapped keys do nothing in NORMAL mode
		}
	}

	/** After a deletion at end of line, keep the cursor on a character like vim does. */
	private clampCursor(): void {
		const b = this.snapshot();
		const end = lineEnd(b, b.cursor);
		if (b.cursor >= end && b.cursor > lineStart(b, b.cursor)) this.send(LEFT);
	}

	private replaceChars(ch: string, n: number): void {
		const b = this.snapshot();
		if (b.cursor + n > lineEnd(b, b.cursor)) return; // vim refuses when there are too few chars
		this.send(DELETE, n);
		for (let i = 0; i < n; i++) super.handleInput(ch);
		this.send(LEFT);
	}

	// ---- motions and operators -----------------------------------------

	/** Resolve a motion to a target offset. `exclusive` tells operators whether the target is included. */
	private resolveMotion(b: Buf, key: string, n: number, hasOp: boolean): { target: number; inclusive: boolean } | undefined {
		let t = b.cursor;
		switch (key) {
			case "h":
				return { target: Math.max(t - n, lineStart(b, t)), inclusive: false };
			case "l": {
				const limit = hasOp ? lineEnd(b, t) : lastCell(b, t);
				return { target: Math.min(t + n, limit), inclusive: false };
			}
			case "w": {
				for (let i = 0; i < n; i++) t = wordForward(b, t);
				if (hasOp) {
					// `dw` stops at end of line instead of eating the newline.
					const end = lineEnd(b, b.cursor);
					if (t > end) t = end;
				} else if (t >= b.chars.length) {
					t = Math.max(0, b.chars.length - 1);
				}
				return { target: t, inclusive: false };
			}
			case "b":
				for (let i = 0; i < n; i++) t = wordBackward(b, t);
				return { target: t, inclusive: false };
			case "e":
				for (let i = 0; i < n; i++) t = wordEnd(b, t);
				return { target: t, inclusive: true };
			case "0":
				return { target: lineStart(b, t), inclusive: false };
			case "^":
				return { target: firstNonBlank(b, t), inclusive: false };
			case "$": {
				for (let i = 1; i < n; i++) {
					const end = lineEnd(b, t);
					if (end >= b.chars.length) break;
					t = end + 1;
				}
				return { target: hasOp ? lineEnd(b, t) : lastCell(b, t), inclusive: false };
			}
			case "gg":
				return { target: 0, inclusive: false };
			case "G":
				return { target: lineStart(b, b.chars.length), inclusive: false };
			default:
				return undefined;
		}
	}

	private applyMotion(key: string): void {
		const op = this.operator;
		const hadCount = this.count !== "";
		const n = this.takeCount();
		this.operator = undefined;
		const b = this.snapshot();

		if (key === "j" || key === "k") {
			if (op) return; // linewise j/k operators are not supported
			this.send(key === "j" ? DOWN : UP, n);
			return;
		}

		if (key === "G" && hadCount) {
			// {n}G goes to line n.
			let t = 0;
			for (let line = 1; line < n; line++) {
				const end = lineEnd(b, t);
				if (end >= b.chars.length) break;
				t = end + 1;
			}
			this.runMotion(b, op, t, false, key);
			return;
		}

		const m = this.resolveMotion(b, key, n, op !== undefined);
		if (!m) return;
		this.runMotion(b, op, m.target, m.inclusive, key);
	}

	private runMotion(b: Buf, op: Operator | undefined, target: number, inclusive: boolean, key: string): void {
		if (!op) {
			this.moveTo(b, target);
			return;
		}

		let start = Math.min(b.cursor, target);
		let end = Math.max(b.cursor, target);
		if (inclusive) end = Math.min(end + 1, b.chars.length);

		// `cw` on a word behaves like `ce`: it does not swallow trailing whitespace.
		if (op === "c" && key === "w" && charClass(b.chars[b.cursor]) !== 0) {
			end = Math.min(wordEnd(b, b.cursor) + 1, lineEnd(b, b.cursor));
			start = b.cursor;
		}

		if (op === "y") {
			this.yankRange(b, start, end, false);
			this.moveTo(b, start);
			return;
		}
		this.deleteRange(b, start, end, false);
		if (op === "c") this.enterInsert();
		else this.clampCursor();
	}

	private linewiseOperator(op: Operator): void {
		const n = this.takeCount();
		this.operator = undefined;
		const b = this.snapshot();
		if (op === "c") {
			this.changeLines(b, n);
			return;
		}
		const first = lineStart(b, b.cursor);
		let last = lineEnd(b, b.cursor);
		for (let i = 1; i < n && last < b.chars.length; i++) last = lineEnd(b, last + 1);

		if (op === "y") {
			this.yankRange(b, first, last, true);
			return;
		}

		this.register = { text: b.chars.slice(first, last).join(""), linewise: true };
		if (last < b.chars.length) {
			// Take the trailing newline along; the cursor lands on the next line's start.
			this.moveTo(b, first);
			this.send(DELETE, last + 1 - first);
		} else if (first > 0) {
			// Last line: take the newline before it instead.
			this.moveTo(b, first - 1);
			this.send(DELETE, last - first + 1);
			this.send(LINE_START);
		} else {
			this.moveTo(b, first);
			this.send(DELETE, last - first);
		}
		this.clampCursor();
	}

	/** `cc` / `S`: clear the text of n lines but keep one empty line to type in. */
	private changeLines(b: Buf, n: number): void {
		const first = lineStart(b, b.cursor);
		let last = lineEnd(b, b.cursor);
		for (let i = 1; i < n && last < b.chars.length; i++) last = lineEnd(b, last + 1);
		this.register = { text: b.chars.slice(first, last).join(""), linewise: true };
		this.moveTo(b, first);
		this.send(DELETE, last - first);
		this.enterInsert();
	}

	private paste(b: Buf, after: boolean, n: number): void {
		const { text, linewise } = this.register;
		if (!text && !linewise) return;
		const chunk = Array(n).fill(text).join(linewise ? "\n" : "");
		if (linewise) {
			if (after) {
				this.send(LINE_END);
				this.insertTextAtCursor(`\n${chunk}`);
				// Land on the first character of the inserted block.
				this.moveBy(-graphemes(chunk).length);
			} else {
				this.send(LINE_START);
				this.insertTextAtCursor(`${chunk}\n`);
				this.moveBy(-(graphemes(chunk).length + 1));
			}
			return;
		}
		if (after && b.cursor < lineEnd(b, b.cursor)) this.send(RIGHT);
		this.insertTextAtCursor(chunk);
		this.send(LEFT); // rest on the last pasted character
	}

	// ---- rendering ------------------------------------------------------

	render(width: number): string[] {
		const lines = super.render(width);
		if (lines.length === 0) return lines;

		const pending = `${this.count}${this.operator ?? ""}${this.pendingG ? "g" : ""}${this.pendingReplace ? "r" : ""}`;
		let name = this.mode === "normal" ? "NORMAL" : "INSERT";
		if (this.isVisual()) {
			const b = this.snapshot();
			const sel = this.selection(b);
			const size = sel.linewise ? b.chars.slice(sel.start, sel.end).filter((c) => c === "\n").length + 1 : sel.end - sel.start;
			name = `${this.mode === "visual" ? "VISUAL" : "V-LINE"} ${size}${sel.linewise ? "L" : ""}`;
		}
		const label = ` ${name}${pending ? ` ${pending}` : ""} `;
		const last = lines.length - 1;
		if (visibleWidth(lines[last]!) >= label.length) {
			lines[last] = truncateToWidth(lines[last]!, width - label.length, "") + label;
		}
		return lines;
	}
}

export default function (pi: ExtensionAPI) {
	let enabled = true;

	const install = (ctx: { ui: { setEditorComponent: (f: any) => void } }) => {
		ctx.ui.setEditorComponent(enabled ? (tui: any, theme: any, kb: any) => new VimEditor(tui, theme, kb) : undefined);
	};

	pi.on("session_start", (_event, ctx) => install(ctx));

	pi.registerCommand("vim", {
		description: "Toggle vim mode in the prompt editor",
		handler: async (_args, ctx) => {
			enabled = !enabled;
			install(ctx);
			ctx.ui.notify(`Vim mode ${enabled ? "on" : "off"}`, "info");
		},
	});
}
