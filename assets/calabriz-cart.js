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
var drawerCheckout=document.querySelector('#cartFoot button[name="checkout"]');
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

document.addEventListener("keydown",function(e){if(e.key==="Escape"&&!(addressDialog&&addressDialog.open))closeCart()});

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

// A single short-code prompt serves both cart forms. No configured lookup
// means regular one-click checkout. Credentials never enter the theme.
var addressDialog=document.getElementById("calapres-ship"),addressForm=null,resuming=null;
var lookup=null;
if(addressDialog){
  var codeField=addressDialog.querySelector("#calapres-code");
  var addressError=addressDialog.querySelector("[data-address-error]");
  var addressSkip=addressDialog.querySelector("[data-address-skip]");
  var verifyButton=addressDialog.querySelector('[type="submit"]');
  var verifyLabel=verifyButton.textContent;

  var resetAddress=function(){
    if(lookup)lookup.abort();
    lookup=null;
    codeField.readOnly=false;
    codeField.removeAttribute("aria-invalid");
    verifyButton.disabled=false;
    verifyButton.textContent=verifyLabel;
    addressError.hidden=addressSkip.hidden=true;
  };
  function reportAddress(message,manual){
    resetAddress();
    addressError.textContent=message;
    addressError.hidden=false;
    addressSkip.hidden=!manual;
    if(!manual){codeField.setAttribute("aria-invalid","true");codeField.focus()}
  }
  function resumeCheckout(manual){
    var form=addressForm;
    if(!form||!addressDialog.open)return;
    resetAddress();
    addressDialog.close();
    // Clear a prior lookup on manual checkout, even if AJAX is unavailable.
    var clear=form.querySelector("[data-clear-short-code]");
    if(manual&&!clear){
      clear=document.createElement("input");
      clear.type="hidden";
      clear.name="attributes[calapres_short_address]";
      clear.setAttribute("data-clear-short-code","");
      form.appendChild(clear);
    }
    if(clear)clear.disabled=!manual;
    resuming=form;
    try{form.requestSubmit(form.querySelector('button[name="checkout"]'))}
    finally{resuming=null}
  }
  addressSkip.addEventListener("click",function(){resumeCheckout(true)});
  addressDialog.querySelector("[data-address-close]").addEventListener("click",function(){addressDialog.close()});
  addressDialog.addEventListener("close",function(){
    if(!addressDialog.open){resetAddress();addressForm=null}
  });
  codeField.addEventListener("input",resetAddress);
  addressDialog.querySelector("form").addEventListener("submit",async function(event){
    event.preventDefault();
    if(lookup||busy||checkingOut||!addressForm)return;
    var parts=/^([A-Za-z]{4})[ \t-]?(\d{4})$/.exec(digits(codeField.value).trim());
    if(!parts){
      reportAddress("أدخل أربعة أحرف إنجليزية ثم أربعة أرقام.");
      return;
    }
    var code=parts[1].toUpperCase()+parts[2];
    codeField.value=code;
    resetAddress();
    var controller=new AbortController();
    lookup=controller;
    var timer=setTimeout(function(){controller.abort()},12000);
    verifyButton.disabled=true;
    verifyButton.textContent="جارٍ التحقق…";
    function active(){return addressDialog.open&&lookup===controller}
    async function send(url,body){
      var options={signal:controller.signal,redirect:"error",cache:"no-store",referrerPolicy:"no-referrer"};
      if(body){
        options.method="POST";
        options.headers={"Content-Type":"application/json","Accept":"application/json"};
        options.body=JSON.stringify(body);
      }
      var response=await fetch(url,options);
      if(!response.ok)throw response;
      return response.json();
    }
    try{
      var endpoint=new URL(addressForm.dataset.shortAddressUrl,location.origin);
      if(endpoint.origin!==location.origin||endpoint.pathname!=="/apps/calapres-address/lookup")throw new Error();
      var result=await send(endpoint.href,{code:code});
      if(!active())return;
      if(result.code!==code||typeof result.address1!=="string"||!result.address1.trim()||
         typeof result.city!=="string"||!result.city.trim()||!/^\d{5}$/.test(result.zip))throw new Error();
      codeField.readOnly=true;
      verifyButton.textContent="جارٍ تجهيز عنوان التوصيل…";
      var current=await send("/cart.js");
      if(!active())return;
      if(!current.token||!current.item_count)throw new Error();
      var address={address1:result.address1,city:result.city,zip:String(result.zip),countryCode:"SA"};
      var payload=await send("/api/2026-10/graphql.json",{
        query:"mutation Prefill($id:ID!,$addresses:[CartSelectableAddressInput!]!){cartDeliveryAddressesAdd(cartId:$id,addresses:$addresses){cart{totalQuantity} userErrors{code}}}",
        variables:{id:"gid://shopify/Cart/"+current.token,addresses:[{address:{deliveryAddress:address},selected:true,oneTimeUse:true}]}
      });
      if(!active())return;
      var added=payload.data&&payload.data.cartDeliveryAddressesAdd;
      if(payload.errors||!added||added.userErrors.length||!added.cart||added.cart.totalQuantity!==current.item_count)throw new Error();
      // Save the original code only after Shopify has accepted this address.
      var updated=await send("/cart/update.js",{attributes:{calapres_short_address:code}});
      if(!active())return;
      if(updated.token!==current.token||updated.attributes.calapres_short_address!==code)throw new Error();
      resumeCheckout(false);
    }catch(error){
      if(!active())return;
      var missing=false;
      if(!codeField.readOnly&&error.status===404){
        try{missing=(await error.json()).error==="missing"}catch(_){}
        if(!active())return;
      }
      if(missing)reportAddress("لم نجد هذا العنوان. راجع الرمز وحاول مجددًا.");
      else reportAddress("تعذّرت تعبئة العنوان. حاول مجددًا أو أدخله في الدفع.",true);
    }finally{clearTimeout(timer)}
  });
}

// Keep the native checkout submitter enabled so the original POST also
// preserves pending quantities on the full cart page.
document.querySelectorAll("[data-calapres-cart]").forEach(function(form){
  var checkout=form.querySelector('button[name="checkout"]');
  if(!checkout)return;
  var label=checkout.textContent;
  form.addEventListener("submit",function(event){
    if(event.defaultPrevented)return;
    if(busy||checkingOut){event.preventDefault();return}
    if(event.submitter!==checkout)return;
    if(resuming!==form&&(form.dataset.shortAddressUrl||"").trim()&&addressDialog&&addressDialog.showModal&&form.requestSubmit){
      event.preventDefault();
      if(addressDialog.open)return;
      addressForm=form;
      resetAddress();
      addressDialog.showModal();
      codeField.focus();
      return;
    }
    checkingOut=true;
    checkout.setAttribute("aria-busy","true");
    checkout.textContent="جارٍ فتح الدفع…";
  });
  window.addEventListener("pageshow",function(event){
    if(!event.persisted)return;
    checkingOut=false;
    if(addressDialog&&addressDialog.open)addressDialog.close();
    var clear=form.querySelector("[data-clear-short-code]");
    if(clear)clear.disabled=true;
    checkout.removeAttribute("aria-busy");
    checkout.textContent=label;
  });
});
initDesignForm();
/* Liquid provides the header count. Load the full cart only when needed. */
})();
