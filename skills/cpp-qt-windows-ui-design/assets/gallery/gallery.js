"use strict";
const $ = id => document.getElementById(id);
const {profiles, layouts, components} = window.LAB;
const base = new URL(".",document.currentScript.src);
const fonts = [...new Set(profiles.map(p=>p.font))];
const lengths = {size:["Размер шрифта",11,22],gap:["Отступ",2,24],radius:["Скругление",0,24],density:["Высота строки",24,56]};
const colors = {accent:"Акцент",background:"Фон",surface:"Поверхность",text:"Текст"};
const profile = id => profiles.find(p=>p.id===id);
const fresh = (p, mode="light", layout=1) => {
  const {id:profile,font,size,gap,radius,density} = p;
  return {schema:1,profile,layout,mode,font,size,gap,radius,density,...p[mode]};
};
let t=fresh(profiles[4]), compare=false;
let toastTimer;
function note(message) {
  $("note").textContent=message;
  $("note").hidden=false;
  clearTimeout(toastTimer);
  toastTimer=setTimeout(()=>$("note").hidden=true,3500);
}
function validate(v){
  return v && v.schema===1 && profile(v.profile) && fonts.includes(v.font)
    && Number.isInteger(v.layout) && layouts[v.layout] && ["dark","light"].includes(v.mode)
    && Object.keys(colors).every(k=>typeof v[k]==="string" && /^#[0-9a-f]{6}$/i.test(v[k]))
    && Object.entries(lengths).every(([k,[,lo,hi]])=>Number.isInteger(v[k]) && v[k]>=lo && v[k]<=hi);
}
function luminance(s) {
  const c=s.slice(1).match(/../g).map(x=>parseInt(x,16)/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4);
  return c[0]*.2126+c[1]*.7152+c[2]*.0722;
}
function ratio(a,b){
  const pair=[luminance(a),luminance(b)].sort((a,b)=>a-b);
  return (pair[1]+.05)/(pair[0]+.05);
}
const paths={
  folder:"M2 6h8l2 2h10v12H2z M2 11h20", home:"M3 11 12 3l9 8v10h-7v-7h-4v7H3z",
  list:"M4 6h16M4 12h16M4 18h16", chart:"M4 20V8m7 12V4m7 16v-9", settings:"M3 7h18M3 17h18M7 4v6M16 14v6",
  file:"M5 3h10l4 4v14H5zM14 3v6h5M8 14h8M8 17h5", sync:"M4 9a8 8 0 0114-3l2 3m0-5v5h-5M20 15a8 8 0 01-14 3l-2-3m0 5v-5h5",
};
function icon(name) {
  return `<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linejoin="round" stroke-linecap="round" stroke-width="1.7" aria-hidden="true"><path d="${paths[name]}"/></svg>`;
}
function graph(accent) {
  const points="0,89 24,77 47,83 72,65 98,73 123,62 146,38 171,47 194,39 219,66 245,57 270,61 294,32 318,41 342,18 367,23 391,8 416,22 440,14";
  return `<svg viewBox="0 0 440 106" preserveAspectRatio="none" class="graph" role="img" aria-label="Рост активности за неделю с двумя спадами">
  <path d="M0 16h440M0 48h440M0 80h440M0 105h440" stroke="currentColor" opacity=".12" stroke-dasharray="4 4"/>
  <polygon points="0,106 ${points} 440,106" fill="var(--accent)" opacity=".10"/>
  <polyline points="${points}" fill="none" stroke="var(--accent)" stroke-width="3" stroke-linejoin="round" vector-effect="non-scaling-stroke"/></svg>
  <div class="days">${["Пн","Вт","Ср","Чт","Пт","Сб","Вс"].map(s=>`<span>${s}</span>`).join("")}</div>`;
}
const files=[["Отчёты","320 МБ"],["Исходники","86 МБ"],["Архив","1,2 ГБ"],["Эскизы","75 МБ"],["Заметки","36 КБ"]];
const btn=(s,action,css="")=>`<button class="${css}" data-act="${action}">${s}</button>`;
function fileList(limit=3,title="Последние файлы") {
  return `<div class="box"><div class="between"><b>${title}</b>${btn("По имени","sort")}</div><div class="files">
  ${files.slice(0,limit).map(([name,size],i)=>`<div class="entry"><span class="glyph">${icon(i===4?"file":"folder")}</span><b>${name}</b><span>${size}</span>${btn("Открыть","file")}</div>`).join("")}</div></div>`;
}
function scene(theme) {
  const stats=`<div class="tiles">${[["Операции","129"],["Файлы","2 048"],["Ошибки","3"]].map(([name,n])=>`<div class="box"><span class="muted">${name}</span><b>${n}</b></div>`).join("")}</div>`;
  const activity=`<div class="box"><div class="between"><b>Активность</b><span class="muted">Последние 7 дней</span></div>${graph(theme.accent)}</div>`;
  const progress=`<div class="box"><div class="between"><b>Синхронизация</b>${btn("Пауза","pause","go")}</div><div class="track" style="--value:68%"></div><span>68% · 24 из 35 файлов</span></div>`;
  const banner=`<div class="between"><h2>Обзор проекта</h2>${btn("＋ Создать","create","go")}</div>`;
  const settings=`<div class="box wizard"><h2>Настройки</h2><label><input type="checkbox" checked> Сохранять историю</label><label><input type="checkbox"> Звуковые уведомления</label><label>Интервал <select><option>5 минут</option><option>1 час</option></select></label>${btn("Применить","apply","go")}</div>`;
  const section=[banner+stats+activity+fileList(2,"Рабочие папки"),fileList(5,"Файлы проекта"),progress+fileList(3,"В очереди"),settings];
  const links=["Обзор","Файлы","Очередь","Настройки"].map((s,i)=>btn(icon(["home","folder","sync","settings"][i])+s,"nav"+i,"way "+(!i?"selected":""))).join("");
  const wrap=(content,side="")=>`<div class="work">${side}<div class="content">${content}</div></div>`;
  const bar=s=>`<div class="tools">${s}</div>`;
  const main=section[0];
  const sidebar=`<section><strong>Рабочая область</strong>${links}</section>`;
  const layouts=[
    ()=>bar(["Файл","Правка","Вид","Справка"].map((s,i)=>btn(s,"nav"+[1,3,0,2][i],"way")).join(""))+wrap(main),
    ()=>wrap(main,sidebar),
    ()=>bar(links)+wrap(main),
    ()=>bar(links.replaceAll("way","tab"))+wrap(`<div class="workspace">${banner}${fileList(4)}</div>`),
    ()=>wrap(`<div class="twin">${fileList(4,"Локально")}${fileList(3,"Архив")}</div>${progress}`),
    ()=>wrap(banner+stats+activity+progress),
    ()=>bar(links)+wrap(`<div class="box"><b>Параметры проекта</b><pre>01   project(Orbit)\n02   set(CMAKE_AUTOMOC ON)\n03   add_executable(orbit\n04       main.cpp)</pre>${btn("Собрать","build","go")}</div><div class="box">Вывод сборки<br><code>Готово к запуску</code></div>`,`<section><strong>Проект</strong>${btn("main.cpp","file","way")}${btn("CMakeLists.txt","file","way")}</section>`),
    ()=>wrap(settings,sidebar.replace("way selected","way").replace('class="way" data-act="nav3"','class="way selected" data-act="nav3"')),
    ()=>wrap(`<div class="between"><input type="search" placeholder="Фильтр" aria-label="Фильтр файлов">${btn("Сбросить","clear")}</div>${fileList(5,"Размер и имя")}`),
    ()=>wrap(`<div class="box wizard"><span>Шаг 1 из 3</span><h2>Новый проект</h2><label>Имя <input type="text" value="Орбита"></label>${btn("Далее","next","go")}</div>`),
    ()=>`<div class="compact">${wrap(progress)}</div>`,
    ()=>wrap(`${fileList(3)}<div class="box floating"><div class="between"><b>Свойства проекта</b>${btn("Закрыть","close")}</div>${stats}</div>${btn("Показать свойства","open")}`)
  ];
  return {section,html:layouts[theme.layout]()};
}
function preview(theme) {
  const p=profile(theme.profile), article=document.createElement("article");
  const {section,html}=scene(theme);
  const css={bg:theme.background,accent:theme.accent,paper:theme.surface,txt:theme.text,font:'"'+theme.font+'"',
    size:theme.size+"px",r:theme.radius+"px",g:theme.gap+"px",d:theme.density+"px",stroke:p.line+"px",
    ink:ratio(theme.accent,"#ffffff")>ratio(theme.accent,"#000000")?"#ffffff":"#000000",
    soft:theme.accent+"19",edge:theme.text+"22"};
  Object.entries(css).forEach(([k,v])=>article.style.setProperty("--"+k,v));
  article.innerHTML=(compare?`<div class="previewTitle"><b>${p.name}</b><span>${theme.mode==="light"?"Светлая":"Тёмная"}</span></div>`:"")+
    `<div class="window ${p.appearance==="tiles"?"tilesTheme":p.appearance}"><div class="appbar"><i></i><b>Орбита</b><span aria-hidden="true">−　□　×</span></div>${html}<div class="strip" role="status">Готово</div></div>`;
  article.dataset.layout=String(theme.layout);
  const one=s=>article.querySelector(s);
  if ([3,6].includes(theme.layout)) section[0]=one(".content").innerHTML;
  const status=s=>one(".strip").textContent=s;
  const filter=s=>article.querySelectorAll(".entry").forEach(e=>e.hidden=!e.textContent.toLowerCase().includes(s.toLowerCase()));
  article.oninput=e=>{if(e.target.type==="search")filter(e.target.value)};
  let step=1;
  article.onclick=e=>{
    const b=e.target.closest("[data-act]");
    if(!b)return;
    const act=b.dataset.act;
    if(act.startsWith("nav")){
      article.querySelectorAll(".selected").forEach(x=>x.classList.remove("selected"));
      b.classList.add("selected"); one(".content").innerHTML=section[Number(act[3])]; status(b.textContent);
    } else if(act==="sort"){
      const list=b.closest(".box").querySelector(".files");
      const dir=b.dataset.sorted==="asc"?-1:1;
      [...list.children].sort((a,c)=>dir*a.textContent.localeCompare(c.textContent,"ru")).forEach(x=>list.append(x));
      b.dataset.sorted=dir===1?"asc":"desc"; b.textContent=dir===1?"А → Я":"Я → А";
    } else if(act==="file")status("Открыто в макете · "+(b.closest(".entry")?.querySelector("b").textContent||b.textContent));
    else if(act==="pause"){b.textContent=b.textContent==="Пауза"?"Продолжить":"Пауза";status(b.textContent==="Пауза"?"Синхронизация":"Приостановлено");}
    else if(act==="clear"){one("[type=search]").value="";filter("");}
    else if(act==="close"||act==="open")one(".floating").hidden=act==="close";
    else if(act==="next"){
      step=step%3+1;
      const wizard=one(".wizard");
      wizard.querySelector("span").textContent=`Шаг ${step} из 3`;
      wizard.querySelector("h2").textContent=["Новый проект","Параметры","Готово"][step-1];
      wizard.querySelector("label").hidden=step!==1;b.textContent=step===3?"Сначала":"Далее";
    } else if(act==="create"){
      const list=one(".files");
      if(list){const clone=list.firstElementChild.cloneNode(true);clone.querySelector("b").textContent="Новая папка";clone.querySelectorAll("span")[1].textContent="0 Б";list.prepend(clone);}
      else one(".tiles b").textContent=String(Number(one(".tiles b").textContent)+1);
      status("Добавлено в макет");
    } else if(act==="build"){one("code").textContent="Демонстрация · сборка завершена";status("Готово");}
    else status("Параметры применены в макете");
  };
  return article;
}
function render() {
  $("name").textContent=profile(t.profile).name;
  $("styles").querySelectorAll("button").forEach(b=>b.setAttribute("aria-pressed",b.dataset.id===t.profile));
  $("compare").setAttribute("aria-pressed",compare);$("pair").hidden=!compare;
  for (const mode of ["light","dark"]) $(mode).setAttribute("aria-pressed",t.mode===mode);
  for (const k of ["layout","font",...Object.keys(lengths),...Object.keys(colors)]) {
    $(k).value=t[k]; if ($(k+"Out")) $(k+"Out").textContent=t[k]+(k in lengths?" px":"");
  }
  const r=Math.min(ratio(t.text,t.surface),ratio(t.text,t.background)), a=ratio(t.accent,t.surface);
  $("contrast").textContent=`Текст ${r.toFixed(2)} ∶ 1 · Акцент ${a.toFixed(2)} ∶ 1`;
  $("contrast").classList.toggle("low",Math.min(a,r)<4.5);
  // Reuse the current scene so theme changes preserve its interaction state.
  function update(existing,theme){
    const current=preview(theme);
    if(!existing || existing.dataset.layout!==String(theme.layout))return current;
    existing.style.cssText=current.style.cssText;
    existing.querySelector(".window").className=current.querySelector(".window").className;
    existing.querySelector(".previewTitle")?.remove();
    if(compare)existing.prepend(current.querySelector(".previewTitle"));
    return existing;
  }
  const area=$("preview");
  const first=update(area.children[0],t);
  const second=compare?update(area.children[1],fresh(profile($("other").value),t.mode,t.layout)):null;
  area.replaceChildren(first);
  if(second)area.append(second);
}
function setProfile(id) {
  t=fresh(profile(id),t.mode,t.layout);
  if ($("other").value===id) $("other").value=id==="material"?"fluent":"material";
  render();
}
profiles.forEach(p=>{
  const b=document.createElement("button");
  b.innerHTML=`<span class="swatch" style="--back:${p.light.background};--color:${p.light.accent};--curve:${p.radius/2}px"></span>${p.name}`;
  b.dataset.id=p.id;b.onclick=()=>setProfile(p.id);$("styles").append(b);
  $("other").add(new Option(p.name,p.id));
});
$("other").value="material";$("other").onchange=render;
layouts.forEach((n,i)=>$("layout").add(new Option(n,i)));
fonts.forEach(n=>$("font").add(new Option(n,n)));
for(const [k,name] of Object.entries(colors)){
  $("colors").insertAdjacentHTML("beforeend",`<div class="color"><label for="${k}">${name}</label><code id="${k}Out"></code><input id="${k}" type="color"></div>`);
}
for(const [k,[name,min,max]] of Object.entries(lengths)){
  $("scales").insertAdjacentHTML("beforeend",`<label>${name}<output id="${k}Out"></output><input id="${k}" type="range" min="${min}" max="${max}"></label>`);
}
for (const k of ["layout","font",...Object.keys(lengths),...Object.keys(colors)]) {
  $(k).oninput=()=>{t[k]=k in lengths || k==="layout"?Number($(k).value):$(k).value;render();};
}
for(const mode of ["light","dark"]) $(mode).onclick=()=>{
  if(t.mode!==mode){Object.assign(t,profile(t.profile)[mode],{mode});render();}
};
$("reset").onclick=()=>setProfile(t.profile);
$("compare").onclick=()=>{compare=!compare;render();};
$("export").onclick=()=>{
  const link=document.createElement("a");
  link.download=t.profile+"-"+t.mode+".json";
  link.href=URL.createObjectURL(new Blob([JSON.stringify(t,null,2)],{type:"application/json"}));
  link.click();setTimeout(()=>URL.revokeObjectURL(link.href),1000);
};
$("import").onclick=()=>$("upload").click();
$("upload").onchange=async e=>{
  const file=e.target.files[0];if(!file)return;
  try{
    if(file.size>262144)throw Error();
    const v=JSON.parse(await file.text());
    if(!validate(v))throw Error();
    t=Object.fromEntries(Object.keys(t).map(k=>[k,v[k]]));render();note("Тема загружена");
  }catch{note("Не удалось прочитать тему. Проверьте формат JSON и значения полей.");}
  finally{e.target.value="";}
};
document.querySelectorAll("[data-tab]").forEach(b=>b.onclick=()=>{
  document.querySelectorAll("[data-tab]").forEach(x=>{
    x.setAttribute("aria-pressed",b===x);$(x.dataset.tab).hidden=x!==b;
  });
});
function catalog(){
  const s=$("query").value.toLowerCase();
  const subset=components.filter(r=>(r.name+" "+r.qt).toLowerCase().includes(s));
  $("cards").innerHTML=subset.map(r=>`<article><h2>${r.id}. ${r.name}</h2><code>${r.qt}</code><p>${r.stateRu}</p>${r.checkRu}</article>`).join("")||"Совпадений нет";
}
$("query").oninput=catalog;
for(const [id,label] of [["fluent","Windows 11 Fluent"],["dark","Professional Dark"]]) {
  const figure=document.createElement("figure"), img=new Image();
  img.src=new URL("qt-"+id+".png",base);img.alt="Окно Style Lab · "+label;
  const a=document.createElement("a");a.href=img.src;a.target="_blank";a.rel="noopener";a.append(img);
  figure.append(label,a);$("images").append(figure);
}
catalog(); render();
