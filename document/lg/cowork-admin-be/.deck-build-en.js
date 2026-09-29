const pptxgen = require("pptxgenjs");

const OUT = process.argv[2] || "C:/Users/R40369/Desktop/work/cowork-admin-be/From-Chatbot-to-AI-Agent-EN.pptx";

const BG   = "0E1117";
const BG2  = "161C26";
const BG3  = "1E2632";
const LINE = "2B3543";
const MINT = "00C389";
const CORAL= "FF6B4A";
const TXT  = "F2F4F7";
const MUT  = "94A1B2";
const DIM  = "6B7887";

const HEAD = "Arial";
const BODY = "Calibri";
const MONO = "Courier New";

const W = 13.33;
const ML = 0.65, CW = 12.03;

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE";
pres.author = "AI Seminar";
pres.title = "From Chatbot to AI Agent";

let BEAT = 0;
function newSlide() {
  const s = pres.addSlide();
  s.background = { color: BG };
  BEAT = 0;
  ["addText", "addShape", "addImage"].forEach((m) => {
    const orig = s[m].bind(s);
    s[m] = (...args) => {
      const o = args[args.length - 1];
      if (o && typeof o === "object" && !Array.isArray(o)) o.objectName = "b" + BEAT;
      return orig(...args);
    };
  });
  return s;
}

function shadow() {
  return { type: "outer", color: "000000", blur: 14, offset: 2, angle: 90, opacity: 0.45 };
}

function card(s, x, y, w, h, o = {}) {
  BEAT++;
  s.addShape(pres.ShapeType.roundRect, {
    x, y, w, h, rectRadius: 0.08,
    fill: { color: o.fill || BG2 },
    line: { color: o.line || LINE, width: 1 },
    shadow: shadow(),
  });
}

function flat(s, x, y, w, h, o = {}) {
  BEAT++;
  s.addShape(pres.ShapeType.roundRect, {
    x, y, w, h, rectRadius: 0.06,
    fill: { color: o.fill || BG3 },
    line: { color: o.line || BG3, width: 1 },
  });
}

function dot(s, x, y, d, label, fill = MINT, fg = BG) {
  s.addShape(pres.ShapeType.ellipse, { x, y, w: d, h: d, fill: { color: fill } });
  s.addText(label, {
    x, y, w: d, h: d, align: "center", valign: "middle",
    fontSize: d > 0.45 ? 13 : 11, bold: true, color: fg, fontFace: HEAD,
    isTextBox: true, margin: 0,
  });
}

function txt(s, content, o) {
  s.addText(content, Object.assign({ isTextBox: true, margin: 0, fontFace: BODY, color: TXT }, o));
}

function chrome(s, kicker, title, n) {
  txt(s, kicker, { x: ML, y: 0.42, w: CW, h: 0.26, fontSize: 11, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, title, { x: ML, y: 0.7, w: CW, h: 0.78, fontSize: 32, bold: true, color: TXT, fontFace: HEAD, charSpacing: -0.5 });
  txt(s, "From Chatbot to AI Agent", { x: ML, y: 6.98, w: 5, h: 0.28, fontSize: 9, color: DIM, fontFace: BODY });
  txt(s, String(n), { x: W - ML - 1, y: 6.98, w: 1, h: 0.28, fontSize: 9, color: DIM, align: "right", fontFace: BODY });
}

function arrowDown(s, x, y, w = 0.26, h = 0.3, color = DIM) {
  s.addShape(pres.ShapeType.downArrow, { x, y, w, h, fill: { color } });
}

/* ---------------------------------------------------------------- 1 */
{
  const s = newSlide();
  s.addShape(pres.ShapeType.ellipse, { x: -3.2, y: 4.6, w: 6.4, h: 6.4, fill: { color: MINT, transparency: 92 }, line: { type: "none" } });
  s.addShape(pres.ShapeType.ellipse, { x: 10.4, y: -3.0, w: 5.6, h: 5.6, fill: { color: CORAL, transparency: 94 }, line: { type: "none" } });

  txt(s, "SEMINAR  ·  ~30 MIN  ·  SEPTEMBER 2026", { x: 0.9, y: 1.45, w: 7, h: 0.3, fontSize: 11, bold: true, color: MINT, fontFace: HEAD, charSpacing: 3 });
  txt(s, "FROM CHATBOT\nTO AI AGENT", { x: 0.9, y: 1.9, w: 7.2, h: 2.1, fontSize: 52, bold: true, color: TXT, fontFace: HEAD, charSpacing: -1.5, lineSpacingMultiple: 0.95 });
  txt(s, "Building an AI Agent from scratch — what does it actually take?", { x: 0.9, y: 4.15, w: 7.2, h: 0.45, fontSize: 17, color: MUT });
  txt(s, "No code. No machine learning. Just one story:\na chatbot growing into something that gets work done.", { x: 0.9, y: 4.75, w: 7.2, h: 0.9, fontSize: 13, color: DIM, lineSpacingMultiple: 1.3 });

  card(s, 8.6, 1.95, 3.9, 1.55);
  txt(s, "CHATBOT", { x: 8.95, y: 2.2, w: 3.2, h: 0.28, fontSize: 11, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2 });
  txt(s, "Answers questions", { x: 8.95, y: 2.55, w: 3.2, h: 0.5, fontSize: 21, bold: true, color: TXT, fontFace: HEAD });

  arrowDown(s, 10.42, 3.68, 0.26, 0.42, MINT);

  card(s, 8.6, 4.28, 3.9, 1.55, { line: MINT });
  txt(s, "AI AGENT", { x: 8.95, y: 4.53, w: 3.2, h: 0.28, fontSize: 11, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2 });
  txt(s, "Completes a goal", { x: 8.95, y: 4.88, w: 3.3, h: 0.5, fontSize: 21, bold: true, color: TXT, fontFace: HEAD });

  s.addNotes("Open light. Ask the room: who has heard the phrase 'AI Agent' in the last three months? Nearly every hand goes up.\nSet expectations: no 'what is AI', no machine learning. One straight line from chatbot to agent.");
}

/* ---------------------------------------------------------------- 2 */
{
  const s = newSlide();
  chrome(s, "PART 1 · THE PROBLEM", "A perfectly ordinary request", 2);

  const LX = ML, LW = 6.45;
  flat(s, LX, 1.68, LW, 0.78);
  txt(s, "“Analyse today's test results. Which bugs are critical?”", { x: LX + 0.28, y: 1.68, w: LW - 0.56, h: 0.78, fontSize: 14, color: TXT, valign: "middle" });

  card(s, LX + 0.5, 2.58, LW - 0.5, 0.82, { line: MINT });
  txt(s, "“Three critical bugs.”", { x: LX + 0.78, y: 2.7, w: LW - 1.1, h: 0.32, fontSize: 14, bold: true, color: TXT, valign: "middle" });
  txt(s, "Can answer that", { x: LX + 0.78, y: 3.02, w: LW - 1.1, h: 0.28, fontSize: 11, color: MINT, valign: "middle" });

  flat(s, LX, 3.55, LW, 0.95);
  txt(s, "“Okay. Create Jira tickets for those three, assign the right\npeople, then post a summary to Slack.”", { x: LX + 0.28, y: 3.55, w: LW - 0.56, h: 0.95, fontSize: 14, color: TXT, valign: "middle", lineSpacingMultiple: 1.25 });

  card(s, LX + 0.5, 4.62, LW - 0.5, 0.82, { line: CORAL });
  txt(s, "… silence.", { x: LX + 0.78, y: 4.74, w: LW - 1.1, h: 0.32, fontSize: 14, bold: true, color: TXT, valign: "middle" });
  txt(s, "Can't do that", { x: LX + 0.78, y: 5.06, w: LW - 1.1, h: 0.28, fontSize: 11, color: CORAL, valign: "middle" });

  const RX = 7.4, RW = 5.28;
  card(s, RX, 1.68, RW, 3.76);
  txt(s, "It knows what to do.\nIt just can't do it.", { x: RX + 0.4, y: 2.0, w: RW - 0.8, h: 0.95, fontSize: 21, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.1 });
  txt(s, [
    { text: "No access to Jira", options: { bullet: true, breakLine: true } },
    { text: "No access to Slack", options: { bullet: true, breakLine: true } },
    { text: "No idea who owns this bug", options: { bullet: true, breakLine: true } },
    { text: "No idea which step comes first", options: { bullet: true } },
  ], { x: RX + 0.4, y: 3.15, w: RW - 0.8, h: 2.0, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  txt(s, "This is exactly where an AI Agent starts.", { x: ML, y: 5.75, w: CW, h: 0.5, fontSize: 20, bold: true, color: MINT, fontFace: HEAD });

  s.addNotes("Tell it like a real story, don't read the slide. First request lands fine. Second one stalls.\nThe point: it isn't short on intelligence. It's short on access, on tools, on sequence.\nHold about three seconds of silence after 'silence' before moving on.");
}

/* ---------------------------------------------------------------- 3 */
{
  const s = newSlide();
  chrome(s, "PART 1 · THE PROBLEM", "Chatbots answer. Agents finish.", 3);

  const CWd = 5.85;
  card(s, ML, 1.62, CWd, 3.95);
  txt(s, "CHATBOT", { x: ML + 0.38, y: 1.9, w: CWd - 0.76, h: 0.3, fontSize: 12, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "You ask", { x: ML + 0.38, y: 2.32, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“How do I create a Jira ticket?”", { x: ML + 0.38, y: 2.58, w: CWd - 0.76, h: 0.35, fontSize: 15, color: TXT });
  txt(s, "It replies", { x: ML + 0.38, y: 3.12, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Go to Jira, click Create, fill in the summary,\npick a project, then hit Submit…”", { x: ML + 0.38, y: 3.38, w: CWd - 0.76, h: 0.8, fontSize: 15, color: TXT, lineSpacingMultiple: 1.25 });
  txt(s, "→  It walks you through it. The work is still yours.", { x: ML + 0.38, y: 4.92, w: CWd - 0.76, h: 0.4, fontSize: 14, bold: true, color: CORAL });

  const RX = 6.83;
  card(s, RX, 1.62, CWd, 3.95, { line: MINT });
  txt(s, "AI AGENT", { x: RX + 0.38, y: 1.9, w: CWd - 0.76, h: 0.3, fontSize: 12, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "You say", { x: RX + 0.38, y: 2.32, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Create a Jira ticket for this bug.”", { x: RX + 0.38, y: 2.58, w: CWd - 0.76, h: 0.35, fontSize: 15, color: TXT });
  txt(s, "It just runs", { x: RX + 0.38, y: 3.12, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, [
    { text: "Read the bug  ·  Write the title  ·  Draft the description", options: { breakLine: true } },
    { text: "Set the priority  ·  Pick the assignee", options: { breakLine: true } },
    { text: "Call Jira  ·  Create the ticket  ·  Verify the result", options: {} },
  ], { x: RX + 0.38, y: 3.38, w: CWd - 0.76, h: 1.3, fontSize: 14, color: TXT, lineSpacingMultiple: 1.45 });
  txt(s, "→  It does the work. You get the result.", { x: RX + 0.38, y: 4.92, w: CWd - 0.76, h: 0.4, fontSize: 14, bold: true, color: MINT });

  flat(s, ML, 5.85, 5.85, 0.6, { fill: BG2 });
  txt(s, "CHATBOT  →  ANSWER", { x: ML, y: 5.85, w: 5.85, h: 0.6, fontSize: 14, bold: true, color: CORAL, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });
  flat(s, 6.83, 5.85, 5.85, 0.6, { fill: BG2 });
  txt(s, "AGENT  →  ACTION", { x: 6.83, y: 5.85, w: 5.85, h: 0.6, fontSize: 14, bold: true, color: MINT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });

  s.addNotes("This is the definition slide. Say the two lines at the bottom slowly, then stop.\nOne line worth using: a chatbot makes you busier, an agent makes you freer.");
}

/* ---------------------------------------------------------------- 4 */
{
  const s = newSlide();
  chrome(s, "PART 2 · ANATOMY", "What turns an LLM into an Agent?", 4);

  txt(s, "Not a smarter model — four things bolted around it.", { x: ML, y: 1.52, w: CW, h: 0.32, fontSize: 15, color: MUT });

  card(s, ML, 1.98, CW, 0.82, { fill: BG3 });
  txt(s, [
    { text: "AI AGENT  =  ", options: { color: MUT } },
    { text: "LLM", options: { color: MINT, bold: true } },
    { text: "  +  ", options: { color: DIM } },
    { text: "GOAL", options: { color: MINT, bold: true } },
    { text: "  +  ", options: { color: DIM } },
    { text: "TOOLS", options: { color: MINT, bold: true } },
    { text: "  +  ", options: { color: DIM } },
    { text: "CONTEXT / MEMORY", options: { color: MINT, bold: true } },
    { text: "  +  ", options: { color: DIM } },
    { text: "AGENT LOOP", options: { color: MINT, bold: true } },
  ], { x: ML, y: 1.98, w: CW, h: 0.82, fontSize: 17, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 0.5 });

  const items = [
    ["01", "LLM", "The brain. Understands, reasons, picks the next step."],
    ["02", "GOAL", "A job to finish — not a question to answer."],
    ["03", "TOOLS", "Hands and instruments. What lets it touch real systems."],
    ["04", "CONTEXT\n& MEMORY", "Recall. Where it is now, what to remember next time."],
    ["05", "AGENT LOOP", "How the other four work together, until the job is done."],
  ];
  const cw = (CW - 4 * 0.28) / 5;
  items.forEach((it, i) => {
    const x = ML + i * (cw + 0.28);
    card(s, x, 3.18, cw, 2.6);
    dot(s, x + 0.32, 3.48, 0.44, it[0]);
    txt(s, it[1], { x: x + 0.32, y: 4.08, w: cw - 0.64, h: 0.7, fontSize: 16, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.05 });
    txt(s, it[2], { x: x + 0.32, y: 4.82, w: cw - 0.64, h: 0.85, fontSize: 12, color: MUT, lineSpacingMultiple: 1.3 });
  });

  txt(s, "The next four slides take them one at a time.", { x: ML, y: 6.05, w: CW, h: 0.4, fontSize: 14, color: DIM });

  s.addNotes("This is the map slide. People need the whole shape before the details, otherwise they get lost around slide 7.\nSay it out loud: don't try to memorise this now, each box gets its own slide.");
}

/* ---------------------------------------------------------------- 5 */
{
  const s = newSlide();
  chrome(s, "COMPONENT 01", "LLM — the brain", 5);

  const LW = 6.1;
  card(s, ML, 1.62, LW, 4.5);
  txt(s, "The LLM does the thinking", { x: ML + 0.4, y: 1.95, w: LW - 0.8, h: 0.4, fontSize: 19, bold: true, color: TXT, fontFace: HEAD });
  txt(s, [
    { text: "Understands what the user asked for", options: { bullet: true, breakLine: true } },
    { text: "Reads and holds the current context", options: { bullet: true, breakLine: true } },
    { text: "Reasons about what has to happen first", options: { bullet: true, breakLine: true } },
    { text: "Decides the next step", options: { bullet: true, breakLine: true } },
    { text: "Writes the final answer", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.55, w: LW - 0.8, h: 2.4, fontSize: 15, color: MUT, paraSpaceAfter: 12 });
  txt(s, "GPT  ·  Claude  ·  Gemini", { x: ML + 0.4, y: 5.5, w: LW - 0.8, h: 0.3, fontSize: 12, color: DIM, fontFace: MONO });

  const RX = 7.08, RW = 5.6;
  card(s, RX, 1.62, RW, 1.75, { line: MINT });
  txt(s, "But a brain\nhas no hands.", { x: RX + 0.4, y: 1.62, w: RW - 0.8, h: 1.75, fontSize: 25, bold: true, color: MINT, fontFace: HEAD, valign: "middle", lineSpacingMultiple: 1.1 });

  card(s, RX, 3.62, RW, 2.5);
  txt(s, "You ask", { x: RX + 0.4, y: 3.92, w: RW - 0.8, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Check Jira — has this bug been reported?”", { x: RX + 0.4, y: 4.18, w: RW - 0.8, h: 0.6, fontSize: 15, color: TXT, lineSpacingMultiple: 1.2 });
  txt(s, "The LLM can't open Jira. All it produces is text.\nTo go any further, it needs a tool.", { x: RX + 0.4, y: 4.9, w: RW - 0.8, h: 0.9, fontSize: 14, color: MUT, lineSpacingMultiple: 1.35 });

  txt(s, "LLM is the brain — but the brain alone is not enough.", { x: ML, y: 6.3, w: CW, h: 0.4, fontSize: 14, color: DIM, italic: true });

  s.addNotes("This is the most common misunderstanding: people assume a stronger model solves it.\nEveryday analogy: a brilliant person locked in a bare room with no phone and no computer. Brilliance doesn't get anything done.");
}

/* ---------------------------------------------------------------- 6 */
{
  const s = newSlide();
  chrome(s, "COMPONENT 02", "Tools — the hands", 6);

  const tools = ["get_test_result()", "search_jira()", "create_jira_ticket()", "update_jira_ticket()", "send_slack_message()", "query_database()"];
  const tw = (CW - 2 * 0.24) / 3;
  tools.forEach((t, i) => {
    const x = ML + (i % 3) * (tw + 0.24);
    const y = 1.6 + Math.floor(i / 3) * 0.66;
    flat(s, x, y, tw, 0.52);
    txt(s, t, { x: x + 0.24, y, w: tw - 0.48, h: 0.52, fontSize: 13, color: MINT, fontFace: MONO, valign: "middle" });
  });

  card(s, ML, 3.05, CW, 2.05);
  const steps = [
    ["USER", "“Check today's critical bugs.”", TXT, BODY],
    ["AGENT THINKS", "“I should search Jira first.”", TXT, BODY],
    ["TOOL CALL", "search_jira(\n  priority=\"Critical\",\n  date=\"today\"\n)", MINT, MONO],
    ["JIRA RETURNS", "3 critical bugs\n→ the agent reads them, then picks its next move.", TXT, BODY],
  ];
  const sw = (CW - 0.7 - 3 * 0.42) / 4;
  steps.forEach((st, i) => {
    const x = ML + 0.35 + i * (sw + 0.42);
    txt(s, st[0], { x, y: 3.38, w: sw, h: 0.28, fontSize: 10, bold: true, color: DIM, fontFace: HEAD, charSpacing: 1.5 });
    txt(s, st[1], { x, y: 3.72, w: sw, h: 1.2, valign: "top", fontSize: st[3] === MONO ? 12 : 14, color: st[2], fontFace: st[3], lineSpacingMultiple: 1.3 });
    if (i < 3) {
      s.addShape(pres.ShapeType.rightArrow, { x: x + sw + 0.09, y: 3.95, w: 0.24, h: 0.24, fill: { color: DIM } });
    }
  });

  card(s, ML, 5.42, CW, 0.9, { fill: BG3 });
  txt(s, "An LLM produces text. An Agent touches real systems.", { x: ML + 0.4, y: 5.42, w: CW - 0.8, h: 0.9, fontSize: 19, bold: true, color: TXT, fontFace: HEAD, valign: "middle" });

  s.addNotes("Make this concrete: a tool is nothing mystical. It's a function you already wrote, described to the model — what it does and what arguments it takes.\nThe model never runs the function. It says 'I want to call this with these arguments', your code runs it and hands back the result.");
}

/* ---------------------------------------------------------------- 7 */
{
  const s = newSlide();
  chrome(s, "COMPONENT 03", "The Agent Loop — think, act, look again", 7);

  txt(s, "An Agent doesn't call one tool and stop. It runs in a loop until the job is done.", { x: ML, y: 1.5, w: CW, h: 0.32, fontSize: 15, color: MUT });

  const left = [
    ["1", "Understand the goal", "“Analyse today's test results.”"],
    ["2", "Make a plan", "“I need the test results first.”"],
    ["3", "Act", "get_test_result()"],
    ["4", "Observe", "10 failures → “Which are already reported?”"],
  ];
  const right = [
    ["5", "Act again", "search_jira()"],
    ["6", "Observe", "6 known bugs  ·  4 new ones"],
    ["7", "Act", "create_jira_ticket() for the 4 new bugs"],
  ];
  const cwd = 5.85;
  function row(s, x, y, w, it) {
    card(s, x, y, w, 0.72);
    dot(s, x + 0.26, y + 0.19, 0.34, it[0]);
    txt(s, it[1], { x: x + 0.74, y: y + 0.1, w: w - 1.0, h: 0.28, fontSize: 14, bold: true, color: TXT, fontFace: HEAD });
    txt(s, it[2], { x: x + 0.74, y: y + 0.38, w: w - 1.0, h: 0.28, fontSize: 12, color: MUT, fontFace: it[2].includes("(") ? MONO : BODY });
  }
  left.forEach((it, i) => row(s, ML, 1.95 + i * 0.82, cwd, it));
  right.forEach((it, i) => row(s, 6.83, 1.95 + i * 0.82, cwd, it));

  card(s, 6.83, 4.41, cwd, 0.72, { line: MINT });
  txt(s, "Done? → stop.   Failed? → retry or try another way.", { x: 6.83 + 0.4, y: 4.41, w: cwd - 0.8, h: 0.72, fontSize: 14, bold: true, color: MINT, valign: "middle" });

  card(s, ML, 5.55, CW, 0.95, { fill: BG3 });
  txt(s, "THINK  →  ACT  →  OBSERVE  →  THINK AGAIN  →  DONE", { x: ML, y: 5.55, w: CW, h: 0.95, fontSize: 18, bold: true, color: MINT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });

  s.addNotes("The most important slide of the talk. Go slowly and point at each step.\nThe punchline: this loop is why an agent handles multi-step work, and why it can recover when something fails. A script can't.");
}

/* ---------------------------------------------------------------- 8 */
{
  const s = newSlide();
  chrome(s, "COMPONENT 04", "Context and Memory — where they differ", 8);

  const cwd = 5.85;
  card(s, ML, 1.6, cwd, 2.55);
  txt(s, "CONTEXT", { x: ML + 0.4, y: 1.88, w: cwd - 0.8, h: 0.3, fontSize: 12, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "What it needs for this session", { x: ML + 0.4, y: 2.2, w: cwd - 0.8, h: 0.32, fontSize: 15, bold: true, color: TXT });
  txt(s, [
    { text: "The request the user just sent", options: { bullet: true, breakLine: true } },
    { text: "Earlier messages in this conversation", options: { bullet: true, breakLine: true } },
    { text: "What a tool just returned", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.62, w: cwd - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  card(s, 6.83, 1.6, cwd, 2.55);
  txt(s, "MEMORY", { x: 6.83 + 0.4, y: 1.88, w: cwd - 0.8, h: 0.3, fontSize: 12, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "What it keeps for next time", { x: 6.83 + 0.4, y: 2.2, w: cwd - 0.8, h: 0.32, fontSize: 15, bold: true, color: TXT });
  txt(s, [
    { text: "“This user prefers reports in English.”", options: { bullet: true, breakLine: true } },
    { text: "“This project uses Jira project ABC.”", options: { bullet: true, breakLine: true } },
    { text: "“Always flag critical bugs to the lead.”", options: { bullet: true } },
  ], { x: 6.83 + 0.4, y: 2.62, w: cwd - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  card(s, ML, 4.35, CW, 1.72, { fill: BG3 });
  txt(s, "TASK IN PROGRESS  ·  Analyse 100 test cases", { x: ML + 0.45, y: 4.62, w: CW - 0.9, h: 0.3, fontSize: 11, bold: true, color: DIM, fontFace: HEAD, charSpacing: 1.5 });
  const prog = ["Read the report", "Found 15 failures", "Checked against Jira", "Identified 5 new bugs", "Creating tickets"];
  const pw = (CW - 0.9 - 4 * 0.2) / 5;
  prog.forEach((p, i) => {
    const x = ML + 0.45 + i * (pw + 0.2);
    const done = i < 4;
    BEAT++;
    s.addShape(pres.ShapeType.roundRect, { x, y: 5.05, w: pw, h: 0.72, rectRadius: 0.06, fill: { color: BG2 }, line: { color: done ? MINT : CORAL, width: 1 } });
    txt(s, (done ? "✓  " : "→  ") + p, { x: x + 0.18, y: 5.05, w: pw - 0.36, h: 0.72, fontSize: 12, color: done ? TXT : CORAL, valign: "middle" });
  });

  txt(s, "That's why an Agent doesn't start from zero every single time.", { x: ML, y: 6.25, w: CW, h: 0.4, fontSize: 15, color: MUT });

  s.addNotes("Keep this short, don't get academic: context is short-term memory for this session, memory is long-term memory across sessions.\nThe progress strip at the bottom is the clearest answer to 'where am I in this job'.");
}

/* ---------------------------------------------------------------- 9 */
{
  const s = newSlide();
  chrome(s, "PART 3 · PUTTING IT TOGETHER", "Let's build a QA Agent", 9);

  card(s, ML, 1.5, CW, 0.75, { line: MINT });
  txt(s, [
    { text: "GOAL     ", options: { color: MINT, bold: true, fontFace: HEAD, charSpacing: 2 } },
    { text: "Analyse today's test results and handle every critical bug.", options: { color: TXT } },
  ], { x: ML + 0.4, y: 1.5, w: CW - 0.8, h: 0.75, fontSize: 15, valign: "middle" });

  const cwd = (CW - 2 * 0.3) / 3;
  const blocks = [
    ["01", "LLM", ["To understand the request,", "reason about it and decide", "the next step."], BODY, TXT],
    ["02", "TOOLS", ["get_test_result()", "search_jira()", "create_jira_ticket()", "update_jira_ticket()", "send_slack_message()"], MONO, MINT],
    ["03", "RULES", ["Known bug  →  update ticket", "New bug    →  create ticket", "Critical   →  notify the team"], MONO, TXT],
  ];
  blocks.forEach((b, i) => {
    const x = ML + i * (cwd + 0.3);
    card(s, x, 2.45, cwd, 2.1);
    dot(s, x + 0.32, 2.72, 0.4, b[0]);
    txt(s, b[1], { x: x + 0.85, y: 2.75, w: cwd - 1.2, h: 0.34, fontSize: 16, bold: true, color: TXT, fontFace: HEAD, valign: "middle" });
    txt(s, b[2].map((t, j) => ({ text: t, options: { breakLine: j < b[2].length - 1 } })), {
      x: x + 0.32, y: 3.3, w: cwd - 0.64, h: 1.05, fontSize: b[3] === MONO ? 11.5 : 13, color: b[4], fontFace: b[3], lineSpacingMultiple: 1.3,
    });
  });

  card(s, ML, 4.75, CW, 1.45, { fill: BG3 });
  txt(s, "04     THE AGENT LOOP DECIDES", { x: ML + 0.4, y: 4.95, w: CW - 0.8, h: 0.32, fontSize: 13, bold: true, color: MINT, fontFace: HEAD, charSpacing: 1.5 });
  txt(s, "Pull test results  →  check against Jira  →  update known bugs, create new ones  →  notify on critical  →  verify  →  done.", { x: ML + 0.4, y: 5.35, w: CW - 0.8, h: 0.6, fontSize: 15, color: TXT, lineSpacingMultiple: 1.25 });

  txt(s, "That's a working Agent. Nothing exotic required.", { x: ML, y: 6.35, w: CW, h: 0.4, fontSize: 15, bold: true, color: MINT });

  s.addNotes("This is where every piece clicks into place. Point back at slide 4 (the formula) while you talk.\nIf someone asks where the rules live — in the system prompt, or in the code around the model. Don't go deeper than that.");
}

/* ---------------------------------------------------------------- 10 */
{
  const s = newSlide();
  chrome(s, "PART 3 · SCALING UP", "Ten tools is fine. What about a hundred?", 10);

  const LW = 5.6;
  card(s, ML, 1.58, LW, 2.25);
  txt(s, "Every tool is its own thing", { x: ML + 0.4, y: 1.85, w: LW - 0.8, h: 0.34, fontSize: 17, bold: true, color: TXT, fontFace: HEAD });
  txt(s, [
    { text: "A different API", options: { bullet: true, breakLine: true } },
    { text: "A different way to authenticate", options: { bullet: true, breakLine: true } },
    { text: "A different data format", options: { bullet: true, breakLine: true } },
    { text: "A different way to call it", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.3, w: LW - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 8 });

  card(s, ML, 4.05, LW, 2.0, { line: MINT });
  txt(s, "MCP isn't an Agent.\nIt isn't an LLM either.", { x: ML + 0.4, y: 4.3, w: LW - 0.8, h: 0.75, fontSize: 18, bold: true, color: MINT, fontFace: HEAD, lineSpacingMultiple: 1.15 });
  txt(s, "It's a standardised connection layer between AI applications and the tools and data sources they reach for.", { x: ML + 0.4, y: 5.15, w: LW - 0.8, h: 0.75, fontSize: 13, color: MUT, lineSpacingMultiple: 1.3 });

  const DX = 6.68, DW = 6.0;
  card(s, DX, 1.58, DW, 4.47);
  const cx = DX + DW / 2;
  flat(s, cx - 1.3, 1.95, 2.6, 0.62, { fill: BG3 });
  txt(s, "AI AGENT", { x: cx - 1.3, y: 1.95, w: 2.6, h: 0.62, fontSize: 14, bold: true, color: TXT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });
  arrowDown(s, cx - 0.13, 2.68, 0.26, 0.32);
  s.addShape(pres.ShapeType.roundRect, { x: cx - 1.3, y: 3.12, w: 2.6, h: 0.62, rectRadius: 0.06, fill: { color: MINT } });
  txt(s, "MCP", { x: cx - 1.3, y: 3.12, w: 2.6, h: 0.62, fontSize: 15, bold: true, color: BG, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 2, isTextBox: true, margin: 0 });

  s.addShape(pres.ShapeType.line, { x: cx, y: 3.86, w: 0, h: 0.3, line: { color: LINE, width: 1.5 } });
  s.addShape(pres.ShapeType.line, { x: cx - 1.85, y: 4.16, w: 3.7, h: 0, line: { color: LINE, width: 1.5 } });
  [-1.85, 0, 1.85].forEach((off) => {
    s.addShape(pres.ShapeType.line, { x: cx + off, y: 4.16, w: 0, h: 0.28, line: { color: LINE, width: 1.5 } });
  });
  ["Jira", "GitHub", "Slack"].forEach((n, i) => {
    const x = cx - 1.85 - 0.72 + i * 1.85;
    flat(s, x, 4.44, 1.44, 0.56, { fill: BG3 });
    txt(s, n, { x, y: 4.44, w: 1.44, h: 0.56, fontSize: 13, color: TXT, align: "center", valign: "middle" });
  });
  txt(s, "One standard, instead of a different plug for every system.", { x: DX + 0.4, y: 5.25, w: DW - 0.8, h: 0.5, fontSize: 13, color: MUT, align: "center" });

  txt(s, "The Agent is the employee  ·  the LLM its brain  ·  Tools its instruments  ·  MCP the standard socket they plug into.", { x: ML, y: 6.3, w: CW, h: 0.4, fontSize: 14, color: DIM });

  s.addNotes("Don't oversell MCP. Name the exact problem it addresses: N applications times M tools means N×M integrations to write and maintain.\nIf anyone in the room has done integration work, ask them — you usually get a nod straight away.");
}

/* ---------------------------------------------------------------- 11 */
{
  const s = newSlide();
  chrome(s, "PART 3 · THE WHOLE PICTURE", "The complete picture", 11);

  const cx = 6.4;
  function box(y, w, h, label, o = {}) {
    BEAT++;
    const x = cx - w / 2;
    s.addShape(pres.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.06, fill: { color: o.fill || BG2 }, line: { color: o.line || LINE, width: 1 } });
    txt(s, label, { x, y, w, h, fontSize: o.size || 13, bold: true, color: o.color || TXT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });
  }
  box(1.5, 2.2, 0.46, "USER");
  arrowDown(s, cx - 0.12, 2.04, 0.24, 0.26);
  box(2.38, 2.2, 0.46, "GOAL");
  arrowDown(s, cx - 0.12, 2.92, 0.24, 0.26);
  box(3.26, 3.6, 0.78, "AI AGENT   ·   LLM", { fill: BG3, line: MINT, color: MINT, size: 15 });
  txt(s, "Think  /  Plan", { x: cx + 0.25, y: 4.16, w: 1.6, h: 0.3, fontSize: 11, color: DIM, align: "left" });
  arrowDown(s, cx - 0.12, 4.18, 0.24, 0.26);
  box(4.56, 3.2, 0.5, "MCP  /  TOOLS", { color: MINT });

  s.addShape(pres.ShapeType.line, { x: cx, y: 5.06, w: 0, h: 0.22, line: { color: LINE, width: 1.5 } });
  s.addShape(pres.ShapeType.line, { x: cx - 2.4, y: 5.28, w: 4.8, h: 0, line: { color: LINE, width: 1.5 } });
  [-2.4, 0, 2.4].forEach((off) => s.addShape(pres.ShapeType.line, { x: cx + off, y: 5.28, w: 0, h: 0.2, line: { color: LINE, width: 1.5 } }));
  ["Jira", "Slack", "Database"].forEach((n, i) => {
    const x = cx - 2.4 - 0.78 + i * 2.4;
    flat(s, x, 5.48, 1.56, 0.48, { fill: BG3 });
    txt(s, n, { x, y: 5.48, w: 1.56, h: 0.48, fontSize: 12, color: TXT, align: "center", valign: "middle" });
  });

  s.addShape(pres.ShapeType.line, { x: cx + 3.18, y: 5.72, w: 0.95, h: 0, line: { color: MINT, width: 1.5 } });
  s.addShape(pres.ShapeType.line, { x: cx + 4.13, y: 3.65, w: 0, h: 2.07, line: { color: MINT, width: 1.5 } });
  s.addShape(pres.ShapeType.line, { x: cx + 1.8, y: 3.65, w: 2.33, h: 0, line: { color: MINT, width: 1.5, beginArrowType: "triangle" } });
  txt(s, "RESULT  →  OBSERVE\nNot done? Loop.", { x: cx + 1.9, y: 4.25, w: 2.5, h: 0.8, fontSize: 12, color: MINT, align: "center", lineSpacingMultiple: 1.3 });

  txt(s, "The whole system\nfits into a single\nformula.", { x: ML, y: 2.4, w: 2.6, h: 1.4, fontSize: 16, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.25 });

  card(s, ML, 6.15, CW, 0.7, { fill: BG3 });
  txt(s, [
    { text: "AI Agent  =  ", options: { color: MUT } },
    { text: "LLM  +  Goal  +  Tools  +  Context/Memory  +  Agent Loop", options: { color: MINT, bold: true } },
  ], { x: ML, y: 6.15, w: CW, h: 0.7, fontSize: 16, fontFace: HEAD, align: "center", valign: "middle" });

  s.addNotes("A breathing slide. Trace it top to bottom once; don't re-explain the boxes, you already have.\nThe one thing to emphasise is the arrow looping back on the right. That loop is what makes it an agent.");
}

/* ---------------------------------------------------------------- 12 */
{
  const s = newSlide();
  chrome(s, "PART 4 · APPLICATIONS", "So what can we build?", 12);

  const rows = [
    ["QA Agent", "Test results  →  Analyse  →  Jira  →  Report"],
    ["Coding Agent", "Requirement  →  Write code  →  Run tests  →  Fix  →  Repeat"],
    ["Customer Service Agent", "Request  →  Search the knowledge base  →  Check the order  →  Act  →  Reply"],
    ["Personal Assistant", "Email  →  Calendar  →  Reminders  →  Daily summary"],
    ["Data Agent", "Question  →  Database  →  Analyse  →  Generate a report"],
  ];
  rows.forEach((r, i) => {
    const y = 1.58 + i * 0.92;
    card(s, ML, y, CW, 0.76);
    dot(s, ML + 0.3, y + 0.2, 0.36, String(i + 1));
    txt(s, r[0], { x: ML + 0.82, y, w: 3.1, h: 0.76, fontSize: 15, bold: true, color: TXT, fontFace: HEAD, valign: "middle" });
    txt(s, r[1], { x: ML + 4.0, y, w: CW - 4.4, h: 0.76, fontSize: 13, color: MUT, valign: "middle" });
  });

  txt(s, "What they share: none of them stop at producing text.", { x: ML, y: 6.28, w: CW, h: 0.4, fontSize: 15, bold: true, color: MINT });

  s.addNotes("Skim this, don't dwell on any one line. The point is to let people spot where it fits their own work.\nGood question for the room: what do you repeat every single week on your team?");
}

/* ---------------------------------------------------------------- 13 */
{
  const s = newSlide();
  chrome(s, "PART 4 · TAKEAWAYS", "If you remember five things", 13);

  const items = [
    ["01", "LLM is the brain", "It does the understanding and the reasoning."],
    ["02", "Tools give capabilities", "Tools are what let an Agent touch real systems."],
    ["03", "Context & Memory", "The Agent knows where it is and what to recall."],
    ["04", "The Agent Loop", "Think → Act → Observe → Repeat. That's what makes multi-step work possible."],
    ["05", "MCP", "A standard way for AI applications to talk to tools and data."],
  ];
  const cwd = (CW - 2 * 0.3) / 3;
  items.forEach((it, i) => {
    const x = ML + (i % 3) * (cwd + 0.3);
    const y = 1.6 + Math.floor(i / 3) * 2.3;
    card(s, x, y, cwd, 2.1);
    dot(s, x + 0.34, y + 0.3, 0.42, it[0]);
    txt(s, it[1], { x: x + 0.34, y: y + 0.85, w: cwd - 0.68, h: 0.38, fontSize: 16, bold: true, color: TXT, fontFace: HEAD });
    txt(s, it[2], { x: x + 0.34, y: y + 1.26, w: cwd - 0.68, h: 0.7, fontSize: 13, color: MUT, lineSpacingMultiple: 1.3 });
  });

  const x6 = ML + 2 * (cwd + 0.3), y6 = 1.6 + 2.3;
  BEAT++;
  s.addShape(pres.ShapeType.roundRect, { x: x6, y: y6, w: cwd, h: 2.1, rectRadius: 0.08, fill: { color: MINT }, line: { color: MINT, width: 1 }, shadow: shadow() });
  txt(s, "Chatbots answer.\nAgents finish.", { x: x6 + 0.34, y: y6, w: cwd - 0.68, h: 2.1, fontSize: 20, bold: true, color: BG, fontFace: HEAD, valign: "middle", lineSpacingMultiple: 1.2 });

  s.addNotes("Read the five headlines and nothing more. People need a short list to carry out of the room.\nThe green card is the one line you want them to keep if they forget everything else.");
}

/* ---------------------------------------------------------------- 14 */
{
  const s = newSlide();
  s.addShape(pres.ShapeType.ellipse, { x: 10.2, y: 5.6, w: 7.2, h: 7.2, fill: { color: MINT, transparency: 93 }, line: { type: "none" } });

  BEAT++;
  txt(s, "A chatbot gives you an answer.", { x: 1.1, y: 2.1, w: 9.5, h: 0.6, fontSize: 26, color: MUT, fontFace: HEAD });
  BEAT++;
  txt(s, "An AI Agent works toward a goal.", { x: 1.1, y: 2.75, w: 9.5, h: 0.6, fontSize: 26, bold: true, color: TXT, fontFace: HEAD });

  BEAT++;
  txt(s, "FROM ANSWERING  →  TO DOING", { x: 1.1, y: 3.95, w: 11.3, h: 0.9, fontSize: 38, bold: true, color: MINT, fontFace: HEAD, charSpacing: -0.5 });

  BEAT++;
  txt(s, "Thank you.", { x: 1.1, y: 5.4, w: 6, h: 0.4, fontSize: 16, color: TXT });
  txt(s, "Q & A", { x: 1.1, y: 5.85, w: 6, h: 0.4, fontSize: 13, color: DIM, fontFace: HEAD, charSpacing: 3 });

  s.addNotes("Stop here. Don't summarise again.\nAn opener for Q&A: anyone got a task you repeat constantly that you'd want to turn into an agent? Tell me about it.");
}

pres.writeFile({ fileName: OUT }).then(() => console.log("WROTE " + OUT));
