'use strict';
const byId = id => document.getElementById(id);
const ui = Object.fromEntries(['shop','kicker','shelf-title','name','district','close','filters','query','shelf','drop','lines','drop-hint','count','methods','total','buy','feedback','pay-dialog','dialog-close','dialog-total','dialog-feedback','confirm','clear','cart-list','basket-scroll-hint'].map(id => [id,byId(id)]));
const art = new Set(['water','cola','burger','sandwich','snack','medical','bag','sprunk','coffee','energy','chips','hotdog','donut']);
const demo = typeof GetParentResourceName !== 'function' && new URLSearchParams(location.search).has('demo');
const themes={
  market:{ kicker:'HYLDEN', title:'Varer i butikken', logo:'store-logo.png'},
  gas:{ kicker:'LTD GASOLINE', title:'Varer i tankstationen', logo:'ltd-gasoline.webp'},
  dollar:{ kicker:'DOLLAR PILLS', title:'Butikkens sortiment', logo:'dollar-pills.webp'},
  digital:{ kicker:'DIGITALDEN', title:'Telefoner & elektronik', logo:'digitalden.webp'},
  grow:{ kicker:'DIRT & GROW', title:'Haveudstyr & gødning', logo:'dirt-and-grow.webp'},
  armory:{ kicker:'SORTIMENT', title:'Våben & udstyr', showSections:false, logo:'ammu-nation.webp'},
};
const format = new Intl.NumberFormat('da-DK');
const demoBalance={cash:125,bank:2400};
const dialog=ui['pay-dialog'];
const buyText=ui.buy.querySelector('span');
let shop, cart = new Map(), products = new Map(), section = '', order = 1;
let dragging, held, busy = false, selected='', totals = {}, balanceLoading = false, modalVersion=0;

const make = (tag, cls, content) => {
  const node = document.createElement(tag);
  if (cls) node.className = cls;
  if (content !== undefined) node.textContent = content;
  return node;
};
const button = (cls, label, work, aria) => {
  const node = make('button', cls, label);
  node.type = 'button';
  if (aria) node.setAttribute('aria-label', aria);
  node.addEventListener('click', work);
  return node;
};
const money = amount => (shop?.currency || '$') + format.format(amount);
const qty = () => [...cart.values()].reduce((a,b) => a+b,0);
const amount = () => [...cart].reduce((a,[id,n]) => a+products.get(id).price*n,0);
const locked = () => busy || Boolean(held);

function message(text='', error=false) {
  for (const el of [ui.feedback,ui['dialog-feedback']]) {
    el.textContent = text;
    el.hidden = !text;
    el.classList.toggle('error',error);
  }
}

function change(id, step, focus) {
  if (locked() || !products.has(id)) return;
  const previous = cart.get(id)||0;
  const n = previous+step;
  if (n > shop.maxItem || (step > 0 && qty() >= shop.maxBasket)) return message('Kurven kan ikke rumme flere af den vare.',true);
  if (n > 0) cart.set(id,n);
  else cart.delete(id);
  message();
  renderCart(focus, previous===0 && n>0 ? id : undefined);
}

function renderFilters() {
  const sections = [''];
  if (themes[ui.shop.dataset.theme].showSections !== false) {
    sections.push(...new Set([...products.values()].map(item => item.section)));
  }
  ui.filters.replaceChildren(...sections.map(name => {
    const node = button('', name || 'Alle varer', () => {
      section = name;
      for (const candidate of ui.filters.children) candidate.setAttribute('aria-pressed',String(candidate===node));
      renderShelf();
    });
    node.setAttribute('aria-pressed',String(name===section));
    return node;
  }));
}

const iconNames=/^[A-Za-z0-9_.-]+\.(?:png|webp|jpe?g|svg)$/i;
const inventoryGlyphs={
  water:'💧',cola:'🥤',sprunk:'🥤',coffee:'☕',energy:'⚡',burger:'🍔',sandwich:'🥪',
  snack:'🍫',chips:'🍟',hotdog:'🌭',donut:'🍩',medical:'🩹',bag:'🛍️',
};
function imageUrl(path) {
  if(typeof path!=='string')return null;
  if(/^nui:\/\//i.test(path))return path.replace(/^nui:\/\//i,'https://cfx-nui-');
  return /^https:\/\//i.test(path)?path:null;
}
function iconUrl(item) {
  const name=item.image||item.inventoryImage||(item.inventoryId||item.id)+'.png';
  const absolute=imageUrl(name);
  if(absolute)return absolute;
  if(typeof name!=='string'||!iconNames.test(name))return null;
  const root=imageUrl(shop.inventoryImagePath);
  return (root||'https://cfx-nui-ox_inventory/web/images').replace(/\/$/,'')+'/'+name;
}
const iconCache=new Map();
function readIcon(source) {
  if (iconCache.has(source)) return iconCache.get(source);
  const img = new Image();
  img.alt='';
  img.draggable=false;
  const entry={image:null,ready:null};
  entry.ready=new Promise(resolve=>{
    img.addEventListener('load',()=>{
      const decoded=typeof img.decode==='function'?img.decode().catch(()=>{}):Promise.resolve();
      decoded.then(()=>{
        entry.image=img.naturalWidth>0?img:null;
        resolve(entry.image);
      });
    },{once:true});
    img.addEventListener('error',()=>resolve(null),{once:true});
  });
  iconCache.set(source,entry);
  img.src=source;
  return entry;
}
function productArt(item) {
  const market=(shop?.theme||'market')==='market';
  const builtIn=art.has(item.art);
  const pic = make('div','art');
  pic.setAttribute('aria-hidden','true');
  if (demo) {
    const glyph=inventoryGlyphs[item.art]||({phone:'📱',radio:'📻'})[item.id];
    if (!market&&builtIn) pic.append(make('span','sprite sprite-'+item.art));
    else if (glyph) pic.append(make('span','art-fallback inventory-placeholder',glyph));
    return pic;
  }
  const source=iconUrl(item);
  if (!source) return pic;
  const entry=readIcon(source);
  if (entry.image) pic.append(entry.image.cloneNode());
  else entry.ready.then(img=>{ if(img&&pic.isConnected)pic.append(img.cloneNode()); });
  return pic;
}

function bindDrag(node, item, from) {
  node.draggable=true;
  const pic=node.querySelector('.art');
  node.addEventListener('dragstart',e => {
    if (locked()) return e.preventDefault();
    dragging={id:item.id,from,node};
    e.dataTransfer.effectAllowed=from==='shelf'?'copy':'move';
    e.dataTransfer.setData('text/plain',item.id);
    if (pic?.firstElementChild) e.dataTransfer.setDragImage(pic,pic.offsetWidth/2,pic.offsetHeight/2);
    requestAnimationFrame(() => { if (dragging?.node===node) node.classList.add('dragging'); });
    if (from==='shelf') ui['drop-hint'].textContent='Slip '+item.label+' i kurven';
  });
  node.addEventListener('dragend',endDrag);
}

function renderShelf() {
  const query = ui.query.value.toLocaleLowerCase('da-DK').trim();
  const shown = [...products.values()].filter(item => (!section || item.section===section) &&
    `${item.label} ${item.section}`.toLocaleLowerCase('da-DK').includes(query));
  ui.shelf.replaceChildren(...shown.map(item => {
    const node = make('article','product');
    const pic = productArt(item);
    const label = make('h3','',item.label);
    label.title=item.label;
    const bottom = make('div','product-bottom');
    bottom.append(make('strong','',money(item.price)),button('add','+ Læg i kurv',() => change(item.id,1),'Læg '+item.label+' i kurven'));
    node.append(pic,label,bottom);
    node.dataset.item=item.id;
    bindDrag(node,item,'shelf');
    return node;
  }));
  if (!shown.length) ui.shelf.append(make('p','empty','Ingen varer matcher din søgning.'));
}

const balancePaused = key => Number.isFinite(totals[key]) && totals[key]<amount();

function basketHasMore() {
  return ui.lines.clientWidth>0&&ui.lines.scrollWidth-ui.lines.clientWidth>1;
}
function renderCart(focus,freshId) {
  const previousScroll=ui.lines.scrollLeft;
  const previousListScroll=ui['cart-list'].scrollTop;
  const images=[], receipts=[];
  for(const [id,n] of cart) {
    const item=products.get(id);
    const icon=make('div','basket-item');
    icon.dataset.basketItem=id;
    icon.title=item.label+' × '+n;
    if(id!==freshId) icon.style.animation='none';
    icon.append(productArt(item),make('strong','basket-quantity','×'+n));
    bindDrag(icon,item,'basket');
    images.push(icon);

    const row=make('div','cart-line');
    const info=make('div','line-info');
    info.append(make('strong','',item.label),make('span','',money(item.price)+' × '+n));
    const controls=make('div','line-controls');
    const minus=button('step','−',()=>change(id,-1,{id,add:false}),'Fjern én '+item.label);
    const plus=button('step','+',()=>change(id,1,{id,add:true}),'Tilføj én '+item.label);
    const remove=button('step remove','×',()=>change(id,-n),'Fjern alle '+item.label);
    [minus,plus,remove].forEach(node=>{node.disabled=locked();});
    minus.dataset.adjust=id+':-';
    plus.dataset.adjust=id+':+';
    controls.append(minus,make('span','',String(n)),plus,remove);
    row.append(productArt(item),info,controls);
    receipts.push(row);
  }
  ui.lines.replaceChildren(...images);
  ui.lines.scrollLeft=freshId ? ui.lines.scrollWidth : previousScroll;
  ui['cart-list'].replaceChildren(...receipts);
  ui['cart-list'].scrollTop=freshId ? ui['cart-list'].scrollHeight : previousListScroll;
  ui.drop.classList.toggle('has-items',images.length>0);
  ui.drop.querySelector('.basket-content').classList.toggle('populated',images.length>0);
  const count=qty();
  ui.count.textContent=count+(count===1?' vare':' varer');
  ui.total.textContent=money(amount());
  ui['dialog-total'].textContent=money(amount());
  ui.buy.disabled=busy||(!held&&!count);
  ui.close.disabled=busy;
  ui['dialog-close'].disabled=busy;
  ui.confirm.disabled=busy||(!held&&(!count||!selected||balanceLoading||balancePaused(selected)));
  ui.confirm.textContent=busy?'Betaler…':held?'Tjek betalingen igen':selected?'Betal '+money(amount())+' '+(selected==='cash'?'kontant':'med kort') :'Vælg kort eller kontant';
  ui.clear.disabled=!count||locked();
  buyText.textContent=held?'Tjek betaling':'Til betaling';
  if(focus){
    const key=focus.id+(focus.add?':+':':-');
    const next=[...ui['cart-list'].querySelectorAll('button')].find(node=>node.dataset.adjust===key);
    if(next) next.focus({preventScroll:true});
  }
}

function renderMethods() {
  const options=[['bank','Kort'],['cash','Kontant']];
  ui.methods.replaceChildren(...options.flatMap(([key,label])=>{
    if(!shop.payment[key]) return [];
    const node=button('method method-'+key,'',()=>{
      if(locked()||balancePaused(key)||balanceLoading)return;
      selected=key;
      for(const option of ui.methods.children)option.setAttribute('aria-pressed',String(option===node));
      message();
      renderCart();
    },label);
    node.setAttribute('aria-pressed',String(selected===key));
    const mark=make('span','method-icon method-icon-'+key);
    mark.setAttribute('aria-hidden','true');
    const graphic=make('img');
    graphic.alt='';
    graphic.src=key==='bank'?'assets/payment-card.svg':'assets/payment-coins.svg';
    mark.append(graphic);

    const check=make('span','method-check','✓');
    check.setAttribute('aria-hidden','true');
    const short=balancePaused(key);
    node.title=label;
    node.append(check,mark);
    if(short) node.title='Ikke nok på saldoen';
    node.disabled=locked()||short||balanceLoading;
    return [node];
  }));
}

async function openPayment(){
  if(!shop||busy||(!held&&!qty())||dialog.open)return;
  const context=shop, version=++modalVersion;
  totals={};
  selected=held?.method||'';
  balanceLoading=!held;
  message();
  dialog.showModal();
  renderMethods();
  renderCart();
  if(held)return;
  try {
    const result=await call('balance',{session:context.session});
    if(shop===context&&version===modalVersion&&result.ok)totals=result.totals||{};
  } catch {} finally {
    if(shop===context&&version===modalVersion){
      balanceLoading=false;
      const available=Object.keys(shop.payment).filter(key=>shop.payment[key]);
      if(available.length&&available.every(balancePaused)) message('Ikke nok penge til at betale kurven.',true);
      renderMethods();
      renderCart();
    }
  }
}

function closePayment(force=false){
  if(busy&&!force)return;
  modalVersion++;
  balanceLoading=false;
  if(dialog.open)dialog.close();
}

let basketWheel=0, basketWheelTime=0;
ui.drop.addEventListener('wheel',event=>{
  if(!event.target.closest('.drop-area,.basket-scroll-hint')||!basketHasMore())return;
  const delta=Math.abs(event.deltaX)>Math.abs(event.deltaY)?event.deltaX:event.deltaY;
  if(!delta)return;
  event.preventDefault();
  const now=performance.now();
  if(now-basketWheelTime>180||basketWheel*delta<0)basketWheel=0;
  basketWheelTime=now;
  basketWheel+=delta*(event.deltaMode===0?1:36);
  if(Math.abs(basketWheel)<14)return;
  const item=ui.lines.firstElementChild;
  const gap=parseFloat(getComputedStyle(ui.lines).columnGap)||0;
  const width=item.getBoundingClientRect().width+gap;
  ui.lines.scrollBy({left:Math.sign(basketWheel)*width,behavior:'instant'});
  basketWheel=0;
},{passive:false});

const floor=document.querySelector('.shop-floor');
function endDrag() {
  dragging?.node.classList.remove('dragging');
  dragging=undefined;
  ui.drop.classList.remove('is-over');
  floor.classList.remove('is-return');
  ui['drop-hint'].textContent='Slip varerne ned i kurven';
}
ui.drop.addEventListener('dragover',e => {
  if (dragging?.from!=='shelf' || locked()) return;
  e.preventDefault();
  e.dataTransfer.dropEffect='copy';
  ui.drop.classList.add('is-over');
});
ui.drop.addEventListener('dragleave',e => {
  if (!e.relatedTarget || !ui.drop.contains(e.relatedTarget)) ui.drop.classList.remove('is-over');
});
ui.drop.addEventListener('drop',e => {
  if (dragging?.from!=='shelf' || locked()) return;
  e.preventDefault();
  const id=dragging.id;
  endDrag();
  change(id,1);
});
floor.addEventListener('dragover',e => {
  if (dragging?.from!=='basket' || locked()) return;
  e.preventDefault();
  e.dataTransfer.dropEffect='move';
  floor.classList.add('is-return');
});
floor.addEventListener('dragleave',e => {
  if (!e.relatedTarget || !floor.contains(e.relatedTarget)) floor.classList.remove('is-return');
});
floor.addEventListener('drop',e => {
  if (dragging?.from!=='basket' || locked()) return;
  e.preventDefault();
  const id=dragging.id;
  endDrag();
  change(id,-1);
});
ui.query.addEventListener('input',renderShelf);

async function call(action, payload={}) {
  if (demo) {
    if (action==='balance') return {ok:true,totals:{...demoBalance}};
    if (action==='checkout') {
      const price=Object.entries(payload.cart).reduce((sum,[id,n])=>sum+products.get(id).price*n,0);
      if(demoBalance[payload.method]<price)return {ok:false,message:'Ikke nok på saldoen.'};
      demoBalance[payload.method]-=price;
      return {ok:true,delivered:payload.cart,charged:price,method:payload.method,reference:'DEMO'};
    }
    return {ok:true};
  }
  const reply=await fetch('https://'+GetParentResourceName()+'/'+action,{
    method:'POST', headers:{'Content-Type':'application/json; charset=UTF-8'},
    body:JSON.stringify(payload), signal:AbortSignal.timeout(action==='balance'?5000:22000),
  });
  if (!reply.ok) throw new Error('NUI '+reply.status);
  return reply.json();
}

function show(next) {
  shop=next;
  iconCache.clear();
  cart=new Map();
  products=new Map(next.products.map(item => [item.id,item]));
  order=1;
  section='';
  totals={};
  closePayment(true);
  held=undefined;
  busy=false;
  const theme=Object.hasOwn(themes,next.theme)?next.theme:'market';
  const skin=themes[theme];
  ui.shop.dataset.theme=theme;
  byId('store-logo').src='assets/'+skin.logo;
  ui.kicker.textContent=skin.kicker;
  ui['shelf-title'].textContent=skin.title;
  if (theme==='armory' && next.name==='Ammu-Nation') {
    ui.name.replaceChildren(byId('armory-title').content.cloneNode(true));
    ui.name.setAttribute('aria-label','AMMU ★ NATION');
  } else {
    ui.name.textContent=next.name;
    ui.name.removeAttribute('aria-label');
  }
  ui.district.textContent=next.district;
  ui.query.value='';
  ui.shop.hidden=false;
  endDrag();
  message();
  renderFilters();
  renderShelf();
  renderMethods();
  renderCart();
}
function hide() {
  closePayment(true);
  ui.shop.hidden=true;
  shop=undefined;
  cart.clear();
  held=undefined;
  busy=false;
  endDrag();
}
window.addEventListener('message',e => {
  if (e.data?.type==='open' && e.data.shop?.ok) show(e.data.shop);
  if (e.data?.type==='close') hide();
});
async function dismiss() {
  if (!shop || busy) return;
  try { if ((await call('close')).ok) hide(); }
  catch { message('Kunne ikke lukke menuen. Prøv igen.',true); }
}
document.addEventListener('keydown',e => {
  if(e.key==='Escape'){
    e.preventDefault();
    if(dialog.open)closePayment();
    else dismiss();
  }
});
dialog.addEventListener('cancel',e=>{e.preventDefault();closePayment();});
ui['dialog-close'].addEventListener('click',()=>closePayment());
ui.close.addEventListener('click',dismiss);
ui.buy.addEventListener('click',openPayment);
ui.clear.addEventListener('click',()=>{
  if(locked())return;
  cart.clear();
  message('Kurven er tømt.');
  renderCart();
});
ui.confirm.addEventListener('click',()=>{const method=held?.method||selected;if(method)pay(method);});
async function pay(method) {
  if (!shop || !dialog.open || busy || (!held && (!qty()||!shop.payment[method]||balanceLoading||balancePaused(method)))) return;
  const checkoutShop=shop;
  held ||= {session:shop.session,order,method,cart:Object.fromEntries(cart)};
  busy=true;
  message('Behandler din betaling …');
  renderMethods();
  renderCart();
  try {
    const result=await call('checkout',held);
    if (shop!==checkoutShop) return;
    if (typeof result?.ok !== 'boolean') throw new Error('Uklart svar');
    if (result.retry) return message(result.message||'Kassen svarer ikke. Prøv igen.',true);
    if (result.reopen) {
      held=undefined;
      cart.clear();
      closePayment(true);
      return message(result.message,true);
    }
    order++;
    held=undefined;
    if (result.review) { cart.clear(); closePayment(true); }
    if (result.ok) {
      const paidWith=(result.method||method)==='cash'?'kontant':'med kort';
      closePayment(true);
      for (const [id,n] of Object.entries(result.delivered||{})) {
        const left=(cart.get(id)||0)-n;
        if(left>0) cart.set(id,left);
        else cart.delete(id);
      }
      message(result.partial
        ? `Betalt ${money(result.charged)}. ${money(result.refunded)} tilbage for varer, der ikke kunne leveres. Kvitt. ${result.reference}.`
        : `Betalt ${money(result.charged)} ${paidWith}. Se dine varer i dit inventory. Kvitt. ${result.reference}.`);
    } else message(result.message||'Betalingen blev afvist.',true);
  } catch {
    if (shop===checkoutShop) message('Kassen svarede ikke. Tryk ”Tjek betalingen igen”.',true);
  } finally {
    if (shop===checkoutShop) { busy=false; if(dialog.open)renderMethods(); renderCart(); }
  }
}

if (demo) {
  const view=new URLSearchParams(location.search).get('theme');
  const theme=Object.hasOwn(themes,view)?view:'market';
  const samples={
  "grow": [["watering_can","Vandkande","",250,"Haveudstyr"],["fertilizer","Gødning","",150,"Gødning"]],
  "market": [
    [
      "rullepapir",
      "Rullepapir",
      "",
      10,
      "Diverse",
      "bag"
    ],
    [
      "pose",
      "Pose",
      "",
      50,
      "Diverse",
      "bag"
    ],
    [
      "strips",
      "Strips",
      "",
      50,
      "Diverse",
      "bag"
    ],
    [
      "tacos",
      "Tacos",
      "",
      20,
      "Mad & Snacks",
      "hotdog"
    ],
    [
      "sandwich",
      "Sandwich",
      "",
      35,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "kebab",
      "Kebab",
      "",
      50,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "pdonut",
      "Donut",
      "",
      50,
      "Mad & Snacks",
      "donut"
    ],
    [
      "chipssalt",
      "Saltchips",
      "",
      50,
      "Mad & Snacks",
      "chips"
    ],
    [
      "tosti",
      "Tosti",
      "",
      50,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "snikkel_candy",
      "Snikkel Candy",
      "",
      50,
      "Mad & Snacks",
      "snack"
    ],
    [
      "coffee",
      "Kaffe",
      "",
      20,
      "Drikkevarer",
      "coffee"
    ],
    [
      "orangejuice",
      "Appelsinjuice",
      "",
      15,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "gocagola",
      "Goca Gola",
      "",
      20,
      "Drikkevarer",
      "cola"
    ],
    [
      "milk",
      "Mælk",
      "",
      5,
      "Drikkevarer",
      "water"
    ],
    [
      "water",
      "Vand",
      "",
      20,
      "Drikkevarer",
      "water"
    ],
    [
      "sprunk",
      "Sprunk",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "green_tea_lemonade",
      "Grøn te-lemonade",
      "",
      50,
      "Drikkevarer",
      "coffee"
    ],
    [
      "manman_strawberry",
      "ManMan Jordbær",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_mango",
      "ManMan Mango",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "manman_grenade",
      "ManMan Granatæble",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_dragon_fruit",
      "ManMan Dragefrugt",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_coconut",
      "ManMan Kokos",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "whiskey",
      "Whiskey",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "vodka",
      "Vodka",
      "",
      5,
      "Alkohol",
      "water"
    ],
    [
      "beer",
      "Øl",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "beer_pindayho",
      "Pindayho Beer",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "beer_dignity",
      "Dignity Beer",
      "",
      50,
      "Alkohol",
      "cola"
    ]
  ],
  "gas": [
    [
      "rullepapir",
      "Rullepapir",
      "",
      10,
      "Diverse",
      "bag"
    ],
    [
      "pose",
      "Pose",
      "",
      50,
      "Diverse",
      "bag"
    ],
    [
      "strips",
      "Strips",
      "",
      50,
      "Diverse",
      "bag"
    ],
    [
      "tacos",
      "Tacos",
      "",
      20,
      "Mad & Snacks",
      "hotdog"
    ],
    [
      "sandwich",
      "Sandwich",
      "",
      35,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "kebab",
      "Kebab",
      "",
      50,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "pdonut",
      "Donut",
      "",
      50,
      "Mad & Snacks",
      "donut"
    ],
    [
      "chipssalt",
      "Saltchips",
      "",
      50,
      "Mad & Snacks",
      "chips"
    ],
    [
      "tosti",
      "Tosti",
      "",
      50,
      "Mad & Snacks",
      "sandwich"
    ],
    [
      "snikkel_candy",
      "Snikkel Candy",
      "",
      50,
      "Mad & Snacks",
      "snack"
    ],
    [
      "coffee",
      "Kaffe",
      "",
      20,
      "Drikkevarer",
      "coffee"
    ],
    [
      "orangejuice",
      "Appelsinjuice",
      "",
      15,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "gocagola",
      "Goca Gola",
      "",
      20,
      "Drikkevarer",
      "cola"
    ],
    [
      "milk",
      "Mælk",
      "",
      5,
      "Drikkevarer",
      "water"
    ],
    [
      "water",
      "Vand",
      "",
      20,
      "Drikkevarer",
      "water"
    ],
    [
      "sprunk",
      "Sprunk",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "green_tea_lemonade",
      "Grøn te-lemonade",
      "",
      50,
      "Drikkevarer",
      "coffee"
    ],
    [
      "manman_strawberry",
      "ManMan Jordbær",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_mango",
      "ManMan Mango",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "manman_grenade",
      "ManMan Granatæble",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_dragon_fruit",
      "ManMan Dragefrugt",
      "",
      50,
      "Drikkevarer",
      "cola"
    ],
    [
      "manman_coconut",
      "ManMan Kokos",
      "",
      50,
      "Drikkevarer",
      "sprunk"
    ],
    [
      "whiskey",
      "Whiskey",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "vodka",
      "Vodka",
      "",
      5,
      "Alkohol",
      "water"
    ],
    [
      "beer",
      "Øl",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "beer_pindayho",
      "Pindayho Beer",
      "",
      50,
      "Alkohol",
      "cola"
    ],
    [
      "beer_dignity",
      "Dignity Beer",
      "",
      50,
      "Alkohol",
      "cola"
    ]
  ],
  "dollar": [
    [
      "acetone",
      "Acetone",
      "",
      1400,
      "Diverse"
    ],
    [
      "bag",
      "Taske",
      "",
      25000,
      "Diverse"
    ],
    [
      "rullepapir",
      "Rullepapir",
      "",
      10,
      "Diverse"
    ],
    [
      "hackerdevice",
      "Hacker Device",
      "",
      20000,
      "Elektronik"
    ],
    [
      "virus",
      "Virus",
      "",
      20000,
      "Elektronik"
    ],
    [
      "svejser",
      "Svejser",
      "",
      20000,
      "Værktøj"
    ],
    [
      "strips",
      "Strips",
      "",
      50,
      "Diverse"
    ],
    [
      "pose",
      "Pose",
      "",
      50,
      "Diverse"
    ],
    [
      "papkasse",
      "Papkasse",
      "",
      170,
      "Diverse"
    ],
    [
      "lockpick",
      "Dirk",
      "",
      9000,
      "Værktøj"
    ],
    [
      "spray",
      "Spray",
      "",
      450,
      "Diverse"
    ],
    [
      "spray_remover",
      "Sprayfjerner",
      "",
      1750,
      "Diverse"
    ],
    [
      "advanced_lockpick",
      "Avanceret dirk",
      "",
      10000,
      "Værktøj"
    ],
    [
      "safecracker",
      "Safecracker",
      "",
      25000,
      "Værktøj"
    ]
  ],
  "digital": [
    [
      "iphone",
      "iPhone",
      "",
      20000,
      "Telefoner"
    ],
    [
      "oneplus",
      "OnePlus",
      "",
      12000,
      "Telefoner"
    ],
    [
      "samsung",
      "Samsung",
      "",
      8500,
      "Telefoner"
    ],
    [
      "radio",
      "Radio",
      "",
      7500,
      "Kommunikation"
    ]
  ],
  "armory": [
    [
      "WEAPON_KNIFE",
      "Kniv",
      "",
      7500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_SWITCHBLADE",
      "Springkniv",
      "",
      9000,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_HATCHET",
      "Økse",
      "",
      2500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_MACHETE",
      "Machete",
      "",
      12000,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_BAT",
      "Baseballbat",
      "",
      4500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_CROWBAR",
      "Koben",
      "",
      1500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_GOLFCLUB",
      "Golfkølle",
      "",
      1000,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_WRENCH",
      "Skruenøgle",
      "",
      1500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_HAMMER",
      "Hammer",
      "",
      1500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_POOLCUE",
      "Billardkø",
      "",
      1000,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_FLASHLIGHT",
      "Lommelygte",
      "",
      5000,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_KNUCKLE",
      "Knojern",
      "",
      2500,
      "Nærkamp & udstyr"
    ],
    [
      "WEAPON_DAGGER",
      "Dolk",
      "",
      8500,
      "Nærkamp & udstyr"
    ]
  ]
};
  show({
    name:({market:'Supermarked',armory:'Ammu-Nation',gas:'LTD Gasoline',dollar:'Dollar Pills',digital:'DigitalDen',grow:'Dirt & Grow'})[theme],
    district:'Visning uden FiveM',session:1,currency:'$',ok:true,theme,
    maxItem:20,maxBasket:50,payment:{cash:true,bank:true},
    products:samples[theme].map(([id,label,detail,price,section,art])=>({id,label,detail,price,section,art})),
  });
}
