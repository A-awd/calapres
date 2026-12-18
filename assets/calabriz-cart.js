/* ============================================================
   كالابريز — cart (Shopify AJAX Cart API)
   Replaces the static prototype's localStorage cart with
   /cart.js, /cart/add.js and /cart/change.js. All product
   data (titles, prices, images, properties) comes from the
   live cart payload — nothing is hardcoded here.
   ============================================================ */
(function(){
"use strict";
var H=window.CALABRIZ||{};
var digits=H.digits||H.ar||function(value){
  var decimalDigit;
  try{decimalDigit=new RegExp("^\\p{Decimal_Number}$","u")}catch(error){decimalDigit=null}
  var input=String(value),output="",index=0;
  while(index<input.length){
    var code=input.codePointAt(index),character=String.fromCodePoint(code);
    if(code>=48&&code<=57)output+=character;
    else if(decimalDigit&&decimalDigit.test(character)){
      var start=code;
      while(start>0&&decimalDigit.test(String.fromCodePoint(start-1)))start--;
      output+=String((code-start)%10);
    }else output+=character;
    index+=character.length;
  }
  return output;
};
var fmt=H.fmt||function(n){return digits(n).replace(/\B(?=(\d{3})+(?!\d))/g,",")+" ر.س"};
var esc=H.esc||function(s){return String(s).replace(/[&<>"']/g,function(c){return{"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]})};
var ENGRAVING_PROP="نص الحفر";

var cart=null,busy=false,checkingOut=false;
var drawerInput=document.getElementById("drawer-address");
var drawerCheckout=document.querySelector('#cartFoot button[name="checkout"]');
function syncAddress(){
  if(!drawerInput||!cart)return;
  if(!cart.item_count){
    drawerInput.value="";
    drawerInput.removeAttribute("data-edited");
    drawerInput.dispatchEvent(new Event("address-reset"));
  }else if(!drawerInput.hasAttribute("data-edited")){
    drawerInput.value=(cart.attributes&&cart.attributes.calapres_short_address)||"";
    drawerInput.dispatchEvent(new Event("address-reset"));
  }
}

function money(cents){
  if(cents%100===0)return fmt(cents/100);
  return (cents/100).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2})+" ر.س";
}

function readCartResponse(response){
  if(response.status===429)throw new Error("طلبات كثيرة خلال وقت قصير. انتظر قليلًا ثم حاول مرة أخرى.");
  return response.json().catch(function(){
    throw new Error("تعذّر تأكيد التحديث. راجع السلة قبل إعادة المحاولة.");
  });
}
function request(url,payload){
  return fetch(url,{
    method:"POST",
    headers:{"Content-Type":"application/json","Accept":"application/json"},
    body:JSON.stringify(payload)
  }).then(function(r){
    return readCartResponse(r).then(function(data){
      if(!r.ok){var e=new Error(data.description||data.message||"cart error");e.data=data;throw e}
      return data;
    });
  });
}

var cartVersion=0;
function fetchCart(){
  var version=++cartVersion;
  return fetch("/cart.js",{headers:{Accept:"application/json"}})
    .then(function(r){if(!r.ok)throw new Error("cart unavailable");return readCartResponse(r)})
    .then(function(c){
      if(!Array.isArray(c.items))throw new Error("cart unavailable");
      if(version===cartVersion){cart=c;renderBadge();renderCart()}
      return c;
    });
}
function cartUnavailable(added){
  var body=document.getElementById("cartBody"),foot=document.getElementById("cartFoot");
  if(!body||!foot)return;
  foot.style.display="none";
  body.innerHTML='<div class="d-empty" role="status"><p>'+
    (added?"تمت الإضافة. تعذّر عرض السلة هنا.":"تعذّر تحميل السلة الآن.")+
    '</p><a class="link-arrow" href="/cart">عرض صفحة السلة</a></div>';
}
function refreshAfterAdd(){
  return fetchCart().catch(function(){cartUnavailable(true)});
}

function renderBadge(){
  var b=document.getElementById("cartCount");if(!b||!cart)return;
  b.textContent=digits(cart.item_count);
}

/* "مبخرة كالابريز الفاخرة — الأبيض" -> name + color. Each colour is its own product, and its
   variant titles describe personalization (old or new names), never the colour. */
var PERSONALIZATION_TITLES=["نص الحفر فقط","تصميم مرفق (+10 ر.س)","بدون تخصيص","مع تخصيص"];
function splitTitle(item){
  var name=item.product_title||"",color="",parts=name.split("—");
  if(parts.length>1){color=parts.pop().trim();name=parts.join("—").trim()}
  else if(item.variant_title&&item.variant_title!=="Default Title"&&PERSONALIZATION_TITLES.indexOf(item.variant_title)===-1)color=item.variant_title;
  return{name:name,color:color};
}

function renderCart(){
  var body=document.getElementById("cartBody"),foot=document.getElementById("cartFoot");
  if(!body||!foot||!cart)return;
  syncAddress();
  var drawer=document.getElementById("drawer");
  var shopUrl=(drawer&&drawer.getAttribute("data-shop-url"))||"/collections/all";
  if(!cart.items.length){
    body.innerHTML='<div class="d-empty"><p>سلّتك فارغة.</p><a class="link-arrow" href="'+esc(shopUrl)+'">تصفّح المتجر <span>←</span></a></div>';
    foot.style.display="none";return;
  }
  var html="";
  cart.items.forEach(function(it,idx){
    var t=splitTitle(it),fragrance=/^CAL-FR-/.test(it.sku||"");
    if(fragrance)t.name=t.name.replace("غري ديور","جريس ديور");
    var eng=it.properties&&it.properties[ENGRAVING_PROP];
    html+='<div class="d-item">'+
      (it.image?'<img data-studio-handle="'+esc(it.handle||"")+'" data-still="'+esc(it.image)+'" alt="">':'')+
      '<div class="di-info"><h4>'+esc(t.name)+'</h4>'+
      (fragrance?'<div class="di-color">الحجم: '+esc(it.variant_title||"")+'</div>':t.color?'<div class="di-color">اللون: '+esc(t.color)+'</div>':'')+
      (eng?'<div class="di-eng" data-preserve-digits>الحفر: «'+esc(eng)+'»</div>':'')+designDetails(it)+cardDetails(it)+
      '<div class="d-row"><span class="qty">'+
      '<button data-dec="'+idx+'" aria-label="إنقاص">−</button><b>'+digits(it.quantity)+'</b><button data-inc="'+idx+'" aria-label="زيادة">+</button>'+
      '</span><span class="di-price">'+money(it.final_line_price)+'</span></div>'+
      '<button class="di-remove" data-del="'+idx+'">إزالة</button></div></div>';
  });
  body.innerHTML=html;
  foot.style.display="block";
  document.getElementById("cartTotal").textContent=money(cart.total_price);
}

function openCart(alreadyLoaded){
  var d=document.getElementById("drawer"),s=document.getElementById("scrim");
  if(!d||!s)return;
  d.classList.add("open");s.classList.add("show");document.body.style.overflow="hidden";
  if(alreadyLoaded!==true){
    var body=document.getElementById("cartBody");
    if(body&&!body.children.length)body.textContent="جارٍ تحميل السلة…";
    fetchCart().catch(function(){cartUnavailable(false)});
  }
}
function closeCart(){
  var d=document.getElementById("drawer"),s=document.getElementById("scrim");
  if(!d||!s)return;
  d.classList.remove("open");s.classList.remove("show");document.body.style.overflow="";
}
window.openCart=openCart;window.closeCart=closeCart;

function addToCart(id,properties){
  if(busy||checkingOut)return;busy=true;
  var payload={id:Number(id),quantity:1};
  if(properties&&Object.keys(properties).length)payload.properties=properties;
  request("/cart/add.js",payload)
    .then(refreshAfterAdd)
    .then(function(){openCart(true)})
    .catch(function(e){window.toast&&window.toast(e.message||"تعذّرت الإضافة — حاول مرة أخرى")})
    .then(function(){busy=false});
}
window.addToCart=addToCart;

function changeLine(line,quantity){
  if(busy||checkingOut)return;busy=true;
  cartVersion++;
  if(drawerCheckout)drawerCheckout.disabled=true;
  request("/cart/change.js",{line:line,quantity:quantity})
    .then(function(c){cart=c;renderBadge();renderCart()})
    .catch(function(e){window.toast&&window.toast(e.message||"تعذّر تحديث السلّة")})
    .then(function(){busy=false;if(drawerCheckout)drawerCheckout.disabled=false});
}

document.addEventListener("click",function(e){
  var t=e.target;
  if(t.closest("#cartOpen")){e.preventDefault();openCart()}
  if(t.closest("#cartClose")||t.id==="scrim")closeCart();
  var add=t.closest("[data-add]");
  if(add){
    e.preventDefault();
    var props={},eng=add.getAttribute("data-eng");
    if(eng)props[ENGRAVING_PROP]=eng;
    addToCart(add.getAttribute("data-add"),props);
  }
  var inc=t.closest("[data-inc]"),dec=t.closest("[data-dec]"),del=t.closest("[data-del]");
  if((inc||dec||del)&&cart){
    var i=+(inc||dec||del).getAttribute(inc?"data-inc":dec?"data-dec":"data-del");
    var line=i+1,q=cart.items[i]?cart.items[i].quantity:0;
    if(inc)changeLine(line,q+1);
    if(dec)changeLine(line,q-1);
    if(del)changeLine(line,0);
  }
});

/* Cancel native submission before Shopify's form listener runs. The successful
   Ajax cart request remains the sole source of product_added_to_cart events. */
document.addEventListener("submit",function(e){
  var form=e.target.closest("[data-product-form]");
  if(!form)return;
  e.preventDefault();
  submitProduct(form);
},true);

document.addEventListener("keydown",function(e){if(e.key==="Escape")closeCart()});

/* Paid engraving files travel with the selected variant as multipart FormData. */
function safeDesignUrl(value){
  if(typeof value!=="string"||!value.trim())return "";
  try{
    var url=new URL(String(value||""),window.location.origin);
    if(url.protocol==="https:"&&(url.hostname==="cdn.shopify.com"||url.origin===window.location.origin))return url.href;
  }catch(error){}
  return "";
}
function designDetails(item){
  var p=item.properties||{},url=safeDesignUrl(p["تصميم الحفر"]),html="";
  /* The chosen method and the customer's own explanation come from the line's properties;
     underscore properties (internal review flags) are never shown. */
  if(p["طريقة التخصيص"])html+='<div class="di-eng">التخصيص: '+esc(p["طريقة التخصيص"])+'</div>';
  if(p["الشكل المطلوب"])html+='<div class="di-eng" data-preserve-digits>الشكل المطلوب: '+esc(p["الشكل المطلوب"])+'</div>';
  if(url)html+='<div class="di-eng"><a href="'+esc(url)+'" target="_blank" rel="noopener noreferrer">عرض التصميم المرفق ↗</a></div>';
  if(url&&p["اسم ملف التصميم"])html+='<div class="di-eng" data-preserve-digits>'+esc(p["اسم ملف التصميم"])+'</div>';
  if(p["ملاحظات التصميم"])html+='<div class="di-eng" data-preserve-digits>ملاحظات التصميم: '+esc(p["ملاحظات التصميم"])+'</div>';
  return html;
}
/* Greeting card line: the printed wording, exactly as ordered. */
function cardDetails(item){
  var p=item.properties||{},html="";
  if(!p["رسالتك"])return html;
  if(p["إلى"])html+='<div class="di-eng" data-preserve-digits>إلى: '+esc(p["إلى"])+'</div>';
  html+='<div class="di-eng" data-preserve-digits>الرسالة: «'+esc(p["رسالتك"])+'»</div>';
  if(p["من"])html+='<div class="di-eng" data-preserve-digits>من: '+esc(p["من"])+'</div>';
  return html;
}
function initDesignForm(){
  var form=document.querySelector("[data-product-form]");if(!form)return;
  var select=form.querySelector("[data-design-select]");if(!select)return;
  var fields=form.querySelector("[data-design-fields]"),file=form.querySelector("#designFile");
  var preview=form.querySelector("[data-design-preview]"),image=form.querySelector("[data-design-image]");
  var filename=form.querySelector("[data-design-filename]"),fileNameValue=form.querySelector("[data-design-file-name]");
  var status=form.querySelector("[data-product-status]"),objectUrl="";
  function clearFile(){
    if(objectUrl)URL.revokeObjectURL(objectUrl);
    objectUrl="";file.value="";file.setCustomValidity("");
    image.removeAttribute("src");preview.hidden=true;filename.textContent="";fileNameValue.value="";
  }
  function updateSelection(){
    var option=select.options[select.selectedIndex],paid=option.dataset.paid==="true";
    fields.hidden=!paid;fields.disabled=!paid;file.required=paid;
    if(!paid){clearFile();form.querySelector("#designNotes").value=""}
    status.textContent="";
    var price=Number(option.dataset.price),compare=Number(option.dataset.compare)||0;
    document.querySelectorAll("[data-product-price]").forEach(function(el){el.textContent=money(price)});
    var compareEl=document.querySelector("[data-product-compare]"),saving=document.querySelector("[data-product-saving]");
    if(compareEl){compareEl.hidden=compare<=price;compareEl.textContent=money(compare)}
    if(saving){saving.hidden=compare<=price;saving.textContent="وفّر "+money(Math.max(0,compare-price))}
    var available=option.dataset.available==="true",button=form.querySelector('[type="submit"]');
    button.disabled=!available;button.textContent=available?"أضِف إلى السلّة — "+money(price):"غير متوفر حاليًا";
    document.querySelectorAll("[data-sticky-atc-submit]").forEach(function(el){el.disabled=!available;el.textContent=available?"أضِف إلى السلّة":"غير متوفر"});
  }
  Array.prototype.forEach.call(select.options,function(option){option.disabled=option.dataset.available!=="true"});
  if(Array.prototype.some.call(select.options,function(option){return option.value===select.dataset.initialVariant&&!option.disabled})){
    select.value=select.dataset.initialVariant;
  }
  select.addEventListener("change",updateSelection);
  file.addEventListener("change",function(){
    if(objectUrl)URL.revokeObjectURL(objectUrl);
    objectUrl="";preview.hidden=true;image.removeAttribute("src");filename.textContent="";fileNameValue.value="";
    file.setCustomValidity("");status.textContent="";
    var chosen=file.files&&file.files[0];if(!chosen)return;
    if(chosen.size===0||chosen.size>5*1024*1024||["image/jpeg","image/png"].indexOf(chosen.type)===-1){
      file.value="";file.setCustomValidity("اختر صورة JPG أو PNG لا تتجاوز 5 ميجابايت.");
      status.textContent=file.validationMessage;file.reportValidity();return;
    }
    objectUrl=URL.createObjectURL(chosen);
    filename.textContent=chosen.name;fileNameValue.value=chosen.name;preview.hidden=false;
    image.onerror=function(){file.setCustomValidity("تعذر قراءة الصورة. اختر صورة JPG أو PNG سليمة.");status.textContent=file.validationMessage};
    image.onload=function(){file.setCustomValidity("")};
    image.src=objectUrl;
  });
  form.querySelector("[data-design-remove]").addEventListener("click",function(){clearFile();status.textContent="أُزيلت الصورة. أرفق صورة أخرى أو اختر نص الحفر فقط.";file.focus()});
  updateSelection();
}
function submitProduct(form){
  if(busy||checkingOut||!form.reportValidity())return;
  var fragrance=form.getAttribute("data-product-form")==="fragrance";
  var payload=new FormData(form),status=form.querySelector("[data-product-status]");
  Array.from(payload.entries()).forEach(function(entry){
    if(entry[0].indexOf("properties[")!==0)return;
    if((typeof entry[1]==="string"&&!entry[1].trim())||(entry[1] instanceof File&&!entry[1].size))payload.delete(entry[0]);
  });
  var hasDesign=payload.has("properties[تصميم الحفر]");
  /* The greeting card is its own product, added right after the burner (see calapres-gift-card.js). */
  var card=typeof form.calapresCard==="function"?form.calapresCard():null,cardAdded=false,cardFailed=false;
  var controls=Array.from(form.querySelectorAll("input,select,textarea,button"));
  var disabled=controls.map(function(el){return el.disabled});
  var sticky=Array.from(document.querySelectorAll("[data-sticky-atc-submit]")),stickyDisabled=sticky.map(function(el){return el.disabled});
  busy=true;controls.forEach(function(el){el.disabled=true});sticky.forEach(function(el){el.disabled=true});
  form.setAttribute("aria-busy","true");
  if(status)status.textContent=fragrance?"جارٍ إضافة العطر…":(hasDesign?"جارٍ رفع التصميم وإضافة المبخرة":"جارٍ إضافة المبخرة")+(card?" وكرت الإهداء…":"…");
  var accepted=false;
  fetch("/cart/add.js",{method:"POST",headers:{"Accept":"application/json"},body:payload})
    .then(function(response){return readCartResponse(response).then(function(data){
      if(!response.ok)throw new Error(data.description||data.message||"تعذرت الإضافة.");
      accepted=true;
      if(hasDesign&&!(data.properties&&safeDesignUrl(data.properties["تصميم الحفر"]))){
        throw new Error("أُضيفت المبخرة، لكن تعذر تأكيد مرفق التصميم. راجع السلة قبل الدفع؛ لا تعِد الإضافة.");
      }
      if(!card)return refreshAfterAdd();
      return request("/cart/add.js",{items:[card]}).then(function(){cardAdded=true},function(){cardFailed=true}).then(refreshAfterAdd);
    })})
    .then(function(){
      var message=fragrance?"أُضيف العطر إلى السلة.":cardFailed?"أُضيفت المبخرة، وتعذّرت إضافة كرت الإهداء. راجع السلة قبل الدفع.":"أُضيفت المبخرة"+(hasDesign?" مع التصميم المرفق":"")+(cardAdded?" وكرت الإهداء":"")+" إلى السلة.";
      if(status)status.textContent=message;
      if(cardFailed){if(window.toast)window.toast("تعذّرت إضافة كرت الإهداء.");}
      else openCart(true);
    })
    .catch(function(error){
      var message=error.message;
      if(error instanceof TypeError)message=accepted?"تمت الإضافة، وتعذر تحديث عرض السلة. افتح السلة قبل المحاولة مجددًا.":"تعذر تأكيد الإضافة. راجع السلة قبل المحاولة مجددًا.";
      if(status)status.textContent=message;
      window.toast&&window.toast(message);
    })
    .then(function(){busy=false;form.removeAttribute("aria-busy");controls.forEach(function(el,i){el.disabled=disabled[i]});sticky.forEach(function(el,i){el.disabled=stickyDisabled[i]})});
}

function initShortAddress(form){
  var input=form.querySelector('input[name="attributes[calapres_short_address]"]');
  var status=form.querySelector("#calapres-address-status,#drawer-address-status");
  var checkout=form.querySelector('button[name="checkout"]');
  if(!input||!status||!checkout)return;
  var corrections=document.createElement("div");
  corrections.dir="ltr";
  corrections.setAttribute("role","group");
  corrections.setAttribute("aria-label","اختر الحرف الزائد لحذفه");
  corrections.style.cssText="display:none;gap:5px;justify-content:center;margin:4px 0 10px";
  status.after(corrections);
  var originalLabel=checkout.textContent;
  var hint=status.textContent;
  function normalize(value){
    return value.replace(/[\u0660-\u0669\u06f0-\u06f9]/g,function(digit){
      return String("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹".indexOf(digit)%10);
    }).replace(/[\s\u200e\u200f\u061c\u200b\u2010\u2011-]+/g,"").replace(/[a-z]/g,function(letter){return letter.toUpperCase()});
  }
  function showError(text){
    input.setAttribute("aria-invalid","true");
    status.textContent=text;
  }
  function offerCorrection(code){
    showError("اضغط الحرف الزائد لحذفه");
    corrections.style.display="flex";
    code.slice(0,5).split("").forEach(function(letter,index){
      var key=document.createElement("button");
      key.type="button";
      key.textContent=letter;
      key.setAttribute("aria-label","حذف الحرف "+letter+" في الموضع "+(index+1));
      key.style.cssText="font:500 17px/1 sans-serif;color:inherit;background:transparent;border:1px solid currentColor;border-radius:4px;min-height:44px;flex:0 1 48px;min-width:0;padding:0";
      key.addEventListener("click",function(){
        if(input.value!==code||checkingOut)return;
        input.value=code.slice(0,index)+code.slice(index+1);
        input.setAttribute("data-edited","");
        validate(false);
        if(input.value.length===8){input.blur();checkout.focus({preventScroll:true})}
        else input.focus();
      });
      corrections.appendChild(key);
    });
  }
  function validate(final){
    var code=normalize(input.value);
    corrections.replaceChildren();
    corrections.style.display="none";
    if(input.value!==code){
      var caret=normalize(input.value.slice(0,input.selectionStart)).length;
      input.value=code;
      input.setSelectionRange(caret,caret);
    }
    if(/^[A-Z]{5}[0-9]{0,4}$/.test(code))offerCorrection(code);
    else if(/^[A-Z]{4}[0-9]{5}/.test(code))showError("رقم المبنى من ٤ أرقام فقط.");
    else if(!/^(?:[A-Z]{0,4}|[A-Z]{4}[0-9]{1,4})$/.test(code))showError("أدخل ٤ أحرف إنجليزية ثم ٤ أرقام.");
    else if(final&&code.length!==8)showError(code?"أكمل الرمز إلى ٤ أحرف و٤ أرقام.":"أدخل عنوانك الوطني المختصر للمتابعة.");
    else{
      input.removeAttribute("aria-invalid");
      status.textContent=code.length===8?"":code.length>=4?"أكمل أرقام المبنى الأربعة":hint;
      return true;
    }
    return false;
  }
  input.addEventListener("input",function(event){
    input.setAttribute("data-edited","");
    if(!event.isComposing)validate(false);
  });
  input.addEventListener("compositionend",function(){validate(false)});
  input.addEventListener("address-reset",function(){validate(false)});
  // Shopify saves the form attributes and enters checkout in the same POST.
  form.addEventListener("submit",function(event){
    if(event.submitter&&event.submitter!==checkout)return;
    if(checkingOut||event.defaultPrevented){event.preventDefault();return}
    if(busy){event.preventDefault();status.textContent="انتظر حتى يكتمل تحديث السلة ثم تابع.";return}
    if(!validate(true)){event.preventDefault();input.focus();return}
    checkingOut=true;
    checkout.setAttribute("aria-busy","true");
    checkout.textContent="جارٍ فتح الدفع…";
  });
  window.addEventListener("pageshow",function(){
    checkingOut=false;
    checkout.removeAttribute("aria-busy");
    checkout.textContent=originalLabel;
    validate(false);
  });
  checkout.formNoValidate=true;
}

document.querySelectorAll("[data-calapres-address-cart]").forEach(initShortAddress);
initDesignForm();
/* Liquid provides the header count. Load the full cart only when needed. */
})();
