const pptxgen = require("pptxgenjs");
const path = require("path");

const OUT = process.argv[2] || "C:/Users/R40369/Desktop/work/cowork-admin-be/From-Chatbot-to-AI-Agent.pptx";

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

const W = 13.33, H = 7.5;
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

  txt(s, "SEMINAR  ·  ~30 PHÚT  ·  THÁNG 9, 2026", { x: 0.9, y: 1.45, w: 7, h: 0.3, fontSize: 11, bold: true, color: MINT, fontFace: HEAD, charSpacing: 3 });
  txt(s, "FROM CHATBOT\nTO AI AGENT", { x: 0.9, y: 1.9, w: 7.2, h: 2.1, fontSize: 52, bold: true, color: TXT, fontFace: HEAD, charSpacing: -1.5, lineSpacingMultiple: 0.95 });
  txt(s, "Xây một AI Agent từ đầu — thật ra cần đúng những gì?", { x: 0.9, y: 4.15, w: 7.2, h: 0.45, fontSize: 17, color: MUT });
  txt(s, "Không code. Không machine learning. Chỉ một câu chuyện:\nmột con chatbot lớn lên thành thứ làm được việc.", { x: 0.9, y: 4.75, w: 7.2, h: 0.9, fontSize: 13, color: DIM, lineSpacingMultiple: 1.3 });

  card(s, 8.6, 1.95, 3.9, 1.55);
  txt(s, "CHATBOT", { x: 8.95, y: 2.2, w: 3.2, h: 0.28, fontSize: 11, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2 });
  txt(s, "Trả lời câu hỏi", { x: 8.95, y: 2.55, w: 3.2, h: 0.5, fontSize: 21, bold: true, color: TXT, fontFace: HEAD });

  arrowDown(s, 10.42, 3.68, 0.26, 0.42, MINT);

  card(s, 8.6, 4.28, 3.9, 1.55, { line: MINT });
  txt(s, "AI AGENT", { x: 8.95, y: 4.53, w: 3.2, h: 0.28, fontSize: 11, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2 });
  txt(s, "Hoàn thành mục tiêu", { x: 8.95, y: 4.88, w: 3.3, h: 0.5, fontSize: 21, bold: true, color: TXT, fontFace: HEAD });

  s.addNotes("Mở nhẹ. Hỏi phòng: ai đã nghe cụm 'AI Agent' trong 3 tháng gần đây? Gần như cả phòng giơ tay.\nChốt: hôm nay không nói AI là gì, không nói machine learning. Chỉ đi một mạch từ chatbot sang agent.");
}

/* ---------------------------------------------------------------- 2 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 1 · VẤN ĐỀ", "Một yêu cầu rất bình thường", 2);

  const LX = ML, LW = 6.45;
  flat(s, LX, 1.68, LW, 0.78);
  txt(s, "“Phân tích kết quả test hôm nay. Bug nào critical?”", { x: LX + 0.28, y: 1.68, w: LW - 0.56, h: 0.78, fontSize: 14, color: TXT, valign: "middle" });

  card(s, LX + 0.5, 2.58, LW - 0.5, 0.82, { line: MINT });
  txt(s, "“Có 3 critical bugs.”", { x: LX + 0.78, y: 2.7, w: LW - 1.1, h: 0.32, fontSize: 14, bold: true, color: TXT, valign: "middle" });
  txt(s, "Trả lời được", { x: LX + 0.78, y: 3.02, w: LW - 1.1, h: 0.28, fontSize: 11, color: MINT, valign: "middle" });

  flat(s, LX, 3.55, LW, 0.95);
  txt(s, "“Okay. Tạo Jira ticket cho 3 bug này, assign đúng người,\nrồi gửi summary lên Slack.”", { x: LX + 0.28, y: 3.55, w: LW - 0.56, h: 0.95, fontSize: 14, color: TXT, valign: "middle", lineSpacingMultiple: 1.25 });

  card(s, LX + 0.5, 4.62, LW - 0.5, 0.82, { line: CORAL });
  txt(s, "… im lặng.", { x: LX + 0.78, y: 4.74, w: LW - 1.1, h: 0.32, fontSize: 14, bold: true, color: TXT, valign: "middle" });
  txt(s, "Không làm được", { x: LX + 0.78, y: 5.06, w: LW - 1.1, h: 0.28, fontSize: 11, color: CORAL, valign: "middle" });

  const RX = 7.4, RW = 5.28;
  card(s, RX, 1.68, RW, 3.76);
  txt(s, "Nó biết phải làm gì.\nNhưng nó không làm được.", { x: RX + 0.4, y: 2.0, w: RW - 0.8, h: 0.95, fontSize: 21, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.1 });
  txt(s, [
    { text: "Không có quyền vào Jira", options: { bullet: true, breakLine: true } },
    { text: "Không có quyền vào Slack", options: { bullet: true, breakLine: true } },
    { text: "Không biết bug này nên giao cho ai", options: { bullet: true, breakLine: true } },
    { text: "Không biết bước nào làm trước, bước nào làm sau", options: { bullet: true } },
  ], { x: RX + 0.4, y: 3.15, w: RW - 0.8, h: 2.0, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  txt(s, "Đúng chỗ này là chỗ AI Agent bắt đầu.", { x: ML, y: 5.75, w: CW, h: 0.5, fontSize: 20, bold: true, color: MINT, fontFace: HEAD });

  s.addNotes("Kể như chuyện thật, đừng đọc slide. Câu 1 nó trả lời ngon. Câu 2 thì tắc.\nNhấn: nó không thiếu thông minh — nó thiếu quyền, thiếu công cụ, thiếu thứ tự.\nĐể khoảng 3 giây im lặng sau câu 'im lặng' rồi mới chuyển slide.");
}

/* ---------------------------------------------------------------- 3 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 1 · VẤN ĐỀ", "Chatbot trả lời. Agent hoàn thành.", 3);

  const CWd = 5.85;
  card(s, ML, 1.62, CWd, 3.95);
  txt(s, "CHATBOT", { x: ML + 0.38, y: 1.9, w: CWd - 0.76, h: 0.3, fontSize: 12, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "Bạn hỏi", { x: ML + 0.38, y: 2.32, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Làm thế nào để tạo Jira ticket?”", { x: ML + 0.38, y: 2.58, w: CWd - 0.76, h: 0.35, fontSize: 15, color: TXT });
  txt(s, "Nó trả lời", { x: ML + 0.38, y: 3.12, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Bạn vào Jira, chọn Create, nhập summary,\nchọn project, rồi bấm Submit…”", { x: ML + 0.38, y: 3.38, w: CWd - 0.76, h: 0.8, fontSize: 15, color: TXT, lineSpacingMultiple: 1.25 });
  txt(s, "→  Nó hướng dẫn bạn. Việc vẫn nằm trên tay bạn.", { x: ML + 0.38, y: 4.92, w: CWd - 0.76, h: 0.4, fontSize: 14, bold: true, color: CORAL });

  const RX = 6.83;
  card(s, RX, 1.62, CWd, 3.95, { line: MINT });
  txt(s, "AI AGENT", { x: RX + 0.38, y: 1.9, w: CWd - 0.76, h: 0.3, fontSize: 12, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "Bạn nói", { x: RX + 0.38, y: 2.32, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Tạo Jira ticket cho bug này.”", { x: RX + 0.38, y: 2.58, w: CWd - 0.76, h: 0.35, fontSize: 15, color: TXT });
  txt(s, "Nó tự chạy", { x: RX + 0.38, y: 3.12, w: CWd - 0.76, h: 0.26, fontSize: 11, color: DIM });
  txt(s, [
    { text: "Đọc thông tin bug  ·  Đặt title  ·  Viết description", options: { breakLine: true } },
    { text: "Xác định priority  ·  Chọn assignee", options: { breakLine: true } },
    { text: "Gọi Jira  ·  Tạo ticket  ·  Kiểm tra lại kết quả", options: {} },
  ], { x: RX + 0.38, y: 3.38, w: CWd - 0.76, h: 1.3, fontSize: 14, color: TXT, lineSpacingMultiple: 1.45 });
  txt(s, "→  Nó làm thay bạn. Bạn chỉ nhận kết quả.", { x: RX + 0.38, y: 4.92, w: CWd - 0.76, h: 0.4, fontSize: 14, bold: true, color: MINT });

  flat(s, ML, 5.85, 5.85, 0.6, { fill: BG2 });
  txt(s, "CHATBOT  →  ANSWER", { x: ML, y: 5.85, w: 5.85, h: 0.6, fontSize: 14, bold: true, color: CORAL, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });
  flat(s, 6.83, 5.85, 5.85, 0.6, { fill: BG2 });
  txt(s, "AGENT  →  ACTION", { x: 6.83, y: 5.85, w: 5.85, h: 0.6, fontSize: 14, bold: true, color: MINT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });

  s.addNotes("Đây là slide định nghĩa. Nói chậm hai câu ở dưới cùng rồi dừng.\nMột câu đáng nói: 'chatbot làm bạn bận hơn, agent làm bạn rảnh hơn.'");
}

/* ---------------------------------------------------------------- 4 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 2 · GIẢI PHẪU", "Cái gì biến một LLM thành Agent?", 4);

  txt(s, "Không phải một model thông minh hơn — mà là bốn thứ lắp quanh nó.", { x: ML, y: 1.52, w: CW, h: 0.32, fontSize: 15, color: MUT });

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
    ["01", "LLM", "Bộ não. Hiểu yêu cầu, suy luận, chọn bước tiếp theo."],
    ["02", "GOAL", "Việc cần xong — chứ không phải câu cần trả lời."],
    ["03", "TOOLS", "Tay và đồ nghề. Thứ cho phép nó chạm vào hệ thống thật."],
    ["04", "CONTEXT\n& MEMORY", "Trí nhớ. Đang làm tới đâu, và lần sau cần nhớ gì."],
    ["05", "AGENT LOOP", "Cách bốn thứ trên phối hợp với nhau, lặp đến khi xong."],
  ];
  const cw = (CW - 4 * 0.28) / 5;
  items.forEach((it, i) => {
    const x = ML + i * (cw + 0.28);
    card(s, x, 3.18, cw, 2.6);
    dot(s, x + 0.32, 3.48, 0.44, it[0]);
    txt(s, it[1], { x: x + 0.32, y: 4.08, w: cw - 0.64, h: 0.7, fontSize: 16, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.05 });
    txt(s, it[2], { x: x + 0.32, y: 4.82, w: cw - 0.64, h: 0.85, fontSize: 12, color: MUT, lineSpacingMultiple: 1.3 });
  });

  txt(s, "Bốn slide tiếp theo, ta mổ từng cái một.", { x: ML, y: 6.05, w: CW, h: 0.4, fontSize: 14, color: DIM });

  s.addNotes("Slide bản đồ. Người nghe cần thấy toàn cảnh trước khi đi vào chi tiết, nếu không họ sẽ lạc.\nNói rõ: đừng cố nhớ hết bây giờ, mỗi ô sẽ có một slide riêng.");
}

/* ---------------------------------------------------------------- 5 */
{
  const s = newSlide();
  chrome(s, "THÀNH PHẦN 01", "LLM — bộ não", 5);

  const LW = 6.1;
  card(s, ML, 1.62, LW, 4.5);
  txt(s, "LLM lo phần suy nghĩ", { x: ML + 0.4, y: 1.95, w: LW - 0.8, h: 0.4, fontSize: 19, bold: true, color: TXT, fontFace: HEAD });
  txt(s, [
    { text: "Hiểu yêu cầu người dùng viết ra", options: { bullet: true, breakLine: true } },
    { text: "Đọc và giữ context đang có", options: { bullet: true, breakLine: true } },
    { text: "Suy luận: việc này cần làm gì trước", options: { bullet: true, breakLine: true } },
    { text: "Quyết định bước tiếp theo", options: { bullet: true, breakLine: true } },
    { text: "Viết ra câu trả lời cuối cùng", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.55, w: LW - 0.8, h: 2.4, fontSize: 15, color: MUT, paraSpaceAfter: 12 });
  txt(s, "GPT  ·  Claude  ·  Gemini", { x: ML + 0.4, y: 5.5, w: LW - 0.8, h: 0.3, fontSize: 12, color: DIM, fontFace: MONO });

  const RX = 7.08, RW = 5.6;
  card(s, RX, 1.62, RW, 1.75, { line: MINT });
  txt(s, "Nhưng bộ não\nthì không có tay.", { x: RX + 0.4, y: 1.62, w: RW - 0.8, h: 1.75, fontSize: 25, bold: true, color: MINT, fontFace: HEAD, valign: "middle", lineSpacingMultiple: 1.1 });

  card(s, RX, 3.62, RW, 2.5);
  txt(s, "Bạn hỏi", { x: RX + 0.4, y: 3.92, w: RW - 0.8, h: 0.26, fontSize: 11, color: DIM });
  txt(s, "“Kiểm tra Jira xem bug này đã có chưa.”", { x: RX + 0.4, y: 4.18, w: RW - 0.8, h: 0.6, fontSize: 15, color: TXT, lineSpacingMultiple: 1.2 });
  txt(s, "LLM không tự vào Jira được. Nó chỉ sinh ra chữ.\nMuốn đi xa hơn, nó cần một tool.", { x: RX + 0.4, y: 4.9, w: RW - 0.8, h: 0.9, fontSize: 14, color: MUT, lineSpacingMultiple: 1.35 });

  txt(s, "LLM is the brain — but the brain alone is not enough.", { x: ML, y: 6.3, w: CW, h: 0.4, fontSize: 14, color: DIM, italic: true });

  s.addNotes("Đây là chỗ hay bị hiểu nhầm nhất: người ta nghĩ model mạnh hơn là xong.\nVí dụ đời thường: một người cực giỏi nhưng bị nhốt trong phòng kín, không điện thoại, không máy tính. Giỏi mấy cũng không làm được gì.");
}

/* ---------------------------------------------------------------- 6 */
{
  const s = newSlide();
  chrome(s, "THÀNH PHẦN 02", "Tools — đôi tay", 6);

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
    ["AGENT NGHĨ", "“Mình cần tìm trong Jira đã.”", TXT, BODY],
    ["GỌI TOOL", "search_jira(\n  priority=\"Critical\",\n  date=\"today\"\n)", MINT, MONO],
    ["JIRA TRẢ VỀ", "3 critical bugs\n→ agent đọc, rồi quyết định bước kế tiếp.", TXT, BODY],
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
  txt(s, "LLM sinh ra text. Agent chạm được vào hệ thống thật.", { x: ML + 0.4, y: 5.42, w: CW - 0.8, h: 0.9, fontSize: 19, bold: true, color: TXT, fontFace: HEAD, valign: "middle" });

  s.addNotes("Nhấn: tool không có gì huyền bí. Nó là hàm bạn viết sẵn, mô tả cho model biết hàm đó làm gì và cần tham số nào.\nModel không chạy hàm — nó nói 'tôi muốn gọi hàm này với tham số này', code của bạn chạy rồi trả kết quả về.");
}

/* ---------------------------------------------------------------- 7 */
{
  const s = newSlide();
  chrome(s, "THÀNH PHẦN 03", "Agent Loop — nghĩ, làm, nhìn lại", 7);

  txt(s, "Agent không gọi tool một lần rồi thôi. Nó chạy vòng, đến khi việc xong.", { x: ML, y: 1.5, w: CW, h: 0.32, fontSize: 15, color: MUT });

  const left = [
    ["1", "Hiểu mục tiêu", "“Phân tích kết quả test hôm nay.”"],
    ["2", "Lập kế hoạch", "“Mình cần test result trước đã.”"],
    ["3", "Hành động", "get_test_result()"],
    ["4", "Quan sát", "10 case fail → “Cái nào đã report rồi?”"],
  ];
  const right = [
    ["5", "Hành động tiếp", "search_jira()"],
    ["6", "Quan sát", "6 bug đã có  ·  4 bug mới"],
    ["7", "Hành động", "create_jira_ticket() cho 4 bug mới"],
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
  txt(s, "Xong? → dừng.   Lỗi? → thử lại hoặc đổi cách.", { x: 6.83 + 0.4, y: 4.41, w: cwd - 0.8, h: 0.72, fontSize: 14, bold: true, color: MINT, valign: "middle" });

  card(s, ML, 5.55, CW, 0.95, { fill: BG3 });
  txt(s, "THINK  →  ACT  →  OBSERVE  →  THINK AGAIN  →  DONE", { x: ML, y: 5.55, w: CW, h: 0.95, fontSize: 18, bold: true, color: MINT, fontFace: HEAD, align: "center", valign: "middle", charSpacing: 1.5 });

  s.addNotes("Đây là slide quan trọng nhất của buổi. Đi chậm, chỉ tay theo từng bước.\nĐiểm chốt: vòng lặp này là lý do agent xử lý được việc nhiều bước, và cũng là lý do nó tự sửa được khi sai. Script thì không.");
}

/* ---------------------------------------------------------------- 8 */
{
  const s = newSlide();
  chrome(s, "THÀNH PHẦN 04", "Context và Memory — khác nhau chỗ nào", 8);

  const cwd = 5.85;
  card(s, ML, 1.6, cwd, 2.55);
  txt(s, "CONTEXT", { x: ML + 0.4, y: 1.88, w: cwd - 0.8, h: 0.3, fontSize: 12, bold: true, color: MINT, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "Những gì cần trong phiên làm việc này", { x: ML + 0.4, y: 2.2, w: cwd - 0.8, h: 0.32, fontSize: 15, bold: true, color: TXT });
  txt(s, [
    { text: "Yêu cầu người dùng vừa gửi", options: { bullet: true, breakLine: true } },
    { text: "Các message trước đó trong cuộc hội thoại", options: { bullet: true, breakLine: true } },
    { text: "Kết quả mà tool vừa trả về", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.62, w: cwd - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  card(s, 6.83, 1.6, cwd, 2.55);
  txt(s, "MEMORY", { x: 6.83 + 0.4, y: 1.88, w: cwd - 0.8, h: 0.3, fontSize: 12, bold: true, color: CORAL, fontFace: HEAD, charSpacing: 2.5 });
  txt(s, "Những gì giữ lại cho lần sau", { x: 6.83 + 0.4, y: 2.2, w: cwd - 0.8, h: 0.32, fontSize: 15, bold: true, color: TXT });
  txt(s, [
    { text: "“User này thích đọc report bằng tiếng Anh.”", options: { bullet: true, breakLine: true } },
    { text: "“Project này dùng Jira project ABC.”", options: { bullet: true, breakLine: true } },
    { text: "“Critical bug thì luôn báo lead trước.”", options: { bullet: true } },
  ], { x: 6.83 + 0.4, y: 2.62, w: cwd - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 10 });

  card(s, ML, 4.35, CW, 1.72, { fill: BG3 });
  txt(s, "TASK ĐANG CHẠY  ·  Phân tích 100 test case", { x: ML + 0.45, y: 4.62, w: CW - 0.9, h: 0.3, fontSize: 11, bold: true, color: DIM, fontFace: HEAD, charSpacing: 1.5 });
  const prog = ["Đọc report", "Tìm ra 15 case fail", "Đối chiếu Jira", "Xác định 5 bug mới", "Đang tạo ticket"];
  const pw = (CW - 0.9 - 4 * 0.2) / 5;
  prog.forEach((p, i) => {
    const x = ML + 0.45 + i * (pw + 0.2);
    const done = i < 4;
    BEAT++;
    s.addShape(pres.ShapeType.roundRect, { x, y: 5.05, w: pw, h: 0.72, rectRadius: 0.06, fill: { color: BG2 }, line: { color: done ? MINT : CORAL, width: 1 } });
    txt(s, (done ? "✓  " : "→  ") + p, { x: x + 0.18, y: 5.05, w: pw - 0.36, h: 0.72, fontSize: 12, color: done ? TXT : CORAL, valign: "middle" });
  });

  txt(s, "Nhờ vậy Agent không phải lần nào cũng bắt đầu lại từ con số 0.", { x: ML, y: 6.25, w: CW, h: 0.4, fontSize: 15, color: MUT });

  s.addNotes("Phân biệt nhanh thôi, đừng sa đà: context là trí nhớ ngắn hạn của phiên này, memory là trí nhớ dài hạn qua nhiều phiên.\nThanh tiến độ ở dưới là ví dụ trực quan nhất cho câu hỏi 'tôi đang làm tới đâu'.");
}

/* ---------------------------------------------------------------- 9 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 3 · RÁP LẠI", "Thử dựng một QA Agent", 9);

  card(s, ML, 1.5, CW, 0.75, { line: MINT });
  txt(s, [
    { text: "GOAL     ", options: { color: MINT, bold: true, fontFace: HEAD, charSpacing: 2 } },
    { text: "Phân tích kết quả test hôm nay và xử lý toàn bộ critical bug.", options: { color: TXT } },
  ], { x: ML + 0.4, y: 1.5, w: CW - 0.8, h: 0.75, fontSize: 15, valign: "middle" });

  const cwd = (CW - 2 * 0.3) / 3;
  const blocks = [
    ["01", "LLM", ["Để hiểu yêu cầu,", "suy luận và quyết định", "bước tiếp theo."], BODY, TXT],
    ["02", "TOOLS", ["get_test_result()", "search_jira()", "create_jira_ticket()", "update_jira_ticket()", "send_slack_message()"], MONO, MINT],
    ["03", "RULES", ["Bug đã có  →  update ticket", "Bug mới    →  create ticket", "Critical   →  báo team ngay"], MONO, TXT],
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
  txt(s, "04     AGENT LOOP tự quyết", { x: ML + 0.4, y: 4.95, w: CW - 0.8, h: 0.32, fontSize: 13, bold: true, color: MINT, fontFace: HEAD, charSpacing: 1.5 });
  txt(s, "Lấy test result  →  đối chiếu Jira  →  bug cũ thì update, bug mới thì create  →  có critical thì báo team  →  kiểm tra lại  →  xong.", { x: ML + 0.4, y: 5.35, w: CW - 0.8, h: 0.6, fontSize: 15, color: TXT, lineSpacingMultiple: 1.25 });

  txt(s, "Đến đây bạn đã có một Agent chạy được — chưa cần gì cao siêu.", { x: ML, y: 6.35, w: CW, h: 0.4, fontSize: 15, bold: true, color: MINT });

  s.addNotes("Đây là lúc mọi mảnh ghép vào chỗ. Chỉ lại slide 4 (công thức) khi nói.\nNếu ai hỏi 'rules viết ở đâu' — trả lời: trong system prompt, hoặc trong code bọc ngoài. Đừng đi sâu hơn.");
}

/* ---------------------------------------------------------------- 10 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 3 · MỞ RỘNG", "10 tools thì ổn. 100 tools thì sao?", 10);

  const LW = 5.6;
  card(s, ML, 1.58, LW, 2.25);
  txt(s, "Mỗi tool một kiểu", { x: ML + 0.4, y: 1.85, w: LW - 0.8, h: 0.34, fontSize: 17, bold: true, color: TXT, fontFace: HEAD });
  txt(s, [
    { text: "API khác nhau", options: { bullet: true, breakLine: true } },
    { text: "Cách authentication khác nhau", options: { bullet: true, breakLine: true } },
    { text: "Format dữ liệu khác nhau", options: { bullet: true, breakLine: true } },
    { text: "Cách gọi khác nhau", options: { bullet: true } },
  ], { x: ML + 0.4, y: 2.3, w: LW - 0.8, h: 1.3, fontSize: 14, color: MUT, paraSpaceAfter: 8 });

  card(s, ML, 4.05, LW, 2.0, { line: MINT });
  txt(s, "MCP không phải Agent.\nCũng không phải LLM.", { x: ML + 0.4, y: 4.3, w: LW - 0.8, h: 0.75, fontSize: 18, bold: true, color: MINT, fontFace: HEAD, lineSpacingMultiple: 1.15 });
  txt(s, "Nó là một lớp kết nối được chuẩn hoá giữa AI application và các tool, các nguồn dữ liệu bên ngoài.", { x: ML + 0.4, y: 5.15, w: LW - 0.8, h: 0.75, fontSize: 13, color: MUT, lineSpacingMultiple: 1.3 });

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
  txt(s, "Một chuẩn chung, thay vì mỗi hệ thống một kiểu cắm.", { x: DX + 0.4, y: 5.25, w: DW - 0.8, h: 0.5, fontSize: 13, color: MUT, align: "center" });

  txt(s, "Agent là nhân viên  ·  LLM là bộ não  ·  Tools là đồ nghề  ·  MCP là chuẩn chung để cắm đồ nghề vào.", { x: ML, y: 6.3, w: CW, h: 0.4, fontSize: 14, color: DIM });

  s.addNotes("Đừng bán MCP như thuốc tiên. Nói đúng vấn đề nó giải: N app × M tool thì phải viết N×M integration.\nNếu phòng có người làm integration, hỏi họ một câu — thường họ gật ngay.");
}

/* ---------------------------------------------------------------- 11 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 3 · TOÀN CẢNH", "Bức tranh đầy đủ", 11);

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
  txt(s, "RESULT  →  OBSERVE\nChưa xong? Lặp lại.", { x: cx + 1.9, y: 4.25, w: 2.5, h: 0.8, fontSize: 12, color: MINT, align: "center", lineSpacingMultiple: 1.3 });

  txt(s, "Toàn bộ hệ thống\nnằm gọn trong một\ncông thức duy nhất.", { x: ML, y: 2.4, w: 2.6, h: 1.4, fontSize: 16, bold: true, color: TXT, fontFace: HEAD, lineSpacingMultiple: 1.25 });

  card(s, ML, 6.15, CW, 0.7, { fill: BG3 });
  txt(s, [
    { text: "AI Agent  =  ", options: { color: MUT } },
    { text: "LLM  +  Goal  +  Tools  +  Context/Memory  +  Agent Loop", options: { color: MINT, bold: true } },
  ], { x: ML, y: 6.15, w: CW, h: 0.7, fontSize: 16, fontFace: HEAD, align: "center", valign: "middle" });

  s.addNotes("Slide này để thở. Chỉ từ trên xuống một lượt, đừng giải thích lại từng khối — đã nói hết rồi.\nĐiểm cần nhấn duy nhất: mũi tên vòng ngược bên phải. Đó là thứ làm nên agent.");
}

/* ---------------------------------------------------------------- 12 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 4 · ỨNG DỤNG", "Vậy ta xây được gì?", 12);

  const rows = [
    ["QA Agent", "Test result  →  Phân tích  →  Jira  →  Report"],
    ["Coding Agent", "Requirement  →  Viết code  →  Chạy test  →  Fix bug  →  Lặp"],
    ["Customer Service Agent", "Yêu cầu  →  Tra knowledge base  →  Kiểm tra đơn  →  Xử lý  →  Trả lời"],
    ["Personal Assistant", "Email  →  Calendar  →  Nhắc việc  →  Tóm tắt trong ngày"],
    ["Data Agent", "Câu hỏi  →  Database  →  Phân tích  →  Sinh báo cáo"],
  ];
  rows.forEach((r, i) => {
    const y = 1.58 + i * 0.92;
    card(s, ML, y, CW, 0.76);
    dot(s, ML + 0.3, y + 0.2, 0.36, String(i + 1));
    txt(s, r[0], { x: ML + 0.82, y, w: 3.1, h: 0.76, fontSize: 15, bold: true, color: TXT, fontFace: HEAD, valign: "middle" });
    txt(s, r[1], { x: ML + 4.0, y, w: CW - 4.4, h: 0.76, fontSize: 13, color: MUT, valign: "middle" });
  });

  txt(s, "Điểm chung: không cái nào dừng lại ở việc sinh ra text.", { x: ML, y: 6.28, w: CW, h: 0.4, fontSize: 15, bold: true, color: MINT });

  s.addNotes("Đọc lướt thôi, đừng dừng lâu ở từng dòng. Mục đích chỉ là để người nghe tự thấy chỗ áp dụng trong việc của họ.\nCó thể hỏi phòng: ở team mình, việc nào đang lặp đi lặp lại mỗi tuần?");
}

/* ---------------------------------------------------------------- 13 */
{
  const s = newSlide();
  chrome(s, "CHẶNG 4 · MANG VỀ", "Nếu chỉ nhớ 5 điều", 13);

  const items = [
    ["01", "LLM is the brain", "Nó lo phần hiểu và suy luận."],
    ["02", "Tools give capabilities", "Có tool thì agent mới chạm được vào hệ thống thật."],
    ["03", "Context & Memory", "Agent biết mình đang ở đâu và cần nhớ gì."],
    ["04", "The Agent Loop", "Think → Act → Observe → Repeat. Nhờ nó mà task nhiều bước chạy được."],
    ["05", "MCP", "Cách chuẩn hoá để AI application nói chuyện với tools và data."],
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
  txt(s, "Chatbot trả lời.\nAgent hoàn thành.", { x: x6 + 0.34, y: y6, w: cwd - 0.68, h: 2.1, fontSize: 20, bold: true, color: BG, fontFace: HEAD, valign: "middle", lineSpacingMultiple: 1.2 });

  s.addNotes("Đọc đúng 5 câu tiêu đề, không giải thích thêm. Người nghe cần một danh sách ngắn để mang về.\nÔ xanh cuối là câu duy nhất mình muốn họ nhớ nếu quên hết phần còn lại.");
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
  txt(s, "Cảm ơn mọi người.", { x: 1.1, y: 5.4, w: 6, h: 0.4, fontSize: 16, color: TXT });
  txt(s, "Q & A", { x: 1.1, y: 5.85, w: 6, h: 0.4, fontSize: 13, color: DIM, fontFace: HEAD, charSpacing: 3 });

  s.addNotes("Dừng ở đây. Đừng tóm tắt lại lần nữa.\nMột câu mở cho Q&A: 'ai đang có một việc lặp đi lặp lại mà muốn thử biến thành agent, kể mình nghe.'");
}

pres.writeFile({ fileName: OUT }).then(() => console.log("WROTE " + OUT));
