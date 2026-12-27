// scripts/post_edit_check.mjs
import { execSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";

const isHookMode = process.argv.includes("--hook");

// No modo hook, ignora instantaneamente edições em arquivos que não sejam .luau
if (isHookMode && !process.stdin.isTTY) {
    try {
        const raw = readFileSync(0, "utf8").trim();
        if (raw.length > 0) {
            const payload = JSON.parse(raw);
            const editedPath = String(payload?.toolCall?.args?.Path || "");
            if (editedPath && !editedPath.endsWith(".luau")) {
                console.log("{}");
                process.exit(0);
            }
        }
    } catch {
        // Segue com a checagem padrão se o payload não for legível
    }
}

function run(cmd) {
    try {
        const out = execSync(cmd, { encoding: "utf8", stdio: ["pipe", "pipe", "pipe"] });
        return { ok: true, out: out.trim() };
    } catch (err) {
        const stdout = err.stdout ? String(err.stdout) : "";
        const stderr = err.stderr ? String(err.stderr) : "";
        return { ok: false, out: (stdout + "\n" + stderr).trim() };
    }
}

const checks = [];

if (existsSync("default.project.json")) {
    checks.push({ name: "rojo-sourcemap", ...run("rojo sourcemap default.project.json --output sourcemap.json") });
}

checks.push({ name: "selene", ...run("selene src") });
checks.push({ name: "stylua", ...run("stylua --check src") });

if (existsSync("globalTypes.d.luau") && existsSync("sourcemap.json")) {
    checks.push({
        name: "luau-lsp",
        ...run("luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src"),
    });
}

const failed = checks.filter((c) => !c.ok);
if (failed.length === 0) {
    console.log(isHookMode ? "{}" : JSON.stringify({ ok: true, summary: "All Luau static checks passed." }));
    process.exit(0);
}

const compactReport = failed
    .map((f) => `[${f.name}]\n${f.out.split("\n").slice(0, 25).join("\n")}`)
    .join("\n\n");

console.error(compactReport);
process.exit(1);
