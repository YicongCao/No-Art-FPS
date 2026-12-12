// Contract test for the actual Web shell bridge, without a browser or Godot.
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';
import assert from 'node:assert/strict';
const shell=readFileSync(new URL('../web/shell.html',import.meta.url),'utf8');
const titleScript=shell.match(/<script>\s*(const titleSelectionKey=[\s\S]*?)<\/script>/)[1];
for(const art of [undefined,'cinema-metal-1']){
  const image='UklGRabc';
  let href='title-background.webp';
  const background={addEventListener(){},setAttribute(key,value){if(key==='href')href=value;}};
  const stored=JSON.stringify({id:'last_ferry',art,image});
  const window={localStorage:{getItem:()=>stored}};
  runInNewContext(titleScript,{window,document:{querySelector:()=>background}});
  assert.equal(window.noArtReadTitleSelection(),'last_ferry');
  assert.equal(href,art?`data:image/webp;base64,${image}`:'title-background.webp');
}
const source=shell.match(/<script>\s*(window.noArtMobile=[\s\S]*?)<\/script>/)[1];
class Element {
  handlers={}; listenerOptions={}; style={setProperty(name,value){this[name]=value;}}; dataset={}; hidden=true; classes=new Set();
  classList={add:c=>this.classes.add(c),remove:c=>this.classes.delete(c),toggle:(c,v)=>v?this.classes.add(c):this.classes.delete(c)};
  addEventListener(type,fn,options){(this.handlers[type]??=[]).push(fn);this.listenerOptions[type]=options;}
  setPointerCapture(){}
  setAttribute(name,value){this[name]=value;}
  getAttribute(name){return this[name]??null;}
  querySelectorAll(){return [];}
  focus(){}
  closest(){return this.id?this:null;}
  emit(type,event={}){for(const fn of this.handlers[type]??[])fn({preventDefault(){},...event});}
}
const elements=new Map();
const get=s=>{if(!elements.has(s))elements.set(s,new Element());return elements.get(s);};
for(const id of ['fire','aim','interact','jump','reload','grenade','pause'])get('#'+id).id=id;
const document=new Element();
document.body=new Element();document.documentElement=new Element();document.hidden=false;
document.querySelector=get;document.getElementById=id=>get('#'+id);
document.querySelectorAll=()=>[...elements.values()].filter(e=>e.classes.has('held'));
const window=new Element();
const visualViewport=new Element();
visualViewport.height=390;
window.visualViewport=visualViewport;
const timers=new Map();let nextTimer=0;
const context={window,document,location:{search:'?touch=1'},matchMedia:()=>({matches:false}),URLSearchParams,innerWidth:844,innerHeight:390,screen:{},setTimeout:(fn,ms)=>{timers.set(++nextTimer,{fn,ms});return nextTimer;},clearTimeout:id=>timers.delete(id),console};
let sensorTime=0;
Object.assign(window,{isSecureContext:true,DeviceMotionEvent:{},screen:{orientation:{angle:90}},setTimeout:context.setTimeout,clearTimeout:context.clearTimeout,removeEventListener(type,fn){this.handlers[type]=(this.handlers[type]??[]).filter(item=>item!==fn);}});
// The guided setup is a separate browser module. Keep this bridge check in the
// returning-player settings flow; browser QA exercises the first-use practice.
const stored=new Map([['no-art-gyro-settings',JSON.stringify({preference:true,practicePassed:true})]]);
window.localStorage={getItem:key=>stored.get(key)??null,setItem:(key,value)=>stored.set(key,value)};
const session=new Map();
window.sessionStorage={getItem:key=>session.get(key)??null,setItem:(key,value)=>session.set(key,value)};
context.cancelAnimationFrame=()=>{};
context.requestAnimationFrame=()=>0;
context.performance={now:()=>sensorTime};
runInNewContext(readFileSync(new URL('../web/gyro.js',import.meta.url),'utf8'),context);
runInNewContext(readFileSync(new URL('../web/gyro-setup.js',import.meta.url),'utf8').replace('export function setupGyroPanel','function setupGyroPanel'),context);
context.loadModule=async path=>path.endsWith('gyro-setup.js')?{setupGyroPanel:context.setupGyroPanel}:{};
runInNewContext(source.replaceAll('import(', 'loadModule('),context);
const progressKey='no-art-progress-v1';
stored.set(progressKey,'{malformed');
assert.deepEqual(JSON.parse(window.noArtReadProgress()),{});
window.noArtWriteProgress({achievements:{headshot:7},scores:{score:19,score_last_ferry_v1:32}});
window.noArtWriteProgress({achievements:{headshot:5,first:1,bad:-3},scores:{score:11,score_amusement_park_v1:27}});
assert.deepEqual(JSON.parse(window.noArtReadProgress()),{
  achievements:{headshot:7,first:1},scores:{score:19,score_last_ferry_v1:32,score_amusement_park_v1:27}
});
const writeStorage=window.localStorage.setItem;
window.localStorage.setItem=()=>{throw Error('storage unavailable');};
assert.equal(window.noArtWriteProgress({achievements:{first:1}}),'');
window.localStorage.setItem=writeStorage;
const ui=get('#touch-ui');
assert.equal(window.noArtHasControlInset(),false);
assert.equal(ui.style['--control-inset'],'0px');
window.noArtSetControlInset(80);
assert.equal(stored.has('no-art-control-inset'),false);
context.innerWidth=1180;context.innerHeight=820;window.emit('resize');
assert.equal(window.noArtHasControlInset(),true);
assert.equal(ui.style['--control-inset'],'40px');
window.noArtSetControlInset(112);
assert.equal(ui.style['--control-inset'],'96px');
assert.equal(stored.get('no-art-control-inset'),'96');
context.innerWidth=844;context.innerHeight=390;window.emit('resize');
assert.equal(ui.style['--control-inset'],'0px');
context.innerWidth=1180;context.innerHeight=820;window.emit('resize');
assert.equal(ui.style['--control-inset'],'96px');
context.innerWidth=844;context.innerHeight=390;window.emit('resize');
const read=()=>JSON.parse(window.noArtReadTouch());
const pointer=(type,id,x,y,target=ui)=>ui.emit(type,{pointerId:id,clientX:x,clientY:y,target});
window.noArtState('RUNNING');
pointer('pointerdown',1,100,300);pointer('pointermove',1,130,260);
pointer('pointerdown',2,500,180);pointer('pointermove',2,520,170);
pointer('pointerdown',3,780,300,get('#fire'));
let p=read();assert.equal(p.x,.6);assert.equal(p.y,-.8);assert.equal(p.dx,20);assert.equal(p.dy,-10);assert.equal(p.fire,true);
p=read();assert.equal(p.dx,0);assert.equal(p.dy,0);assert.equal(p.fire,true);
// Two thumbs can move and aim while firing: dragging the fire button also aims.
pointer('pointermove',3,795,280);p=read();assert.equal(p.dx,15);assert.equal(p.dy,-20);assert.equal(p.fire,true);
// A second fire finger must not own/release the first finger's action.
pointer('pointerdown',4,780,300,get('#fire'));pointer('pointerup',4,780,300);assert.equal(read().fire,true);
pointer('pointercancel',3,780,300);assert.equal(read().fire,false);
// Safari's touch event must be canceled while the pointer stream still fires.
assert.equal(ui.listenerOptions.touchstart.passive,false);
for(const id of [8,9]){
  let canceled=false;
  pointer('pointerdown',id,780,300,get('#fire'));
  ui.emit('touchstart',{target:get('#fire'),cancelable:true,preventDefault(){canceled=true;}});
  assert.equal(canceled,true);
  assert.equal(read().fire,true);
  pointer('pointerup',id,780,300);
  assert.equal(read().fire,false);
}
pointer('lostpointercapture',1,130,260);assert.equal(read().x,0);
const aim=get('#aim');
pointer('pointerdown',18,710,199,aim);
pointer('pointermove',18,722,190);
pointer('pointerdown',19,780,300,get('#fire'));
pointer('pointermove',19,792,304);
p=read();assert.equal(p.aim,true);assert.equal(p.fire,true);assert.equal(p.dx,24);assert.equal(p.dy,-5);
assert.equal(read().aim,false);
pointer('pointerup',18,710,199);assert.equal(read().fire,true);
pointer('pointerup',19,792,304);
window.noArtSetAim(true);assert.equal(aim['aria-pressed'],'true');
window.noArtSetAim(false);assert.equal(aim['aria-pressed'],'false');
aim.onclick({detail:1});assert.equal(read().aim,false);
aim.onclick({detail:0});assert.equal(read().aim,true);
pointer('pointerdown',20,710,199,aim);
window.emit('blur');p=read();assert.equal(p.aim,false);assert.equal(p.pause,true);
window.emit('focus');
for(const action of ['jump','reload','pause']){pointer('pointerdown',5,700,200,get('#'+action));assert.equal(read()[action],true);assert.equal(read()[action],false);pointer('pointerup',5,700,200);}
window.noArtSetGrenades(3,'roach');
assert.equal(get('#grenade').dataset.stock,'3');
assert.equal(get('#grenade-icon').src,'roach-bomb.svg');
pointer('pointerdown',15,700,200,get('#grenade'));
assert.equal(read().grenade,true);
assert.equal(read().grenade,false);
pointer('pointerup',15,700,200);
window.noArtSetGrenades(0,'comedy');
assert.equal(get('#grenade')['aria-disabled'],'true');
assert.equal(get('#grenade-icon').src,'stink-bomb.svg');
pointer('pointerdown',16,700,200,get('#grenade'));
assert.equal(read().grenade,false);
pointer('pointerdown',6,100,300);pointer('pointermove',6,300,500);p=read();assert.ok(Math.hypot(p.x,p.y)<=1.000001);
context.innerWidth=390;context.innerHeight=844;window.emit('resize');p=read();assert.equal(p.blocked,true);assert.equal(p.x,0);assert.equal(document.body.classes.has('portrait'),true);
context.innerWidth=844;context.innerHeight=390;window.emit('resize');assert.equal(read().blocked,false);
window.emit('blur');assert.equal(read().pause,true);assert.equal(read().pause,false);
document.hidden=true;document.emit('visibilitychange');assert.equal(read().blocked,true);
document.hidden=false;document.emit('visibilitychange');assert.equal(read().blocked,false);
// Background and foreground may both happen before Godot gets another tick.
document.hidden=true;document.emit('visibilitychange');document.hidden=false;document.emit('visibilitychange');assert.equal(read().pause,true);
window.emit('blur');window.emit('resize');assert.equal(read().pause,true);
document.emit('fullscreenchange');assert.equal(read().pause,false);
document.webkitFullscreenElement=document.documentElement;
document.emit('webkitfullscreenchange');assert.equal(read().pause,false);
assert.equal(document.body.classes.has('fullscreen'),true);
document.webkitFullscreenElement=null;
document.emit('webkitfullscreenchange');assert.equal(read().pause,true);
document.emit('fullscreenchange');assert.equal(read().pause,false);
assert.equal(document.body.classes.has('fullscreen'),false);
pointer('pointerdown',7,780,300,get('#fire'));window.noArtState('PAUSED');p=read();assert.equal(p.fire,false);assert.equal(p.x,0);
console.log('MOBILE_INPUT_PASS: simultaneous move/look/fire, ownership, one-shot actions, cancellation, orientation, blur, visibility, fullscreen exit, state reset');

// Fullscreen failure must not create an automatic in-game banner.
const note=get('#immersive-note'),full=get('#immersive');
const canvas=get('#canvas');
window.noArtState('TITLE');
window.navigator={userActivation:{isActive:false}};
let automaticCalls=0;
document.documentElement.requestFullscreen=async()=>{automaticCalls++;throw Error('denied');};
canvas.emit('pointerdown');canvas.emit('pointerup');
assert.equal(automaticCalls,0);
window.navigator.userActivation.isActive=true;
canvas.emit('touchend');canvas.emit('pointerup');
assert.equal(automaticCalls,1);
await Promise.resolve();assert.equal(note.hidden,true);
delete document.documentElement.requestFullscreen;
await full.onclick();assert.equal(note.hidden,false);
assert.equal(note.textContent,'此浏览器暂不支持全屏');
assert.equal([...timers.values()][0].ms,2400);
[...timers.values()][0].fn();assert.equal(note.hidden,true);
window.navigator.userAgent='Version/26.0 Mobile/15E148 Safari/604.1';
await full.onclick();assert.match(note.textContent,/隐藏工具栏/);
window.navigator.userAgent='';
await full.onclick();assert.equal(note.hidden,false);
window.noArtState('LOADING');assert.equal(note.hidden,true);assert.equal(timers.size,0);
window.noArtState('RUNNING');await full.onclick();assert.equal(note.hidden,true);
// A request can reject after a menu transitions into gameplay.
window.noArtState('PAUSED');let rejectFullscreen;
document.documentElement.requestFullscreen=()=>new Promise((_,reject)=>{rejectFullscreen=reject;});
const request=full.onclick();window.noArtState('RUNNING');rejectFullscreen(Error('denied'));
await request;assert.equal(note.hidden,true);assert.equal(timers.size,0);
// Success must also clear an earlier manual hint.
window.noArtState('PAUSED');delete document.documentElement.requestFullscreen;
await full.onclick();assert.equal(note.hidden,false);
document.documentElement.requestFullscreen=async options=>{
  assert.equal(options.navigationUI,'hide');
  document.fullscreenElement=document.documentElement;
};
await full.onclick();assert.equal(note.hidden,true);assert.equal(timers.size,0);
// Automatic Safari guidance follows the visible viewport and stays on the title.
const toolbarTip=get('#toolbar-tip');
const safariAgent='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15) Version/26.0 Safari/605.1.15';
window.navigator={userAgent:safariAgent,maxTouchPoints:5};
document.fullscreenElement=null;
get('#loading').hidden=false;
visualViewport.height=290;
window.noArtState('TITLE');
assert.equal(toolbarTip.hidden,true);
get('#loading').hidden=true;
visualViewport.emit('resize');
assert.equal(toolbarTip.hidden,false);
visualViewport.height=320;visualViewport.emit('resize');
assert.equal(toolbarTip.hidden,true);
visualViewport.height=290;
window.navigator.userAgent=safariAgent+' CriOS/140.0';
visualViewport.emit('resize');
assert.equal(toolbarTip.hidden,true);
window.navigator.userAgent=safariAgent;
context.innerWidth=390;context.innerHeight=844;window.emit('resize');
assert.equal(toolbarTip.hidden,true);
context.innerWidth=844;context.innerHeight=390;window.emit('resize');
assert.equal(toolbarTip.hidden,false);
window.noArtState('RUNNING');
assert.equal(toolbarTip.hidden,true);
window.noArtState('TITLE');
assert.equal(toolbarTip.hidden,false);
get('#toolbar-tip-ignore').onclick();
assert.equal(toolbarTip.hidden,true);
assert.equal(session.get('no-art-ignore-toolbar-tip'),'1');
window.noArtState('TITLE');visualViewport.emit('resize');
assert.equal(toolbarTip.hidden,true);
console.log('SAFARI_TOOLBAR_PASS: short visible viewport, Safari iPad desktop mode, rotation, game state and dismissal');
// SVG child targets resolve to their button, including held feedback.
window.noArtState('RUNNING');const svgChild={closest:()=>get('#fire')};
pointer('pointerdown',9,780,300,svgChild);assert.equal(get('#fire').classes.has('held'),true);
pointer('pointerup',9,780,300,svgChild);assert.equal(get('#fire').classes.has('held'),false);
assert.ok(!/\p{Extended_Pictographic}/u.test(shell),'No emoji graphics in the Web shell');
assert.ok(!/[\u26f6\u2197\u25ce\u2191\u21bb\u2161]/u.test(shell),'Use SVG instead of icon glyphs');
for(const id of ['immersive','gyro-open','fire','jump','reload','pause'])assert.match(shell,new RegExp('id="'+id+'"[^>]*><svg'));
assert.ok(!shell.includes('添加到主屏幕'));
console.log('MOBILE_UI_PASS: SVG controls, silent automatic failure, 2.4s manual hint, state cleanup, late rejection, successful retry');

// Verify the real gyro module feeds the same packet as touch, and death clears it.
window.emit('focus');window.noArtState('PAUSED');await get('#gyro-toggle').onclick();
assert.equal(get('#gyro-title').textContent,'校准体感');
context.innerWidth=390;context.innerHeight=844;window.emit('resize');
await get('#gyro-start').onclick();
assert.equal(get('#gyro-title').textContent,'校准体感');
context.innerWidth=844;context.innerHeight=390;window.emit('resize');
read();
await get('#gyro-start').onclick();
assert.equal(get('#gyro-title').textContent,'保持稳定');
const motion=(alpha=0)=>{sensorTime+=16;window.emit('devicemotion',{rotationRate:{alpha,beta:0,gamma:0}});};
for(let i=0;i<64;i++)motion();
window.noArtState('RUNNING');for(let i=0;i<5;i++)motion(30);
p=read();assert.ok(p.gyroYaw>0);assert.equal(read().gyroYaw,0);
for(let i=0;i<5;i++)motion(30);
p=JSON.parse(window.noArtReadTouch(false));assert.equal(p.gyroYaw,0);
window.noArtState('PAUSED');for(let i=0;i<5;i++)motion(30);assert.equal(read().gyroYaw,0);
await get('#gyro-toggle').onclick();
console.log('GYRO_BRIDGE_PASS: real sensor module, packet consumption, respawn and pause gating');

window.noArtMode('defuse');window.noArtState('RUNNING');
pointer('pointerdown',90,690,230,get('#interact'));
assert.equal(read().interact,true);assert.equal(read().interact,true);
pointer('pointercancel',90,690,230);assert.equal(read().interact,false);
pointer('pointerdown',91,690,230,get('#interact'));
window.emit('blur');assert.equal(read().interact,false);
console.log('DEFUSE_TOUCH_PASS: held interaction, cancel and background release');

// Run the entry flow with real sensor logic and a controllable paint queue.
const gyroFrames=new Map();
let nextFrame=0;
context.requestAnimationFrame=fn=>{gyroFrames.set(++nextFrame,fn);return nextFrame;};
context.cancelAnimationFrame=id=>gyroFrames.delete(id);
function paintGyroFrame(){
  const pending=[...gyroFrames.values()];
  gyroFrames.clear();
  for(const fn of pending)fn(sensorTime);
}
async function calibrateEntry(practicePassed){
  stored.set('no-art-gyro-settings',JSON.stringify({preference:true,practicePassed}));
  let requests=0;
  window.DeviceMotionEvent.requestPermission=async()=>{requests++;return 'granted';};
  const setup=context.setupGyroPanel({
    makeGyro:changed=>window.NoArtGyro.create({changed,now:()=>sensorTime}),
    sync:()=>{},isLandscape:()=>true,isActive:()=>true
  });
  setup.openEntry();
  assert.equal(get('#gyro-panel').dataset.step,'setup');
  await get('#gyro-start').onclick();
  await new Promise(setImmediate);
  assert.equal(requests,1);
  assert.equal(get('#gyro-title').textContent,'保持稳定');
  const ring=get('#gyro-calibration-ring');
  assert.equal(ring.getAttribute('stroke'),'rgb(242, 208, 132)');
  for(let i=0;i<33;i++)motion();
  paintGyroFrame();
  assert.equal(ring.getAttribute('stroke-dashoffset'),'0.488');
  assert.equal(ring.getAttribute('stroke'),'rgb(180, 214, 139)');
  motion(10);
  paintGyroFrame();
  assert.equal(ring.getAttribute('stroke-dashoffset'),'1');
  assert.equal(ring.getAttribute('stroke'),'rgb(242, 208, 132)');
  for(let i=0;i<64;i++)motion();
  assert.equal(setup.gyro.snapshot().ready,true);
  assert.equal(ring.getAttribute('stroke-dashoffset'),'0');
  assert.equal(ring.getAttribute('stroke'),'rgb(120, 220, 145)');
  paintGyroFrame();
  paintGyroFrame();
  return setup;
}
const returning=await calibrateEntry(true);
assert.equal(get('#gyro-panel').hidden,true);
assert.equal(get('#canvas').inert,false);
assert.equal(returning.gyro.snapshot().ready,true);
returning.openSettings();
assert.equal(get('#gyro-practice-again').disabled,false);
get('#gyro-practice-again').onclick();
assert.equal(returning.practicing,true);
get('#gyro-practice-back').onclick();
assert.equal(get('#gyro-panel').dataset.step,'settings');
returning.close();
returning.gyro.disable();
const firstPractice=await calibrateEntry(false);
assert.equal(get('#gyro-panel').hidden,false);
assert.equal(firstPractice.practicing,true);
firstPractice.close();
firstPractice.gyro.disable();
console.log('GYRO_ENTRY_PASS: returning players skip confirmation, first practice and settings shortcut remain available');
