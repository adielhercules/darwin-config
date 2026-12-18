import { spawn } from "node:child_process";
import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const VOICE = "Paulina";
const MSG_DONE = "El agente ha terminado!";
const MSG_ATTENTION = "El agente se ha pausado, necesita tu atencion!";

function say(message: string): void {
	try {
		const child = spawn("say", ["-v", VOICE, message], { stdio: "ignore", detached: true });
		child.on("error", () => {});
		child.unref();
	} catch {
		// `say` is macOS-only; never let a notification failure affect the session.
	}
}

function textOf(message: unknown): string {
	if (typeof message !== "object" || message === null || !("content" in message)) return "";
	const content = message.content;
	if (typeof content === "string") return content;
	if (!Array.isArray(content)) return "";
	const parts: string[] = [];
	for (const block of content) {
		if (
			typeof block === "object" &&
			block !== null &&
			"type" in block &&
			block.type === "text" &&
			"text" in block &&
			typeof block.text === "string"
		) {
			parts.push(block.text);
		}
	}
	return parts.join("\n");
}

const OPEN_QUESTIONS_HEADING = /^#{1,6}\s*.*\b(open questions?|unresolved questions?|preguntas (abiertas|pendientes))\b/im;

/** True when the final assistant message hands the turn back with unanswered questions. */
function endsWithQuestion(text: string): boolean {
	if (OPEN_QUESTIONS_HEADING.test(text)) return true;
	// Question mark within the closing lines: a trailing "Respóndeme con la letra." still counts.
	const tail = text
		.split("\n")
		.filter(l => l.trim())
		.slice(-3);
	return tail.some(l => l.includes("?"));
}

export default function voiceNotify(pi: ExtensionAPI) {
	pi.setLabel("Voice notify");

	// Everything finished: main session fully idle (background jobs included).
	// omp does not emit session_stop when the user interrupts.
	pi.on("session_stop", event => {
		const message = "last_assistant_message" in event ? event.last_assistant_message : undefined;
		say(endsWithQuestion(textOf(message)) ? MSG_ATTENTION : MSG_DONE);
	});

	// Permission prompt waiting for the user.
	pi.on("tool_approval_requested", (_event, ctx) => {
		if (ctx.agent.kind === "sub") return;
		say(MSG_ATTENTION);
	});

	// Agent asks the user a question.
	pi.on("tool_execution_start", (event, ctx) => {
		if (ctx.agent.kind === "sub") return;
		if (event.toolName === "ask") say(MSG_ATTENTION);
	});

	// Plan review awaiting a decision.
	pi.on("plan_review_requested", () => {
		say(MSG_ATTENTION);
	});
}
