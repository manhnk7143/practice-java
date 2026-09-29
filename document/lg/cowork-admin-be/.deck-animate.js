const JSZip = require("jszip");
const fs = require("fs");

const FILE = process.argv[2];
const DUR = 420;
const STEP = 130;

function effectPar(idRef, spid, delay, nodeType) {
  const id = idRef.v;
  idRef.v += 4;
  return (
    `<p:par><p:cTn id="${id}" presetID="10" presetClass="entr" presetSubtype="0" fill="hold" grpId="0" nodeType="${nodeType}">` +
    `<p:stCondLst><p:cond delay="${delay}"/></p:stCondLst><p:childTnLst>` +
    `<p:set><p:cBhvr><p:cTn id="${id + 1}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn>` +
    `<p:tgtEl><p:spTgt spid="${spid}"/></p:tgtEl><p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr>` +
    `<p:to><p:strVal val="visible"/></p:to></p:set>` +
    `<p:animEffect transition="in" filter="fade"><p:cBhvr><p:cTn id="${id + 2}" dur="${DUR}"/>` +
    `<p:tgtEl><p:spTgt spid="${spid}"/></p:tgtEl></p:cBhvr></p:animEffect>` +
    `<p:anim calcmode="lin" valueType="num"><p:cBhvr additive="base"><p:cTn id="${id + 3}" dur="${DUR}" fill="hold"/>` +
    `<p:tgtEl><p:spTgt spid="${spid}"/></p:tgtEl><p:attrNameLst><p:attrName>ppt_y</p:attrName></p:attrNameLst></p:cBhvr>` +
    `<p:tavLst><p:tav tm="0"><p:val><p:strVal val="#ppt_y+0.022"/></p:val></p:tav>` +
    `<p:tav tm="100000"><p:val><p:strVal val="#ppt_y"/></p:val></p:tav></p:tavLst></p:anim>` +
    `</p:childTnLst></p:cTn></p:par>`
  );
}

function timing(shapes) {
  const idRef = { v: 5 };
  let first = true;
  const pars = shapes
    .map((sh) => {
      const p = effectPar(idRef, sh.spid, sh.delay, first ? "afterEffect" : "withEffect");
      first = false;
      return p;
    })
    .join("");
  return (
    `<p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst>` +
    `<p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst>` +
    `<p:par><p:cTn id="3" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>` +
    `<p:par><p:cTn id="4" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>` +
    pars +
    `</p:childTnLst></p:cTn></p:par>` +
    `</p:childTnLst></p:cTn></p:par>` +
    `</p:childTnLst></p:cTn>` +
    `<p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst>` +
    `<p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst>` +
    `</p:seq></p:childTnLst></p:cTn></p:par></p:tnLst></p:timing>`
  );
}

(async () => {
  const zip = await JSZip.loadAsync(fs.readFileSync(FILE));
  const names = Object.keys(zip.files).filter((n) => /^ppt\/slides\/slide\d+\.xml$/.test(n));
  names.sort((a, b) => +a.match(/\d+/)[0] - +b.match(/\d+/)[0]);

  for (const name of names) {
    let xml = await zip.file(name).async("string");
    if (xml.includes("<p:timing>")) continue;

    const shapes = [];
    const re = /<p:cNvPr id="(\d+)" name="(b\d+)"/g;
    let m;
    while ((m = re.exec(xml))) shapes.push({ spid: +m[1], beat: +m[2].slice(1) });

    const beats = [...new Set(shapes.map((s) => s.beat))].sort((a, b) => a - b);
    const order = new Map(beats.map((b, i) => [b, i]));
    const plan = shapes.map((s) => ({ spid: s.spid, delay: order.get(s.beat) * STEP }));
    plan.sort((a, b) => a.delay - b.delay || a.spid - b.spid);

    const trans = `<p:transition spd="med" advClick="1"><p:fade/></p:transition>`;
    xml = xml.replace("</p:sld>", trans + (plan.length ? timing(plan) : "") + "</p:sld>");
    zip.file(name, xml);
    console.log(`${name}: ${plan.length} shapes, ${beats.length} beats`);
  }

  const buf = await zip.generateAsync({ type: "nodebuffer", compression: "DEFLATE" });
  fs.writeFileSync(FILE, buf);
  console.log("ANIMATED " + FILE);
})();
