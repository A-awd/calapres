/* كالابريز — «القائمة»: picture pane, favourites, search and small states.
   Cart requests stay in calabriz-cart.js, personalization in calapres-personalize.js. */
(function(){
"use strict";
var $=function(s,r){return(r||document).querySelector(s)},$$=function(s,r){return Array.prototype.slice.call((r||document).querySelectorAll(s))};
var wide=matchMedia("(min-width:1000px)");

/* Arabic spelling variants: diacritics, tatweel, hamza forms and final ya/ta do not change a match. */
function normal(value){
  return Array.from(String(value).toLowerCase().normalize("NFD")).filter(function(c){
    var n=c.codePointAt(0);return !(n>=768&&n<=879||n>=1611&&n<=1631||n===1619||n===1620||n===1621||[39,45,1600,8217].indexOf(n)>-1);
  }).join("").replace(/ى/g,"ي").replace(/ة/g,"ه").replace(/\s+/g," ").trim();
}
/* 1, 2, 3–10 and 11+ take different forms. */
function count(n,one,two,few,many){return n===1?one:n===2?two:n<11?n+" "+few:n+" "+many}

/* ---------- favourites: same key the store already uses ---------- */
var KEY="calapres.wishlist.v1",saved=[];
function readSaved(){try{var l=JSON.parse(localStorage.getItem(KEY));saved=Array.isArray(l)?l.filter(function(x){return typeof x==="string"&&x}):[]}catch(e){saved=[]}}
function showSaved(){
  $$("[data-save-perfume]").forEach(function(b){b.setAttribute("aria-pressed",String(saved.indexOf(b.dataset.savePerfume)>-1))});
  $$("[data-saved-count]").forEach(function(b){b.textContent=saved.length||""});
}
document.addEventListener("click",function(e){
  var b=e.target.closest("[data-save-perfume]");if(!b)return;
  readSaved();
  var i=saved.indexOf(b.dataset.savePerfume);if(i>-1)saved.splice(i,1);else saved.push(b.dataset.savePerfume);
  try{localStorage.setItem(KEY,JSON.stringify(saved))}catch(err){}
  showSaved();
  if(window.toast)window.toast(i>-1?"أُزيل من المفضلة":"حُفظ في المفضلة");
});
addEventListener("storage",function(e){if(!e.key||e.key===KEY){readSaved();showSaved()}});
addEventListener("pageshow",function(e){if(e.persisted){readSaved();showSaved()}});
readSaved();showSaved();

/* ---------- list and picture ---------- */
var list=$("[data-cl-list]"),pane=$("[data-cl-pane]"),current=null;
function shot(key){
  if(!pane)return;
  var target=$$("[data-cl-shot]",pane).filter(function(i){return i.dataset.clShot===key})[0];if(!target)return;
  function on(){
    if(pane.dataset.want!==key)return;
    $$(".cl-shot.is-on",pane).forEach(function(i){if(i!==target)i.classList.remove("is-on")});
    target.classList.add("is-on");
    var tag=$("[data-cl-example]",pane);if(tag)tag.hidden=!target.classList.contains("cl-shot--burner");
  }
  pane.dataset.want=key;
  if(target.dataset.src){target.src=target.dataset.src;target.removeAttribute("data-src")}
  if(target.complete&&target.naturalWidth)on();else target.addEventListener("load",on,{once:true});
}
function select(row,quiet){
  if(!row||row===current)return;
  if(current)current.classList.remove("is-on");
  current=row;row.classList.add("is-on");
  if(!quiet)shot(row.dataset.clRow);
  var more=$("[data-cl-more]"),bar=$("[data-cl-buy]"),add=$("[data-add]",row);
  if(more)more.href=$("a",row).href;
  if(bar){
    bar.hidden=!add;
    if(add){bar.setAttribute("data-add",add.getAttribute("data-add"));$("[data-cl-buy-name]",bar).textContent="أضف "+row.dataset.name;$("[data-cl-buy-price]",bar).textContent=row.dataset.price}
  }
}
function visible(){return list?$$("[data-cl-row]",list).filter(function(r){return !r.hidden}):[]}
if(list){
  var rows=$$("[data-cl-row]",list),searching=list.hasAttribute("data-cl-search");
  rows.forEach(function(row){
    row.addEventListener("pointerenter",function(e){if(e.pointerType==="mouse"&&wide.matches)select(row)});
    $("a",row).addEventListener("focus",function(){if(wide.matches)select(row)});
    /* On a phone the first tap shows the picture and price; a second tap on the same name opens it. */
    $("a",row).addEventListener("click",function(e){
      if(wide.matches||searching||row===current||e.metaKey||e.ctrlKey)return;
      e.preventDefault();select(row);
    });
  });
  if(!searching){
    var start=rows.filter(function(r){return r.dataset.clRow===list.dataset.start})[0]||rows[0];
    select(start);
  }
  /* The other pictures are fetched once the page has settled, so a name shows its picture at once. */
  addEventListener("load",function(){
    if(navigator.connection&&navigator.connection.saveData)return;
    setTimeout(function(){$$("img[data-src]",pane).forEach(function(i){i.src=i.dataset.src;i.removeAttribute("data-src")})},wide.matches?600:1500);
  });

  /* phone tabs on the whole store */
  var tabs=$("[data-cl-tabs]",list);
  function tab(name){
    $$("a",tabs).forEach(function(a){if(a.dataset.tab===name)a.setAttribute("aria-current","true");else a.removeAttribute("aria-current")});
    rows.forEach(function(r){r.hidden=!wide.matches&&r.dataset.group!==name});
    if(current&&current.hidden)select(visible()[0]);
  }
  if(tabs){
    var name="perfumes";
    tabs.addEventListener("click",function(e){var a=e.target.closest("a");if(!a||e.metaKey||e.ctrlKey)return;e.preventDefault();name=a.dataset.tab;tab(name);if(scrollY>0)scrollTo({top:0})});
    tab(name);wide.addEventListener("change",function(){tab(name)});
  }

  /* ?saved=1 and ?brand=… on the perfumes page */
  var query=new URLSearchParams(location.search),title=$("[data-cl-title]"),none=$("[data-cl-none]");
  if(!searching&&query.get("saved")==="1"){
    var filter=function(){
      rows.forEach(function(r){r.hidden=saved.indexOf(r.dataset.clRow)<0});
      var left=visible();none.hidden=!!left.length;
      if(left.length){if(!current||current.hidden)select(left[0])}
      else{var bar=$("[data-cl-buy]");if(bar)bar.hidden=true;var more=$("[data-cl-more]");if(more)more.hidden=true}
    };
    title.textContent="المفضلة";document.title="المفضلة | كالابريز";
    $$(".cl-tabs a",list).forEach(function(a){a.removeAttribute("aria-current")});
    filter();addEventListener("storage",filter);addEventListener("pageshow",function(e){if(e.persisted)filter()});
  }else if(!searching&&query.get("brand")&&query.get("brand")!=="all"){
    var mine=rows.filter(function(r){return r.dataset.house===query.get("brand")});
    if(mine.length){
      rows.forEach(function(r){r.hidden=mine.indexOf(r)<0});select(mine[0]);
      title.textContent=mine[0].dataset.houseName;title.dir="ltr";title.lang="en";title.classList.add("cl-title--latin");
      document.title=mine[0].dataset.houseName+" | كالابريز";
    }
  }
  if(searching)search(rows);
}

/* ---------- search ---------- */
function search(rows){
  var input=$("[data-cl-q]"),clear=$("[data-cl-clear]"),found=$("[data-cl-found]");
  var pictures=[["ورد","rose"],["بنفسج","violet"],["فانيليا","vanilla"],["قرفه","cinnamon"],["برقوق","plum"],["هيل","cardamom"],["تمر","date"],["طحلب","oakmoss"],["فلفل","pepper"]];
  var keys=rows.map(function(r){return normal(r.dataset.key+" "+r.dataset.name)}),notes=rows.map(function(r){return normal(r.dataset.notes)});
  function word(q){return q.replace(/^ال(?=.{2})/,"")}
  function run(push){
    var raw=input.value.trim(),q=word(normal(raw)),hits=0,byNote=0;
    rows.forEach(function(r,i){var ok=!q||keys[i].indexOf(q)>-1;r.hidden=!ok;if(ok){hits++;if(q&&notes[i].indexOf(q)>-1)byNote++}});
    clear.hidden=!raw;
    if(!q)found.textContent="";
    else if(!hits)found.textContent="لا نتائج. جرّب اسم العطر أو نفحة مثل الورد.";
    else if(byNote===hits)found.textContent=count(hits,"عطر واحد فيه","عطران فيهما","عطور فيها","عطرًا فيها")+" «"+raw+"»";
    else found.textContent=count(hits,"نتيجة واحدة","نتيجتان","نتائج","نتيجة");
    if(current){current.classList.remove("is-on");current=null}
    var picture=q&&pictures.filter(function(p){return q.length>1&&(p[0].indexOf(q)===0||q.indexOf(p[0])>-1)})[0];
    if(picture&&byNote)shot("note-"+picture[1]);
    else{var first=q&&visible()[0];shot(first?first.dataset.clRow:"note-rose")}
    if(push)try{history.replaceState(null,"",location.pathname+(raw?"?q="+encodeURIComponent(raw):""))}catch(e){}
  }
  input.addEventListener("input",function(){run(true)});
  input.form.addEventListener("submit",function(e){e.preventDefault();input.blur()});
  clear.addEventListener("click",function(){input.value="";run(true);input.focus()});
  $$("[data-cl-word]").forEach(function(a){a.addEventListener("click",function(e){if(e.metaKey||e.ctrlKey)return;e.preventDefault();input.value=a.dataset.clWord;run(true);scrollTo({top:0})})});
  run(false);
  if(!input.value&&wide.matches)input.focus({preventScroll:true});
}

/* ---------- what is in the cart: ✓ on the row, number of pieces in the cart ---------- */
var badge=$("#cartCount"),pieces=$("[data-cl-pieces]"),marking=0;
function pieceCount(){
  var n=Number(badge.textContent)||0;badge.toggleAttribute("data-zero",!n);
  if(pieces)pieces.textContent=n?count(n,"قطعة واحدة","قطعتان","قطع","قطعة"):"";
  return n;
}
function mark(){
  if(!list)return;
  var turn=++marking;
  fetch("/cart.js",{headers:{Accept:"application/json"}}).then(function(r){return r.ok?r.json():null}).then(function(c){
    if(!c||turn!==marking)return;
    var ids=c.items.map(function(i){return String(i.product_id)}),handles=c.items.map(function(i){return i.handle});
    $$("[data-cl-row]",list).forEach(function(r){
      var h=r.dataset.clRow,d=h;try{d=decodeURIComponent(h)}catch(e){}
      r.classList.toggle("is-in",handles.indexOf(h)>-1||handles.indexOf(d)>-1||ids.indexOf(h)>-1);
    });
  }).catch(function(){});
}
if(badge){
  if(pieceCount())mark();
  new MutationObserver(function(){pieceCount();mark()}).observe(badge,{childList:true,characterData:true,subtree:true});
}

/* ---------- menu, engraving counter ---------- */
document.addEventListener("click",function(e){
  if(!e.target.closest("[data-cl-menu-close]"))return;
  $("#mnav").classList.remove("open");var b=$("#menuOpen");if(b){b.setAttribute("aria-expanded","false");b.focus()}
});
var text=$("[data-cp-text]"),counter=$("[data-cl-count]");
if(text&&counter){
  var tick=function(){var n=Array.from(text.value).length;counter.hidden=!n;counter.textContent=n+" من "+text.maxLength};
  text.addEventListener("input",tick);tick();
  /* clearing by the selector («بدون») sets the value without an input event */
  $$("[data-cp-choice]").forEach(function(c){c.addEventListener("change",function(){setTimeout(tick)})});
}
})();
