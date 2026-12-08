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
  // Shared store for the public test: the separate products Supabase project, publishable key only.
  // All calls are RPCs (db/001_khatma.sql); the member secret is this browser's uid.
  function SupabaseStore(cfg) {
    var self = this;
    function rpc(fn, args) {
      return fetch(cfg.url + "/rest/v1/rpc/" + fn, {
        method: "POST", headers: { "Content-Type": "application/json", apikey: cfg.key, Authorization: "Bearer " + cfg.key },
        body: JSON.stringify(args)
      }).then(function (r) { if (!r.ok) throw new Error("server " + r.status); return r.json(); });
    }
    function visited(id) { var v = JSON.parse(localStorage.getItem("khatma.visited") || "[]"); if (v.indexOf(id) < 0) { v.unshift(id); localStorage.setItem("khatma.visited", JSON.stringify(v.slice(0, 30))); } }
    function shape(k, uid) {
      if (!k) return null;
      return { id: k.id, title: k.title, intent: k.intent, deadline: k.deadline || "", owner: k.is_owner ? uid : "other",
        interested: k.noted ? (function () { var o = {}; o[uid] = 1; return o; })() : null,
        parts: k.parts.map(function (p) { return { n: p.n, name: p.name, done: p.done, holder: p.mine ? uid : p.holder_key }; }) };
    }
    self.uid = LocalStore.uid;
    self.create = function (o) { return rpc("khatma_create", { p_title: o.title, p_intent: o.intent, p_deadline: o.deadline || null, p_secret: self.uid() }).then(function (id) { visited(id); return id; }); };
    self.get = function (id) { return rpc("khatma_get", { p_id: id, p_secret: self.uid() }).then(function (k) { if (k) visited(id); return shape(k, self.uid()); }); };
    self.mine = function () {
      var ids = JSON.parse(localStorage.getItem("khatma.visited") || "[]");
      return Promise.all(ids.map(self.get)).then(function (l) { return l.filter(Boolean); });
    };
    function must(ok) { if (!ok) throw new Error("taken"); return ok; }
    self.claim = function (id, n, uid, name) { return rpc("khatma_claim", { p_id: id, p_n: n, p_secret: uid, p_name: name }).then(must); };
    self.release = function (id, n, uid) { return rpc("khatma_release", { p_id: id, p_n: n, p_secret: uid }).then(must); };
    self.setDone = function (id, n, uid, done) { return rpc("khatma_set_done", { p_id: id, p_n: n, p_secret: uid, p_done: done }).then(must); };
    self.interest = function (id, uid, contact) { return rpc("khatma_interest_add", { p_id: id, p_secret: uid, p_contact: contact }); };
    // Poll while the page is visible so members see each other's claims.
    self.subscribe = function (fn) { setInterval(function () { if (!document.hidden) fn(); }, 8000); };
  }

  var cfg = window.KHATMA_CONFIG;
  window.Store = cfg && cfg.url && cfg.key ? new SupabaseStore(cfg) : LocalStore;
})();
