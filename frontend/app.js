const byId = id => document.getElementById(id);
const content = byId("content");
const actions = byId("actions");
const dialog = byId("dialog");
const dialogContent = byId("dialog-content");
const pageStatus = byId("status");
const dialogStatus = byId("dialog-status");

const labels = {
  ad: "Ad", aciklama: "Açıklama", ulke: "Ülke", kurulus_tarihi: "Kuruluş tarihi",
  cikis_tarihi: "Çıkış tarihi", uretici: "Üretici", nesil: "Nesil", surum: "Sürüm",
  os: "İşletim sistemi", nickname: "Kullanıcı adı", e_posta: "E-posta", parola: "Parola",
  dosya_adi: "Dosya adı", boyut: "Boyut (bayt)", format: "Biçim", bolge: "Bölge",
  hash: "SHA-256 özeti", olusturma_tarihi: "Oluşturma tarihi", dosya_yolu: "Dosya yolu",
  kayit_tarihi: "Kayıt tarihi", gelistirici_id: "Geliştirici", tur_id: "Tür",
  konsol_id: "Konsol", emu_id: "Emülatör", oyuncu_id: "Oyuncu", oyun_id: "Oyun",
  rom_id: "ROM", koleksiyon_id: "Koleksiyon", kayit_id: "Kayıt dosyası",
  gelistirici_adi: "Geliştirici", oyun_adi: "Oyun", tur_adi: "Tür", konsol_adi: "Konsol",
  emulator_adi: "Emülatör", koleksiyon_adi: "Koleksiyon", rom_adi: "ROM",
  siralama: "Sıra", oyun_sayisi: "Oyun sayısı", konsol_sayisi: "Konsol sayısı",
  emulator_sayisi: "Emülatör sayısı", rom_sayisi: "ROM sayısı", oyuncu_sayisi: "Oyuncu sayısı",
  koleksiyon_sayisi: "Koleksiyon sayısı", kayit_sayisi: "Kayıt dosyası sayısı",
  toplam_rom_boyutu: "Toplam ROM boyutu", dosya_boyutu: "Boyut", toplam_kayit_boyutu: "Toplam kayıt boyutu",
};
const visibleColumns = {
  oyunlar: ["ad", "gelistirici_adi", "cikis_tarihi"],
  gelistiriciler: ["ad", "ulke", "kurulus_tarihi"],
  turler: ["ad", "aciklama"],
  konsollar: ["ad", "uretici", "nesil", "cikis_tarihi"],
  emulatorler: ["ad", "surum", "os"],
  romlar: ["dosya_adi", "oyun_id", "konsol_id", "format", "bolge", "boyut"],
  oyuncular: ["nickname", "e_posta"],
  koleksiyonlar: ["ad", "oyuncu_id", "olusturma_tarihi"],
  "kayit-dosyalari": ["dosya_adi", "oyuncu_id", "rom_id", "konsol_id", "kayit_tarihi"],
};
const numberFormat = new Intl.NumberFormat("tr-TR");
let resources, relations, targets;
let activePage = "";
let pageVersion = 0;
let dialogVersion = 0;
let refreshRecords = async () => {};

function node(tag, text, className) {
  const element = document.createElement(tag);
  if (text !== undefined) element.textContent = text;
  if (className) element.className = className;
  return element;
}

function button(text, onClick, className = "quiet") {
  const element = node("button", text, className);
  element.type = "button";
  element.addEventListener("click", onClick);
  return element;
}

function label(key) {
  return labels[key] ?? key;
}

function notice(element, text = "", error = false) {
  element.textContent = text;
  element.hidden = !text;
  element.classList.toggle("error", error);
}

async function api(path, method = "GET", payload) {
  const response = await fetch("/api/" + path, {
    method,
    headers: payload ? {"Content-Type": "application/json"} : undefined,
    body: payload ? JSON.stringify(payload) : undefined,
  }).catch(() => { throw new Error("Sunucuya ulaşılamadı."); });
  if (!response.headers.get("content-type")?.includes("application/json")) {
    throw new Error("Sunucudan beklenmeyen yanıt alındı.");
  }
  const result = await response.json();
  if (!response.ok) {
    const fields = result.alanlar?.map(field => label(field.alan) + " — " + field.mesaj).join(" ");
    throw new Error([typeof result.detail === "string" ? result.detail : "İşlem tamamlanamadı.", fields]
      .filter(Boolean).join(" "));
  }
  return result;
}

function display(key, value) {
  if (value === null || value === undefined || value === "") return "—";
  if (key === "boyut") return numberFormat.format(BigInt(value));
  if (key === "kayit_tarihi") return value.replace("T", " ");
  return String(value);
}

function recordName(row) {
  return row.ad ?? row.nickname ?? row.dosya_adi;
}

function nameFor(records, id, key) {
  const row = records.find(item => item[key] === id);
  return row ? recordName(row) : display(key, id);
}

function table(records, columns, renderCell = display, rowActions) {
  if (!records.length) return node("p", "Gösterilecek kayıt yok.", "empty");
  const keys = columns ?? Object.keys(records[0]);
  const wrapper = node("div", undefined, "table-wrap");
  wrapper.tabIndex = 0;
  const tableElement = node("table");
  const header = tableElement.createTHead().insertRow();
  for (const key of keys) {
    const column = node("th", label(key));
    column.scope = "col";
    header.append(column);
  }
  if (rowActions) header.append(node("th", "İşlemler"));
  const body = tableElement.createTBody();
  for (const record of records) {
    const row = body.insertRow();
    for (const key of keys) row.insertCell().textContent = renderCell(key, record[key]);
    if (rowActions) row.insertCell().append(rowActions(record));
  }
  wrapper.append(tableElement);
  return wrapper;
}

function panel(title, child) {
  const section = node("section", undefined, "panel");
  section.append(node("h2", title), child);
  return section;
}

function bars(records, nameKey) {
  if (!records.length) return node("p", "Gösterilecek kayıt yok.", "empty");
  const list = node("div");
  const max = Math.max(1, records[0].oyun_sayisi);
  for (const row of records) {
    const group = node("div", undefined, "bar-row");
    const meter = node("meter");
    meter.min = 0;
    meter.max = max;
    meter.value = row.oyun_sayisi;
    meter.setAttribute("aria-label", row[nameKey] + " oyun sayısı");
    group.append(node("span", row[nameKey]), meter, node("strong", row.oyun_sayisi));
    list.append(group);
  }
  return list;
}

async function home() {
  const data = await api("istatistikler/ozet");
  const metrics = node("section", undefined, "metrics");
  for (const [key, value] of Object.entries(data.toplamlar)) {
    const card = node("article", undefined, "metric");
    card.append(node("p", label(key)), node("strong", typeof value === "number" ? numberFormat.format(value) : value));
    metrics.append(card);
  }
  const grid = node("div", undefined, "dashboard-grid");
  grid.append(
    panel("Konsollara göre oyun dağılımı", bars(data.konsollar, "konsol_adi")),
    panel("Oyunculara göre oyun sayısı", bars(data.oyuncular, "nickname")),
    panel("En büyük ROM dosyaları", table(data.buyuk_romlar))
  );
  return [metrics, grid];
}

function option(value, text) {
  return new Option(text, value);
}

function selectRecords(slug, records, {value, required, empty = "Seçin"} = {}) {
  const select = node("select");
  select.add(option("", empty));
  const key = resources[slug].anahtar;
  const sorted = [...records].sort((a, b) => recordName(a).localeCompare(recordName(b), "tr"));
  for (const row of sorted) select.add(option(String(row[key]), recordName(row) + " · #" + row[key]));
  select.required = Boolean(required);
  select.value = value == null ? "" : String(value);
  return select;
}

function labeled(text, control, className) {
  const element = node("label", text, className);
  element.append(control);
  return element;
}

function openDialog(title) {
  dialogVersion++;
  byId("dialog-title").textContent = title;
  notice(dialogStatus);
  dialogContent.replaceChildren(node("p", "Yükleniyor…"));
  if (!dialog.open) dialog.showModal();
  dialog.scrollTop = 0;
  return dialogVersion;
}

dialog.addEventListener("close", () => {
  if (dialog.open) return;
  dialogVersion++;
  dialogContent.replaceChildren();
  notice(dialogStatus);
});

function lookup() {
  const requests = new Map();
  return slug => {
    if (!requests.has(slug)) requests.set(slug, api(slug));
    return requests.get(slug);
  };
}

async function editRecord(slug, recordId) {
  const spec = resources[slug];
  const editing = recordId !== undefined;
  const version = openDialog(editing ? "Kaydı düzenle" : "Yeni kayıt");
  const formSchema = editing ? spec.guncelle : spec.ekle;
  const fields = Object.entries(formSchema.properties);
  const recordsFor = lookup();
  try {
    const [record, fieldOptions] = await Promise.all([
      editing ? api(slug + "/" + recordId) : {},
      Promise.all(fields.map(([key]) => targets[key] ? recordsFor(targets[key]) : null)),
    ]);
    if (version !== dialogVersion) return;
    const form = node("form", undefined, "form-grid");
    const controls = [];
    fields.forEach(([key, property], index) => {
      const rules = property.anyOf?.find(item => item.type !== "null") ?? property;
      const required = formSchema.required?.includes(key) ?? false;
      const current = record[key];
      let control;
      if (fieldOptions[index]) {
        control = selectRecords(targets[key], fieldOptions[index], {value: current, required});
      } else {
        const longText = key === "aciklama";
        control = node(longText ? "textarea" : "input");
        if (!longText) {
          control.type = {"date": "date", "date-time": "datetime-local", "password": "password"}[rules.format]
            ?? (key === "e_posta" ? "email" : "text");
        }
        if (key === "parola") control.autocomplete = "new-password";
        if (rules.minLength) control.minLength = rules.minLength;
        if (rules.maxLength) control.maxLength = rules.maxLength;
        if (rules.pattern && key !== "e_posta") control.pattern = rules.pattern;
        if (rules.type === "integer") {
          control.inputMode = "numeric";
          control.pattern = "[0-9]+";
        }
        if (rules.format === "date-time") control.step = "0.001";
        control.value = rules.format === "date-time" ? (current ?? "").slice(0, 23) : (current ?? "");
        control.required = required;
      }
      control.name = key;
      controls.push(control);
      const text = key === "parola" && editing ? "Yeni parola (isteğe bağlı)" : label(key);
      form.append(labeled(text, control, key === "aciklama" ? "wide" : undefined));
    });
    const footer = node("div", undefined, "toolbar");
    const save = node("button", "Kaydet", "primary");
    save.type = "submit";
    footer.append(save);
    form.append(footer);
    form.addEventListener("submit", async event => {
      event.preventDefault();
      const payload = Object.fromEntries(controls.map(control => {
        const key = control.name;
        const prior = record[key];
        const value = control.type === "datetime-local" && prior && control.value === control.defaultValue
          ? prior : control.value;
        return [key, value === "" ? null : value];
      }));
      save.disabled = true;
      notice(dialogStatus);
      try {
        const result = await api(editing ? slug + "/" + recordId : slug, editing ? "PUT" : "POST", payload);
        if (version === dialogVersion) dialog.close();
        if (activePage === slug) {
          notice(pageStatus, result.message);
          await refreshRecords();
        }
      } catch (error) {
        if (version === dialogVersion && dialog.open) notice(dialogStatus, error.message, true);
        else if (activePage === slug) notice(pageStatus, error.message, true);
      } finally {
        save.disabled = false;
      }
    });
    for (const control of controls) control.defaultValue = control.value;
    dialogContent.replaceChildren(form);
  } catch (error) {
    if (version !== dialogVersion) return;
    dialogContent.replaceChildren();
    notice(dialogStatus, error.message, true);
  }
}

async function removeRecord(slug, record, control) {
  if (!window.confirm("“" + recordName(record) + "” kaydı silinsin mi?")) return;
  control.disabled = true;
  notice(pageStatus);
  try {
    const result = await api(slug + "/" + record[resources[slug].anahtar], "DELETE");
    if (activePage === slug) {
      notice(pageStatus, result.message);
      await refreshRecords();
    }
  } catch (error) {
    if (activePage === slug) notice(pageStatus, error.message, true);
  } finally {
    control.disabled = false;
  }
}

async function recordPage(slug, version) {
  const spec = resources[slug];
  const keys = visibleColumns[slug];
  const foreignKeys = Object.keys(spec.guncelle.properties).filter(key => targets[key]);
  const search = node("input");
  search.type = "search";
  search.placeholder = "Kayıtlarda ara";
  const filters = node("div", undefined, "toolbar filters");
  filters.append(labeled("Arama", search));
  const list = node("div");
  const count = node("p", undefined, "muted small");
  count.setAttribute("aria-live", "polite");
  let records = [];
  let related = [];
  const selects = new Map();

  function render() {
    const term = search.value.trim().toLocaleLowerCase("tr-TR");
    const renderCell = (key, value) => {
      if (key === "gelistirici_adi") return display(key, value);
      const index = foreignKeys.indexOf(key);
      return index < 0 ? display(key, value) : nameFor(related[index], value, key);
    };
    const filtered = records.filter(row =>
      [...selects].every(([key, select]) => !select.value || String(row[key]) === select.value) &&
      (!term || keys.some(key => renderCell(key, row[key]).toLocaleLowerCase("tr-TR").includes(term)))
    );
    count.textContent = numberFormat.format(filtered.length) + " kayıt";
    list.replaceChildren(table(filtered, keys, renderCell, row => {
      const tools = node("div", undefined, "toolbar");
      const id = row[spec.anahtar];
      tools.append(
        button("Detay", () => detailRecord(slug, id)),
        button("Düzenle", () => editRecord(slug, id)),
        button("Sil", event => removeRecord(slug, row, event.currentTarget), "quiet danger")
      );
      return tools;
    }));
  }

  async function loadRecords() {
    const recordsFor = lookup();
    const [result, options] = await Promise.all([
      recordsFor(slug), Promise.all(foreignKeys.map(key => recordsFor(targets[key]))),
    ]);
    if (version !== pageVersion) return;
    [records, related] = [result, options];
    foreignKeys.forEach((key, index) => {
      const old = selects.get(key);
      const select = selectRecords(targets[key], related[index], {value: old?.value, empty: "Tümü"});
      select.addEventListener("change", render);
      if (old) old.replaceWith(select);
      else filters.append(labeled(label(key), select));
      selects.set(key, select);
    });
    render();
  }
  search.addEventListener("input", render);
  await loadRecords();
  if (version === pageVersion) {
    actions.replaceChildren(button("Yeni kayıt", () => editRecord(slug), "primary"));
    refreshRecords = loadRecords;
  }
  return [filters, list, count];
}

function summary(record, resolved) {
  const list = node("dl");
  for (const [key, value] of Object.entries(record)) {
    list.append(node("dt", label(key)), node("dd", resolved[key] ?? display(key, value)));
  }
  return list;
}

async function relationshipSection(slug, recordId, code, spec, recordsFor, version) {
  const currentOnLeft = slug === spec.sol;
  const other = currentOnLeft ? spec.sag : spec.sol;
  const otherKey = resources[other].anahtar;
  const leftKey = resources[spec.sol].anahtar;
  const rightKey = resources[spec.sag].anahtar;
  const path = "iliskiler/" + code;
  const [links, options] = await Promise.all([
    api(path + (currentOnLeft ? "?sol_id=" : "?sag_id=") + recordId), recordsFor(other),
  ]);
  const linked = new Set(links.map(row => row[otherKey]));
  const section = panel(spec.ad, table(links, [otherKey],
    (key, value) => nameFor(options, value, key),
    row => {
      const tools = node("div", undefined, "toolbar");
      tools.append(
        button("Detay", () => detailRecord(other, row[otherKey])),
        button("Kaldır", event => {
          if (!window.confirm("Bu ilişki kaldırılsın mı?")) return;
          changeRelation(path + "/" + row[leftKey] + "/" + row[rightKey], "DELETE", undefined,
                         slug, recordId, version, event.currentTarget);
        }, "quiet danger")
      );
      return tools;
    }));
  const remaining = options.filter(row => !linked.has(row[otherKey]));
  if (!remaining.length) return section;
  const form = node("form", undefined, "link-form");
  const choose = selectRecords(other, remaining, {required: true});
  const add = node("button", "İlişki ekle");
  add.type = "submit";
  form.append(labeled(label(otherKey), choose), add);
  form.addEventListener("submit", event => {
    event.preventDefault();
    const selected = choose.value;
    changeRelation(path, "POST", {
      [leftKey]: currentOnLeft ? recordId : selected,
      [rightKey]: currentOnLeft ? selected : recordId,
    }, slug, recordId, version, add);
  });
  section.append(form);
  return section;
}

async function changeRelation(path, method, payload, slug, recordId, version, control) {
  control.disabled = true;
  notice(dialogStatus);
  try {
    const result = await api(path, method, payload);
    if (version === dialogVersion && dialog.open) await detailRecord(slug, recordId, result.message);
  } catch (error) {
    if (version === dialogVersion && dialog.open) notice(dialogStatus, error.message, true);
  } finally {
    control.disabled = false;
  }
}

async function detailRecord(slug, recordId, message = "") {
  const spec = resources[slug];
  const version = openDialog("Kayıt detayı");
  const recordsFor = lookup();
  try {
    const relatedSections = Object.entries(relations).filter(([, relation]) => [relation.sol, relation.sag].includes(slug));
    const children = Object.entries(resources).filter(([childSlug, child]) =>
      slug !== "oyuncular" && childSlug !== slug && Object.hasOwn(child.guncelle.properties, spec.anahtar)
    );
    const [record, view, library, sections, childSections] = await Promise.all([
      api(slug + "/" + recordId),
      spec.gorunum ? api(slug + "/" + recordId + "/gorunum") : null,
      slug === "oyuncular" ? api(slug + "/" + recordId + "/kutuphane") : null,
      Promise.all(relatedSections.map(([code, relation]) =>
        relationshipSection(slug, recordId, code, relation, recordsFor, version))),
      Promise.all(children.map(async ([childSlug, child]) => {
        const records = (await recordsFor(childSlug)).filter(row => row[spec.anahtar] === recordId);
        return panel(child.ad, table(records, [visibleColumns[childSlug][0]], display,
          row => button("Detay", () => detailRecord(childSlug, row[child.anahtar]))));
      })),
    ]);
    const foreignKeys = Object.keys(record).filter(key => key !== spec.anahtar && targets[key]);
    const resolved = Object.fromEntries(await Promise.all(foreignKeys.map(async key =>
      [key, nameFor(await recordsFor(targets[key]), record[key], key)])));
    if (version !== dialogVersion) return;
    byId("dialog-title").textContent = recordName(record);
    const panels = [panel("Kayıt bilgileri", summary(record, resolved))];
    if (library) {
      panels.push(
        panel("Kütüphane özeti", summary({oyun_sayisi: library.ozet.oyun_sayisi,
          toplam_kayit_boyutu: library.ozet.toplam_kayit_boyutu}, {})),
        panel("Sahip olunan oyunlar", table(library.oyunlar, ["oyun_adi", "gelistirici_adi", "cikis_tarihi"])),
        panel("Koleksiyonlar", table(library.koleksiyonlar, ["koleksiyon_adi", "oyun_sayisi"], display,
          row => button("Detay", () => detailRecord("koleksiyonlar", row.koleksiyon_id)))),
        panel("Kayıt dosyaları", table(library.kayitlar, ["dosya_adi", "oyun_adi", "dosya_boyutu"], display,
          row => button("Detay", () => detailRecord("kayit-dosyalari", row.kayit_id))))
      );
    }
    if (view) {
      const viewColumns = {
        oyunlar: ["gelistirici_adi", "tur_adi", "konsol_adi"],
        romlar: ["oyun_adi", "konsol_adi", "emulator_adi", "dosya_boyutu"],
        koleksiyonlar: ["nickname", "oyun_adi", "oyun_sayisi"],
        "kayit-dosyalari": ["nickname", "rom_adi", "oyun_adi", "konsol_adi", "dosya_boyutu"],
      };
      panels.push(panel("SQL görünümü", table(view, viewColumns[slug])));
    }
    dialogContent.replaceChildren(...panels, ...sections, ...childSections);
    notice(dialogStatus, message);
  } catch (error) {
    if (version !== dialogVersion) return;
    dialogContent.replaceChildren();
    notice(dialogStatus, error.message, true);
  }
}

async function reportsPage() {
  const reports = await api("raporlar");
  const picker = node("select");
  const result = node("section", undefined, "panel");
  for (const report of reports) picker.add(option(report.kod, report.ad));
  async function run() {
    const code = picker.value;
    const report = reports.find(item => item.kod === code);
    result.replaceChildren(node("p", "Rapor yükleniyor…", "muted"));
    try {
      const data = await api("raporlar/" + code);
      if (code === picker.value) {
        result.replaceChildren(node("h2", report.ad), node("p", report.sql_ozelligi, "eyebrow"), table(data));
      }
    } catch (error) {
      if (code === picker.value) result.replaceChildren(node("p", error.message, "notice error"));
    }
  }
  picker.addEventListener("change", run);
  void run();
  return [labeled("Rapor seç", picker, "report-picker"), result];
}

async function navigate() {
  const selected = location.hash.slice(1);
  const names = {"ana-sayfa": "Ana Sayfa", ...Object.fromEntries(
    Object.entries(resources).map(([slug, spec]) => [slug, spec.ad])
  ), raporlar: "Raporlar ve İstatistikler"};
  activePage = Object.hasOwn(names, selected) ? selected : "ana-sayfa";
  const slug = activePage;
  const version = ++pageVersion;
  if (dialog.open) dialog.close();
  byId("heading").textContent = names[slug];
  for (const link of byId("menu").querySelectorAll("a")) {
    if (link.hash === "#" + slug) link.setAttribute("aria-current", "page");
    else link.removeAttribute("aria-current");
  }
  actions.replaceChildren();
  notice(pageStatus);
  content.setAttribute("aria-busy", "true");
  content.replaceChildren(node("p", "Yükleniyor…", "muted"));
  try {
    const elements = await (slug === "ana-sayfa" ? home() :
      slug === "raporlar" ? reportsPage() : recordPage(slug, version));
    if (version === pageVersion) content.replaceChildren(...elements);
  } catch (error) {
    if (version !== pageVersion) return;
    notice(pageStatus, error.message, true);
    content.replaceChildren(button("Yeniden dene", navigate));
  } finally {
    if (version === pageVersion) content.setAttribute("aria-busy", "false");
  }
}

async function start() {
  try {
    const settings = await api("panel");
    resources = settings.kaynaklar;
    relations = settings.iliskiler;
    targets = Object.fromEntries(Object.entries(resources).map(([slug, spec]) => [spec.anahtar, slug]));
    const pages = [["ana-sayfa", "Ana Sayfa"], ...Object.entries(resources)
      .map(([slug, spec]) => [slug, spec.ad]), ["raporlar", "Raporlar ve İstatistikler"]];
    byId("menu").replaceChildren(...pages.map(([slug, title]) => {
      const link = node("a", title);
      link.href = "#" + slug;
      return link;
    }));
    window.addEventListener("hashchange", navigate);
    await navigate();
  } catch (error) {
    notice(pageStatus, error.message, true);
    content.setAttribute("aria-busy", "false");
    content.replaceChildren(button("Yeniden dene", start));
  }
}

void start();
