/* My Bible, My Time: keeps a copy of the app on the phone so it also opens with no internet.
   The page itself is always fetched fresh when there is a connection; the saved copy is only used when there is none. */
var CACHE = "mbmt-v1";
self.addEventListener("install", function(e){ self.skipWaiting(); });
self.addEventListener("activate", function(e){
  e.waitUntil(caches.keys().then(function(ks){ return Promise.all(ks.filter(function(k){ return k !== CACHE; }).map(function(k){ return caches.delete(k); })); }).then(function(){ return self.clients.claim(); }));
});
self.addEventListener("fetch", function(e){
  var r = e.request, u = new URL(r.url);
  if (r.method !== "GET" || u.origin !== location.origin) return;
  var page = r.mode === "navigate" || /\/(index\.html)?$/.test(u.pathname);
  if (page){
    e.respondWith(fetch(r).then(function(res){
      if (res && res.ok){ var c = res.clone(); caches.open(CACHE).then(function(ch){ ch.put("./", c); }); }
      return res;
    }).catch(function(){ return caches.match("./").then(function(m){ return m || Response.error(); }); }));
    return;
  }
  if (/\/(art|bibles)\/|\.(png|jpg|webp|webmanifest)$/.test(u.pathname)){
    e.respondWith(caches.match(r).then(function(m){
      var net = fetch(r).then(function(res){ if (res && res.ok){ var c = res.clone(); caches.open(CACHE).then(function(ch){ ch.put(r, c); }); } return res; });
      return m || net;
    }));
  }
});
