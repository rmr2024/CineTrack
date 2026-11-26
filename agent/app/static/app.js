"use strict";
const $ = (sel) => document.querySelector(sel);
const chat = $("#chat"), form = $("#composer"), input = $("#input"), send = $("#send");
let conversationId = null;
try { conversationId = Number(sessionStorage.getItem("ct_conv")) || null; } catch (_) { /* storage blocked */ }

function localDate() {
  const d = new Date();
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
}

function bubble(role, text, extraClass = "") {
  const el = document.createElement("div");
  el.className = `msg ${role} ${extraClass}`.trim();
  const p = document.createElement("p");
  p.textContent = text;
  el.appendChild(p);
  chat.appendChild(el);
  el.scrollIntoView({ behavior: "smooth", block: "end" });
  return el;
}

function card(rec) {
  const node = $("#cardTpl").content.firstElementChild.cloneNode(true);
  const img = node.querySelector(".poster");
  if (rec.poster_url) { img.src = rec.poster_url; img.alt = `${rec.title} poster`; } else { img.remove(); }
  node.querySelector(".title").textContent = rec.title;
  node.querySelector(".meta").textContent =
    [rec.year, (rec.genres || []).slice(0, 3).join(", ")].filter(Boolean).join(" · ");
  node.querySelector(".reason").textContent = rec.reason;
  node.querySelector(".conf span").style.width = `${Math.round(rec.confidence * 100)}%`;
  node.querySelector(".conf").title = `Confidence ${Math.round(rec.confidence * 100)}%`;
  const up = node.querySelector(".up"), down = node.querySelector(".down");
  const vote = async (value) => {
    up.classList.toggle("on", value === 1);
    down.classList.toggle("on", value === -1);
    await fetch("/api/feedback", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ rec_id: rec.rec_id, value }),
    });
  };
  up.addEventListener("click", () => vote(1));
  down.addEventListener("click", () => vote(-1));
  return node;
}

async function sendMessage(text) {
  bubble("user", text);
  const pending = bubble("bot", "Thinking", "typing");
  send.disabled = true;
  try {
    const res = await fetch("/api/chat", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ message: text, conversation_id: conversationId, client_date: localDate() }),
    });
    const data = await res.json();
    pending.remove();
    if (!res.ok) { bubble("bot", data.detail || "Something went wrong.", "error"); return; }
    conversationId = data.conversation_id;
    try { sessionStorage.setItem("ct_conv", String(conversationId)); } catch (_) { /* ignore */ }
    const el = bubble("bot", data.reply);
    if (data.recommendations.length) {
      const grid = document.createElement("div");
      grid.className = "cards";
      data.recommendations.forEach((r) => grid.appendChild(card(r)));
      el.appendChild(grid);
    }
    if (data.tools_used.length) {
      const t = document.createElement("div");
      t.className = "tools";
      t.textContent = `tools: ${data.tools_used.join(", ")} · ${(data.latency_ms / 1000).toFixed(1)}s`;
      el.appendChild(t);
    }
    el.scrollIntoView({ behavior: "smooth", block: "end" });
  } catch (err) {
    pending.remove();
    bubble("bot", "Network error, please try again.", "error");
  } finally {
    send.disabled = false;
    input.focus();
  }
}

form.addEventListener("submit", (e) => {
  e.preventDefault();
  const text = input.value.trim();
  if (!text) return;
  input.value = "";
  sendMessage(text);
});
document.querySelectorAll(".chip").forEach((c) => c.addEventListener("click", () => sendMessage(c.textContent)));

$("#newChat").addEventListener("click", () => {
  conversationId = null;
  try { sessionStorage.removeItem("ct_conv"); } catch (_) { /* ignore */ }
  chat.querySelectorAll(".msg:not(.intro)").forEach((m) => m.remove());
});

$("#menuBtn").addEventListener("click", async () => {
  const panel = $("#panel"), open = panel.hidden;
  panel.hidden = !open;
  $("#menuBtn").setAttribute("aria-expanded", String(open));
  if (open) {
    const me = await (await fetch("/api/me")).json();
    const prefs = Object.entries(me.preferences).map(([k, v]) => `${k}: ${v.join(", ")}`).join("; ");
    $("#memorySummary").textContent = `Stored about you: ${me.messages} messages, ${me.watch_history.length} logged films`
      + (prefs ? `, preferences (${prefs}).` : ".");
  }
});

$("#deleteData").addEventListener("click", async () => {
  if (!confirm("Delete all your messages, watch history, preferences and feedback? This cannot be undone.")) return;
  const res = await fetch("/api/me", { method: "DELETE" });
  if (res.ok) {
    try { sessionStorage.clear(); } catch (_) { /* ignore */ }
    location.reload();
  }
});
