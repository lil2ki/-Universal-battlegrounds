// Export d'un dossier de documents Markdown (fichiers NN-*.md) en DOCX et PDF.
// Usage : node export.js <dossier-source> <fichier-sortie-sans-extension> "<Titre court pour l'en-tête>"
// Les blocs ```mermaid``` sont rendus en PNG via mermaid-cli et le Chrome installé localement.
const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
const crypto = require("crypto");
const { marked } = require("marked");
const docx = require("docx");

const [, , srcDir, outBase, shortTitle = "Universal Battlegrounds"] = process.argv;
if (!srcDir || !outBase) {
  console.error("Usage: node export.js <srcDir> <outBase> [shortTitle]");
  process.exit(1);
}

const CHROME = [
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
].find((p) => fs.existsSync(p));
if (!CHROME) throw new Error("Chrome ou Edge introuvable");

// ---------- 1. Lecture et concaténation ----------
const files = fs.readdirSync(srcDir).filter((f) => /^\d\d-.*\.md$/.test(f)).sort();
const markdown = files.map((f) => fs.readFileSync(path.join(srcDir, f), "utf8")).join("\n\n");

// ---------- 2. Rendu des diagrammes Mermaid ----------
const cacheDir = path.join(__dirname, ".cache");
fs.mkdirSync(cacheDir, { recursive: true });
const puppeteerCfg = path.join(cacheDir, "puppeteer.json");
fs.writeFileSync(puppeteerCfg, JSON.stringify({ executablePath: CHROME, args: ["--no-sandbox"] }));
const mermaidCfg = path.join(cacheDir, "mermaid.json");
fs.writeFileSync(mermaidCfg, JSON.stringify({ theme: "neutral", flowchart: { useMaxWidth: false }, themeVariables: { fontFamily: "Arial" } }));
const mmdc = path.join(__dirname, "node_modules", "@mermaid-js", "mermaid-cli", "src", "cli.js");

function renderMermaid(code) {
  const hash = crypto.createHash("sha1").update(code).digest("hex").slice(0, 12);
  const png = path.join(cacheDir, `m-${hash}.png`);
  if (!fs.existsSync(png)) {
    const mmd = path.join(cacheDir, `m-${hash}.mmd`);
    fs.writeFileSync(mmd, code);
    execFileSync(process.execPath, [mmdc, "-i", mmd, "-o", png, "-p", puppeteerCfg, "-c", mermaidCfg, "-b", "white", "-s", "2"], { stdio: "pipe" });
  }
  const buf = fs.readFileSync(png);
  return { buf, width: buf.readUInt32BE(16), height: buf.readUInt32BE(20) };
}

// ---------- 3. DOCX ----------
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, Table, TableRow, TableCell, WidthType, ShadingType,
  BorderStyle, AlignmentType, ImageRun, LevelFormat, PageBreak, TableOfContents, Header, Footer, PageNumber,
} = docx;

const FONT = "Arial";
const CONTENT_W = 11906 - 2 * 1134; // A4, marges 2 cm, en DXA
const HEADINGS = [HeadingLevel.HEADING_1, HeadingLevel.HEADING_2, HeadingLevel.HEADING_3, HeadingLevel.HEADING_4];

function decode(s) {
  return s.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'");
}

// Convertit des tokens inline marked en TextRun (gère gras, italique, code, <br/>)
function inlineRuns(tokens, style = {}) {
  const runs = [];
  for (const t of tokens || []) {
    switch (t.type) {
      case "strong": runs.push(...inlineRuns(t.tokens, { ...style, bold: true })); break;
      case "em": runs.push(...inlineRuns(t.tokens, { ...style, italics: true })); break;
      case "codespan": runs.push(new TextRun({ text: decode(t.text), font: "Consolas", ...style, size: style.size })); break;
      case "br": runs.push(new TextRun({ break: 1 })); break;
      case "html":
        if (/<br\s*\/?>/i.test(t.text)) runs.push(new TextRun({ break: 1 }));
        break;
      case "link": runs.push(...inlineRuns(t.tokens, { ...style, color: "1F4E79", underline: {} })); break;
      case "text":
        if (t.tokens && t.tokens.length) runs.push(...inlineRuns(t.tokens, style));
        else runs.push(new TextRun({ text: decode(t.text), ...style }));
        break;
      case "escape": runs.push(new TextRun({ text: decode(t.text), ...style })); break;
      default: if (t.raw) runs.push(new TextRun({ text: decode(t.raw), ...style }));
    }
  }
  return runs;
}

let numberedInstance = 0;
function listParagraphs(list, level = 0) {
  const out = [];
  const instance = list.ordered ? ++numberedInstance : 0;
  for (const item of list.items) {
    let first = true;
    for (const tok of item.tokens) {
      if (tok.type === "list") { out.push(...listParagraphs(tok, level + 1)); continue; }
      const runs = inlineRuns(tok.tokens || [{ type: "text", text: tok.text || "" }]);
      out.push(new Paragraph({
        children: runs,
        numbering: first ? { reference: list.ordered ? "numbers" : "bullets", level, instance: list.ordered ? instance : undefined } : undefined,
        indent: first ? undefined : { left: 720 * (level + 1) },
        spacing: { after: 60 },
      }));
      first = false;
    }
  }
  return out;
}

function cellText(cell) {
  return cell.tokens ? cell.tokens.map((t) => t.raw || t.text || "").join("") : cell.text;
}

function tableBlock(tok) {
  const ncols = tok.header.length;
  // Largeurs proportionnelles au contenu (bornées), somme = CONTENT_W
  const weights = [];
  for (let c = 0; c < ncols; c++) {
    const lens = [tok.header[c], ...tok.rows.map((r) => r[c])].map((cell) => Math.min(cellText(cell || { text: "" }).length, 60));
    weights.push(Math.max(6, Math.max(...lens) * 0.6 + lens.reduce((a, b) => a + b, 0) / lens.length * 0.4));
  }
  const total = weights.reduce((a, b) => a + b, 0);
  let widths = weights.map((w) => Math.round((w / total) * CONTENT_W));
  widths[widths.length - 1] += CONTENT_W - widths.reduce((a, b) => a + b, 0);
  const size = ncols >= 7 ? 14 : ncols >= 5 ? 16 : 18; // demi-points
  const border = { style: BorderStyle.SINGLE, size: 4, color: "BFBFBF" };
  const borders = { top: border, bottom: border, left: border, right: border };
  const mkCell = (cell, c, header) => new TableCell({
    width: { size: widths[c], type: WidthType.DXA },
    borders,
    shading: header ? { type: ShadingType.CLEAR, color: "auto", fill: "1F3864" } : undefined,
    margins: { top: 40, bottom: 40, left: 80, right: 80 },
    children: [new Paragraph({ children: inlineRuns(cell.tokens, { size, bold: header || undefined, color: header ? "FFFFFF" : undefined }) })],
  });
  const rows = [new TableRow({ tableHeader: true, children: tok.header.map((h, c) => mkCell(h, c, true)) })];
  tok.rows.forEach((r) => {
    // Ligne de section (ex. "| **NAV — ...** |||") : cellule fusionnée grisée
    const nonEmpty = r.filter((cell) => cellText(cell).trim() !== "").length;
    if (nonEmpty === 1 && cellText(r[0]).trim().startsWith("**") && ncols > 2) {
      rows.push(new TableRow({ children: [new TableCell({
        columnSpan: ncols, width: { size: CONTENT_W, type: WidthType.DXA }, borders,
        shading: { type: ShadingType.CLEAR, color: "auto", fill: "D9E2F3" },
        margins: { top: 40, bottom: 40, left: 80, right: 80 },
        children: [new Paragraph({ children: inlineRuns(r[0].tokens, { size }) })],
      })] }));
    } else {
      rows.push(new TableRow({ children: r.map((cell, c) => mkCell(cell, c, false)) }));
    }
  });
  return [new Table({ width: { size: CONTENT_W, type: WidthType.DXA }, columnWidths: widths, rows }), new Paragraph({ text: "", spacing: { after: 80 } })];
}

function imageBlock(img) {
  const maxW = 620, maxH = 820;
  let w = img.width / 2, h = img.height / 2; // rendu à l'échelle 2
  const k = Math.min(1, maxW / w, maxH / h);
  w = Math.round(w * k); h = Math.round(h * k);
  return new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 120 }, children: [new ImageRun({ type: "png", data: img.buf, transformation: { width: w, height: h } })] });
}

function blocks(tokens, ctx = {}) {
  const out = [];
  for (const tok of tokens) {
    switch (tok.type) {
      case "heading": {
        if (tok.depth === 1 && ctx.seenH1) out.push(new Paragraph({ children: [new PageBreak()] }));
        if (tok.depth === 1) ctx.seenH1 = true;
        out.push(new Paragraph({ heading: HEADINGS[Math.min(tok.depth, 4) - 1], children: inlineRuns(tok.tokens) }));
        break;
      }
      case "paragraph": out.push(new Paragraph({ children: inlineRuns(tok.tokens), spacing: { after: 120 } })); break;
      case "list": out.push(...listParagraphs(tok)); break;
      case "table": out.push(...tableBlock(tok)); break;
      case "blockquote":
        for (const p of tok.tokens) {
          if (p.type === "list") { out.push(...listParagraphs(p)); continue; }
          out.push(new Paragraph({
            children: inlineRuns(p.tokens || []),
            shading: { type: ShadingType.CLEAR, color: "auto", fill: "FFF4E5" },
            border: { left: { style: BorderStyle.SINGLE, size: 18, color: "ED7D31", space: 8 } },
            indent: { left: 200 }, spacing: { after: 120 },
          }));
        }
        break;
      case "code":
        if (tok.lang === "mermaid") out.push(imageBlock(renderMermaid(tok.text)));
        else tok.text.split("\n").forEach((line) => out.push(new Paragraph({ children: [new TextRun({ text: line, font: "Consolas", size: 18 })] })));
        break;
      case "hr": out.push(new Paragraph({ border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: "BFBFBF", space: 1 } }, spacing: { after: 120 } })); break;
      default: break;
    }
  }
  return out;
}

async function buildDocx(tokens) {
  // Insère la table des matières après la page de garde (avant le premier "# 3." ou le 2e H1)
  const children = [];
  let h1count = 0;
  const ctx = {};
  for (const tok of tokens) {
    if (tok.type === "heading" && tok.depth === 1) {
      h1count++;
      if (h1count === 2) {
        children.push(new Paragraph({ children: [new PageBreak()] }));
        children.push(new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun("Table des matières")] }));
        children.push(new TableOfContents("Table des matières", { hyperlink: true, headingStyleRange: "1-2" }));
      }
    }
    children.push(...blocks([tok], ctx));
  }
  const heading = (size, color, before, after) => ({ run: { font: FONT, size, bold: true, color }, paragraph: { spacing: { before, after }, keepNext: true, keepLines: true } });
  const doc = new Document({
    creator: "Universal Battlegrounds",
    title: shortTitle,
    features: { updateFields: true },
    styles: {
      default: {
        document: { run: { font: FONT, size: 20 } },
        title: heading(48, "1F3864", 0, 240),
        heading1: heading(32, "1F3864", 240, 160),
        heading2: heading(26, "2E5597", 240, 120),
        heading3: heading(23, "2E5597", 200, 100),
        heading4: heading(21, "404040", 160, 80),
      },
    },
    numbering: {
      config: [
        { reference: "bullets", levels: [0, 1, 2].map((l) => ({ level: l, format: LevelFormat.BULLET, text: ["•", "◦", "▪"][l], alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720 * (l + 1), hanging: 360 } } } })) },
        { reference: "numbers", levels: [0, 1, 2].map((l) => ({ level: l, format: LevelFormat.DECIMAL, text: `%${l + 1}.`, alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720 * (l + 1), hanging: 360 } } } })) },
      ],
    },
    sections: [{
      properties: { page: { margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
      headers: { default: new Header({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ text: shortTitle, size: 16, color: "808080" })] })] }) },
      footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [new TextRun({ children: ["Page ", PageNumber.CURRENT, " / ", PageNumber.TOTAL_PAGES], size: 16, color: "808080" })] })] }) },
      children,
    }],
  });
  return Packer.toBuffer(doc);
}

// ---------- 4. PDF (HTML imprimé par Chrome) ----------
async function buildPdf(tokens) {
  const renderer = new marked.Renderer();
  const baseCode = renderer.code.bind(renderer);
  renderer.code = function (tok) {
    if (tok.lang === "mermaid") {
      const img = renderMermaid(tok.text);
      return `<figure><img src="data:image/png;base64,${img.buf.toString("base64")}" style="max-width:100%;width:${Math.round(img.width / 2)}px"></figure>`;
    }
    return baseCode(tok);
  };
  let h1 = 0;
  renderer.heading = function (tok) {
    const text = this.parser.parseInline(tok.tokens);
    const brk = tok.depth === 1 && h1++ > 0 ? ' class="pb"' : "";
    return `<h${tok.depth}${brk}>${text}</h${tok.depth}>`;
  };
  const html = `<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><title>${shortTitle}</title><style>
    @page { size: A4; margin: 18mm 16mm; }
    body { font-family: Arial, sans-serif; font-size: 10pt; color: #222; line-height: 1.4; }
    h1 { color: #1F3864; font-size: 19pt; border-bottom: 2px solid #1F3864; padding-bottom: 4px; }
    h1.pb { break-before: page; }
    h2 { color: #2E5597; font-size: 14pt; margin-top: 18px; }
    h3 { color: #2E5597; font-size: 12pt; margin-top: 16px; }
    h4 { color: #404040; font-size: 11pt; }
    h2, h3, h4 { break-after: avoid; }
    table { border-collapse: collapse; width: 100%; margin: 6px 0 12px; font-size: 8.5pt; }
    th { background: #1F3864; color: #fff; text-align: left; }
    th, td { border: 1px solid #BFBFBF; padding: 3px 5px; vertical-align: top; }
    tr { break-inside: avoid; }
    thead { display: table-header-group; }
    blockquote { background: #FFF4E5; border-left: 4px solid #ED7D31; margin: 8px 0; padding: 6px 10px; }
    code { font-family: Consolas, monospace; background: #F2F2F2; padding: 0 2px; font-size: 9pt; }
    figure { text-align: center; margin: 10px 0; break-inside: avoid; }
    hr { border: 0; border-top: 1px solid #BFBFBF; }
  </style></head><body>${marked.parser(tokens, { renderer })}</body></html>`;
  const htmlPath = path.join(cacheDir, "doc.html");
  fs.writeFileSync(htmlPath, html);
  const puppeteer = require("puppeteer-core");
  const browser = await puppeteer.launch({ executablePath: CHROME, args: ["--no-sandbox"] });
  const page = await browser.newPage();
  await page.goto("file:///" + htmlPath.replace(/\\/g, "/"), { waitUntil: "load" });
  const pdf = await page.pdf({
    format: "A4", printBackground: true, displayHeaderFooter: true,
    headerTemplate: `<div style="font-size:7pt;color:#888;width:100%;text-align:right;margin-right:16mm">${shortTitle}</div>`,
    footerTemplate: `<div style="font-size:7pt;color:#888;width:100%;text-align:center">Page <span class="pageNumber"></span> / <span class="totalPages"></span></div>`,
    margin: { top: "18mm", bottom: "18mm", left: "16mm", right: "16mm" },
  });
  await browser.close();
  return pdf;
}

(async () => {
  const tokens = marked.lexer(markdown);
  fs.mkdirSync(path.dirname(outBase), { recursive: true });
  fs.writeFileSync(outBase + ".docx", await buildDocx(tokens));
  console.log("DOCX :", outBase + ".docx");
  fs.writeFileSync(outBase + ".pdf", await buildPdf(marked.lexer(markdown)));
  console.log("PDF  :", outBase + ".pdf");
})().catch((e) => { console.error(e.stderr ? e.stderr.toString() : e); process.exit(1); });
