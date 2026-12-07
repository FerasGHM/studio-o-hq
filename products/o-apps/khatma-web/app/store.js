/* Storage adapter. LocalStore keeps everything in this browser (prototype; other tabs sync via the
   storage event). A SupabaseStore with the same methods replaces it for the public test; claim()
   must then be an atomic server-side update ("set holder where holder is null"). */
(function () {
  "use strict";
  var KEY = "khatma.v1";
  function read() { try { return JSON.parse(localStorage.getItem(KEY)) || { k: {} }; } catch (e) { return { k: {} }; } }
  function write(db) { localStorage.setItem(KEY, JSON.stringify(db)); }
  function rid(n) { var a = "abcdefghjkmnpqrstuvwxyz23456789", s = ""; var r = crypto.getRandomValues(new Uint8Array(n)); for (var i = 0; i < n; i++) s += a[r[i] % a.length]; return s; }

  var LocalStore = {
    uid: function () { var u = localStorage.getItem("khatma.uid"); if (!u) { u = rid(12); localStorage.setItem("khatma.uid", u); } return u; },
    create: function (o) {
      var db = read(), id = rid(8), parts = [];
      for (var i = 1; i <= 30; i++) parts.push({ n: i, holder: null, name: null, done: false });
      db.k[id] = { id: id, title: o.title, intent: o.intent || "", deadline: o.deadline || "", owner: o.owner, created: Date.now(), parts: parts, interest: 0 };
      write(db); return Promise.resolve(id);
    },
    get: function (id) { return Promise.resolve(read().k[id] || null); },
    mine: function (uid) {
      var db = read();
      return Promise.resolve(Object.keys(db.k).map(function (k) { return db.k[k]; }).filter(function (k) {
        return k.owner === uid || k.parts.some(function (p) { return p.holder === uid; });
      }).sort(function (a, b) { return b.created - a.created; }));
    },
    _mut: function (id, n, fn) {
      var db = read(), k = db.k[id]; if (!k) return Promise.reject(new Error("not found"));
      var p = k.parts[n - 1]; var err = fn(p, k); if (err) return Promise.reject(new Error(err));
      write(db); return Promise.resolve(k);
    },
    claim: function (id, n, uid, name) {
      return this._mut(id, n, function (p) { if (p.holder && p.holder !== uid) return "taken"; p.holder = uid; p.name = name; });
    },
    release: function (id, n, uid) {
      return this._mut(id, n, function (p, k) { if (p.holder !== uid && k.owner !== uid) return "forbidden"; p.holder = null; p.name = null; p.done = false; });
    },
    setDone: function (id, n, uid, done) {
      return this._mut(id, n, function (p) { if (p.holder !== uid) return "forbidden"; p.done = done; });
    },
    interest: function (id, uid, contact) {
      return this._mut(id, 1, function (p, k) { k.interested = k.interested || {}; k.interested[uid] = { at: Date.now(), contact: contact }; });
    },
    subscribe: function (fn) { window.addEventListener("storage", function (e) { if (e.key === KEY) fn(); }); }
  };
  window.Store = LocalStore;
})();
