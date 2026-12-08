/* دُربة: daily adaptive Qudurat practice. Prototype: state in localStorage, no backend. */
(function () {
  "use strict";
  var BANK = window.BANK || [];
  var KEY = "durba.v1";
  var SET_SIZE = 10;
  var TYPE_NAMES = {
    arithmetic: "الحساب", geometry: "الهندسة", algebra: "الجبر", data: "تحليل البيانات", comparison: "المقارنة",
    analogy: "التناظر اللفظي", completion: "إكمال الجمل", contextual_error: "الخطأ السياقي",
    odd_one_out: "الارتباط والاختلاف", reading: "استيعاب المقروء"
  };
  var LETTERS = ["أ", "ب", "ج", "د"];
  // ETEC blueprint weights (verbal share): science 55%, theoretical 75%.
  var VERBAL_SHARE = { science: 0.55, theory: 0.75 };

  var state = load();
  var session = null;
  var root = document.getElementById("app");

  function load() {
    try { var s = JSON.parse(localStorage.getItem(KEY)); if (s && s.v === 1) return s; } catch (e) {}
    return { v: 1, track: "science", eastern: true, stats: {}, items: {}, days: [], sessions: 0 };
  }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

  function digits(s) {
    if (!state.eastern) return String(s);
    return String(s).replace(/(\d)\.(\d)/g, "$1٫$2").replace(/[0-9]/g, function (d) { return "٠١٢٣٤٥٦٧٨٩"[d]; }).replace(/%/g, "٪");
  }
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
  function render(nodes) { root.innerHTML = ""; nodes.forEach(function (n) { if (n) root.appendChild(n); }); window.scrollTo(0, 0); }
  function minutes(n) { return n === 1 ? "دقيقة واحدة" : n === 2 ? "دقيقتين" : n <= 10 ? n + " دقائق" : n + " دقيقة"; }
  function today() { var d = new Date(); return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate(); }

  function mastery(type) {
    var s = state.stats[type] || { a: 0, c: 0 };
    return (s.c + 1) / (s.a + 2); // Laplace-smoothed accuracy
  }
  function streak() {
    var set = {}; state.days.forEach(function (d) { set[d] = 1; });
    var n = 0, d = new Date();
    if (!set[today()]) d.setDate(d.getDate() - 1);
    while (true) {
      var k = d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate();
      if (!set[k]) break; n++; d.setDate(d.getDate() - 1);
    }
    return n;
  }

  // ---------- adaptive selection ----------
  function pickSet() {
    var nVerbal = Math.round(SET_SIZE * VERBAL_SHARE[state.track]);
    var picked = [];
    // Reading comes as one passage group; pick the passage seen least.
    var groups = {};
    BANK.forEach(function (q) { if (q.type === "reading") (groups[q.passage_id] = groups[q.passage_id] || []).push(q); });
    var reading = Object.keys(groups).map(function (k) { return groups[k]; }).sort(function (a, b) {
      var sa = a.filter(function (q) { return state.items[q.id]; }).length, sb = b.filter(function (q) { return state.items[q.id]; }).length;
      return sa - sb || Math.random() - 0.5;
    })[0] || [];
    // Reading items come as a passage group; include them when reading is weak or not yet seen.
    var readSeen = reading.some(function (q) { return state.items[q.id]; });
    // One passage for now: show it first time, then every third session while reading is weak.
    var readFirst = !readSeen || (mastery("reading") < 0.6 && state.sessions % 3 === 2);
    if (readFirst && nVerbal >= reading.length + 1) { picked = picked.concat(reading); nVerbal -= reading.length; }
    picked = picked.concat(pickFrom("verbal", nVerbal, picked));
    picked = picked.concat(pickFrom("quant", SET_SIZE - picked.length, picked));
    // Keep a reading group together, quant first then verbal like the exam sections.
    return picked.sort(function (a, b) {
      if (a.section !== b.section) return a.section === "quant" ? -1 : 1;
      return (a.type === "reading") - (b.type === "reading");
    });
  }
  function pickFrom(section, n, already) {
    var taken = {}; already.forEach(function (q) { taken[q.id] = 1; });
    var pool = BANK.filter(function (q) { return q.section === section && q.type !== "reading" && !taken[q.id]; });
    var out = [];
    for (var i = 0; i < n && pool.length; i++) {
      var best = null, bestScore = -1;
      pool.forEach(function (q) {
        var m = mastery(q.type);
        var target = m < 0.45 ? 1 : m < 0.75 ? 2 : 3;
        var h = state.items[q.id] || {};
        var score = (1 - m) * 3                          // weak types first
          + (h.wrong ? 2 : 0)                           // retry past mistakes
          + (h.seen ? 0 : 1.5)                          // then unseen items
          - Math.abs(q.difficulty - target) * 0.8       // difficulty near the student's level
          - countType(out, q.type) * 1.2                // spread types within a set
          + Math.random() * 0.6;
        if (score > bestScore) { bestScore = score; best = q; }
      });
      out.push(best);
      pool = pool.filter(function (q) { return q !== best; });
    }
    return out;
  }
  function countType(list, t) { return list.filter(function (q) { return q.type === t; }).length; }

  // ---------- screens ----------
  function home() {
    var types = Object.keys(TYPE_NAMES);
    var trackBtn = function (key, label) {
      return el("button", { "aria-pressed": String(state.track === key), onclick: function () { state.track = key; save(); home(); } }, [label]);
    };
    var bars = types.filter(function (t) { return state.stats[t] && state.stats[t].a; }).map(function (t) {
      var s = state.stats[t]; var pct = Math.round(100 * s.c / s.a);
      return el("div", { class: "bar" }, [el("span", { text: TYPE_NAMES[t] }),
        el("div", { class: "track" }, [el("div", { class: "fill", style: "width:" + pct + "%" })]),
        el("span", { text: digits(pct + "%") })]);
    });
    var totalA = 0, totalC = 0;
    types.forEach(function (t) { var s = state.stats[t]; if (s) { totalA += s.a; totalC += s.c; } });
    render([
      el("div", { class: "top" }, [el("div", { class: "logo", text: "دُربة" }), el("span", { class: "chip", text: "تجريبي" })]),
      el("div", { class: "card" }, [
        el("h1", { text: "تدريب اليوم" }),
        el("p", { class: "muted", text: digits("10 أسئلة في نحو 10 دقائق، تختارها لك دُربة حسب نقاط ضعفك، مع شرح لكل إجابة.") }),
        el("button", { class: "btn btn-primary", onclick: start }, [state.days.indexOf(today()) >= 0 ? "تدريب إضافي" : "ابدأ تدريب اليوم"])
      ]),
      el("div", { class: "card" }, [
        el("h2", { text: "اختبار تجريبي مصغّر" }),
        el("p", { class: "muted", text: digits("قسمان بنظام الاختبار المحوسب: 12 سؤالًا كميًا ثم 12 سؤالًا لفظيًا، 12 دقيقة لكل قسم، ولا رجوع إلى القسم السابق بعد إنهائه.") }),
        el("button", { class: "btn btn-ghost", onclick: mockStart }, ["ابدأ الاختبار التجريبي"])
      ]),
      el("div", { class: "card stats" }, [
        el("div", { class: "stat" }, [el("b", { text: digits(streak()) }), "أيام متتالية"]),
        el("div", { class: "stat" }, [el("b", { text: digits(totalA) }), "سؤالًا محلولًا"]),
        el("div", { class: "stat" }, [el("b", { text: totalA ? digits(Math.round(100 * totalC / totalA) + "%") : "—" }), "نسبة الصواب"])
      ]),
      el("div", { class: "card" }, [
        el("h2", { text: "مسارك" }),
        el("div", { class: "seg" }, [trackBtn("science", "علمي"), trackBtn("theory", "نظري")]),
        el("p", { class: "muted", text: state.track === "science" ? digits("كل تدريب: 6 لفظي و4 كمي، قريب من توزيع الاختبار (55% لفظي و45% كمي).") : digits("كل تدريب: 8 لفظي و2 كمي، قريب من توزيع الاختبار (75% لفظي و25% كمي).") }),
        el("h2", { text: "الأرقام", style: "margin-top:10px" }),
        el("div", { class: "seg" }, [
          el("button", { "aria-pressed": String(state.eastern), onclick: function () { state.eastern = true; save(); home(); } }, ["١٢٣"]),
          el("button", { "aria-pressed": String(!state.eastern), onclick: function () { state.eastern = false; save(); home(); } }, ["123"])
        ])
      ]),
      bars.length ? el("div", { class: "card" }, [el("h2", { text: "مستواك حسب نوع السؤال" })].concat(bars)) : null,
      el("p", { class: "note", text: "نسخة تجريبية. الأسئلة من تأليف دُربة وليست من اختبارات هيئة تقويم التعليم. أسئلة اللفظي قيد المراجعة اللغوية." })
    ]);
  }

  function start() {
    if (state.days.indexOf(today()) >= 0 && !isPremium()) { paywall(start); return; }
    session = { items: pickSet(), i: 0, answers: [], t0: Date.now(), qStart: Date.now() };
    question();
  }

  function question() {
    var q = session.items[session.i];
    var n = session.items.length;
    session.qStart = Date.now();
    var choiceNodes = q.choices.map(function (c, idx) {
      return el("button", { class: "choice", "data-i": idx, onclick: function () { answer(idx); } },
        [el("span", { class: "l", text: LETTERS[idx] }), el("span", { text: digits(c) })]);
    });
    render([
      el("div", { class: "qhead" }, [
        el("span", { text: TYPE_NAMES[q.type] + " · " + (q.section === "quant" ? "كمي" : "لفظي") }),
        el("span", { text: digits((session.i + 1) + " / " + n) })
      ]),
      el("div", { class: "progress" }, [el("div", { style: "width:" + (100 * session.i / n) + "%" })]),
      q.passage ? el("div", { class: "passage", text: digits(q.passage) }) : null,
      el("div", { class: "stem", text: digits(q.stem) }),
      el("div", { class: "choices", id: "choices" }, choiceNodes),
      el("div", { id: "after" })
    ]);
  }

  function answer(idx) {
    var q = session.items[session.i];
    var ok = idx === q.answer;
    var secs = Math.round((Date.now() - session.qStart) / 1000);
    session.answers.push({ id: q.id, ok: ok, chosen: idx, secs: secs });
    var s = state.stats[q.type] || (state.stats[q.type] = { a: 0, c: 0 });
    s.a++; if (ok) s.c++;
    var h = state.items[q.id] || (state.items[q.id] = {});
    h.seen = (h.seen || 0) + 1; h.wrong = !ok;
    save();

    Array.prototype.forEach.call(document.querySelectorAll(".choice"), function (b, i) {
      b.disabled = true;
      if (i === q.answer) b.classList.add("ok");
      else if (i === idx) b.classList.add("bad");
    });
    var last = session.i === session.items.length - 1;
    var after = document.getElementById("after");
    after.appendChild(el("div", { class: "explain" }, [
      el("div", { class: "verdict " + (ok ? "ok" : "bad"), text: ok ? "إجابة صحيحة" : "الإجابة الصحيحة: " + LETTERS[q.answer] }),
      el("p", {}, [el("span", { class: "k", text: "لماذا؟ " }), digits(q.explanation.why)]),
      !ok ? el("p", {}, [el("span", { class: "k", text: "إجابتك: " }), digits(LETTERS[idx] + ") " + q.choices[idx])]) : null,
      !ok && q.explanation.traps && q.explanation.traps[q.choices[idx]] ? el("p", {}, [el("span", { class: "k", text: "من أين جاء هذا الخطأ؟ " }), digits(q.explanation.traps[q.choices[idx]])]) :
        el("p", {}, [el("span", { class: "k", text: "فخ شائع: " }), digits(q.explanation.trap)]),
      el("p", {}, [el("span", { class: "k", text: "طريقة أسرع: " }), digits(q.explanation.trick)]),
      el("p", { class: "muted", text: digits("وقتك: " + secs + " ث (المعدل في الاختبار نحو 60 ث)") })
    ]));
    after.appendChild(el("div", { class: "sticky" }, [
      el("button", { class: "btn btn-primary", onclick: function () { if (last) finish(); else { session.i++; question(); } } }, [last ? "النتيجة" : "السؤال التالي"])
    ]));
  }

  function finish() {
    var a = session.answers, c = a.filter(function (x) { return x.ok; }).length;
    var mins = Math.max(1, Math.round((Date.now() - session.t0) / 60000));
    if (state.days.indexOf(today()) < 0) state.days.push(today());
    state.sessions++; save();
    var wrong = a.filter(function (x) { return !x.ok; }).map(function (x) {
      var q = BANK.filter(function (b) { return b.id === x.id; })[0];
      return el("div", { class: "review-item" }, [
        el("div", { text: digits(q.stem) }),
        el("div", { class: "muted", text: "الصواب: " + digits(q.choices[q.answer]) + " · " + digits(q.explanation.trick) })
      ]);
    });
    render([
      el("div", { class: "top" }, [el("div", { class: "logo", text: "دُربة" }), el("span", { class: "chip", text: digits("🔥 " + streak()) })]),
      el("div", { class: "card" }, [
        el("p", { class: "muted", text: "نتيجة تدريب اليوم", style: "text-align:center;margin:0" }),
        el("div", { class: "big", text: digits(c + " / " + a.length) }),
        el("p", { class: "muted", text: digits("في " + minutes(mins) + ". سيركّز تدريب الغد على الأنواع التي أخطأت فيها."), style: "text-align:center" })
      ]),
      wrong.length ? el("div", { class: "card" }, [el("h2", { text: "راجع أخطاءك" })].concat(wrong)) : null,
      el("button", { class: "btn btn-primary", onclick: home }, ["الرئيسية"]),
      el("button", { class: "btn btn-ghost", onclick: start }, ["تدريب إضافي"])
    ]);
  }



  // ---------- premium (Gumroad membership, verified server-side) ----------
  var CFG = window.DURBA_CONFIG || null; // { checkoutUrl, licenseUrl, anonKey }
  function isPremium() { return !CFG || !!(state.premium && state.premium.active); } // no config = local development
  function verifyKey(key) {
    return fetch(CFG.licenseUrl, { method: "POST", headers: { "Content-Type": "application/json", apikey: CFG.anonKey, Authorization: "Bearer " + CFG.anonKey }, body: JSON.stringify({ key: key }) })
      .then(function (r) { return r.json(); })
      .then(function (d) { state.premium = { key: key, active: !!d.active, reason: d.reason, checked: Date.now() }; save(); return d; });
  }
  function revalidate() {
    if (CFG && state.premium && state.premium.key && Date.now() - (state.premium.checked || 0) > 864e5) verifyKey(state.premium.key).catch(function () {});
  }
  function requirePremium(then) { if (isPremium()) then(); else paywall(then); }
  function paywall(then) {
    var key = el("input", { placeholder: "مفتاح الاشتراك من رسالة Gumroad", "aria-label": "مفتاح الاشتراك", style: "width:100%;font:inherit;padding:12px;border-radius:12px;border:1px solid var(--line);margin-top:8px" });
    var msg = el("p", { class: "muted" });
    render([
      el("div", { class: "top" }, [el("div", { class: "logo", text: "دُربة" }), el("span", { class: "chip", text: "بريميوم" })]),
      el("div", { class: "card" }, [
        el("h1", { text: "تدرّب بلا حدود" }),
        el("p", { class: "muted", text: "تدريب اليوم مجاني دائمًا. مع بريميوم:" }),
        el("p", { text: "• تدريبات إضافية بلا حدود تركّز على نقاط ضعفك" }),
        el("p", { text: "• اختبارات تجريبية بنظام الاختبار المحوسب" }),
        el("p", { style: "font-weight:700", text: digits("39 ريالًا شهريًا، أو 99 ريالًا لثلاثة أشهر حتى موعد اختبارك. يمكنك الإلغاء في أي وقت.") }),
        el("a", { class: "btn btn-primary", href: CFG.checkoutUrl, target: "_blank", rel: "noopener", style: "text-align:center;text-decoration:none" }, ["اشترك الآن"])
      ]),
      el("div", { class: "card" }, [
        el("h2", { text: "اشتركت بالفعل؟" }),
        el("p", { class: "muted", text: "أدخل مفتاح الاشتراك الذي وصلك في رسالة الشراء." }), key, msg,
        el("button", { class: "btn btn-primary", onclick: function () {
          msg.textContent = "جارٍ التحقق…";
          verifyKey(key.value.trim()).then(function (d) {
            if (d.active) then(); else msg.textContent = d.reason === "payment_failed" ? "تعذّر تجديد الدفع. حدّث بطاقتك في Gumroad ثم حاول مجددًا." : d.reason === "ended" ? "انتهى هذا الاشتراك." : "لم نجد اشتراكًا فعّالًا بهذا المفتاح.";
          }, function () { msg.textContent = "تعذّر الاتصال. حاول مجددًا."; });
        } }, ["تفعيل"])
      ]),
      el("button", { class: "btn btn-ghost", onclick: home }, ["رجوع"])
    ]);
  }

  // ---------- mini mock exam (digital format: timed sections, no going back to a finished section) ----------
  var MOCK_PER_SECTION = 12, MOCK_SECS = 12 * 60;
  var mock = null;
  function shuffle(a) { a = a.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function mockPick(section) {
    var pool = BANK.filter(function (q) { return q.section === section; });
    var pids = {}; pool.forEach(function (q) { if (q.type === "reading") pids[q.passage_id] = 1; });
    var pk = shuffle(Object.keys(pids))[0];
    var reading = pool.filter(function (q) { return q.type === "reading" && String(q.passage_id) === pk; });
    var rest = shuffle(pool.filter(function (q) { return q.type !== "reading"; }));
    // one of each type first, then fill, so every type appears
    var byType = {}, out = [];
    rest.forEach(function (q) { if (!byType[q.type]) { byType[q.type] = 1; out.push(q); } });
    rest.forEach(function (q) { if (out.indexOf(q) < 0 && out.length < MOCK_PER_SECTION - (section === "verbal" ? reading.length : 0)) out.push(q); });
    return section === "verbal" ? out.concat(reading) : out;
  }
  function mockStart() {
    if (!isPremium()) { paywall(mockStart); return; }
    mock = { sections: [{ name: "القسم الكمي", items: mockPick("quant") }, { name: "القسم اللفظي", items: mockPick("verbal") }], s: 0, i: 0, ans: {}, flags: {}, results: [] };
    sectionStart();
  }
  function sectionStart() { mock.i = 0; mock.deadline = Date.now() + MOCK_SECS * 1000; clearInterval(mock.timer); mock.timer = setInterval(tick, 1000); mockQuestion(); }
  function left() { return Math.max(0, Math.round((mock.deadline - Date.now()) / 1000)); }
  function clock(t) { return digits(Math.floor(t / 60) + ":" + ("0" + (t % 60)).slice(-2)); }
  function tick() { var c = document.getElementById("clock"); if (c) c.textContent = clock(left()); if (left() <= 0) sectionEnd(); }
  function mockQuestion() {
    var sec = mock.sections[mock.s], q = sec.items[mock.i], n = sec.items.length;
    var choices = q.choices.map(function (c, idx) {
      var b = el("button", { class: "choice", onclick: function () { mock.ans[q.id] = idx; mockQuestion(); } },
        [el("span", { class: "l", text: LETTERS[idx] }), el("span", { text: digits(c) })]);
      if (mock.ans[q.id] === idx) b.style.borderColor = "var(--brand)", b.style.background = "var(--brand-2)";
      return b;
    });
    var grid = el("div", { class: "seg", style: "flex-wrap:wrap" }, sec.items.map(function (it, k) {
      return el("button", { "aria-pressed": String(k === mock.i), style: "flex:0 0 calc(16.66% - 8px);padding:6px" + (mock.ans[it.id] !== undefined ? ";background:#eef3f1" : "") + (mock.flags[it.id] ? ";border-color:var(--gold)" : ""),
        onclick: function () { mock.i = k; mockQuestion(); } }, [digits(k + 1)]);
    }));
    render([
      el("div", { class: "qhead" }, [el("span", { text: sec.name + " · " + digits((mock.i + 1) + " / " + n) }), el("b", { id: "clock", text: clock(left()) })]),
      q.passage ? el("div", { class: "passage", text: digits(q.passage) }) : null,
      el("div", { class: "stem", text: digits(q.stem) }),
      el("div", { class: "choices" }, choices),
      el("div", { class: "row", style: "display:flex;gap:10px;margin-top:14px" }, [
        el("button", { class: "btn btn-ghost", style: "margin:0", disabled: mock.i === 0 ? "disabled" : null, onclick: function () { if (mock.i > 0) { mock.i--; mockQuestion(); } } }, ["السابق"]),
        el("button", { class: "btn btn-ghost", style: "margin:0", onclick: function () { mock.flags[q.id] = !mock.flags[q.id]; mockQuestion(); } }, [mock.flags[q.id] ? "إلغاء العلامة" : "علّم للمراجعة"]),
        el("button", { class: "btn btn-primary", style: "margin:0", onclick: function () { if (mock.i < n - 1) { mock.i++; mockQuestion(); } else confirmEnd(); } }, [mock.i < n - 1 ? "التالي" : "إنهاء القسم"])
      ]),
      el("div", { class: "card", style: "margin-top:14px" }, [el("p", { class: "muted", text: "انتقل بين أسئلة هذا القسم بحرية. بعد إنهاء القسم لا يمكن الرجوع إليه." }), grid])
    ]);
  }
  function confirmEnd() {
    var sec = mock.sections[mock.s], open = sec.items.filter(function (q) { return mock.ans[q.id] === undefined; }).length;
    var box = el("div", { class: "card", role: "alert" }, [
      el("p", { text: open ? digits("بقي " + open + " من الأسئلة دون إجابة. هل تريد إنهاء القسم؟") : "هل تريد إنهاء القسم؟ لن تستطيع الرجوع إليه." }),
      el("button", { class: "btn btn-primary", onclick: sectionEnd }, ["نعم، أنهِ القسم"]),
      el("button", { class: "btn btn-ghost", onclick: mockQuestion }, ["رجوع"])
    ]);
    root.appendChild(box); box.scrollIntoView();
  }
  function sectionEnd() {
    clearInterval(mock.timer);
    var sec = mock.sections[mock.s];
    mock.results.push({ name: sec.name, items: sec.items, used: MOCK_SECS - left() });
    sec.items.forEach(function (q) {
      var s2 = state.stats[q.type] || (state.stats[q.type] = { a: 0, c: 0 }); s2.a++; if (mock.ans[q.id] === q.answer) s2.c++;
      var h = state.items[q.id] || (state.items[q.id] = {}); h.seen = (h.seen || 0) + 1; h.wrong = mock.ans[q.id] !== q.answer;
    });
    save();
    if (mock.s === 0) { mock.s = 1; render([el("div", { class: "card" }, [el("h2", { text: "انتهى القسم الكمي" }), el("p", { class: "muted", text: "القسم التالي لفظي، ومدته ١٢ دقيقة." }), el("button", { class: "btn btn-primary", onclick: sectionStart }, ["ابدأ القسم اللفظي"])])]); }
    else mockResult();
  }
  function mockResult() {
    var cards = mock.results.map(function (r) {
      var c = r.items.filter(function (q) { return mock.ans[q.id] === q.answer; }).length;
      return el("div", { class: "stat" }, [el("b", { text: digits(c + "/" + r.items.length) }), r.name]);
    });
    var wrong = [].concat.apply([], mock.results.map(function (r) { return r.items; })).filter(function (q) { return mock.ans[q.id] !== q.answer; }).map(function (q) {
      var a = mock.ans[q.id];
      return el("div", { class: "review-item" }, [el("div", { text: digits(q.stem) }),
        el("div", { class: "muted", text: (a === undefined ? "لم تُجب · " : "إجابتك: " + digits(q.choices[a]) + " · ") + "الصواب: " + digits(q.choices[q.answer]) }),
        el("div", { class: "muted", text: digits(a !== undefined && q.explanation.traps && q.explanation.traps[q.choices[a]] ? q.explanation.traps[q.choices[a]] : q.explanation.why) })]);
    });
    render([
      el("div", { class: "card" }, [el("h2", { text: "نتيجة الاختبار التجريبي" }), el("div", { class: "stats", style: "grid-template-columns:1fr 1fr" }, cards),
        el("p", { class: "muted", text: "هذه نتيجة تدريبية وليست تقديرًا لدرجتك في اختبار القدرات." })]),
      wrong.length ? el("div", { class: "card" }, [el("h2", { text: "راجع أخطاءك" })].concat(wrong)) : null,
      el("button", { class: "btn btn-primary", onclick: home }, ["الرئيسية"])
    ]);
    mock = null;
  }

  revalidate();
  window.__durba = { pickSet: pickSet, state: function () { return state; } };
  home();
})();
