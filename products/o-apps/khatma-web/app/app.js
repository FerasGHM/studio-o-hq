/* ختمتنا معًا: group khatma prototype. */
(function () {
  "use strict";
  var S = window.Store, uid = S.uid(), root = document.getElementById("app");
  var current = null;

  function participants(n) { return n === 1 ? "مشارك واحد" : n === 2 ? "مشاركان" : n <= 10 ? ar(n) + " مشاركين" : ar(n) + " مشاركًا"; }
  function ar(n) { return String(n).replace(/[0-9]/g, function (d) { return "٠١٢٣٤٥٦٧٨٩"[d]; }); }
  function el(tag, attrs, kids) {
    var n = document.createElement(tag);
    if (attrs) Object.keys(attrs).forEach(function (k) {
      if (k === "class") n.className = attrs[k];
      else if (k === "text") n.textContent = attrs[k];
      else if (k.slice(0, 2) === "on") n.addEventListener(k.slice(2), attrs[k]);
      else n.setAttribute(k, attrs[k]);
    });
    (kids || []).forEach(function (c) { if (c) n.appendChild(typeof c === "string" ? document.createTextNode(c) : c); });
    return n;
  }
  function render(nodes) { root.innerHTML = ""; nodes.forEach(function (n) { if (n) root.appendChild(n); }); }
  function myName() { return localStorage.getItem("khatma.name") || ""; }
  function top() { return el("div", { class: "top" }, [el("a", { class: "logo", href: "#/", text: "ختمتنا معًا", style: "text-decoration:none" }), null]); }
  function link(id) { return location.href.split("#")[0] + "#/k/" + id; }
  function fmtDate(s) { if (!s) return ""; var d = new Date(s + "T00:00:00"); return ar(d.getDate()) + "/" + ar(d.getMonth() + 1); }

  // ---------- home ----------
  function home() {
    S.mine(uid).then(function (list) {
      var title = el("input", { id: "title", placeholder: "مثال: ختمة عائلة أبو أحمد في رمضان", maxlength: "60" });
      var intent = el("input", { id: "intent", placeholder: "اختياري، مثال: عن روح جدّنا رحمه الله", maxlength: "80" });
      var deadline = el("input", { id: "deadline", type: "date" });
      var name = el("input", { id: "name", placeholder: "اسمك كما يراه المشاركون", value: myName(), maxlength: "30" });
      render([
        top(),
        el("div", { class: "card" }, [
          el("h1", { text: "ختمة جماعية في دقيقة" }),
          el("p", { class: "muted", text: "أنشئ الختمة وأرسل الرابط في مجموعة الواتساب. كل مشارك يختار جزءه بلمسة، بلا تسجيل ولا تحميل." }),
          el("label", { for: "title", text: "اسم الختمة" }), title,
          el("label", { for: "intent", text: "النية" }), intent,
          el("label", { for: "deadline", text: "موعد الختم" }), deadline,
          el("label", { for: "name", text: "اسمك" }), name,
          el("button", { class: "btn btn-primary", onclick: function () {
            if (!title.value.trim()) { title.focus(); title.setAttribute("aria-invalid", "true"); return; }
            if (name.value.trim()) localStorage.setItem("khatma.name", name.value.trim());
            S.create({ title: title.value.trim(), intent: intent.value.trim(), deadline: deadline.value, owner: uid })
              .then(function (id) { location.hash = "#/k/" + id + "?new=1"; });
          } }, ["أنشئ الختمة"])
        ]),
        list.length ? el("div", { class: "card list" }, [el("h2", { text: "ختماتي" })].concat(list.map(function (k) {
          var d = k.parts.filter(function (p) { return p.done; }).length;
          return el("a", { href: "#/k/" + k.id, text: k.title + " · " + ar(d) + "/" + ar(30) });
        }))) : null,
        el("p", { class: "note", text: "نسخة تجريبية. لا نعرض نص المصحف؛ زر القراءة يفتح الجزء في Quran.com." })
      ]);
    });
  }

  // ---------- board ----------
  function board(id, isNew) {
    S.get(id).then(function (k) {
      if (!k) { render([top(), el("div", { class: "card" }, [el("h2", { text: "لم نجد هذه الختمة" }), el("a", { href: "#/", text: "أنشئ ختمة جديدة" })])]); return; }
      current = k;
      var done = k.parts.filter(function (p) { return p.done; }).length;
      var claimed = k.parts.filter(function (p) { return p.holder; }).length;
      var people = {}; k.parts.forEach(function (p) { if (p.holder) people[p.holder] = 1; });
      var cells = k.parts.map(function (p) {
        var cls = "juz" + (p.done ? " done" : p.holder === uid ? " mine" : p.holder ? " claimed" : "");
        var label = p.done ? "✓ " + (p.name || "") : p.holder ? p.name : "متاح";
        return el("button", { class: cls, "aria-label": "الجزء " + p.n + "، " + label, onclick: function () { sheet(k, p); } },
          [el("b", { text: ar(p.n) }), el("small", { text: label })]);
      });
      var complete = done === 30;
      render([
        top(),
        el("div", { class: "card" }, [
          el("h1", { text: k.title }),
          k.intent ? el("div", { class: "intent", text: k.intent }) : null,
          el("div", { class: "progress" }, [el("div", { style: "width:" + (100 * done / 30) + "%" })]),
          el("div", { class: "muted", text: "تمّ " + ar(done) + " من " + ar(30) + " جزءًا · محجوز " + ar(claimed) + " · المشاركون " + ar(Object.keys(people).length) + (k.deadline ? " · الختم " + fmtDate(k.deadline) : "") })
        ]),
        isNew ? el("div", { class: "card" }, [
          el("h2", { text: "الختمة جاهزة. شاركها الآن" }),
          el("p", { class: "muted", text: "أرسل الرابط في مجموعة العائلة أو الأصدقاء، وكل واحد يختار جزءه." }),
          shareButtons(k)
        ]) : null,
        complete ? completion(k, Object.keys(people).length) : null,
        el("div", { class: "card" }, [
          el("div", { class: "grid" }, cells),
          el("div", { class: "legend" }, [
            el("span", {}, [el("i", { style: "background:#fff" }), "متاح"]),
            el("span", {}, [el("i", { style: "background:var(--mine-bg);border-color:var(--mine)" }), "حجزي"]),
            el("span", {}, [el("i", { style: "background:var(--brand-2)" }), "محجوز"]),
            el("span", {}, [el("i", { style: "background:var(--done-bg);border-color:var(--done)" }), "تمّ"])
          ])
        ]),
        !isNew ? el("div", { class: "card" }, [shareButtons(k)]) : null,
        k.owner === uid ? premium(k) : null,
        el("p", { class: "note", text: "نسخة تجريبية. لا نعرض نص المصحف؛ زر القراءة يفتح الجزء في Quran.com." })
      ]);
    });
  }

  function shareButtons(k) {
    var text = "شاركونا ختمة «" + k.title + "»" + (k.intent ? " " + k.intent : "") + ". اختر جزءك من هنا: " + link(k.id);
    return el("div", { class: "row" }, [
      el("a", { class: "btn btn-wa", href: "https://wa.me/?text=" + encodeURIComponent(text), target: "_blank", rel: "noopener", style: "text-align:center;text-decoration:none" }, ["أرسل في واتساب"]),
      el("button", { class: "btn btn-ghost", onclick: function (e) {
        var b = e.currentTarget;
        (navigator.clipboard ? navigator.clipboard.writeText(link(k.id)) : Promise.reject()).then(function () { b.textContent = "تمّ النسخ"; }, function () { b.textContent = link(k.id); });
      } }, ["انسخ الرابط"])
    ]);
  }

  function premium(k) {
    var noted = k.interested && k.interested[uid];
    return el("div", { class: "card" }, [
      el("h2", { text: "قريبًا: باقة المنظِّم" }),
      el("p", { class: "muted", text: "ختمات متعددة في وقت واحد، ختمة شهرية متكررة، صفحة ختمة لذكرى من نحب، وبطاقة ختم باسم العائلة. لم تُطلق بعد، والسعر المتوقع ٤٩ ريالًا في السنة." }),
      noted ? el("p", { text: "شكرًا، سنراسلك عند إطلاقها إن شاء الله." }) : contactForm(k)
    ]);
  }

  function contactForm(k) {
    var inp = el("input", { type: "text", inputmode: "email", placeholder: "بريدك أو رقم واتساب", "aria-label": "بريدك أو رقم واتساب", maxlength: "60" });
    return el("div", {}, [inp, el("button", { class: "btn btn-ghost", onclick: function () {
      var v = inp.value.trim();
      if (!/^\S+@\S+\.\S+$/.test(v) && !/^\+?[0-9 ]{8,16}$/.test(v)) { inp.focus(); inp.setAttribute("aria-invalid", "true"); return; }
      S.interest(k.id, uid, v).then(function () { board(k.id); });
    } }, ["أعلمني عند الإطلاق"]),
      el("p", { class: "muted", text: "نستخدمه لهذا الإشعار فقط." })]);
  }

  function sheet(k, p) {
    var close = function () { bd.remove(); sh.remove(); };
    var actions = [];
    var mine = p.holder === uid;
    if (!p.holder) {
      var nm = el("input", { placeholder: "اسمك", value: myName(), maxlength: "30", "aria-label": "اسمك" });
      actions.push(el("p", { class: "muted", text: "سيظهر اسمك للمشاركين على هذا الجزء." }), nm,
        el("button", { class: "btn btn-primary", onclick: function () {
          var n = nm.value.trim(); if (!n) { nm.focus(); return; }
          localStorage.setItem("khatma.name", n);
          S.claim(k.id, p.n, uid, n).then(function () { close(); board(k.id); }, function () { close(); board(k.id); alertLine("سبقك أحدهم إلى هذا الجزء. اختر جزءًا آخر."); });
        } }, ["أحجز الجزء " + ar(p.n)]));
    } else if (mine) {
      actions.push(
        el("a", { class: "btn btn-ghost", href: "https://quran.com/juz/" + p.n, target: "_blank", rel: "noopener", style: "text-align:center;text-decoration:none" }, ["اقرأ الجزء " + ar(p.n) + " في Quran.com"]),
        el("button", { class: "btn btn-primary", onclick: function () { S.setDone(k.id, p.n, uid, !p.done).then(function () { close(); board(k.id); }); } }, [p.done ? "تراجع: لم أُتمّه بعد" : "أتممتُ قراءته"]),
        el("button", { class: "btn btn-ghost", onclick: function () { S.release(k.id, p.n, uid).then(function () { close(); board(k.id); }); } }, ["إلغاء الحجز"]));
    } else {
      actions.push(el("p", { text: (p.done ? "أتمّه " : "يقرؤه ") + p.name + "." }));
      if (k.owner === uid && !p.done) actions.push(el("button", { class: "btn btn-ghost", onclick: function () { S.release(k.id, p.n, uid).then(function () { close(); board(k.id); }); } }, ["تحرير الجزء (للمنظِّم)"]));
    }
    var bd = el("div", { class: "backdrop", onclick: close });
    var sh = el("div", { class: "sheet", role: "dialog", "aria-label": "الجزء " + p.n }, [el("h2", { text: "الجزء " + ar(p.n) })].concat(actions, [el("button", { class: "btn btn-ghost", onclick: close }, ["إغلاق"])]));
    document.body.appendChild(bd); document.body.appendChild(sh);
  }

  function alertLine(t) { root.insertBefore(el("div", { class: "card", role: "alert", text: t, style: "border-color:#c9a14a" }), root.children[1] || null); }

  function completion(k, people) {
    var c = el("canvas", { width: "1080", height: "1350", "aria-label": "بطاقة الختم" });
    drawCard(c, k, people);
    return el("div", { class: "card" }, [
      el("h2", { text: "تمّت الختمة بفضل الله" }), c,
      el("button", { class: "btn btn-primary", onclick: function () {
        c.toBlob(function (b) {
          var f = new File([b], "khatma.png", { type: "image/png" });
          if (navigator.canShare && navigator.canShare({ files: [f] })) navigator.share({ files: [f], text: "تمّت ختمة «" + k.title + "»" });
          else { var a = el("a", { href: URL.createObjectURL(b), download: "khatma.png" }); a.click(); }
        });
      } }, ["شارك بطاقة الختم"])
    ]);
  }

  function drawCard(c, k, people) {
    var x = c.getContext("2d"), W = 1080, H = 1350;
    var g = x.createLinearGradient(0, 0, 0, H); g.addColorStop(0, "#1d4e5f"); g.addColorStop(1, "#123540");
    x.fillStyle = g; x.fillRect(0, 0, W, H);
    // eight-point star border motif
    x.strokeStyle = "rgba(180,138,60,.55)"; x.lineWidth = 3;
    for (var i = 0; i < 12; i++) { star(x, 90 + i * 82, 90, 26); star(x, 90 + i * 82, H - 90, 26); }
    x.strokeRect(60, 150, W - 120, H - 300);
    x.direction = "rtl"; x.textAlign = "center"; x.fillStyle = "#f5e6c4";
    x.font = "700 64px Amiri, serif"; x.fillText("تمّت الختمة بفضل الله", W / 2, 420);
    x.fillStyle = "#ffffff"; x.font = "700 56px 'IBM Plex Sans Arabic', sans-serif"; wrap(x, k.title, W / 2, 560, 860, 72);
    if (k.intent) { x.fillStyle = "#e0c58a"; x.font = "700 46px Amiri, serif"; wrap(x, k.intent, W / 2, 720, 860, 60); }
    x.fillStyle = "#cfe0e5"; x.font = "500 40px 'IBM Plex Sans Arabic', sans-serif";
    x.fillText(ar(30) + " جزءًا · " + participants(people), W / 2, 920);
    x.fillText(new Date().toLocaleDateString("ar-SA-u-ca-islamic-umalqura", { day: "numeric", month: "long", year: "numeric" }), W / 2, 990);
    x.fillStyle = "rgba(255,255,255,.6)"; x.font = "400 30px 'IBM Plex Sans Arabic', sans-serif"; x.fillText("ختمتنا معًا", W / 2, H - 190);
  }
  function star(x, cx, cy, r) { x.save(); x.translate(cx, cy); for (var j = 0; j < 2; j++) { x.rotate(Math.PI / 4); x.strokeRect(-r / 1.5, -r / 1.5, r * 1.33, r * 1.33); } x.restore(); }
  function wrap(x, t, cx, y, max, lh) {
    var words = t.split(" "), line = "", lines = [];
    words.forEach(function (w) { var test = line ? line + " " + w : w; if (x.measureText(test).width > max && line) { lines.push(line); line = w; } else line = test; });
    lines.push(line); lines.slice(0, 2).forEach(function (l, i) { x.fillText(l, cx, y + i * lh); });
  }

  function route() {
    var h = location.hash.replace(/^#/, "") || "/";
    var m = h.match(/^\/k\/([a-z0-9]+)(\?new=1)?/);
    if (m) board(m[1], !!m[2]); else home();
  }
  S.subscribe(function () { if (current) route(); });
  window.addEventListener("hashchange", route);
  route();
})();
