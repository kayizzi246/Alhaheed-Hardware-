/**
 * Opening the page again by itself when the panel's own files did not
 * arrive: somebody opened it in the minute it was being updated, or the
 * line dropped.
 *
 * Plain script in the head, before any file is asked for, because it has
 * to work when none of them comes. `window.__ahAgain()` opens the page
 * again and says true; after two times in a minute it says false, so a
 * page that cannot open never goes round and round.
 *
 * The browser holds this script back until the stylesheet is in, so a file
 * can have failed before it runs: it looks back at those first.
 *
 * It acts by itself only until the panel has started (`__ahUp`, set by
 * components/Splash.js). After that a reload could lose what somebody is
 * typing, and components/Trouble.js decides.
 */
export const AGAIN_SCRIPT = `(function(){
var K='ah-again',OURS=/\\/_next\\/static\\/.*\\.js/;
window.__ahAgain=function(){
if(window.__ahGoing)return true;
if(navigator.onLine===false)return false;
var s,now=Date.now();
try{s=JSON.parse(sessionStorage.getItem(K))}catch(e){}
if(!s||now-s.at>60000)s={n:0};
if(s.n>=2)return false;
s={n:s.n+1,at:now};
try{sessionStorage.setItem(K,JSON.stringify(s))}catch(e){return false}
window.__ahGoing=true;
setTimeout(function(){location.reload()},s.n===1?700:3000);
return true};
function stuck(){
if(!document.body||!document.getElementById('ah-splash')){document.addEventListener('DOMContentLoaded',stuck,{once:true});return}
if(window.__ahStuck)window.__ahStuck()}
function lost(){if(!window.__ahAgain())stuck()}
window.addEventListener('error',function(e){
var t=e.target;
if(!window.__ahUp&&t&&t.tagName==='SCRIPT'&&OURS.test(t.src||''))lost()},true);
try{performance.getEntriesByType('resource').some(function(r){
if(OURS.test(r.name)&&(r.responseStatus===0||r.responseStatus>=400)){lost();return true}})}catch(e){}
})();`;
