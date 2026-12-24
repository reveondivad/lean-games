// Build the paper as a Word file from paper.md, tables.json and refs.json.
// Usage: node build.js <output.docx>
//
// Blocks of paper.md, separated by blank lines:
//   # title, then "% subtitle" and "@ author" lines
//   ## heading, ### subheading
//   !table id | caption                      (rows come from tables.json)
//   !figure id | path | width in inches | caption
//   !listing id | caption                    (the following lines of the block are the code)
//   !refs                                    (the reference list, in order of first citation)
// Inline: **bold**, `code`, ==yellow==, [@key; @key], and {{T:id}} {{F:id}} {{L:id}} for the
// number of a table, figure or listing. Numbers follow the order of appearance.
const fs = require("fs");
const path = require("path");
const {
  Document, Packer, Paragraph, TextRun, ImageRun, Table, TableRow, TableCell, WidthType,
  AlignmentType, HeadingLevel, BorderStyle, ShadingType,
} = require("docx");

const here = __dirname;
const read = (f) => fs.readFileSync(path.join(here, f), "utf8");
const tables = JSON.parse(read("tables.json"));
const refs = JSON.parse(read("refs.json"));
const FONT = "Times New Roman";
const MONO = process.env.MONO_FONT || "Consolas";   // the PDF preview is built with a font this machine has
const APPENDIX = { theorems: "Table A1", sources: "Table B1" };

let source = read("paper.md");

// ---- numbers of tables, figures and listings, in order of appearance
const label = { T: {}, F: {}, L: {} };
let nt = 0, nf = 0, nl = 0;
for (const line of source.split("\n")) {
  let m;
  if ((m = line.match(/^!table (\w+)/))) label.T[m[1]] = APPENDIX[m[1]] || `Table ${++nt}`;
  else if ((m = line.match(/^!figure (\w+)/))) label.F[m[1]] = `Figure ${++nf}`;
  else if ((m = line.match(/^!listing (\w+)/))) label.L[m[1]] = `Listing ${++nl}`;
}
const resolve = (text) => text.replace(/\{\{([TFL]):(\w+)\}\}/g, (_, k, id) => {
  if (!label[k][id]) throw new Error(`unknown label ${k}:${id}`);
  return label[k][id];
});
source = resolve(source);
for (const t of Object.values(tables)) t.rows = t.rows.map((r) => r.map(resolve));

// ---- citation numbering, in order of first appearance (tables included where they sit)
const order = [];
const cite = (text) => {
  for (const m of text.matchAll(/\[@([^\]]+)\]/g))
    for (const k of m[1].split(";").map((x) => x.trim().replace(/^@/, "")))
      if (!order.includes(k)) order.push(k);
};
for (const line of source.split("\n")) {
  const t = line.match(/^!table (\w+)/);
  if (t) tables[t[1]].rows.forEach((r) => r.forEach(cite));
  cite(line);
}
const num = (k) => order.indexOf(k) + 1;

function runs(text, base = {}) {
  const out = [];
  for (const p of text.split(/(`[^`]+`|\*\*[^*]+\*\*|==[^=]+==|\[@[^\]]+\])/)) {
    if (!p) continue;
    if (p.startsWith("`")) out.push(new TextRun({ ...base, text: p.slice(1, -1), font: MONO, size: (base.size || 22) - 3 }));
    else if (p.startsWith("**")) out.push(new TextRun({ ...base, text: p.slice(2, -2), bold: true }));
    else if (p.startsWith("==")) out.push(...runs(p.slice(2, -2), { ...base, highlight: "yellow" }));
    else if (p.startsWith("[@")) {
      const ks = p.slice(1, -1).split(";").map((x) => x.trim().replace(/^@/, ""));
      const missing = ks.some((k) => !(k in refs));
      out.push(new TextRun({ ...base, text: "[" + ks.map(num).join(", ") + "]", ...(missing ? { highlight: "yellow" } : {}) }));
    } else out.push(new TextRun({ ...base, text: p }));
  }
  return out;
}

const para = (text, opts = {}, base = {}) =>
  new Paragraph({ spacing: { after: 120, line: 276 }, ...opts, children: runs(text, { font: FONT, size: 22, ...base }) });

function pngSize(file) {
  const b = fs.readFileSync(file);
  return [b.readUInt32BE(16), b.readUInt32BE(20)];
}

const border = { style: BorderStyle.SINGLE, size: 4, color: "999999" };
const borders = { top: border, bottom: border, left: border, right: border };

function table(id) {
  const t = tables[id];
  const size = t.small ? 18 : 20;
  return new Table({
    width: { size: 9360, type: WidthType.DXA },
    columnWidths: t.widths,
    rows: t.rows.map((r, i) => new TableRow({
      tableHeader: i === 0,
      cantSplit: true,
      children: r.map((c, j) => new TableCell({
        borders,
        width: { size: t.widths[j], type: WidthType.DXA },
        margins: { top: 50, bottom: 50, left: 90, right: 90 },
        shading: i === 0 ? { fill: "EDEDED", type: ShadingType.CLEAR } : undefined,
        children: [new Paragraph({ spacing: { after: 0, line: 240 }, keepNext: !!t.keep && i < t.rows.length - 1,
          children: runs(c, { font: FONT, size, bold: i === 0 }) })],
      })),
    })),
  });
}

const caption = (lab, text, opts = {}) => new Paragraph({ spacing: { before: 160, after: 80, line: 252 }, ...opts,
  children: [new TextRun({ text: lab + ". ", font: FONT, size: 20, bold: true }), ...runs(text, { font: FONT, size: 20 })] });

const children = [];
const plain = [];
let longest = 0;
for (const raw of source.split(/\n\s*\n/)) {
  const b = raw.replace(/^\n+|\s+$/g, "");
  if (!b.trim()) continue;
  const lines = b.split("\n");
  if (lines[0].startsWith("# ")) {
    children.push(new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 80 },
      children: [new TextRun({ text: lines[0].slice(2), font: FONT, size: 34, bold: true })] }));
    plain.push(lines[0].slice(2));
    for (const l of lines.slice(1)) {
      if (l.startsWith("% ")) children.push(new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 200 },
        children: [new TextRun({ text: l.slice(2), font: FONT, size: 26 })] }));
      else if (l.startsWith("@ ")) children.push(new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 20 },
        children: runs(l.slice(2), { font: FONT, size: 22 }) }));
      plain.push(l.slice(2));
    }
    children.push(new Paragraph({ spacing: { after: 160 }, children: [] }));
  } else if (b.startsWith("### ")) {
    children.push(new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun({ text: b.slice(4), font: FONT, size: 23, bold: true, italics: true })] }));
    plain.push(b.slice(4));
  } else if (b.startsWith("## ")) {
    children.push(new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun({ text: b.slice(3), font: FONT, size: 26, bold: true })] }));
    plain.push(b.slice(3));
  } else if (b.startsWith("!figure ")) {
    const [id, file, inches, text] = b.slice(8).split("|").map((x) => x.trim());
    const [w, h] = pngSize(path.join(here, file));
    const width = Math.round(parseFloat(inches) * 96);
    children.push(new Paragraph({ alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 120, after: 60 },
      children: [new ImageRun({ type: "png", data: fs.readFileSync(path.join(here, file)),
        transformation: { width, height: Math.round(width * h / w) } })] }));
    children.push(caption(label.F[id], text, { spacing: { after: 200, line: 252 } }));
    plain.push(`${label.F[id]}. ${text}`);
  } else if (b.startsWith("!table ")) {
    const [id, text] = b.slice(7).split("|").map((x) => x.trim());
    children.push(caption(label.T[id], text, { keepNext: true }));
    children.push(table(id));
    children.push(new Paragraph({ spacing: { after: 160 }, children: [] }));
    plain.push(`${label.T[id]}. ${text}`);
    tables[id].rows.forEach((r) => plain.push("| " + r.join(" | ")));
  } else if (b.startsWith("!listing ")) {
    const [id, text] = lines[0].slice(9).split("|").map((x) => x.trim());
    const code = lines.slice(1).map((l) => l.replace(/^ {4}/, ""));
    children.push(caption(label.L[id], text, { keepNext: true }));
    code.forEach((l, i) => {
      longest = Math.max(longest, l.length);
      children.push(new Paragraph({ spacing: { after: i === code.length - 1 ? 200 : 0, line: 216 }, indent: { left: 120 },
        keepLines: true, keepNext: code.length <= 16 && i < code.length - 1, shading: { fill: "F4F4F4", type: ShadingType.CLEAR },
        children: [new TextRun({ text: l || " ", font: MONO, size: 16 })] }));
    });
    plain.push(`${label.L[id]}. ${text}`);
    plain.push("| " + code.join("\n| "));
  } else if (b === "!refs") {
    order.forEach((k, i) => {
      const r = refs[k];
      const text = r ? r.text : `MISSING REFERENCE ${k}`;
      const flag = !r || !r.verified;
      children.push(new Paragraph({ spacing: { after: 60, line: 252 }, indent: { left: 440, hanging: 440 },
        children: [new TextRun({ text: `[${i + 1}] `, font: FONT, size: 20 }),
          new TextRun({ text, font: FONT, size: 20, ...(flag ? { highlight: "yellow" } : {}) })] }));
      plain.push(`[${i + 1}] ${text}`);
    });
  } else {
    const text = lines.join(" ");
    const abstract = plain.length && plain[plain.length - 1] === "Abstract";
    children.push(para(text, abstract ? { indent: { left: 500, right: 500 } } : {}));
    plain.push(text);
  }
}

const orphans = Object.keys(refs).filter((k) => !order.includes(k));
const missing = order.filter((k) => !(k in refs));
const unverified = order.filter((k) => refs[k] && !refs[k].verified);
console.log(`citations ${order.length}, missing entries ${missing.length} ${missing.join(" ")}`);
console.log(`uncited entries ${orphans.length} ${orphans.join(" ")}`);
console.log(`unverified entries ${unverified.length} ${unverified.join(" ")}`);
console.log(`tables ${nt}, figures ${nf}, listings ${nl}, longest code line ${longest}`);

const doc = new Document({
  creator: "David Noever",
  title: "Rulebooks as Theorems, Archives as Tests",
  styles: {
    default: {
      document: { run: { font: FONT, size: 22 } },
      heading1: { run: { font: FONT, size: 26, bold: true }, paragraph: { spacing: { before: 280, after: 120 }, keepNext: true } },
      heading2: { run: { font: FONT, size: 23, bold: true, italics: true }, paragraph: { spacing: { before: 200, after: 100 }, keepNext: true } },
    },
  },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1440, bottom: 1440, left: 1440, right: 1440 } } },
    children,
  }],
});

const out = process.argv[2] || path.join(here, "paper.docx");
Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync(out, buf);
  fs.writeFileSync(path.join(here, "paper.txt"), plain.join("\n\n").replace(/\[@([^\]]+)\]/g, (_, ks) =>
    "[" + ks.split(";").map((x) => num(x.trim().replace(/^@/, ""))).join(", ") + "]"));
  console.log("wrote", out);
});
