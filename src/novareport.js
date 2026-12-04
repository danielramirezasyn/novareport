/*!
 * novaReport 1.26.0 - PDF / Excel / Word reports for Oracle APEX (EN / ES)
 * https://github.com/danielramirezasyn/novareport - Licencia MIT
 * NovaCode - plugin de Acción Dinámica COM.NOVACODE.NOVAREPORT
 *
 * Motor de layout: un mismo diseño (JSON) y unas mismas fuentes SQL generan
 * PDF (jsPDF + autotable), Excel con estilos (ExcelJS), Word (docx) o Word desde
 * plantilla (docxtemplater). Modo lote: un archivo por documento en un ZIP (JSZip).
 */
window.novaReport = (function () {
  'use strict';

  var VERSION = '1.26.0';

  /* ------------------------------------------------------------------ librerías */
  var LIBS = {
    jspdf:         { url: 'https://cdnjs.cloudflare.com/ajax/libs/jspdf/4.2.1/jspdf.umd.min.js',
                     ok: function () { return !!(window.jspdf && window.jspdf.jsPDF); } },
    autotable:     { url: 'https://cdnjs.cloudflare.com/ajax/libs/jspdf-autotable/3.8.4/jspdf.plugin.autotable.min.js',
                     ok: function () { return !!(window.jspdf && window.jspdf.jsPDF && window.jspdf.jsPDF.API.autoTable); } },
    exceljs:       { url: 'https://cdnjs.cloudflare.com/ajax/libs/exceljs/4.4.0/exceljs.min.js',
                     ok: function () { return !!window.ExcelJS; } },
    jszip:         { url: 'https://cdnjs.cloudflare.com/ajax/libs/jszip/3.10.1/jszip.min.js',
                     ok: function () { return !!window.JSZip; } },
    docx:          { url: 'https://cdn.jsdelivr.net/npm/docx@9.5.1/dist/index.iife.js',
                     ok: function () { return !!(window.docx && window.docx.Document); } },
    pizzip:        { url: 'https://cdn.jsdelivr.net/npm/pizzip@3.1.8/dist/pizzip.min.js',
                     ok: function () { return !!window.PizZip; } },
    docxtemplater: { url: 'https://cdn.jsdelivr.net/npm/docxtemplater@3.60.0/build/docxtemplater.min.js',
                     ok: function () { return !!window.docxtemplater; } },
    qrcode:        { url: 'https://cdn.jsdelivr.net/npm/qrcode-generator@1.4.4/qrcode.js',
                     ok: function () { return typeof window.qrcode === 'function'; } },
    chartjs:       { url: 'https://cdn.jsdelivr.net/npm/chart.js@4.4.9/dist/chart.umd.js',
                     ok: function () { return !!(window.Chart && window.Chart.register); } },
    pdflib:        { url: 'https://cdnjs.cloudflare.com/ajax/libs/pdf-lib/1.17.1/pdf-lib.min.js',
                     ok: function () { return !!(window.PDFLib && window.PDFLib.PDFDocument); } },
    /* 1.25: vista previa de Word. Se carga como módulo (loadModule), no con ensure() */
    docxpreview:   { url: 'https://cdn.jsdelivr.net/npm/docx-preview@0.4.1/dist/docx-preview.min.js',
                     ok: function () { return false; } }
  };
  var NEEDS = { pdf: ['jspdf', 'autotable'], xlsx: ['exceljs'], docx: ['docx'],
                'docx-template': ['pizzip', 'docxtemplater'], zip: ['jszip'] };

  function loadScript(url) {
    return new Promise(function (resolve, reject) {
      /* Si la página usa RequireJS (p. ej. JET), las UMD se registrarían como módulos AMD */
      var amd = window.define;
      window.define = undefined;
      var s = document.createElement('script');
      s.src = url;
      s.onload = function () { window.define = amd; resolve(); };
      s.onerror = function () { window.define = amd; reject(new Error(NRT('libLoad', url))); };
      document.head.appendChild(s);
    });
  }
  function ensure(names) {
    return names.reduce(function (p, n) {
      return p.then(function () { return LIBS[n].ok() ? null : loadScript(imgUrl(LIBS[n].url)); });
    }, Promise.resolve());
  }


  /* ------------------------------------------------------------------ idioma (1.24) y configuración regional
     Idioma de los textos propios del plugin: layout.lang > opción lang (atributo Language) > idioma de la sesión de APEX.
     Sesión en español -> 'es' (igual que hasta 1.23); cualquier otro idioma -> 'en'. */
  var LANG = 'en';
  var I18N = {
    es: {
      libLoad: 'No se pudo cargar la librería: {0}', yes: 'Sí', no: 'No', imgBad: 'novaReport: imagen inválida en {0}',
      aggAvg: 'Prom.', aggMin: 'Mín.', aggMax: 'Máx.', aggCount: 'Cant.', totals: 'Totales', total: 'Total', subtotal: 'Subtotal',
      carry: 'Van', carryFrom: 'Vienen',
      fieldBad: 'Nombre de campo inválido: "{0}". Use letras, números y _ (hasta 40, sin espacios ni puntos) y que no parezca una celda de Excel (A1, R1C1).',
      fieldDup: 'Nombre de campo repetido en el documento: "{0}".',
      fieldType: 'Tipo de campo no soportado: "{0}" (text, multiline, list, checkbox).',
      listEmpty: 'El campo "{0}" es una lista sin opciones (options u optionsFrom).',
      wordPw: 'La contraseña de protección de Word admite de 1 a 15 caracteres ASCII (sin tildes ni ñ).',
      pdfLoad: 'No se pudo cargar el PDF {0} ({1})', pdfAppend: 'No se pudo anexar el PDF: {0}',
      imgLoad: 'No se pudo cargar la imagen {0} ({1})', imgFmt: 'Formato de imagen no soportado (use PNG o JPG).',
      canvas: 'Se requiere un navegador (canvas) para generar gráficos.', qrLib: 'No se cargó la librería de códigos QR.',
      codeKind: 'Tipo de código no soportado: {0} (use qr o code128).', chartLib: 'No se cargó la librería de gráficos (Chart.js).',
      appendPw: 'No se puede anexar PDFs a un PDF con contraseña.', pickList: 'Elija un valor de la lista.',
      maxLen: 'Máximo {0} caracteres.', xlPage: 'Página &P de &N',
      wordFields: 'Word: no se pudieron colocar todos los campos del formulario ({0} de {1}).',
      tplUrl: 'Defina la URL de la plantilla Word (atributo "Plantilla Word").', tplDl: 'No se pudo descargar la plantilla ({0})',
      generating: 'Generando reporte', readFile: 'No se pudo leer el archivo generado.',
      saveErr: 'No se pudo guardar en el servidor: {0}', notSaved: 'El servidor no guardó el documento.',
      fmtBad: 'Formato no soportado: {0}', noData: 'No hay datos para generar el reporte.',
      batchMax: 'El lote supera el máximo de {0} documentos.', layoutNF: 'No se encontró el diseño: {0}',
      querying: 'Consultando datos…', layoutBad: 'Diseño inválido: {0}', reportReq: 'Indique el reporte a generar (data-report).',
      dataErr: 'Error al obtener los datos.', commErr: 'Error de comunicación: {0}',
      layoutMissing: 'Falta el diseño: la consulta del reporte no devolvió LAYOUT y el atributo Diseño está vacío.',
      building: 'Armando el documento…', zipping: 'Comprimiendo {0} archivos…', genN: 'Generando {0} de {1}…',
      needApex: 'Guardar en el servidor requiere APEX.', saving: 'Guardando en el servidor…', saved: 'Documento guardado: {0}',
      zipDone: 'ZIP generado: {0} archivos de {1} documentos.', failed: 'No se pudo generar el reporte.',
      fileName: 'reporte', zipName: 'reportes.zip', sheet: 'Reporte', sheetN: 'Hoja', file: 'archivo',
      months: 'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic',
      pvTitle: 'Vista previa', pvDownload: 'Descargar', pvEmpty: 'La hoja está vacía.',
      pvTrunc: 'Se muestran las primeras {0} filas.', pvError: 'No se pudo mostrar la vista previa. Use Descargar para abrir el archivo.',
      mailBtn: 'Enviar por correo', mailTitle: 'Enviar por correo', mail_to: 'Para', mail_cc: 'CC', mail_bcc: 'CCO',
      mailSubject: 'Asunto', mailBody: 'Mensaje', mailHint: 'Separe varias direcciones con coma o punto y coma.',
      mailAll: 'Adjuntar todos los formatos', mailAttach: 'Adjunto: {0}', mailSend: 'Enviar', mailCancel: 'Cancelar',
      mailToReq: 'Indique al menos un destinatario en Para.', mailBad: 'Dirección de correo inválida: {0}',
      mailMax: 'Máximo {0} destinatarios.', mailSubjReq: 'Indique el asunto.', mailSize: 'Los adjuntos superan el máximo de {0} MB.',
      mailSending: 'Enviando…', mailSent: 'Correo enviado a {0}.', mailErr: 'No se pudo enviar el correo: {0}', mailFail: 'El servidor no envió el correo.'
    },
    en: {
      libLoad: 'Could not load library: {0}', yes: 'Yes', no: 'No', imgBad: 'novaReport: invalid image in {0}',
      aggAvg: 'Avg.', aggMin: 'Min.', aggMax: 'Max.', aggCount: 'Count', totals: 'Totals', total: 'Total', subtotal: 'Subtotal',
      carry: 'Carried forward', carryFrom: 'Brought forward',
      fieldBad: 'Invalid field name: "{0}". Use letters, numbers and _ (up to 40, no spaces or dots) and avoid names that look like an Excel cell (A1, R1C1).',
      fieldDup: 'Duplicate field name in the document: "{0}".',
      fieldType: 'Unsupported field type: "{0}" (text, multiline, list, checkbox).',
      listEmpty: 'Field "{0}" is a list with no options (options or optionsFrom).',
      wordPw: 'The Word protection password must be 1 to 15 ASCII characters (no accented letters).',
      pdfLoad: 'Could not load PDF {0} ({1})', pdfAppend: 'Could not append the PDF: {0}',
      imgLoad: 'Could not load image {0} ({1})', imgFmt: 'Unsupported image format (use PNG or JPG).',
      canvas: 'A browser (canvas) is required to render charts.', qrLib: 'The QR code library was not loaded.',
      codeKind: 'Unsupported code type: {0} (use qr or code128).', chartLib: 'The chart library (Chart.js) was not loaded.',
      appendPw: 'PDFs cannot be appended to a password-protected PDF.', pickList: 'Choose a value from the list.',
      maxLen: 'Maximum {0} characters.', xlPage: 'Page &P of &N',
      wordFields: 'Word: not all form fields could be placed ({0} of {1}).',
      tplUrl: 'Set the Word template URL ("Word Template" attribute).', tplDl: 'Could not download the template ({0})',
      generating: 'Generating report', readFile: 'Could not read the generated file.',
      saveErr: 'Could not save on the server: {0}', notSaved: 'The server did not save the document.',
      fmtBad: 'Unsupported format: {0}', noData: 'There is no data to generate the report.',
      batchMax: 'The batch exceeds the maximum of {0} documents.', layoutNF: 'Layout not found: {0}',
      querying: 'Fetching data…', layoutBad: 'Invalid layout: {0}', reportReq: 'Specify the report to generate (data-report).',
      dataErr: 'Error fetching the data.', commErr: 'Communication error: {0}',
      layoutMissing: 'Missing layout: the report query returned no LAYOUT and the Layout attribute is empty.',
      building: 'Building the document…', zipping: 'Compressing {0} files…', genN: 'Generating {0} of {1}…',
      needApex: 'Saving on the server requires APEX.', saving: 'Saving on the server…', saved: 'Document saved: {0}',
      zipDone: 'ZIP generated: {0} files from {1} documents.', failed: 'The report could not be generated.',
      fileName: 'report', zipName: 'reports.zip', sheet: 'Report', sheetN: 'Sheet', file: 'file',
      months: 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec',
      pvTitle: 'Preview', pvDownload: 'Download', pvEmpty: 'The sheet is empty.',
      pvTrunc: 'Showing the first {0} rows.', pvError: 'The preview could not be shown. Use Download to open the file.',
      mailBtn: 'Send by email', mailTitle: 'Send by email', mail_to: 'To', mail_cc: 'CC', mail_bcc: 'BCC',
      mailSubject: 'Subject', mailBody: 'Message', mailHint: 'Separate several addresses with a comma or semicolon.',
      mailAll: 'Attach all formats', mailAttach: 'Attachment: {0}', mailSend: 'Send', mailCancel: 'Cancel',
      mailToReq: 'Enter at least one recipient in To.', mailBad: 'Invalid email address: {0}',
      mailMax: 'Maximum {0} recipients.', mailSubjReq: 'Enter the subject.', mailSize: 'The attachments exceed the maximum of {0} MB.',
      mailSending: 'Sending…', mailSent: 'Email sent to {0}.', mailErr: 'The email could not be sent: {0}', mailFail: 'The server did not send the email.'
    }
  };
  function NRT(k) {
    var s = (I18N[LANG] || I18N.en)[k], a = arguments;
    if (s === undefined) { s = I18N.en[k]; }
    return String(s).replace(/\{(\d)\}/g, function (m, i) { var v = a[+i + 1]; return v === undefined || v === null ? '' : String(v); });
  }
  function pickLang(v) { v = String(v || '').toLowerCase(); return /^es/.test(v) ? 'es' : (/^en/.test(v) ? 'en' : null); }
  function autoLang() {
    var l = '';
    try { if (window.apex && apex.locale && apex.locale.getLanguage) { l = apex.locale.getLanguage() || ''; } } catch (e) {}
    try { if (!l && typeof document !== 'undefined' && document.documentElement) { l = document.documentElement.lang || ''; } } catch (e2) {}
    return /^es/i.test(String(l)) ? 'es' : 'en';
  }
  /* locale (1.24): separadores de números y formato de fecha de PDF y Word; Excel recibe el formato de fecha.
     "locale": "es-ES" | "en-US" | "de-DE" (los toma de Intl) o { "decimal": ",", "thousands": ".", "date": "dd/mm/yyyy" }.
     Sin locale: 1,234.50 y dd/mm/yyyy, como hasta 1.23. */
  var LOC = { dec: '.', grp: ',', date: null, xl: 'dd/mm/yyyy' };
  function setLocale(layout, opt) {
    LANG = pickLang(layout && layout.lang) || pickLang(opt && opt.lang) || autoLang();
    var l = layout && (layout.locale || (layout.page && layout.page.locale)), d = '.', g = ',', dt = null, x;
    if (typeof l === 'string' && l && typeof Intl !== 'undefined') {
      try {
        new Intl.NumberFormat(l).formatToParts(1234567.5).forEach(function (p) {
          if (p.type === 'decimal') { d = p.value; } else if (p.type === 'group') { g = /\s/.test(p.value) ? ' ' : p.value; }
        });
        dt = new Intl.DateTimeFormat(l, { day: '2-digit', month: '2-digit', year: 'numeric', timeZone: 'UTC' }).formatToParts(new Date(Date.UTC(2001, 10, 22))).map(function (p) {
          return p.type === 'day' ? 'dd' : (p.type === 'month' ? 'mm' : (p.type === 'year' ? 'yyyy' : (p.type === 'literal' ? p.value : '')));
        }).join('');
      } catch (e) { d = '.'; g = ','; dt = null; }
    } else if (l && typeof l === 'object') {
      if (l.decimal) { d = String(l.decimal).charAt(0); }
      if (l.thousands !== undefined && l.thousands !== null) { g = String(l.thousands).charAt(0); }
      else if (d === ',') { g = '.'; }
      if (l.date) { dt = String(l.date); }
    }
    if (dt && !/dd/i.test(dt)) { dt = null; }
    x = dt ? dt.replace(/yyyy|yy|mmm|mon|mm|dd/gi, function (t) { t = t.toLowerCase(); return t === 'mon' ? 'mmm' : t; }) : 'dd/mm/yyyy';
    LOC = { dec: d, grp: g, date: dt && dt.toLowerCase() !== 'dd/mm/yyyy' ? dt : null, xl: x };
  }
  function locNum(s) {
    if (LOC.dec === '.' && LOC.grp === ',') { return s; }
    return String(s).replace(/[,.]/g, function (c) { return c === ',' ? LOC.grp : LOC.dec; });
  }
  function locDate(s) {
    if (!LOC.date) { return s; }
    var m = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(String(s));
    if (!m) { return s; }
    return LOC.date.replace(/yyyy|yy|mmm|mon|mm|dd/gi, function (t) {
      t = t.toLowerCase();
      return t === 'yyyy' ? m[3] : (t === 'yy' ? m[3].substr(2) : (t === 'dd' ? m[1] : (t === 'mm' ? m[2] : NRT('months').split(',')[+m[2] - 1])));
    });
  }

  /* ------------------------------------------------------------------ utilidades */
  var THEME = { primary: '#1F4E79', headText: '#FFFFFF', zebra: '#F5F7FA', totals: '#E6ECF2',
                text: '#000000', muted: '#787878', fontSize: 7, group: '#DCE6F0', link: '#0563C1' };

  function isNum(v) { return typeof v === 'number' && !isNaN(v); }
  function hexRgb(h) {
    h = String(h || '#000000').replace('#', '');
    if (h.length === 3) { h = h.replace(/(.)/g, '$1$1'); }
    return [parseInt(h.substr(0, 2), 16), parseInt(h.substr(2, 2), 16), parseInt(h.substr(4, 2), 16)];
  }
  function argb(h) { return 'FF' + String(h || '#000000').replace('#', '').toUpperCase(); }
  function hexNo(h) { return String(h || '#000000').replace('#', '').toUpperCase(); }
  function pad(n) { return (n < 10 ? '0' : '') + n; }
  function now() {
    var d = new Date();
    return locDate(pad(d.getDate()) + '/' + pad(d.getMonth() + 1) + '/' + d.getFullYear()) + ' ' + pad(d.getHours()) + ':' + pad(d.getMinutes());
  }
  function today() { var s = now(); return s.substr(0, s.lastIndexOf(' ')); }
  function label(col) { var s = String(col).toLowerCase().replace(/_/g, ' '); return s.charAt(0).toUpperCase() + s.slice(1); }
  function parseDate(s) {
    var m = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(String(s || ''));
    return m ? new Date(Date.UTC(+m[3], +m[2] - 1, +m[1])) : null;
  }
  function safeName(s) { return String(s || NRT('file')).replace(/[\\\/:*?"<>|]+/g, '_').trim(); }

  function fmt(v, f) {
    if (v === null || v === undefined || v === '') { return ''; }
    if (!f) { return LOC.date ? locDate(String(v)) : String(v); }
    if (isMask(f)) { return maskFmt(v, f); }
    var p = f.split(':'), k = p[0];
    if (k === 'money' || k === 'num') {
      var d = p[1] !== undefined ? +p[1] : 2, n = Number(v);
      return isNaN(n) ? String(v) : locNum(n.toLocaleString('en-US', { minimumFractionDigits: d, maximumFractionDigits: d }));
    }
    if (k === 'int') { return isNaN(Number(v)) ? String(v) : locNum(Math.round(Number(v)).toLocaleString('en-US')); }
    if (k === 'date') { return locDate(String(v)); }
    if (k === 'pct') { return fmt(v, 'num:' + (p[1] || 2)) + '%'; }
    if (k === 'upper') { return String(v).toUpperCase(); }
    if (k === 'lower') { return String(v).toLowerCase(); }
    if (k === 'yn') { return v === 'Y' || v === 'S' ? NRT('yes') : (v === 'N' ? NRT('no') : String(v)); }
    if (k === 'letras') { return isNaN(Number(v)) ? String(v) : letras(Number(v), p.slice(1).join(':')); }
    if (k === 'words') { return isNaN(Number(v)) ? String(v) : words(Number(v), p.slice(1).join(':')); }
    return String(v);
  }
  /* Formatos que siempre producen texto (Excel no deja el número) */
  function textFmt(f) { return /^(upper|lower|yn|letras|words)(:|$)/.test(f || ''); }

  /* 1.20: máscara numérica estilo Excel -> mask:B/. #,##0.00;(B/. #,##0.00);"-"
     Secciones: positivo;negativo;cero. Literales sueltos o entre comillas, \x escapa un carácter,
     % multiplica por 100, comas al final del entero dividen entre 1000, [Red] y similares solo van a Excel.
     1.21: coma decimal escrita en la máscara (B/. #.##0,00) y modelo de Oracle (ora:FML999G999G990D00;nls=,.).
     PDF/Word la aplican aquí; Excel recibe el formato equivalente en numFmt (la celda sigue siendo número). */
  var MASK_C = {};
  function maskSecs(src) {
    var out = [], cur = '', q = false;
    for (var i = 0; i < src.length; i++) {
      var ch = src.charAt(i);
      if (ch === '\\' && !q) { cur += ch + (src.charAt(i + 1) || ''); i++; continue; }
      if (ch === '"') { q = !q; }
      if (ch === ';' && !q) { out.push(cur); cur = ''; continue; }
      cur += ch;
    }
    out.push(cur);
    return out;
  }
  function maskSec(src) {
    var toks = [], num = null, done = false, lit = '', pct = false, i, ch;
    var flush = function () { if (lit) { toks.push({ t: 'l', v: lit }); lit = ''; } };
    for (i = 0; i < src.length; i++) {
      ch = src.charAt(i);
      if (ch === '"') { var e = src.indexOf('"', i + 1); if (e < 0) { e = src.length; } lit += src.slice(i + 1, e); i = e; continue; }
      if (ch === '\\') { lit += src.charAt(i + 1); i++; continue; }
      if (ch === '[') { var b = src.indexOf(']', i); if (b > 0) { flush(); toks.push({ t: 'x', v: src.slice(i, b + 1) }); i = b; continue; } }
      if (ch === '_') { lit += ' '; i++; continue; }
      if (ch === '*') { i++; continue; }
      if (!done && /[#0?,.]/.test(ch) && (num !== null || /[#0?]/.test(ch) || (ch === '.' && /[#0?]/.test(src.charAt(i + 1))))) {
        if (num === null) { flush(); num = ''; toks.push({ t: 'n' }); }
        num += ch; continue;
      }
      if (num !== null) { done = true; }
      if (ch === '%') { pct = true; }
      lit += ch;
    }
    flush();
    num = num || '';
    /* 1.21: coma decimal (#.##0,00 o 0,00). 0,000 y #,##0 siguen siendo miles, como en Excel */
    var lc = num.lastIndexOf(','), eu = false;
    if (lc >= 0 && /^[#0?]+$/.test(num.slice(lc + 1))) {
      eu = num.indexOf('.') >= 0 ? num.lastIndexOf('.') < lc : num.length - lc - 1 !== 3;
    }
    if (eu) { num = num.replace(/[.,]/g, function (c) { return c === '.' ? ',' : '.'; }); }
    var endC = (/,+$/.exec(num) || [''])[0].length, core = num.slice(0, num.length - endC);
    var dot = core.indexOf('.'), ip = dot < 0 ? core : core.slice(0, dot), dp = dot < 0 ? '' : core.slice(dot + 1);
    var trail = (/,+$/.exec(ip) || [''])[0].length + endC;
    ip = ip.slice(0, ip.length - trail);
    return { toks: toks, raw: num, hasNum: !!num, pct: pct, scale: Math.pow(1000, trail),
             group: ip.indexOf(',') >= 0, minInt: (ip.match(/0/g) || []).length,
             maxDec: (dp.match(/[#0?]/g) || []).length, minDec: (dp.match(/0/g) || []).length,
             dec: eu ? ',' : '.', grp: eu ? '.' : ',' };
  }
  /* 1.21: modelo de formato de Oracle (TO_CHAR) -> máscara.
     ora:FML999G999G990D00;nls=,.;cur='B/. ';iso=USD
     Elementos: 9 0 G D , . L U C $ PR MI S B FM. Nunca rellena con espacios; FM además quita los ceros finales de los 9 decimales.
     nls = carácter decimal y de miles (como NLS_NUMERIC_CHARACTERS); cur = símbolo de L/U; iso = código de C */
  function oraMask(spec) {
    var parts = [], cur = '', q = '', i, c;
    for (i = 0; i < spec.length; i++) {
      c = spec.charAt(i);
      if (q) { if (c === q) { q = ''; } else { cur += c; } continue; }
      if (c === "'" || c === '"') { q = c; continue; }
      if (c === ';') { parts.push(cur); cur = ''; continue; }
      cur += c;
    }
    parts.push(cur);
    var model = parts.shift().trim().toUpperCase(), fm = /^FM/.test(model), o = { nls: '.,', cur: '$', iso: 'USD' };
    parts.forEach(function (p) { var k = p.indexOf('='); if (k > 0) { o[p.slice(0, k).trim().toLowerCase()] = p.slice(k + 1); } });
    model = model.replace(/^FM/, '');
    var pr = /PR$/.test(model), mi = !pr && /MI$/.test(model);
    if (pr || mi) { model = model.slice(0, -2); }
    var sL = /^S/.test(model), sT = !sL && !pr && !mi && /S$/.test(model);
    if (sL) { model = model.slice(1); } else if (sT) { model = model.slice(0, -1); }
    var blank = model.indexOf('B') >= 0, pre = '', post = '', ip = '', dp = '', seenD = false, seenDig = false;
    model = model.replace(/B/g, '');
    for (i = 0; i < model.length; i++) {
      c = model.charAt(i);
      if (c === '9' || c === '0') { seenDig = true; if (seenD) { dp += c === '9' && fm ? '#' : '0'; } else { ip += c; } }
      else if (c === 'G' || c === ',') { if (!seenD) { ip += ','; } }
      else if (c === 'D' || c === '.') { seenD = true; }
      else if (c === 'L' || c === 'U' || c === 'C' || c === '$') {
        var lt = c === 'C' ? o.iso : (c === '$' ? '$' : o.cur);
        if (seenDig) { post += lt; } else { pre += lt; }
      }
    }
    var f0 = ip.indexOf('0');
    ip = ip.replace(/[90]/g, function (d, k) { return f0 >= 0 && k >= f0 ? '0' : '#'; }).replace(/^,+/, '');
    var num = ip + (dp ? '.' + dp : '') || '#';
    var qt = function (s) { return s ? '"' + String(s).replace(/"/g, '') + '"' : ''; };
    var pos = qt(pre) + num + qt(post), src = pos;
    if (pr) { src = pos + ';' + qt('<' + pre) + num + qt(post + '>'); }
    else if (mi) { src = pos + ';' + qt(pre) + num + qt(post + '-'); }
    else if (sL) { src = qt('+' + pre) + num + qt(post) + ';' + qt('-' + pre) + num + qt(post); }
    else if (sT) { src = qt(pre) + num + qt(post + '+') + ';' + qt(pre) + num + qt(post + '-'); }
    if (blank) { if (src === pos) { src += ';' + qt('-' + pre) + num + qt(post); } src += ';""'; }
    var nls = String(o.nls || '.,');
    return { src: src, dec: nls.charAt(0) || '.', grp: nls.charAt(1) || ',' };
  }
  function maskOf(f) {
    f = String(f);
    if (!MASK_C[f]) {
      if (/^ora:/.test(f)) {
        var o = oraMask(f.slice(4));
        MASK_C[f] = maskSecs(o.src).map(function (x) { var s = maskSec(x); s.dec = o.dec; s.grp = o.grp; return s; });
      } else { MASK_C[f] = maskSecs(maskSrc(f)).map(maskSec); }
    }
    return MASK_C[f];
  }
  function maskFmt(v, f) {
    var n = Number(v);
    if (v === null || v === undefined || v === '' || isNaN(n)) { return v === null || v === undefined ? '' : String(v); }
    var secs = maskOf(f), s = secs[0], neg = false;
    if (n < 0 && secs.length > 1 && secs[1].toks.length) { s = secs[1]; n = -n; }
    else if (n < 0) { neg = true; n = -n; }
    if (n === 0 && secs.length > 2) { s = secs[2]; neg = false; }
    if (s.pct) { n = n * 100; }
    n = n / s.scale;
    var r = Number(n.toFixed(s.maxDec));
    if (r === 0) { neg = false; }
    var txt = r.toLocaleString('en-US', { useGrouping: s.group, minimumIntegerDigits: Math.max(1, Math.min(21, s.minInt)),
                                          minimumFractionDigits: s.minDec, maximumFractionDigits: s.maxDec });
    if (!s.minInt && /^0(\.|$)/.test(txt)) { txt = txt.slice(1); }
    if (s.dec !== '.' || s.grp !== ',') { txt = txt.replace(/[.,]/g, function (c) { return c === '.' ? s.dec : s.grp; }); }
    var out = s.toks.map(function (t) { return t.t === 'n' ? txt : (t.t === 'x' ? '' : t.v); }).join('');
    return neg ? '-' + out : out;
  }
  /* Formato Excel equivalente: literales entre comillas y separadores en notación de Excel
     (Excel muestra miles y decimales según la configuración regional del equipo) */
  function maskXl(f) {
    return maskOf(f).map(function (s) {
      return s.toks.map(function (t) {
        if (t.t === 'n') { return s.raw; }
        if (t.t === 'x') { return t.v; }
        return t.v.split('%').map(function (x) { return x ? '"' + x.replace(/"/g, '') + '"' : ''; }).join('%');
      }).join('') || '""';
    }).join(';');
  }
  /* mask:..., ora:... o una máscara escrita sin prefijo (B/. #,##0.00): cualquier formato que no sea una palabra conocida y tenga # o 0 */
  var FMT_KEYS = /^(money|num|int|pct|date|upper|lower|yn|letras|words)(:|$)/;
  function isMask(f) { f = f || ''; return /^(mask|ora):/.test(f) || (!FMT_KEYS.test(f) && /[#0]/.test(f)); }
  function maskSrc(f) { f = String(f); return /^mask:/.test(f) ? f.slice(5) : f; }
  /* numFmt de Excel para una columna numérica de tabla */
  function xlNumFmt(f) {
    if (isMask(f)) { return maskXl(f); }
    return f === 'int' ? '#,##0' : (f === 'money' || /^num/.test(f || '') ? '#,##0.' + new Array(((f || '').split(':')[1] || 2) * 1 + 1).join('0') : 'General');
  }

  /* Monto en letras: letras -> MIL DOSCIENTOS TREINTA Y CUATRO CON 50/100; letras:BALBOA/BALBOAS -> ... BALBOAS CON 50/100 */
  var L_U = ['', 'UN', 'DOS', 'TRES', 'CUATRO', 'CINCO', 'SEIS', 'SIETE', 'OCHO', 'NUEVE', 'DIEZ', 'ONCE', 'DOCE', 'TRECE',
             'CATORCE', 'QUINCE', 'DIECISÉIS', 'DIECISIETE', 'DIECIOCHO', 'DIECINUEVE', 'VEINTE', 'VEINTIÚN', 'VEINTIDÓS',
             'VEINTITRÉS', 'VEINTICUATRO', 'VEINTICINCO', 'VEINTISÉIS', 'VEINTISIETE', 'VEINTIOCHO', 'VEINTINUEVE'];
  var L_D = ['', '', '', 'TREINTA', 'CUARENTA', 'CINCUENTA', 'SESENTA', 'SETENTA', 'OCHENTA', 'NOVENTA'];
  var L_C = ['', 'CIENTO', 'DOSCIENTOS', 'TRESCIENTOS', 'CUATROCIENTOS', 'QUINIENTOS', 'SEISCIENTOS', 'SETECIENTOS',
             'OCHOCIENTOS', 'NOVECIENTOS'];
  function letras999(n) {
    if (n === 100) { return 'CIEN'; }
    var c = Math.floor(n / 100), r = n % 100, out = [];
    if (c) { out.push(L_C[c]); }
    if (r) { out.push(r < 30 ? L_U[r] : L_D[Math.floor(r / 10)] + (r % 10 ? ' Y ' + L_U[r % 10] : '')); }
    return out.join(' ');
  }
  function letrasEntero(n) {
    if (n === 0) { return 'CERO'; }
    var out = [], g = [[1e12, 'BILLÓN', 'BILLONES'], [1e6, 'MILLÓN', 'MILLONES']];
    g.forEach(function (x) {
      var q = Math.floor(n / x[0]);
      if (q) { out.push(q === 1 ? 'UN ' + x[1] : letrasEntero(q) + ' ' + x[2]); n -= q * x[0]; }
    });
    var m = Math.floor(n / 1000), u = n % 1000;
    if (m) { out.push(m === 1 ? 'MIL' : letras999(m) + ' MIL'); }
    if (u) { out.push(letras999(u)); }
    return out.join(' ');
  }
  function letras(v, moneda) {
    var neg = v < 0, c = Math.round(Math.abs(v) * 100), e = Math.floor(c / 100), d = c % 100;
    var t = letrasEntero(e);
    if (!moneda) { t = t.replace(/ÚN$/, 'UNO').replace(/ UN$|^UN$/, function (x) { return x + 'O'; }); }
    else {
      if (/(MILLÓN|MILLONES|BILLÓN|BILLONES)$/.test(t)) { t += ' DE'; }
      var mm = String(moneda).toUpperCase().split('/');          // letras:BALBOA/BALBOAS = singular/plural
      t += ' ' + (e === 1 && mm.length > 1 ? mm[0] : mm[mm.length - 1]);
    }
    return (neg ? 'MENOS ' : '') + t + ' CON ' + (d < 10 ? '0' : '') + d + '/100';
  }

  /* 1.24: monto en letras en inglés: words -> ONE THOUSAND TWO HUNDRED THIRTY-FOUR AND 50/100; words:DOLLAR/DOLLARS -> ... DOLLARS AND 50/100 */
  var W_U = ['', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT', 'NINE', 'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN',
             'FOURTEEN', 'FIFTEEN', 'SIXTEEN', 'SEVENTEEN', 'EIGHTEEN', 'NINETEEN'];
  var W_D = ['', '', 'TWENTY', 'THIRTY', 'FORTY', 'FIFTY', 'SIXTY', 'SEVENTY', 'EIGHTY', 'NINETY'];
  function words999(n) {
    var c = Math.floor(n / 100), r = n % 100, out = [];
    if (c) { out.push(W_U[c] + ' HUNDRED'); }
    if (r) { out.push(r < 20 ? W_U[r] : W_D[Math.floor(r / 10)] + (r % 10 ? '-' + W_U[r % 10] : '')); }
    return out.join(' ');
  }
  function wordsInt(n) {
    if (n === 0) { return 'ZERO'; }
    var out = [];
    [[1e12, 'TRILLION'], [1e9, 'BILLION'], [1e6, 'MILLION'], [1e3, 'THOUSAND']].forEach(function (x) {
      var q = Math.floor(n / x[0]);
      if (q) { out.push(wordsInt(q) + ' ' + x[1]); n -= q * x[0]; }
    });
    if (n) { out.push(words999(n)); }
    return out.join(' ');
  }
  function words(v, cur) {
    var neg = v < 0, c = Math.round(Math.abs(v) * 100), e = Math.floor(c / 100), d = c % 100, t = wordsInt(e);
    if (cur) { var mm = String(cur).toUpperCase().split('/'); t += ' ' + (e === 1 && mm.length > 1 ? mm[0] : mm[mm.length - 1]); }
    return (neg ? 'MINUS ' : '') + t + ' AND ' + (d < 10 ? '0' : '') + d + '/100';
  }

  /* ------------------------------------------------------------------ contexto y plantillas */
  function getItem(name) {
    try { return window.apex && apex.item ? apex.item(name).getValue() : ''; } catch (e) { return ''; }
  }
  function lookup(ctx, key, row) {
    var up = String(key).toUpperCase(), i = up.indexOf('.');
    if (i > 0) {
      var sc = up.substr(0, i), col = up.substr(i + 1);
      if (sc === 'DOC') { return ctx.doc ? ctx.doc[col] : undefined; }
      if (sc === 'PARAM') { return ctx.params ? ctx.params[col] : undefined; }
      if (sc === 'ITEM') { return getItem(col); }
      var r = (ctx.S[sc] || [])[0];
      return r ? r[col] : undefined;
    }
    if (up === 'NOW') { return now(); }
    if (up === 'TODAY') { return today(); }
    if (up === 'PAGE' || up === 'PAGES' || up === 'DOCPAGE' || up === 'DOCPAGES') { return '{' + up + '}'; }
    if (row && Object.prototype.hasOwnProperty.call(row, up)) { return row[up]; }
    if (ctx.doc && Object.prototype.hasOwnProperty.call(ctx.doc, up)) { return ctx.doc[up]; }
    return ctx.params ? ctx.params[up] : undefined;
  }
  function tpl(str, ctx, row) {
    if (str === null || str === undefined) { return ''; }
    return String(str).replace(/\{([A-Za-z0-9_$#.]+)(?:\|((?:mask|ora):[^}]+|[A-Za-z0-9:/ÁÉÍÓÚÑÜáéíóúñü]+|[^}]*[#0][^}]*))?\}/g, function (m, k, f) {
      var v = lookup(ctx, k, row);
      return v === undefined || v === null ? '' : fmt(v, f);
    });
  }
  /* Condiciones simples: COL == 'X' && OTRA != 2 || !COL3 */
  function literal(s) {
    s = s.trim();
    if (/^'.*'$/.test(s) || /^".*"$/.test(s)) { return s.slice(1, -1); }
    if (s === 'null') { return null; }
    if (s !== '' && !isNaN(Number(s))) { return Number(s); }
    return undefined;
  }
  function atom(a, ctx, row) {
    var m = /^\s*(!?)\s*([A-Za-z0-9_$#.]+)\s*(==|!=|>=|<=|>|<)?\s*(.*)$/.exec(a);
    if (!m) { return false; }
    var v = lookup(ctx, m[2], row);
    if (!m[3]) { var t = !(v === null || v === undefined || v === '' || v === 0 || v === 'N'); return m[1] ? !t : t; }
    var l = literal(m[4]);
    if (l === undefined) { l = lookup(ctx, m[4].trim(), row); }
    var eq = (v === null || v === undefined || v === '') ? (l === null || l === '') : String(v) === String(l);
    switch (m[3]) {
      case '==': return eq;
      case '!=': return !eq;
      case '>': return Number(v) > Number(l);
      case '<': return Number(v) < Number(l);
      case '>=': return Number(v) >= Number(l);
      case '<=': return Number(v) <= Number(l);
    }
    return false;
  }
  function cond(expr, ctx, row) {
    if (expr === undefined || expr === null || expr === '') { return true; }
    if (typeof expr === 'function') { return !!expr(row, ctx); }
    return String(expr).split('||').some(function (o) {
      return o.split('&&').every(function (a) { return atom(a, ctx, row); });
    });
  }
  function rowsOf(sec, ctx) {
    if (sec._rows) { return sec._rows; }
    var rows = ctx.S[String(sec.source || '').toUpperCase()] || [];
    return sec.filter ? rows.filter(function (r) { return cond(sec.filter, ctx, r); }) : rows;
  }
  function colorOf(c, ctx, row) {
    if (!c) { return null; }
    if (typeof c === 'string') { return c; }
    var v = lookup(ctx, c.by, row);
    return (c.values && c.values[v]) || c['default'] || null;
  }
  function styleOf(rules, ctx, row) {
    var out = null;
    (rules || []).some(function (r) { if (cond(r.when, ctx, row)) { out = r; return true; } return false; });
    return out;
  }

  /* Texto enriquecido:
     **negrita**  *cursiva*  ***ambas***  ~~tachado~~  ++subrayado++
     [f=times]...[/f] (helvetica | times | courier)   [c=#AA1E1E]...[/c] color   \* escapa
     1.22: [a=https://...]texto[/a] hipervínculo (subrayado y en el color de vínculo, salvo [c=] dentro del vínculo) */
  var FONTS = { helvetica: ['helvetica', 'Arial'], arial: ['helvetica', 'Arial'], times: ['times', 'Times New Roman'],
                serif: ['times', 'Times New Roman'], courier: ['courier', 'Courier New'], mono: ['courier', 'Courier New'] };
  /* 1.22: URL de un hipervínculo. Acepta http(s), mailto, tel y ftp; "www." pasa a https://; una ruta relativa
     (f?p=..., /ords/...) se completa con la URL de la página. Cualquier otro esquema (javascript:, data:...) se descarta */
  function linkUrl(u) {
    u = String(u === null || u === undefined ? '' : u).trim();
    if (!u) { return null; }
    if (/^www\./i.test(u)) { u = 'https://' + u; }
    if (/^(https?:|mailto:|tel:|ftp:)/i.test(u)) { return u.replace(/ /g, '%20'); }
    if (/^[A-Za-z][A-Za-z0-9+.-]*:/.test(u)) { return null; }
    try { if (window.location && /^https?:/.test(window.location.href)) { return new URL(u, window.location.href).href; } } catch (e) { /* sin base */ }
    return null;
  }
  /* href de una columna, campo o imagen: plantilla con {COL} de la fila */
  function hrefOf(o, ctx, row) { return o && o.href ? linkUrl(tpl(o.href, ctx, row)) : null; }
  /* PDF: vínculo sobre una celda de AutoTable y subrayado del texto (mismo cálculo de posición que AutoTable) */
  function pdfCellLink(doc, cell, url, under) {
    if (!url) { return; }
    doc.link(cell.x, cell.y, cell.width, cell.height, { url: url });
    var lines = Array.isArray(cell.text) ? cell.text : [cell.text];
    if (under === false || !lines.join('')) { return; }
    var fs = doc.internal.getFontSize() / doc.internal.scaleFactor, lh = fs * (doc.getLineHeightFactor ? doc.getLineHeightFactor() : 1.15);
    var p = cell.getTextPos(), va = cell.styles.valign, ha = cell.styles.halign, y = p.y + fs * (2 - 1.15);
    if (va === 'middle') { y -= lines.length / 2 * lh; } else if (va === 'bottom') { y -= lines.length * lh; }
    var tc = cell.styles.textColor;
    if (Array.isArray(tc)) { doc.setDrawColor(tc[0], tc[1], tc[2]); } else if (typeof tc === 'string' && /^#/.test(tc)) { var tr = hexRgb(tc); doc.setDrawColor(tr[0], tr[1], tr[2]); } else { doc.setDrawColor(tc || 0); }
    doc.setLineWidth(fs * 0.035);
    lines.forEach(function (ln, i) {
      var w = doc.getStringUnitWidth(String(ln)) * fs, x = ha === 'right' ? p.x - w : (ha === 'center' ? p.x - w / 2 : p.x), yy = y + i * lh + fs * 0.17;
      if (w > 0) { doc.line(x, yy, x + w, yy); }
    });
  }
  function fontKey(f) { f = String(f || 'helvetica').toLowerCase(); return FONTS[f] ? f : 'helvetica'; }
  function richRuns(s, base) {
    base = base || {};
    var out = [], st = { b: false, i: false, u: false, s: false }, fonts = [base.font || 'helvetica'], colors = [base.color || null], links = [];
    var buf = '', k = 0, m;
    s = String(s === null || s === undefined ? '' : s);
    function push() {
      if (!buf) { return; }
      var lk = links[links.length - 1], c = colors[colors.length - 1];
      if (lk && lk.url && colors.length <= lk.cd) { c = base.link || THEME.link; }
      out.push({ t: buf, b: st.b, i: st.i, u: st.u || !!(lk && lk.url), s: st.s, f: fontKey(fonts[fonts.length - 1]), c: c, h: lk ? lk.url : null });
      buf = '';
    }
    while (k < s.length) {
      var rest = s.substr(k);
      if (rest.charAt(0) === '\\' && rest.length > 1) { buf += rest.charAt(1); k += 2; continue; }
      if ((m = /^\[f=([A-Za-z]+)\]/.exec(rest))) { push(); fonts.push(m[1]); k += m[0].length; continue; }
      if (rest.substr(0, 4) === '[/f]') { push(); if (fonts.length > 1) { fonts.pop(); } k += 4; continue; }
      if ((m = /^\[c=(#[0-9A-Fa-f]{3,6})\]/.exec(rest))) { push(); colors.push(m[1]); k += m[0].length; continue; }
      if (rest.substr(0, 4) === '[/c]') { push(); if (colors.length > 1) { colors.pop(); } k += 4; continue; }
      if ((m = /^\[a=([^\]\s]*)\]/.exec(rest))) { push(); links.push({ url: linkUrl(m[1]), cd: colors.length }); k += m[0].length; continue; }
      if (rest.substr(0, 4) === '[/a]') { push(); links.pop(); k += 4; continue; }
      if (rest.substr(0, 3) === '***') { push(); st.b = !st.b; st.i = !st.i; k += 3; continue; }
      if (rest.substr(0, 2) === '**') { push(); st.b = !st.b; k += 2; continue; }
      if (rest.substr(0, 2) === '~~') { push(); st.s = !st.s; k += 2; continue; }
      if (rest.substr(0, 2) === '++') { push(); st.u = !st.u; k += 2; continue; }
      if (rest.charAt(0) === '*') { push(); st.i = !st.i; k += 1; continue; }
      buf += rest.charAt(0); k++;
    }
    push();
    return out;
  }
  function paragraphsOf(sec, ctx) {
    var row = sec.source ? rowsOf(sec, ctx)[0] : null;
    var src = Array.isArray(sec.text) ? sec.text : String(sec.text === undefined ? '' : sec.text).split('\n');
    return src.map(function (p) { return tpl(p, ctx, row); });
  }
  function plainOf(runs) { return runs.map(function (r) { return r.t; }).join(''); }

  /* Columnas: definidas o automáticas desde los tipos de la fuente */
  function columnsOf(sec, ctx, rows) {
    var src = String(sec.source || '').toUpperCase(), types = sec._types || ctx.T[src] || {};
    var cols = sec.columns;
    if (!cols || !cols.length) {
      cols = Object.keys(types).filter(function (c) { return c !== 'DOC_KEY'; }).map(function (c) { return { col: c }; });
    }
    cols = cols.filter(function (c) { return typeof c === 'string' || !c.when || cond(c.when, ctx, null); });
    return cols.map(function (c) {
      c = typeof c === 'string' ? { col: c } : c;
      var name = c.col ? String(c.col).toUpperCase() : null, t = name ? types[name] : null, f = c.fmt;
      if (!f && t === 'NUMBER' && !c.value) {
        f = rows.some(function (r) { return isNum(r[name]) && Math.round(r[name]) !== r[name]; }) ? 'money' : null;
      }
      var ci = c.cell && CELL_IMG[c.cell.type] ? c.cell : null;
      return { col: name, value: c.value !== undefined ? c.value : (c.cell && c.cell.type === 'texto' ? c.cell.text : undefined),
               label: c.label !== undefined ? c.label : label(name || ''), cell: ci,
               valign: /^(top|middle|bottom)$/.test(String(c.valign || '').toLowerCase()) ? String(c.valign).toLowerCase() : null,
               fmt: f, map: c.map, bold: !!c.bold, width: c.width,
               align: c.align || (ci ? 'center' : null) || (textFmt(f) ? 'left' : (t === 'NUMBER' || f === 'money' || f === 'int' || f === 'num' || isMask(f) ? 'right' : (t === 'DATE' || f === 'date' ? 'center' : 'left'))),
               cellStyle: c.cellStyle, color: c.color, headAlign: c.headAlign, href: c.href || (c.cell && c.cell.href) || null,
               isNum: !ci && !textFmt(f) && ((t === 'NUMBER' && !c.map && !c.value) || f === 'money' || f === 'int' || /^num/.test(f || '') || isMask(f)) };
    });
  }
  function groupsOf(sec, cols) {
    var out = [], used = 0;
    (sec.groups || []).forEach(function (g) {
      var n = Math.max(1, Math.min(g.cols || 1, cols.length - used));
      if (used < cols.length) { out.push({ label: g.label || '', cols: n, from: used, gap: !g.label }); used += n; }
    });
    if (used < cols.length) { out.push({ label: '', cols: cols.length - used, from: used, gap: true }); }
    return out;
  }
  function cellRaw(c, row, ctx) {
    if (c.value !== undefined) { return tpl(c.value, ctx, row); }
    var v = row[c.col];
    if (c.map && v !== null && v !== undefined && c.map[v] !== undefined) { return c.map[v]; }
    return v;
  }
  function cellText(c, row, ctx) {
    var v = cellRaw(c, row, ctx);
    return c.map && c.map[row[c.col]] !== undefined ? String(v) : fmt(v, c.fmt);
  }
  /* 1.18: bloque dentro de una celda de tabla, por fila: { type: codigo | imagen | grafico | texto, ... }.
     texto se resuelve como value (plantilla). cellImg devuelve { im, w, h } (mm) o null */
  var CELL_IMG = { codigo: 1, imagen: 1, grafico: 1 };
  function copyOf(o) { var x = {}, k; for (k in o) { if (Object.prototype.hasOwnProperty.call(o, k)) { x[k] = o[k]; } } return x; }
  /* Contexto del gráfico de una celda: filas de su fuente unidas a la fila (link) y filtradas (filter con {COL} de la fila) */
  function cellCtx(b, ctx, row) {
    var src = String(b.source || '').toUpperCase(), lk = b.link || {}, f = b.filter ? tpl(b.filter, ctx, row) : null;
    var rows = (ctx.S[src] || []).filter(function (r) {
      for (var k in lk) {
        if (Object.prototype.hasOwnProperty.call(lk, k) && String(r[k.toUpperCase()]) !== String(row[String(lk[k]).toUpperCase()])) { return false; }
      }
      return !f || cond(f, ctx, r);
    });
    var c2 = copyOf(ctx);
    c2.S = copyOf(ctx.S); c2.S[src] = rows;
    return c2;
  }
  /* 1.18: alineación vertical de las filas de una tabla (top | middle | bottom); con celdas de imagen, centro por defecto */
  function tableVAlign(sec, cols) {
    var v = String(sec.valign || '').toLowerCase();
    if (v === 'top' || v === 'middle' || v === 'bottom') { return v; }
    return cols.some(function (c) { return c.cell; }) ? 'middle' : null;
  }
  function cellImg(c, row, ctx, th) {
    var b = c.cell;
    if (!b) { return null; }
    if (b.type === 'codigo') {
      var bc = copyOf(b);
      if (!bc.size) { bc.size = 14; }
      if (!bc.width) { bc.width = 30; }
      if (!bc.height) { bc.height = 8; }
      var cd = codeOf(bc, ctx, row);
      if (!cd) { return null; }
      var p = codePng(cd);
      return { im: p, w: p.wmm, h: p.hmm };
    }
    if (b.type === 'imagen') {
      var v = b.field ? row[String(b.field).toUpperCase()] : null, im = null;
      try { im = v ? imgFromB64(v) : (b.url && !b.field ? IMG[imgUrl(tpl(b.url, ctx, row))] : null); }
      catch (e) { if (window.console) { console.warn(NRT('imgBad', b.field), e); } }
      if (!im) { return null; }
      var sz = imgSize({ width: b.width || (b.height ? undefined : 15), height: b.height }, im);
      return { im: im, w: sz.w, h: sz.h };
    }
    var gs = copyOf(b);
    delete gs.filter; delete gs.link;
    if (!gs.width) { gs.width = 40; }
    if (!gs.height) { gs.height = 15; }
    var g = chartImg(gs, cellCtx(b, ctx, row), th);
    return g ? { im: g, w: g.wmm, h: g.hmm } : null;
  }
  /* 1.18: bloques dentro de un formulario, ficha o tarjetas: { span: "row", block: { type: "tabla", ... } } parte la sección
     en tramos (campos, bloque, campos...) con la misma configuración; el título va en el primer tramo.
     Un bloque sin fuente toma la de la sección. */
  var SPLIT_TYPES = { formulario: 1, ficha: 1, tarjetas: 1 };
  function splitForms(list) {
    var out = [];
    (list || []).forEach(function (s) {
      if (!s || !SPLIT_TYPES[s.type] || !(s.fields || []).some(function (f) { return f && f.block; })) { out.push(s); return; }
      var part = null, n = 0;
      var flush = function () { if (part && part.fields.length) { out.push(part); } part = null; };
      s.fields.forEach(function (f) {
        if (f && f.block) {
          var b = f.block;
          if (!b || !CELL_TYPES[b.type] || b.type === 'formulario') { return; }
          flush(); b = copyOf(b);
          if (!b.source && s.source && b.type !== 'linea' && b.type !== 'espacio') { b.source = s.source; }
          if (f.when && !b.when) { b.when = f.when; }
          if (!n && s.title && b.type === 'tabla' && !b.title) { b.title = s.title; }
          out.push(b); n++;
          return;
        }
        if (!part) { part = copyOf(s); part.fields = []; if (n) { delete part.title; } n++; }
        part.fields.push(f);
      });
      flush();
    });
    return out;
  }
  /* Totales y subtotales: ["COL"] (suma) o [{ "col": "COL", "fn": "sum|avg|min|max|count" }] */
  /* 1.24: tamaños de papel de Excel (pageSetup.paperSize) */
  var XL_PAPER = { letter: 1, tabloid: 3, legal: 5, executive: 7, a3: 8, a4: 9, a5: 11, b5: 13 };
  var AGG_XL = { sum: 9, avg: 1, min: 5, max: 4, count: 3 };               // código de SUBTOTAL() en Excel
  var AGG_FX = { sum: 'SUM', avg: 'AVERAGE', min: 'MIN', max: 'MAX', count: 'COUNTA' };
  var AGG_KEY = { avg: 'aggAvg', min: 'aggMin', max: 'aggMax', count: 'aggCount' };
  function aggPre(fn) { return AGG_KEY[fn] ? NRT(AGG_KEY[fn]) : ''; }
  function aggList(a) {
    return (Array.isArray(a) ? a : []).map(function (x) {
      var o = x && typeof x === 'object' ? x : { col: x }, f = String(o.fn || 'sum').toLowerCase();
      return { col: String(o.col || '').toUpperCase(), fn: AGG_XL[f] ? f : 'sum' };
    }).filter(function (x) { return x.col; });
  }
  function aggFind(list, col) {
    for (var i = 0; i < list.length; i++) { if (list[i].col === col) { return list[i]; } }
    return null;
  }
  function aggMixed(list) { return list.some(function (x) { return x.fn !== 'sum'; }); }
  function numLike(v) { return isNum(v) || (typeof v === 'string' && v.trim() !== '' && !isNaN(Number(v))); }
  /* Valor del agregado; min/max devuelven el valor original (número, fecha o texto) */
  function aggValue(rows, col, fn) {
    var vals = rows.map(function (r) { return r[col]; }).filter(function (v) { return v !== null && v !== undefined && v !== ''; });
    if (fn === 'count') { return vals.length; }
    if (fn === 'sum' || fn === 'avg') {
      var nums = vals.filter(numLike).map(Number), t = nums.reduce(function (a, b) { return a + b; }, 0);
      return fn === 'sum' ? t : (nums.length ? t / nums.length : null);
    }
    var best = null, bk = null;
    vals.forEach(function (v) {
      var d = numLike(v) ? null : parseDate(v), k = numLike(v) ? Number(v) : (d ? d.getTime() : String(v));
      if (bk === null || (fn === 'min' ? k < bk : k > bk)) { best = v; bk = k; }
    });
    return best;
  }
  function aggText(c, a, rows, mixed) {
    var v = aggValue(rows, a.col, a.fn), t;
    if (v === null || v === undefined) { t = ''; }
    else if (a.fn === 'count') { t = fmt(v, 'int'); }
    else if (a.fn === 'min' || a.fn === 'max') { t = numLike(v) ? fmt(v, c.fmt || 'money') : fmt(v, c.fmt); }
    else if (a.fn === 'avg') { t = fmt(v, c.fmt && c.fmt !== 'int' ? c.fmt : 'money'); }
    else { t = fmt(v, c.fmt || 'money'); }
    return t && mixed && aggPre(a.fn) ? aggPre(a.fn) + ' ' + t : t;
  }
  /* Fila de totales: at = primera columna con agregado; el texto ocupa las columnas 0..at-1
     (si at = 0 el texto va en su propia fila, encima de los valores) */
  function aggRow(cols, list, rows, text) {
    var mixed = aggMixed(list), at = -1;
    var cells = cols.map(function (c, i) {
      var a = c.col ? aggFind(list, c.col) : null;
      if (a && at < 0) { at = i; }
      return a ? aggText(c, a, rows, mixed) : '';
    });
    return { at: at < 0 ? cols.length : at, cells: cells, text: text };
  }
  /* Texto de la fila de totales: plantilla; {COUNT} = filas de la tabla */
  function totText(sec, ctx, rows) { return tpl(sec.totalsLabel || NRT('totals'), ctx, { COUNT: rows.length }); }
  /* Filas de AutoTable para un aggRow */
  function pdfAgg(ar, n) {
    var lab = { content: ar.text, colSpan: ar.at || n, styles: { halign: 'left' } };
    return ar.at === 0 ? [[lab], ar.cells.slice()] : [[lab].concat(ar.cells.slice(ar.at))];
  }
  /* Quiebres: "breakBy" agrupa filas consecutivas con el mismo valor (la consulta debe venir ordenada).
     Devuelve la lista a dibujar: { k: 'head' | 'row' | 'sub', r: fila, rows: filas del grupo, i: n.º de fila de datos } */
  function subCols(sec) { return sec.breakTotals === false ? [] : aggList(Array.isArray(sec.breakTotals) ? sec.breakTotals : sec.totals); }
  /* 1.23: breakBy acepta una lista de columnas (quiebres anidados). breakTitle / breakLabel pueden ser listas por nivel */
  function breakCols(sec) {
    var b = sec.breakBy;
    if (!b) { return []; }
    return (Array.isArray(b) ? b : [b]).map(function (x) { return String(x || '').toUpperCase(); }).filter(Boolean);
  }
  function lvlOpt(v, l) { return Array.isArray(v) ? v[l] : v; }
  function tableItems(sec, rows) {
    var bcs = breakCols(sec);
    if (!bcs.length || !rows.length) { return rows.map(function (r, i) { return { k: 'row', r: r, i: i }; }); }
    var out = [], open = [], i = 0, withSub = subCols(sec).length > 0;
    function closeTo(l) {
      while (open.length > l) {
        var g = open.pop();
        if (withSub && lvlOpt(sec.breakLabel, open.length) !== false) { out.push({ k: 'sub', lvl: open.length, col: g.col, r: g.r, rows: g.rows }); }
      }
    }
    rows.forEach(function (r) {
      var keys = bcs.map(function (c) { return String(r[c] === null || r[c] === undefined ? '' : r[c]); }), l = 0;
      while (l < open.length && open[l].key === keys[l]) { l++; }
      closeTo(l);
      for (; l < bcs.length; l++) {
        var g = { key: keys[l], col: bcs[l], r: r, rows: [] };
        open.push(g);
        if (lvlOpt(sec.breakTitle, l) !== false) { out.push({ k: 'head', lvl: l, col: bcs[l], r: r, rows: g.rows }); }
      }
      open.forEach(function (x) { x.rows.push(r); });
      out.push({ k: 'row', r: r, i: i++ });
    });
    closeTo(0);
    return out;
  }
  /* 1.23: breakPage: cada grupo del primer nivel en su propia página (PDF y Word). Devuelve las partes o null */
  function breakParts(sec, rows) {
    var bc = breakCols(sec)[0];
    if (!sec.breakPage || !bc || sec._part || rows.length < 2) { return null; }
    var parts = [], key = null;
    rows.forEach(function (r) {
      var k = String(r[bc] === null || r[bc] === undefined ? '' : r[bc]);
      if (!parts.length || k !== key) { parts.push([]); key = k; }
      parts[parts.length - 1].push(r);
    });
    if (parts.length < 2) { return null; }
    return parts.map(function (pr, i) {
      var s2 = copyOf(sec), last = i === parts.length - 1;
      s2._rows = pr; s2._part = true; s2._allRows = rows;
      if (s2.breakTotals === undefined) { s2.breakTotals = sec.totals; }
      if (!last) { s2.totals = null; }
      if (i > 0 && sec.titleOnce) { delete s2.title; }
      return s2;
    });
  }
  /* 1.23: van / vienen (PDF). carry: true | ["COL"] | { cols, label, labelFrom } */
  function carryOf(sec) {
    var c = sec.carry;
    if (!c) { return null; }
    var o = c === true ? {} : (Array.isArray(c) ? { cols: c } : c);
    var cols = aggList(o.cols || sec.totals).filter(function (a) { return a.fn === 'sum'; });
    return cols.length ? { cols: cols, label: o.label || NRT('carry'), labelFrom: o.labelFrom || NRT('carryFrom') } : null;
  }
  /* Relleno del encabezado de grupo: nivel 0 = theme.group; niveles internos, más claro */
  function groupFill(th, lvl) {
    if (!lvl) { return th.group; }
    var c = hexRgb(th.group), t = Math.min(0.75, 0.4 * lvl);
    return '#' + c.map(function (v) { var x = Math.round(v + (255 - v) * t).toString(16); return x.length < 2 ? '0' + x : x; }).join('').toUpperCase();
  }
  /* Texto de encabezado / subtotal de un grupo: plantilla con la primera fila del grupo y {COUNT} */
  function breakText(sec, it, ctx) {
    var r = {}, k, bc = it.col || breakCols(sec)[0];
    for (k in it.r) { r[k] = it.r[k]; }
    r.COUNT = it.rows.length;
    var t = lvlOpt(it.k === 'head' ? sec.breakTitle : sec.breakLabel, it.lvl || 0);
    if (t === undefined || t === null || t === true) { t = it.k === 'head' ? '{' + bc + '}' : NRT('subtotal') + ' {' + bc + '}'; }
    return tpl(t, ctx, r);
  }
  function fieldText(f, ctx, row) {
    if (f.map) { var k = lookup(ctx, String(f.value).replace(/[{}]/g, '').split('|')[0], row); return f.map[k] !== undefined ? f.map[k] : String(k || ''); }
    var v = f.value;
    if (f.fmt && /^\{[^}|]+\}$/.test(v || '')) { return fmt(lookup(ctx, v.slice(1, -1), row), f.fmt); }
    return tpl(v, ctx, row);
  }
  /* ================================================================== FORMULARIO (campos editables) */
  var FORM_INPUTS = { text: 1, multiline: 1, list: 1, checkbox: 1 };
  var FORM_FILL = '#F2F6FA', FORM_LINE = '#BFC9D4', BOX_ON = '☒', BOX_OFF = '☐';
  /* Nombre de campo: letras, números y _, hasta 40; no puede parecer una celda de Excel (A1, R1C1) */
  function formName(n) {
    var s = String(n === null || n === undefined ? '' : n);
    if (!/^[A-Za-z_][A-Za-z0-9_]{0,39}$/.test(s) || /^[A-Za-z]{1,3}[0-9]+$/.test(s) || /^[RrCc]$/.test(s) || /^[Rr][0-9]*[Cc][0-9]*$/.test(s)) {
      throw new Error(NRT('fieldBad', s));
    }
    return s;
  }
  /* Registro de nombres por documento generado: falla si un nombre se repite (sin distinguir mayúsculas) */
  function formNames() {
    var seen = {};
    return function (n) {
      var k = n.toLowerCase();
      if (seen[k]) { throw new Error(NRT('fieldDup', n)); }
      seen[k] = 1;
      return n;
    };
  }
  function truthy(v) { return v === true || /^(s|si|sí|y|yes|1|x|true|on)$/i.test(String(v === null || v === undefined ? '' : v).trim()); }
  function formOptions(f, ctx) {
    var out = [];
    function add(v) { v = String(v === null || v === undefined ? '' : v); if (v !== '' && out.indexOf(v) < 0) { out.push(v); } }
    (Array.isArray(f.options) ? f.options : []).forEach(add);
    if (f.optionsFrom) {
      var p = String(f.optionsFrom).split('.'), col = p[1] ? p[1].toUpperCase() : null;
      rowsOf({ source: p[0] }, ctx).forEach(function (r) { add(col ? r[col] : r[Object.keys(r)[0]]); });
    }
    return out;
  }
  /* Campos de una sección "formulario" ya resueltos para el documento; suffix distingue documentos en salida unida */
  function formFields(sec, ctx, suffix) {
    var fr = rowsOf(sec, ctx)[0] || {};
    return (sec.fields || []).filter(function (f) { return f && (!f.when || cond(f.when, ctx, fr)); }).map(function (f) {
      if (f.empty) { return { empty: true, span: f.span }; }
      var input = String(f.input || 'text').toLowerCase();
      if (!FORM_INPUTS[input]) { throw new Error(NRT('fieldType', f.input)); }
      var name = formName(f.name) + (suffix || '');
      var val = f.value === undefined || f.value === null ? '' : String(fieldText(f, ctx, fr));
      var opts = input === 'list' ? formOptions(f, ctx) : [];
      if (input === 'list' && !opts.length) { throw new Error(NRT('listEmpty', name)); }
      var max = (input === 'text' || input === 'multiline') && Number(f.maxLength) > 0 ? Math.floor(Number(f.maxLength)) : 0;
      if (input !== 'multiline') { val = val.replace(/\r?\n/g, ' '); }
      if (input === 'list' && opts.indexOf(val) < 0) { val = ''; }
      if (max) { val = val.substr(0, max); }
      return { label: tpl(f.label, ctx, fr), name: name, input: input, options: opts,
               value: input === 'checkbox' ? '' : val, checked: input === 'checkbox' && truthy(val),
               maxLength: max, readOnly: f.readOnly === true,
               lines: input === 'multiline' ? Math.max(2, Math.min(20, Number(f.lines) || 3)) : 1,
               placeholder: f.placeholder ? tpl(f.placeholder, ctx, fr) : '', span: f.span, lab: labelOf(f, sec) };
    });
  }
  /* Protección del formulario: layout.form.protect (defecto true) y contraseña (la de run() tiene prioridad) */
  function formProtect(layout, opt) {
    var fm = layout.form || {};
    var pw = opt && opt.formPassword !== undefined && opt.formPassword !== null ? opt.formPassword : fm.password;
    return { protect: fm.protect !== false, password: pw ? String(pw) : '' };
  }
  function hasForm(list) {
    return (list || []).some(function (s) {
      return s && (s.type === 'formulario' || (s.type === 'columnas' && (s.cols || []).some(hasForm)) || (s.type === 'grupo' && hasForm(s.sections)));
    });
  }
  function layoutHasForm(layout) {
    var sm = layout && layout.batch && layout.batch.summary;
    return hasForm(layout && layout.sections) || !!(sm && (hasForm(sm.sections) || (sm.layout && hasForm(sm.layout.sections))));
  }

  /* SHA-512 (para el hash de la contraseña de protección de Word). Palabras de 64 bits como pares hi/lo en Int32. */
  var K512 = [1116352408, 3609767458, 1899447441, 602891725, 3049323471, 3964484399, 3921009573, 2173295548, 961987163, 4081628472, 1508970993, 3053834265, 2453635748, 2937671579, 2870763221, 3664609560, 3624381080, 2734883394, 310598401, 1164996542, 607225278, 1323610764, 1426881987, 3590304994, 1925078388, 4068182383, 2162078206, 991336113, 2614888103, 633803317, 3248222580, 3479774868, 3835390401, 2666613458, 4022224774, 944711139, 264347078, 2341262773, 604807628, 2007800933, 770255983, 1495990901, 1249150122, 1856431235, 1555081692, 3175218132, 1996064986, 2198950837, 2554220882, 3999719339, 2821834349, 766784016, 2952996808, 2566594879, 3210313671, 3203337956, 3336571891, 1034457026, 3584528711, 2466948901, 113926993, 3758326383, 338241895, 168717936, 666307205, 1188179964, 773529912, 1546045734, 1294757372, 1522805485, 1396182291, 2643833823, 1695183700, 2343527390, 1986661051, 1014477480, 2177026350, 1206759142, 2456956037, 344077627, 2730485921, 1290863460, 2820302411, 3158454273, 3259730800, 3505952657, 3345764771, 106217008, 3516065817, 3606008344, 3600352804, 1432725776, 4094571909, 1467031594, 275423344, 851169720, 430227734, 3100823752, 506948616, 1363258195, 659060556, 3750685593, 883997877, 3785050280, 958139571, 3318307427, 1322822218, 3812723403, 1537002063, 2003034995, 1747873779, 3602036899, 1955562222, 1575990012, 2024104815, 1125592928, 2227730452, 2716904306, 2361852424, 442776044, 2428436474, 593698344, 2756734187, 3733110249, 3204031479, 2999351573, 3329325298, 3815920427, 3391569614, 3928383900, 3515267271, 566280711, 3940187606, 3454069534, 4118630271, 4000239992, 116418474, 1914138554, 174292421, 2731055270, 289380356, 3203993006, 460393269, 320620315, 685471733, 587496836, 852142971, 1086792851, 1017036298, 365543100, 1126000580, 2618297676, 1288033470, 3409855158, 1501505948, 4234509866, 1607167915, 987167468, 1816402316, 1246189591];
  function sha512(bytes) {
    var t, r, H = [1779033703, 4089235720, 3144134277, 2227873595, 1013904242, 4271175723, 2773480762, 1595750129, 1359893119, 2917565137, 2600822924, 725511199, 528734635, 4215389547, 1541459225, 327033209];
    var len = bytes.length, size = len + 17 + 127 >> 7 << 7, m = new Uint8Array(size), w = new Int32Array(160);
    m.set(bytes); m[len] = 128;
    var bits = len * 8;
    m[size - 1] = bits & 255; m[size - 2] = bits >>> 8 & 255; m[size - 3] = bits >>> 16 & 255; m[size - 4] = bits >>> 24 & 255;
    m[size - 5] = Math.floor(bits / 4294967296) & 255;
    var T32 = 4294967296;
    for (var off = 0; off < size; off += 128) {
      for (t = 0; t < 32; t++) { r = off + t * 4; w[t] = m[r] << 24 | m[r + 1] << 16 | m[r + 2] << 8 | m[r + 3]; }
      for (t = 32; t < 160; t += 2) {
        var xh = w[t - 30], xl = w[t - 29], yh = w[t - 4], yl = w[t - 3];
        var s0h = (xh >>> 1 | xl << 31) ^ (xh >>> 8 | xl << 24) ^ xh >>> 7;
        var s1h = (yh >>> 19 | yl << 13) ^ (yl >>> 29 | yh << 3) ^ yh >>> 6;
        var s1l = (yl >>> 19 | yh << 13) ^ (yh >>> 29 | yl << 3) ^ (yl >>> 6 | yh << 26);
        var lo = (((xl >>> 1 | xh << 31) ^ (xl >>> 8 | xh << 24) ^ (xl >>> 7 | xh << 25)) >>> 0) + (w[t - 13] >>> 0) + (s1l >>> 0) + (w[t - 31] >>> 0);
        var hi = s0h + w[t - 14] + s1h + w[t - 32] + Math.floor(lo / T32) | 0;
        w[t] = hi; w[t + 1] = lo | 0;
      }
      var ah = H[0], al = H[1], bh = H[2], bl = H[3], ch = H[4], cl = H[5], dh = H[6], dl = H[7],
          eh = H[8], el = H[9], fh = H[10], fl = H[11], gh = H[12], gl = H[13], hh = H[14], hl = H[15];
      for (t = 0; t < 160; t += 2) {
        var S1h = (eh >>> 14 | el << 18) ^ (eh >>> 18 | el << 14) ^ (el >>> 9 | eh << 23);
        var chh = eh & fh ^ ~eh & gh;
        var t1l = (hl >>> 0) + (((el >>> 14 | eh << 18) ^ (el >>> 18 | eh << 14) ^ (eh >>> 9 | el << 23)) >>> 0) + ((el & fl ^ ~el & gl) >>> 0) + (K512[t + 1] >>> 0) + (w[t + 1] >>> 0);
        var t1h = hh + S1h + chh + K512[t] + w[t] + Math.floor(t1l / T32) | 0;
        t1l |= 0;
        var t2l = (((al >>> 28 | ah << 4) ^ (ah >>> 2 | al << 30) ^ (ah >>> 7 | al << 25)) >>> 0) + ((al & bl ^ al & cl ^ bl & cl) >>> 0);
        var t2h = ((ah >>> 28 | al << 4) ^ (al >>> 2 | ah << 30) ^ (al >>> 7 | ah << 25)) + (ah & bh ^ ah & ch ^ bh & ch) + Math.floor(t2l / T32) | 0;
        t2l |= 0;
        hh = gh; hl = gl; gh = fh; gl = fl; fh = eh; fl = el;
        var sl = (dl >>> 0) + (t1l >>> 0);
        eh = dh + t1h + Math.floor(sl / T32) | 0; el = sl | 0;
        dh = ch; dl = cl; ch = bh; cl = bl; bh = ah; bl = al;
        sl = (t1l >>> 0) + (t2l >>> 0);
        ah = t1h + t2h + Math.floor(sl / T32) | 0; al = sl | 0;
      }
      var V = [ah, al, bh, bl, ch, cl, dh, dl, eh, el, fh, fl, gh, gl, hh, hl];
      for (t = 0; t < 16; t += 2) {
        var s2 = (H[t + 1] >>> 0) + (V[t + 1] >>> 0);
        H[t] = H[t] + V[t] + Math.floor(s2 / T32) | 0; H[t + 1] = s2 | 0;
      }
    }
    var out = new Uint8Array(64);
    for (t = 0; t < 16; t++) { out[t * 4] = H[t] >>> 24; out[t * 4 + 1] = H[t] >>> 16 & 255; out[t * 4 + 2] = H[t] >>> 8 & 255; out[t * 4 + 3] = H[t] & 255; }
    return out;
  }
  /* Clave heredada de Word (ECMA-376 §17.15.1.29): 8 dígitos hex a partir de la contraseña */
  var WK_INIT = [57840, 7439, 52380, 33984, 4364, 3600, 61902, 12606, 6258, 57657, 54287, 34041, 10252, 43370, 20163];
  var WK_MATRIX = [[44796, 19929, 39858, 10053, 20106, 40212, 10761], [31585, 63170, 64933, 60267, 50935, 40399, 11199],
    [17763, 35526, 1453, 2906, 5812, 11624, 23248], [885, 1770, 3540, 7080, 14160, 28320, 56640],
    [55369, 41139, 20807, 41614, 21821, 43642, 17621], [28485, 56970, 44341, 19019, 38038, 14605, 29210],
    [60195, 50791, 40175, 10751, 21502, 43004, 24537], [18387, 36774, 3949, 7898, 15796, 31592, 63184],
    [47201, 24803, 49606, 37805, 14203, 28406, 56812], [17824, 35648, 1697, 3394, 6788, 13576, 27152],
    [43601, 17539, 35078, 557, 1114, 2228, 4456], [30388, 60776, 51953, 34243, 7079, 14158, 28316],
    [14128, 28256, 56512, 43425, 17251, 34502, 7597], [13105, 26210, 52420, 35241, 883, 1766, 3532],
    [4129, 8258, 16516, 33032, 4657, 9314, 18628]];
  function wordLegacyKey(pw) {
    var i, j, ch = [], hex = function (n) { return (n < 16 ? '0' : '') + n.toString(16).toUpperCase(); };
    for (i = 0; i < pw.length; i++) { var c = pw.charCodeAt(i); ch.push((c & 255) || (c >> 8 & 255)); }
    var hi = WK_INIT[ch.length - 1], row = 15 - ch.length, lo = 0;
    for (i = 0; i < ch.length; i++) {
      var b = ch[i], mx = WK_MATRIX[row++];
      for (j = 0; j < 7; j++) { if (b & 1) { hi ^= mx[j]; } b >>= 1; }
    }
    function rot(v) { return (v >> 14 & 1) | (v << 1 & 32767); }
    for (i = ch.length - 1; i >= 0; i--) { lo = rot(lo) ^ ch[i]; }
    lo = rot(lo) ^ ch.length ^ 52811;
    return hex(lo & 255) + hex(lo >> 8 & 255) + hex(hi & 255) + hex(hi >> 8 & 255);
  }
  /* Hash de documentProtection: SHA-512(sal + clave heredada en UTF-16LE), repetido spin veces con el contador */
  function wordHash(pw, salt, spin) {
    if (!/^[\x20-\x7E]{1,15}$/.test(pw)) { throw new Error(NRT('wordPw')); }
    var i, key = wordLegacyKey(pw), buf = new Uint8Array(salt.length + key.length * 2);
    buf.set(salt);
    for (i = 0; i < key.length; i++) { buf[salt.length + i * 2] = key.charCodeAt(i); }
    var h = sha512(buf), it = new Uint8Array(68);
    for (i = 0; i < spin; i++) {
      it.set(h); it[64] = i & 255; it[65] = i >>> 8 & 255; it[66] = i >>> 16 & 255; it[67] = i >>> 24 & 255;
      h = sha512(it);
    }
    return h;
  }

  /* ---------- Estilo de ficha y tabla en grilla (1.13) */
  var GRID_LINE = '#D5DCE3';
  function labelW(sec, i) { var a = sec.labelWidths; return (Array.isArray(a) && Number(a[i]) > 0) ? Number(a[i]) : (sec.labelWidth || 32); }
  /* Alineación del encabezado de una columna: columna > tabla > centro; "auto" = la de los datos */
  function headAlignOf(c, sec) { var a = c.headAlign || sec.headAlign || 'center'; return a === 'auto' ? c.align : a; }
  /* ---------- Casillas de ficha y formulario (1.15): "span" (casillas que ocupa; "row" = el resto de la fila) y "empty" (hueco).
     Devuelve filas de { f, col, span, empty }; un campo que no cabe en lo que queda de la fila empieza una fila nueva. */
  function slotRows(items, n) {
    var rows = [], cur = [], used = 0;
    items.forEach(function (f) {
      var sp = f && f.span === 'row' ? (n - used) : Math.max(1, Math.min(n, Math.floor(Number(f && f.span)) || 1));
      if (used + sp > n) { rows.push(cur); cur = []; used = 0; }
      cur.push({ f: f, col: used, span: sp, empty: !!(f && f.empty) });
      used += sp;
      if (used === n) { rows.push(cur); cur = []; used = 0; }
    });
    if (cur.length) { rows.push(cur); }
    return rows;
  }
  function hasSlots(fields) { return (fields || []).some(function (f) { return f && (f.empty || (f.span && f.span !== 1)); }); }
  function slotUsed(row) { return row.reduce(function (a, sl) { return a + sl.span; }, 0); }
  /* ---------- Estilo por campo de ficha (1.14): align, bold, color (fijo o según columna), fill */
  function fieldStyle(f, ctx, row) {
    if (!f || !(f.align || f.bold || f.color || f.fill)) { return null; }
    var al = /^(left|center|right)$/.test(f.align || '') ? f.align : null;
    return { align: al, bold: !!f.bold, color: f.color ? colorOf(f.color, ctx, row) : null, fill: f.fill || null };
  }
  /* ---------- Etiqueta de ficha y formulario (1.16): posición (left, top, none) y estilo, por sección o por campo */
  var LABEL_POS = { left: 1, top: 1, none: 1 };
  function labelOf(f, sec) {
    function g(k) { return f && f[k] !== undefined && f[k] !== null && f[k] !== '' ? f[k] : sec[k]; }
    var pos = String(g('labelPosition') || 'left').toLowerCase(), al = g('labelAlign'), bo = g('labelBold');
    var lb = { pos: LABEL_POS[pos] ? pos : 'left', size: Number(g('labelSize')) > 0 ? Number(g('labelSize')) : 0,
               color: g('labelColor') || null, bold: bo === undefined || bo === null ? true : (bo !== false && bo !== 'false'),
               upper: String(g('labelCase') || '').toLowerCase() === 'upper',
               align: /^(left|center|right)$/.test(al || '') ? al : null, fill: g('labelFill') || null };
    lb.styled = !!(f && (f.labelSize || f.labelColor || (f.labelBold !== undefined && f.labelBold !== null) || f.labelCase || f.labelAlign || f.labelFill)) ||
                !!(sec.labelSize || (sec.labelBold !== undefined && sec.labelBold !== null) || sec.labelCase || sec.labelAlign);
    return lb;
  }
  /* Excel: letra y alineación de una etiqueta con estilo propio */
  function xlsLab(c, lb, top, defAlign) {
    var ft = { bold: lb.bold };
    if (lb.size || top) { ft.size = lb.size || 9; }
    if (lb.color) { ft.color = { argb: argb(lb.color) }; }
    c.font = ft;
    var ha = lb.align || (top ? defAlign : null);
    if (ha || top) {
      var al = {}; Object.keys(c.alignment || {}).forEach(function (q) { al[q] = c.alignment[q]; });
      if (ha) { al.horizontal = ha; }
      if (top) { al.vertical = 'bottom'; }
      c.alignment = al;
    }
    if (lb.fill) { c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: argb(lb.fill) } }; }
  }
  function labelText(t, lb) { return lb.upper ? String(t).toUpperCase() : t; }
  function anyStacked(sec) { return (sec.fields || []).some(function (f) { return f && !f.empty && labelOf(f, sec).pos !== 'left'; }); }
  /* PDF: etiqueta arriba dibujada sobre la celda (el valor va debajo, con relleno superior) */
  function pdfLabSize(lb, fsz) { return lb.size || Math.max(5, Math.round(fsz * 1.7) / 2); }
  function pdfLabTop(lb, fsz) { return pdfLabSize(lb, fsz) * 0.3528 * 1.2 + 0.4; }
  function pdfLabStyle(lb) {
    var st = { fontStyle: lb.bold ? 'bold' : 'normal' };
    if (lb.size) { st.fontSize = lb.size; }
    if (lb.color) { st.textColor = hexRgb(lb.color); }
    if (lb.fill) { st.fillColor = hexRgb(lb.fill); }
    if (lb.align) { st.halign = lb.align; }
    return st;
  }
  function pdfLabel(doc, cell, L, fsz, pad) {
    var lb = L.lb, sz = pdfLabSize(lb, fsz), lh = sz * 0.3528;
    if (lb.fill) { var lf = hexRgb(lb.fill); doc.setFillColor(lf[0], lf[1], lf[2]); doc.rect(cell.x + 0.1, cell.y + 0.1, cell.width - 0.2, pad + lh * 1.2 + 0.1, 'F'); }
    var lc = hexRgb(lb.color || '#000000'), tw = Math.max(5, cell.width - pad * 2);
    doc.setFont('helvetica', lb.bold ? 'bold' : 'normal'); doc.setFontSize(sz); doc.setTextColor(lc[0], lc[1], lc[2]);
    var tx = L.align === 'right' ? cell.x + cell.width - pad : (L.align === 'center' ? cell.x + cell.width / 2 : cell.x + pad);
    doc.text(doc.splitTextToSize(String(L.text), tw)[0] || '', tx, cell.y + pad + lh * 0.95, { align: L.align === 'right' || L.align === 'center' ? L.align : 'left' });
    doc.setFont('helvetica', 'normal'); doc.setTextColor(0, 0, 0);
  }
  /* ---------- Encabezado (1.14): tamaños, letra y colores propios */
  function headerOf(sec, th) {
    return { size: sec.size || 14, subSize: sec.subtitleSize || 9, rightSize: sec.rightSize || 9,
             font: FONTS[fontKey(sec.font)], fill: sec.fill || th.primary, color: sec.color || th.headText };
  }
  /* ---------- Tarjetas (1.13): etiqueta pequeña + valor destacado, con barra de acento a la izquierda */
  function cardsOf(sec, ctx, th) {
    var fr = rowsOf(sec, ctx)[0] || {};
    var items = (sec.fields || sec.items || []).filter(function (f) { return f && !f.empty && (!f.when || cond(f.when, ctx, fr)); }).map(function (f) {
      return { label: tpl(f.label, ctx, fr), value: fieldText(f, ctx, fr), color: f.color ? colorOf(f.color, ctx, fr) : null };
    });
    var n = Math.max(1, Math.min(6, Number(sec.columns) || Math.min(items.length, 6) || 1));
    return { items: items, n: n, fill: sec.fill || '#F1F4F2', accent: sec.accent === undefined ? th.primary : sec.accent,
             labelColor: sec.labelColor || '#787878', valueColor: sec.valueColor || th.primary,
             labelSize: sec.labelSize || 7, size: sec.size || 11, cardGap: sec.cardGap !== undefined ? Number(sec.cardGap) : 3 };
  }
  /* 1.23: encabezado de página. left / center / right: texto o { text, size, bold, color } */
  function phParts(ph) {
    var out = {};
    ['left', 'center', 'right'].forEach(function (k) {
      var v = ph[k];
      if (v === undefined || v === null || v === '') { return; }
      var o = typeof v === 'object' && !Array.isArray(v) ? v : { text: v };
      var t = Array.isArray(o.text) ? o.text.join('\n') : o.text;
      if (t === undefined || t === null || t === '') { return; }
      out[k] = { text: String(t), size: Number(o.size || ph.size) || 8, bold: o.bold !== undefined ? !!o.bold : !!ph.bold,
                 color: o.color || ph.color || '#000000' };
    });
    return out;
  }
  function phAlign(ph) { var a = String((ph.image && ph.image.align) || '').toLowerCase(); return a === 'right' || a === 'center' ? a : 'left'; }
  /* Encabezado de página: si la imagen no trae ancho ni alto, toma el alto de la banda */
  function phImage(ph, ctx) {
    if (!ph.image) { return null; }
    var io = copyOf(ph.image), im = imgOf(io, ctx);
    if (!im) { return null; }
    if (!io.width && !io.height) { io.height = Math.max(4, (Number(ph.height) || 12) - 2); }
    var s = imgSize(io, im);
    return { im: im, w: s.w, h: s.h };
  }
  /* 1.23: tabla cruzada. pivot se convierte en una tabla con una columna por cada valor de "cols" */
  var PIVOT_FN = { sum: 1, avg: 1, min: 1, max: 1, count: 1 };
  function pivotCmp(a, b) {
    var na = Number(a), nb = Number(b);
    if (a !== '' && b !== '' && !isNaN(na) && !isNaN(nb)) { return na - nb; }
    return a < b ? -1 : (a > b ? 1 : 0);
  }
  function pivotToTable(sec, ctx) {
    var src = String(sec.source || '').toUpperCase(), rows = rowsOf(sec, ctx), types = ctx.T[src] || {};
    var dims = (Array.isArray(sec.rows) ? sec.rows : [sec.rows]).filter(Boolean).map(function (x) { return String(x).toUpperCase(); });
    var pc = String(sec.cols || '').toUpperCase(), vc = String(sec.value || '').toUpperCase(), fn = String(sec.fn || 'sum').toLowerCase();
    if (!PIVOT_FN[fn]) { fn = 'sum'; }
    var keys = [], kRow = {}, groups = [], gIdx = {};
    var val = function (list) { return fn === 'count' && !vc ? list.length : aggValue(list, vc, fn); };
    rows.forEach(function (r) {
      var ck = String(r[pc] === null || r[pc] === undefined ? '' : r[pc]);
      if (!Object.prototype.hasOwnProperty.call(kRow, ck)) { kRow[ck] = r; keys.push(ck); }
      var gk = dims.map(function (d) { return String(r[d] === null || r[d] === undefined ? '' : r[d]); }).join('\u0001');
      var g = gIdx[gk];
      if (!g) { g = gIdx[gk] = { r: r, by: {}, all: [] }; groups.push(g); }
      (g.by[ck] = g.by[ck] || []).push(r); g.all.push(r);
    });
    if (Array.isArray(sec.colOrder)) {
      var ord = sec.colOrder.map(String).filter(function (k) { return Object.prototype.hasOwnProperty.call(kRow, k); });
      keys = ord.concat(keys.filter(function (k) { return ord.indexOf(k) < 0; }));
    } else if (sec.sortCols) { keys.sort(pivotCmp); }
    if (Number(sec.maxCols) > 0) { keys = keys.slice(0, Number(sec.maxCols)); }
    var out = copyOf(sec), T = {}, cols = [], tot = sec.rowTotals !== false && keys.length > 1;
    ['rows', 'cols', 'value', 'fn', 'colOrder', 'sortCols', 'colLabel', 'rowLabels', 'rowTotals', 'colTotals', 'totalLabel', 'empty', 'maxCols', 'filter'].forEach(function (k) { delete out[k]; });
    out.type = 'tabla';
    dims.forEach(function (d, i) {
      T[d] = types[d] || 'VARCHAR2';
      var rl = (sec.rowLabels || [])[i];
      cols.push(rl !== undefined ? { col: d, label: rl } : { col: d });
    });
    var nfmt = sec.fmt || (fn === 'count' ? 'int' : undefined);
    keys.forEach(function (k, i) {
      var n = 'NRP_' + (i + 1);
      T[n] = 'NUMBER';
      cols.push({ col: n, label: tpl(sec.colLabel || '{' + pc + '}', ctx, kRow[k]), fmt: nfmt, align: 'right' });
    });
    if (tot) { T.NRP_TOTAL = 'NUMBER'; cols.push({ col: 'NRP_TOTAL', label: sec.totalLabel || NRT('total'), fmt: nfmt, bold: true, align: 'right' }); }
    out.columns = cols;
    out._types = T;
    out._rows = groups.map(function (g) {
      var o = {};
      dims.forEach(function (d) { o[d] = g.r[d]; });
      keys.forEach(function (k, i) { o['NRP_' + (i + 1)] = g.by[k] ? val(g.by[k]) : (sec.empty !== undefined ? sec.empty : null); });
      if (tot) { o.NRP_TOTAL = val(g.all); }
      return o;
    });
    if (sec.colTotals !== false && !out.totals) {
      var tf = fn === 'count' ? 'sum' : fn;
      out.totals = cols.slice(dims.length).map(function (c) { return { col: c.col, fn: tf }; });
    }
    if (out.totalsLabel === undefined && sec.totalLabel) { out.totalsLabel = sec.totalLabel; }
    return out;
  }
  function pivots(list, ctx) { return (list || []).map(function (s) { return s && s.type === 'pivot' ? pivotToTable(s, ctx) : s; }); }
  function sectionsFor(layout, format, ctx) {
    var ok = function (s) { return (!s.formats || s.formats.indexOf(format) >= 0) && (!ctx || shown(s, ctx)); };
    var l = (layout.sections || []).filter(ok);
    return ctx ? pivots(splitForms(l).filter(ok), ctx) : l;
  }
  /* Columnas: 1 a 3 casillas lado a lado. Dentro solo van secciones que no dependen de la página completa. */
  var CELL_TYPES = { ficha: 1, formulario: 1, tarjetas: 1, texto: 1, imagen: 1, codigo: 1, alerta: 1, linea: 1, tabla: 1, grafico: 1, espacio: 1, pivot: 1,
                     columnas: 1, grupo: 1 };   /* 1.19: contenedores anidados */
  /* 1.19: secciones de un grupo, ya filtradas para el formato y el documento */
  var NO_SRC = { linea: 1, espacio: 1, columnas: 1, grupo: 1 };
  function groupSecs(sec, format, ctx) {
    var ok = function (c) { return c && CELL_TYPES[c.type] && (!c.formats || c.formats.indexOf(format) >= 0) && shown(c, ctx); };
    return pivots(splitForms((Array.isArray(sec.sections) ? sec.sections : []).filter(ok).map(function (c) {
      if (c.source || !sec.source || NO_SRC[c.type]) { return c; }
      var x = copyOf(c); x.source = sec.source; return x;   /* sin fuente: la del grupo */
    })).filter(ok), ctx);
  }
  /* 1.19: contextos de un grupo. Con each + source, uno por fila: la fuente queda con esa fila, sus columnas
     se leen como {COL} y link: { "FUENTE": { "COL_FUENTE": "COL_FILA" } } filtra otras fuentes por la fila */
  function groupCtxs(sec, ctx) {
    if (!sec.each || !sec.source) { return [{ ctx: ctx, suf: '' }]; }
    var src = String(sec.source).toUpperCase(), rows = rowsOf(sec, ctx), lk = sec.link || {};
    if (Number(sec.max) > 0) { rows = rows.slice(0, Number(sec.max)); }
    return rows.map(function (r, k) {
      var c = copyOf(ctx), d = copyOf(ctx.doc || {}), key;
      c.S = copyOf(ctx.S); c.S[src] = [r];
      Object.keys(lk).forEach(function (s2) {
        var m = lk[s2] || {}, S2 = String(s2).toUpperCase();
        c.S[S2] = (ctx.S[S2] || []).filter(function (x) {
          return Object.keys(m).every(function (k2) { return String(x[k2.toUpperCase()]) === String(r[String(m[k2]).toUpperCase()]); });
        });
      });
      for (key in r) { if (Object.prototype.hasOwnProperty.call(r, key)) { d[key] = r[key]; } }
      c.doc = d;
      return { ctx: c, suf: '_' + (k + 1) };
    });
  }
  function fitCell(c, w) {
    var o = {}, k;
    for (k in c) { if (Object.prototype.hasOwnProperty.call(c, k)) { o[k] = c[k]; } }
    ['x', 'y', 'x1', 'y1', 'x2', 'y2'].forEach(function (p) { delete o[p]; });
    if (o.type === 'imagen') { o._maxW = w; }
    if (o.type === 'grafico') {
      var gw = o.width || 120, gh = o.height || 70;
      if (gw > w) { o.width = w; o.height = gh * w / gw; }
    }
    if (o.type === 'codigo') {
      if (String(o.kind || 'qr').toLowerCase() === 'qr' && (o.size || 30) > w) { o.size = w; }
      if (o.width && o.width > w) { o.width = w; }
    }
    if ((o.type === 'linea' || o.type === 'texto') && o.width && o.width > w) { o.width = w; }
    return o;
  }
  /* Casillas de una sección columnas: [{ x, w, secs }] con x y w en mm dentro de un ancho disponible */
  function cellsOf(sec, format, ctx, avail) {
    var cols = (Array.isArray(sec.cols) ? sec.cols : []).slice(0, 3), n = cols.length;
    if (!n) { return []; }
    var ws = cols.map(function (x, i) { var v = Number((sec.widths || [])[i]); return v > 0 ? v : 100 / n; });
    var sum = ws.reduce(function (a, b) { return a + b; }, 0), cg = sec.colGap !== undefined ? Number(sec.colGap) : 4;
    var free = avail - cg * (n - 1), x = 0;
    return cols.map(function (list, i) {
      var w = free * ws[i] / sum;
      var secs = splitForms((Array.isArray(list) ? list : []).filter(function (c) { return c && (!c.formats || c.formats.indexOf(format) >= 0); })).filter(function (c) {
        return c && CELL_TYPES[c.type] && (!c.formats || c.formats.indexOf(format) >= 0) && shown(c, ctx);
      }).map(function (c) { return fitCell(c, w); });
      secs = pivots(secs, ctx);
      var o = { x: x, w: w, secs: secs };
      x += w + cg;
      return o;
    });
  }
  /* when de la sección: contra el documento, los parámetros y {FUENTE.COL}. En alerta, when es por fila. */
  function shown(s, ctx) { return s.type === 'alerta' || !s.when || cond(s.when, ctx, null); }
  function themeOf(layout) {
    var t = {}, k;
    for (k in THEME) { t[k] = THEME[k]; }
    var o = (layout.page && layout.page.theme) || {};
    for (k in o) { t[k] = o[k]; }
    return t;
  }

  /* ================================================================== imágenes */
  var IMG = {}, CW = {}, PDFS = {};
  /* 1.23: PDFs para anexar (append) desde URL: se descargan antes de armar el documento */
  function preloadPdfs(layout, format) {
    if (!Array.isArray(layout.append) || (format !== 'pdf' && format !== 'all')) { return Promise.resolve(); }
    return Promise.all(layout.append.filter(function (a) { return a && a.url; }).map(function (a) {
      var url = imgUrl(a.url);
      if (PDFS[url]) { return null; }
      return fetch(url, { credentials: 'same-origin' }).then(function (r) {
        if (!r.ok) { throw new Error(NRT('pdfLoad', url, r.status)); }
        return r.arrayBuffer();
      }).then(function (b) { PDFS[url] = b; });
    }));
  }
  /* Anexos de cada documento: [{ after: última página del documento, items: [ArrayBuffer] }] */
  function pdfAppends(layout, ranges) {
    var list = Array.isArray(layout.append) ? layout.append : [];
    if (!list.length) { return []; }
    return ranges.map(function (rg) {
      var items = [];
      list.forEach(function (a) {
        if (!a || !cond(a.when, rg.ctx, null)) { return; }
        if (a.url) { var b = PDFS[imgUrl(a.url)]; if (b) { items.push(b); } return; }
        if (!a.field) { return; }
        var rows = a.source ? rowsOf(a, rg.ctx) : [rg.ctx.doc || {}], fld = String(a.field).toUpperCase();
        rows.forEach(function (r) {
          var v = r && r[fld];
          if (v) { items.push(b64ToBuf(String(v).replace(/^data:[^,]*,/, '').replace(/\s+/g, ''))); }
        });
      });
      return { after: rg.to, items: items };
    }).filter(function (g) { return g.items.length; });
  }
  function appendPdfs(buf, groups) {
    var L = window.PDFLib, off = 0;
    return L.PDFDocument.load(buf).then(function (base) {
      var p = Promise.resolve();
      groups.forEach(function (g) {
        g.items.forEach(function (bytes) {
          p = p.then(function () { return L.PDFDocument.load(bytes, { ignoreEncryption: true }); })
            .then(function (src) { return base.copyPages(src, src.getPageIndices()); })
            .then(function (pages) { pages.forEach(function (pg) { base.insertPage(g.after + off, pg); off++; }); })
            .catch(function (e) { throw new Error(NRT('pdfAppend', e && e.message || e)); });
        });
      });
      return p.then(function () { return base.save(); });
    }).then(function (u8) { return u8.buffer.slice(u8.byteOffset, u8.byteOffset + u8.byteLength); });
  }
  /* 1.23: protección del PDF. layout.pdf: { password, ownerPassword, permissions }; opt.pdfPassword la reemplaza */
  var PDF_PERMS = { print: 1, modify: 1, copy: 1, 'annot-forms': 1 };
  function pdfSecurity(layout, ctx, opt) {
    var ps = layout.pdf || {}, pw = opt && opt.pdfPassword !== undefined && opt.pdfPassword !== null && opt.pdfPassword !== '' ? String(opt.pdfPassword) : (ps.password ? tpl(ps.password, ctx) : '');
    var own = ps.ownerPassword ? tpl(ps.ownerPassword, ctx) : '';
    if (!pw && !own) { return null; }
    var perms = (Array.isArray(ps.permissions) ? ps.permissions : ['print']).filter(function (x) { return PDF_PERMS[x]; });
    return { userPassword: pw, ownerPassword: own || pw, userPermissions: perms };
  }
  function imgUrl(u) {
    var env = (window.apex && apex.env) || {};
    return String(u || '').replace('#APP_FILES#', env.APP_FILES || '').replace('#APP_IMAGES#', env.APP_FILES || '')
      .replace('#WORKSPACE_FILES#', env.WORKSPACE_FILES || '').replace('#IMAGE_PREFIX#', env.APEX_FILES || '');
  }
  function imgDims(buf) {
    var b = new Uint8Array(buf);
    if (b[0] === 0x89 && b[1] === 0x50) { return { w: (b[16] << 24 | b[17] << 16 | b[18] << 8 | b[19]) >>> 0, h: (b[20] << 24 | b[21] << 16 | b[22] << 8 | b[23]) >>> 0, ext: 'png' }; }
    if (b[0] === 0xFF && b[1] === 0xD8) {
      var i = 2;
      while (i < b.length) {
        if (b[i] !== 0xFF) { i++; continue; }
        var m = b[i + 1], len = b[i + 2] << 8 | b[i + 3];
        if (m >= 0xC0 && m <= 0xCF && m !== 0xC4 && m !== 0xC8 && m !== 0xCC) { return { h: b[i + 5] << 8 | b[i + 6], w: b[i + 7] << 8 | b[i + 8], ext: 'jpg' }; }
        i += 2 + len;
      }
    }
    throw new Error(NRT('imgFmt'));
  }
  function toB64(buf) {
    var b = new Uint8Array(buf), s = '', CH = 0x8000;
    for (var i = 0; i < b.length; i += CH) { s += String.fromCharCode.apply(null, b.subarray(i, i + CH)); }
    return btoa(s);
  }
  function imagesOf(layout) {
    var out = [];
    function scan(list) {
      (list || []).forEach(function (s) {
        if (s && s.type === 'imagen' && s.url && !s.field) { out.push(s.url); }
        if (s && s.type === 'columnas') { (s.cols || []).forEach(scan); }
        if (s && SPLIT_TYPES[s.type]) { scan((s.fields || []).map(function (f) { return f && f.block; })); }
        if (s && s.type === 'grupo') { scan(s.sections); }
        if (s && s.type === 'tabla') {
          (s.columns || []).forEach(function (c) { if (c && c.cell && c.cell.type === 'imagen' && c.cell.url && !c.cell.field && String(c.cell.url).indexOf('{') < 0) { out.push(c.cell.url); } });
        }
      });
    }
    scan(layout.sections);
    if (layout.batch && layout.batch.summary) { scan(layout.batch.summary.sections); if (layout.batch.summary.layout) { scan(layout.batch.summary.layout.sections); } }
    var phi = layout.pageHeader && layout.pageHeader.image;
    if (phi && phi.url && !phi.field) { out.push(phi.url); }
    return out;
  }
  function preloadImages(layout) {
    return Promise.all(imagesOf(layout).map(function (u) {
      var url = imgUrl(u);
      if (IMG[url]) { return null; }
      return fetch(url, { credentials: 'same-origin' }).then(function (r) {
        if (!r.ok) { throw new Error(NRT('imgLoad', url, r.status)); }
        return r.arrayBuffer();
      }).then(function (buf) {
        var d = imgDims(buf);
        IMG[url] = { buf: buf, w: d.w, h: d.h, ext: d.ext, data: 'data:image/' + (d.ext === 'jpg' ? 'jpeg' : 'png') + ';base64,' + toB64(buf) };
      });
    }));
  }
  /* Imagen desde una columna BLOB (llega en base64) o un data URL */
  function imgFromB64(v) {
    var s = String(v).replace(/^data:[^,]*,/, '').replace(/\s+/g, '');
    if (!s) { return null; }
    var key = 'b64:' + s.length + ':' + s.substr(0, 64) + s.substr(-64);
    if (IMG[key]) { return IMG[key]; }
    var bin = atob(s), u = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) { u[i] = bin.charCodeAt(i); }
    var d = imgDims(u.buffer);
    IMG[key] = { buf: u.buffer, w: d.w, h: d.h, ext: d.ext, data: 'data:image/' + (d.ext === 'jpg' ? 'jpeg' : 'png') + ';base64,' + s };
    return IMG[key];
  }
  function imgOf(sec, ctx) {
    if (sec.field) {
      var r = (sec.source ? rowsOf(sec, ctx)[0] : ctx.doc) || {}, v = r[String(sec.field).toUpperCase()];
      try { return v ? imgFromB64(v) : null; } catch (e) { if (window.console) { console.warn(NRT('imgBad', sec.field), e); } return null; }
    }
    return IMG[imgUrl(sec.url)] || null;
  }
  function imgSize(sec, im) {
    var w = sec.width || 40, h = sec.height || (w * im.h / im.w);
    if (!sec.width && sec.height) { w = h * im.w / im.h; }
    if (sec._maxW && w > sec._maxW) { h = h * sec._maxW / w; w = sec._maxW; }
    return { w: w, h: h };
  }
  function b64ToBuf(s) {
    var bin = atob(s), u = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) { u[i] = bin.charCodeAt(i); }
    return u.buffer;
  }
  /* Imagen generada (gráfico, código, marca de agua) a partir de un data URL PNG */
  function pngImg(url, w, h) {
    return { buf: b64ToBuf(url.replace(/^data:[^,]*,/, '')), data: url, w: w, h: h, ext: 'png' };
  }
  function newCanvas(w, h) {
    if (typeof document === 'undefined' || !document.createElement) { throw new Error(NRT('canvas')); }
    var c = document.createElement('canvas');
    c.width = w; c.height = h;
    return c;
  }

  /* ================================================================== PNG mínimo (1 bit, paleta) para códigos */
  var CRC = null;
  function crc32(u) {
    if (!CRC) {
      CRC = [];
      for (var n = 0; n < 256; n++) { var c = n; for (var k = 0; k < 8; k++) { c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; } CRC[n] = c >>> 0; }
    }
    var x = 0xFFFFFFFF;
    for (var i = 0; i < u.length; i++) { x = CRC[(x ^ u[i]) & 255] ^ (x >>> 8); }
    return (x ^ 0xFFFFFFFF) >>> 0;
  }
  function be32(n) { return [n >>> 24 & 255, n >>> 16 & 255, n >>> 8 & 255, n & 255]; }
  function pngChunk(type, data) {
    var t = [type.charCodeAt(0), type.charCodeAt(1), type.charCodeAt(2), type.charCodeAt(3)];
    var body = new Uint8Array(4 + data.length);
    body.set(t, 0); body.set(data, 4);
    var out = new Uint8Array(12 + data.length);
    out.set(be32(data.length), 0); out.set(body, 4); out.set(be32(crc32(body)), 8 + data.length);
    return out;
  }
  /* dark(x, y) -> true pinta el píxel con "color"; el resto queda blanco */
  function png1(w, h, dark, color) {
    var rl = Math.ceil(w / 8) + 1, raw = new Uint8Array(rl * h), x, y;
    for (y = 0; y < h; y++) { for (x = 0; x < w; x++) { if (dark(x, y)) { raw[y * rl + 1 + (x >> 3)] |= 0x80 >> (x & 7); } } }
    var nb = Math.ceil(raw.length / 65535), z = new Uint8Array(2 + raw.length + nb * 5 + 4), p = 2, a = 1, b = 0, i;
    z[0] = 0x78; z[1] = 0x01;
    for (i = 0; i < nb; i++) {  /* deflate sin compresión (bloques "stored"); docx/xlsx ya comprimen el ZIP */
      var st = i * 65535, len = Math.min(65535, raw.length - st);
      z[p++] = i === nb - 1 ? 1 : 0; z[p++] = len & 255; z[p++] = len >> 8; z[p++] = ~len & 255; z[p++] = (~len >> 8) & 255;
      z.set(raw.subarray(st, st + len), p); p += len;
    }
    for (i = 0; i < raw.length; i++) { a = (a + raw[i]) % 65521; b = (b + a) % 65521; }
    z.set(be32(((b << 16) | a) >>> 0), p);
    var ihdr = new Uint8Array(13), rgb = hexRgb(color || '#000000');
    ihdr.set(be32(w), 0); ihdr.set(be32(h), 4); ihdr[8] = 1; ihdr[9] = 3;
    var parts = [new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]), pngChunk('IHDR', ihdr),
                 pngChunk('PLTE', new Uint8Array([255, 255, 255, rgb[0], rgb[1], rgb[2]])), pngChunk('IDAT', z), pngChunk('IEND', new Uint8Array(0))];
    var tot = parts.reduce(function (s, q) { return s + q.length; }, 0), png = new Uint8Array(tot), o = 0;
    parts.forEach(function (q) { png.set(q, o); o += q.length; });
    return { buf: png.buffer, data: 'data:image/png;base64,' + toB64(png.buffer), w: w, h: h, ext: 'png' };
  }

  /* ================================================================== códigos: QR y Code 128 */
  var C128 = ('212222 222122 222221 121223 121322 131222 122213 122312 132212 221213 221312 231212 112232 122132 122231 113222 ' +
    '123122 123221 223211 221132 221231 213212 223112 312131 311222 321122 321221 312212 322112 322211 212123 212321 232121 ' +
    '111323 131123 131321 112313 132113 132311 211313 231113 231311 112133 112331 132131 113123 113321 133121 313121 211331 ' +
    '231131 213113 213311 213131 311123 311321 331121 312113 312311 332111 314111 221411 431111 111224 111422 121124 121421 ' +
    '141122 141221 112214 112412 122114 122411 142112 142211 241211 221114 413111 241112 134111 111242 121142 121241 114212 ' +
    '124112 124211 411212 421112 421211 212141 214121 412121 111143 111341 131141 114113 114311 411113 411311 113141 114131 ' +
    '311141 411131 211412 211214 211232 2331112').split(' ');
  /* Code 128 (B y C automáticos): devuelve los módulos (true = barra) */
  function code128(s) {
    s = String(s).replace(/[^\x20-\x7E]/g, '?');
    var toks = [], m, re = /(\d{4,})|([^\d]+|\d{1,3})/g;
    while ((m = re.exec(s))) {
      if (m[1] || (/^\d+$/.test(s) && s.length % 2 === 0)) {
        var d = m[0], ev = d.length - d.length % 2;
        toks.push({ set: 'C', t: d.substr(0, ev) });
        if (ev < d.length) { toks.push({ set: 'B', t: d.substr(ev) }); }
      } else { toks.push({ set: 'B', t: m[0] }); }
    }
    var vals = [], cur = null;
    toks.forEach(function (k) {
      if (cur === null) { vals.push(k.set === 'C' ? 105 : 104); }
      else if (cur !== k.set) { vals.push(k.set === 'C' ? 99 : 100); }
      cur = k.set;
      if (k.set === 'C') { for (var i = 0; i < k.t.length; i += 2) { vals.push(+k.t.substr(i, 2)); } }
      else { for (var j = 0; j < k.t.length; j++) { vals.push(k.t.charCodeAt(j) - 32); } }
    });
    var sum = vals[0];
    for (var q = 1; q < vals.length; q++) { sum += q * vals[q]; }
    vals.push(sum % 103, 106);
    var mods = [];
    vals.forEach(function (v) {
      C128[v].split('').forEach(function (w, i) { for (var n = 0; n < +w; n++) { mods.push(i % 2 === 0); } });
    });
    return mods;
  }
  function qrMatrix(text, ecc) {
    var Q = window.qrcode;
    if (!Q) { throw new Error(NRT('qrLib')); }
    if (Q.stringToBytesFuncs && Q.stringToBytesFuncs['UTF-8']) { Q.stringToBytes = Q.stringToBytesFuncs['UTF-8']; }
    var q = Q(0, String(ecc || 'M').toUpperCase());
    q.addData(String(text));
    q.make();
    return { n: q.getModuleCount(), dark: function (x, y) { return q.isDark(y, x); } };
  }
  /* Sección "codigo": { kind: 'qr' | 'code128', value, size | width + height, color, showText } */
  function codeOf(sec, ctx, rowIn) {
    var row = rowIn || (sec.source ? rowsOf(sec, ctx)[0] : null);
    if (!rowIn && sec.source && !row) { return null; }
    var v = tpl(sec.value, ctx, row);
    if (!v) { return null; }
    var kind = String(sec.kind || 'qr').toLowerCase(), color = sec.color || '#000000';
    if (kind === 'qr') {
      var qm = qrMatrix(v, sec.ecc), sz = sec.size || 30;
      return { kind: 'qr', text: v, cols: qm.n, rows: qm.n, dark: qm.dark, w: sz, h: sz, color: color, quiet: 2 };
    }
    if (kind === 'code128') {
      var bars = code128(v), bw = sec.width || Math.min(90, bars.length * 0.33);
      return { kind: 'bar', text: v, cols: bars.length, rows: 1, dark: function (x) { return bars[x]; }, w: bw, h: sec.height || 12,
               color: color, quiet: 8, label: sec.showText !== false, textSize: sec.textSize || 8 };
    }
    throw new Error(NRT('codeKind', kind));
  }
  /* PNG del código (Word / Excel) con zona blanca; wmm / hmm = tamaño final en mm */
  function codePng(c) {
    var q = c.quiet, sc = c.kind === 'qr' ? 8 : 3, wpx = (c.cols + 2 * q) * sc;
    var hpx = c.kind === 'qr' ? wpx : Math.max(8, Math.round(c.h / c.w * c.cols * sc));
    var im = png1(wpx, hpx, function (x, y) {
      var mx = Math.floor(x / sc) - q, my = c.kind === 'qr' ? Math.floor(y / sc) - q : 0;
      return mx >= 0 && my >= 0 && mx < c.cols && my < c.rows && c.dark(mx, my);
    }, c.color);
    im.wmm = c.w * (c.cols + 2 * q) / c.cols;
    im.hmm = c.kind === 'qr' ? im.wmm : c.h;
    return im;
  }

  /* ================================================================== gráficos (Chart.js -> PNG) */
  var PALETTE = ['#1F4E79', '#E07B39', '#2E8B57', '#C0392B', '#7D3C98', '#16A085', '#D4AC0D', '#5D6D7E', '#A04000', '#2874A6'];
  function rgba(h, a) { var c = hexRgb(h); return 'rgba(' + c[0] + ',' + c[1] + ',' + c[2] + ',' + a + ')'; }
  /* Sección "grafico": { chart: bar | hbar | line | area | pie | doughnut, source, category, series[], width, height, ... } */
  function chartImg(sec, ctx, th) {
    var Ch = window.Chart;
    if (!Ch) { throw new Error(NRT('chartLib')); }
    var rows = rowsOf(sec, ctx);
    if (!rows.length) { return null; }
    var src = String(sec.source || '').toUpperCase(), types = ctx.T[src] || {}, names = Object.keys(types);
    var cat = sec.category ? String(sec.category).toUpperCase()
                           : names.filter(function (c) { return types[c] !== 'NUMBER' && c !== 'DOC_KEY'; })[0] || names[0];
    var ser = (sec.series && sec.series.length ? sec.series
               : names.filter(function (c) { return types[c] === 'NUMBER' && c !== cat && c !== 'DOC_KEY'; })).map(function (s) {
      s = typeof s === 'string' ? { col: s } : s;
      return { col: String(s.col).toUpperCase(), label: s.label !== undefined ? s.label : label(s.col), color: s.color };
    });
    var kind = sec.chart || 'bar', pie = kind === 'pie' || kind === 'doughnut', S = 3, K = 3.78 * S;
    if (pie) { ser = ser.slice(0, 1); }
    var wmm = sec.width || 120, hmm = sec.height || 70, cv = newCanvas(Math.round(wmm * K), Math.round(hmm * K));
    var px = function (pt) { return pt * 0.3528 * K; }, fs = sec.size || 8, fam = 'Helvetica, Arial, sans-serif';
    var font = { family: fam, size: px(fs) };
    var pal = sec.colors && sec.colors.length ? sec.colors : [th.primary].concat(PALETTE.slice(1));
    var nf = function (v) { return fmt(v, sec.fmt || (Math.round(v) === v ? 'int' : 'num:2')); };
    var labels = rows.map(function (r) { var v = r[cat]; return v === null || v === undefined ? '' : (sec.categoryFmt ? fmt(v, sec.categoryFmt) : String(v)); });
    var datasets = ser.map(function (s, i) {
      var c = s.color || pal[i % pal.length];
      var ds = { label: tpl(s.label, ctx), data: rows.map(function (r) { var v = r[s.col]; return v === null || v === undefined || v === '' ? null : Number(v); }) };
      if (pie) { ds.backgroundColor = rows.map(function (r, j) { return pal[j % pal.length]; }); ds.borderColor = '#FFFFFF'; ds.borderWidth = px(0.8); }
      else if (kind === 'line' || kind === 'area') {
        ds.borderColor = c; ds.backgroundColor = kind === 'area' ? rgba(c, 0.25) : c; ds.fill = kind === 'area';
        ds.borderWidth = px(1.4); ds.pointRadius = px(1.5); ds.pointBackgroundColor = c; ds.tension = sec.smooth ? 0.35 : 0;
      } else { ds.backgroundColor = c; ds.borderWidth = 0; }
      return ds;
    });
    var tk = { font: font, color: '#444444' }, scales = {};
    if (!pie) {
      var val = { beginAtZero: sec.beginAtZero !== false, stacked: !!sec.stacked, grace: sec.values ? (kind === 'hbar' ? '25%' : '12%') : 0, grid: { color: '#E3E7EC', lineWidth: px(0.4) },
                  border: { display: false }, ticks: { font: font, color: '#444444', callback: function (v) { return nf(v); } } };
      var ax = { stacked: !!sec.stacked, grid: { display: false }, ticks: tk };
      scales = kind === 'hbar' ? { x: val, y: ax } : { x: ax, y: val };
    }
    var showLegend = sec.legend !== undefined ? !!sec.legend : (pie || ser.length > 1);
    var chart = new Ch(cv.getContext('2d'), {
      type: pie ? kind : (kind === 'hbar' ? 'bar' : (kind === 'area' ? 'line' : kind)),
      data: { labels: labels, datasets: datasets },
      platform: Ch.BasicPlatform,
      options: {
        responsive: false, animation: false, devicePixelRatio: 1, indexAxis: kind === 'hbar' ? 'y' : 'x',
        layout: { padding: px(4) }, scales: scales,
        plugins: {
          legend: { display: showLegend, position: sec.legendPosition || (pie ? 'right' : 'bottom'),
                    labels: { font: font, color: '#333333', boxWidth: px(7), boxHeight: px(7) } },
          title: { display: !!sec.title, text: tpl(sec.title, ctx), color: '#222222',
                   font: { family: fam, size: px(fs + 2), weight: 'bold' }, padding: { bottom: px(4) } },
          tooltip: { enabled: false }
        }
      },
      plugins: [{
        id: 'nrFondo',
        beforeDraw: function (c) { var g = c.ctx; g.save(); g.fillStyle = '#FFFFFF'; g.fillRect(0, 0, c.width, c.height); g.restore(); }
      }, {
        id: 'nrValores',
        afterDatasetsDraw: function (c) {
          if (!sec.values) { return; }
          var g = c.ctx;
          g.save(); g.font = 'bold ' + px(fs - 0.5) + 'px ' + fam;
          c.data.datasets.forEach(function (ds, di) {
            if (!c.isDatasetVisible(di)) { return; }
            var tot = ds.data.reduce(function (a, b) { return a + (b || 0); }, 0);
            c.getDatasetMeta(di).data.forEach(function (el, i) {
              var v = ds.data[i];
              if (v === null || v === undefined) { return; }
              var txt = sec.values === 'pct' ? fmt(tot ? v * 100 / tot : 0, 'num:1') + '%' : nf(v);
              if (pie) { var p = el.tooltipPosition(); g.fillStyle = '#FFFFFF'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(txt, p.x, p.y); }
              else if (kind === 'hbar') { g.fillStyle = '#333333'; g.textAlign = 'left'; g.textBaseline = 'middle'; g.fillText(txt, el.x + px(1.5), el.y); }
              else { g.fillStyle = '#333333'; g.textAlign = 'center'; g.textBaseline = 'bottom'; g.fillText(txt, el.x, el.y - px(1.5)); }
            });
          });
          g.restore();
        }
      }]
    });
    var url = cv.toDataURL('image/png');
    chart.destroy();
    var im = pngImg(url, cv.width, cv.height);
    im.wmm = wmm; im.hmm = hmm;
    return im;
  }

  /* ================================================================== marca de agua */
  /* layout.watermark: { text, when, color, opacity, angle, size } -> null si no aplica al documento */
  function watermarkOf(layout, ctx) {
    var wm = layout.watermark;
    if (!wm || (typeof wm === 'object' && !cond(wm.when, ctx, ctx.doc))) { return null; }
    if (typeof wm === 'string') { wm = { text: wm }; }
    var text = tpl(wm.text, ctx, ctx.doc);
    if (!text) { return null; }
    return { text: text, color: wm.color || '#C00000', opacity: wm.opacity !== undefined ? wm.opacity : 0.12,
             angle: wm.angle !== undefined ? wm.angle : 45, size: wm.size };
  }
  /* Tamaño automático (pt): el texto ocupa ~60 % de la diagonal (o 80 % del ancho si no está inclinado) */
  function wmSize(wm, w100, W, H) {
    if (wm.size) { return wm.size; }
    var target = wm.angle % 180 === 0 ? W * 0.8 : Math.sqrt(W * W + H * H) * 0.6;
    return Math.max(20, Math.min(160, 100 * target / w100));
  }
  /* PNG de página completa (Word): texto rotado y semitransparente, centrado */
  function watermarkPng(wm, wmm, hmm) {
    var K = 3.78 * 2, cv = newCanvas(Math.round(wmm * K), Math.round(hmm * K)), g = cv.getContext('2d');
    var fam = 'Helvetica, Arial, sans-serif';
    g.font = 'bold ' + (100 * 0.3528 * K) + 'px ' + fam;
    var size = wmSize(wm, g.measureText(wm.text).width / K, wmm, hmm);
    g.font = 'bold ' + (size * 0.3528 * K) + 'px ' + fam;
    g.translate(cv.width / 2, cv.height / 2); g.rotate(-wm.angle * Math.PI / 180);
    g.globalAlpha = wm.opacity; g.fillStyle = wm.color; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillText(wm.text, 0, 0);
    var im = pngImg(cv.toDataURL('image/png'), cv.width, cv.height);
    im.wmm = wmm; im.hmm = hmm;
    return im;
  }

  /* ================================================================== PDF */
  /* Campo AcroForm dentro de la celda (recuadro con fondo, como en Word y Excel) */
  function pdfField(doc, f, cell, fontSize) {
    var J = window.jspdf, fld, x = cell.x + 0.6, y = cell.y + 0.6, w = cell.width - 1.2, h = cell.height - 1.2;
    var bg = hexRgb(FORM_FILL), ln = hexRgb(FORM_LINE);
    if (f.input === 'checkbox') { var s = Math.min(h, 4.5); y += (h - s) / 2; w = s; h = s; }
    doc.setDrawColor(ln[0], ln[1], ln[2]); doc.setFillColor(bg[0], bg[1], bg[2]); doc.setLineWidth(0.2);
    doc.rect(x, y, w, h, 'FD');
    doc.setDrawColor(0, 0, 0);
    if (f.input === 'checkbox') {
      fld = new J.AcroFormCheckBox();
      fld.appearanceState = f.checked ? 'On' : 'Off';
      fld.value = f.checked ? 'On' : 'Off';
    } else if (f.input === 'list') {
      fld = new J.AcroFormComboBox();
      fld.setOptions(f.options);
      fld.edit = false;
      if (f.value) { fld.value = f.value; }
    } else {
      fld = new J.AcroFormTextField();
      fld.multiline = f.input === 'multiline';
      if (f.maxLength) { fld.maxLength = f.maxLength; }
      if (f.value) { fld.value = f.value; }
    }
    fld.fieldName = f.name;
    fld.Rect = [x, y, w, h];
    if (f.input !== 'checkbox') { fld.fontSize = fontSize; if (!doc.__nrFormSize) { doc.__nrFormSize = fontSize; } }
    if (f.readOnly) { fld.readOnly = true; }
    doc.addField(fld);
  }
  /* AcroForm: fuente por defecto (Helvetica WinAnsi) y NeedAppearances para que los visores dibujen los valores */
  function pdfFormFix(doc) {
    var af = doc.internal.acroformPlugin, root = af && af.acroFormDictionaryRoot;
    if (!root || !root.Fields || !root.Fields.length || root.__nr) { return; }
    var helv = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>';
    var id = doc.internal.getFont('helvetica', 'normal').id;
    root.DA = '/Helv ' + (doc.__nrFormSize || 9) + ' Tf 0 g';
    Object.defineProperty(root, 'DR', { enumerable: true, configurable: false,
      value: '<< /Font << /Helv ' + helv + (id && id !== 'Helv' ? ' /' + id + ' ' + helv : '') + ' /ZaDb << /Type /Font /Subtype /Type1 /BaseFont /ZapfDingbats >> >> >>' });
    Object.defineProperty(root, 'NeedAppearances', { enumerable: true, configurable: false, value: 'true' });
    root.__nr = true;
  }
  function renderPdf(layout, ctxs, hooks, opt) {
    var page = layout.page || {}, th = themeOf(layout), sz = th.fontSize;
    var sec0 = pdfSecurity(layout, ctxs[0] || { S: {}, T: {} }, opt);
    if (sec0 && Array.isArray(layout.append) && layout.append.length) { return Promise.reject(new Error(NRT('appendPw'))); }
    var dopt = { orientation: page.orientation || 'portrait', unit: 'mm', format: page.size || 'letter', compress: !layoutHasForm(layout) };
    if (sec0) { dopt.encryption = sec0; }
    var doc = new window.jspdf.jsPDF(dopt);
    var W = doc.internal.pageSize.getWidth(), H = doc.internal.pageSize.getHeight(), M = page.margin || 8;
    var P = hexRgb(th.primary), HT = hexRgb(th.headText), Z = hexRgb(th.zebra), TT = hexRgb(th.totals);
    var y = M, firstDoc = true;
    var XL = M, XR = M;   /* marco horizontal: margen izquierdo y derecho (las columnas lo achican) */
    /* 1.23: encabezado de página. Banda de PHh mm desde PHy; el contenido de cada página empieza en TOP */
    var PH = layout.pageHeader && typeof layout.pageHeader === 'object' ? layout.pageHeader : null;
    var PHy = PH ? (PH.top !== undefined ? Number(PH.top) : Math.min(M, 5)) : 0, PHh = PH ? (Number(PH.height) || 12) : 0;
    var TOP = PH ? PHy + PHh + (PH.gap !== undefined ? Number(PH.gap) : 3) : M;
    function mg() { var o = { left: XL, right: XR }; if (PH) { o.top = TOP; } return o; }

    function last() { return doc.lastAutoTable ? doc.lastAutoTable.finalY : y; }
    function gap(n) { y = last() + (n || 2); }
    /* Bloque de w x h mm: posición fija (x, y) o en el flujo, con salto de página si no cabe */
    function place(sec, w, h, draw) {
      var x = sec.x !== undefined ? sec.x : (sec.align === 'right' ? W - XR - w : (sec.align === 'center' ? XL + (W - XL - XR - w) / 2 : XL));
      if (sec.y !== undefined) { draw(x, sec.y); return; }
      y = Math.max(y, last());
      if (y + h > H - M - 10) { doc.addPage(); y = TOP; }
      draw(x, y);
      y += h + (sec.gap !== undefined ? sec.gap : 3); doc.lastAutoTable = { finalY: y };
    }
    var ranges = [];

    ctxs.forEach(function (ctx, di) {
      var suffix = ctxs.length > 1 ? '_' + (di + 1) : '';
      if (!firstDoc) { doc.addPage(); }
      firstDoc = false;
      y = M;
      doc.lastAutoTable = null;
      var rg = { ctx: ctx, from: doc.internal.getNumberOfPages() };
      ranges.push(rg);
      if (PH && PH.firstPage !== false) { y = TOP; }
      sectionsFor(layout, 'pdf', ctx).forEach(function drawSec(sec) {
        var t = sec.type;
        if (t === 'header') {
          var hd = headerOf(sec, th), hF = sec.fill ? hexRgb(hd.fill) : P, hC = sec.color ? hexRgb(hd.color) : HT;
          var htb = Math.max(10.5, 3.5 + hd.size * 0.3528), hsb = htb + Math.max(6, 1.5 + hd.subSize * 0.3528 * 1.1);
          var hh = Math.max(Number(sec.height) || 0, sec.subtitle ? Math.max(20, hsb + 3.5) : Math.max(16, htb + 5.5));
          var h0 = PH && (PH.firstPage !== false || doc.internal.getCurrentPageInfo().pageNumber > rg.from) ? TOP - 2 : 0;
          htb += h0; hsb += h0;
          doc.setFillColor(hF[0], hF[1], hF[2]); doc.rect(0, h0, W, hh, 'F');
          doc.setTextColor(hC[0], hC[1], hC[2]);
          doc.setFont(hd.font[0], 'bold'); doc.setFontSize(hd.size);
          doc.text(tpl(sec.title, ctx), M, htb, { maxWidth: W * 0.7 });
          doc.setFont(hd.font[0], 'normal'); doc.setFontSize(hd.rightSize);
          if (sec.right) { doc.text(tpl(sec.right, ctx), W - M, htb, { align: 'right' }); }
          if (sec.subtitle) { doc.setFontSize(hd.subSize); doc.text(tpl(sec.subtitle, ctx), M, hsb); }
          doc.setFont('helvetica', 'normal');
          doc.setTextColor(0, 0, 0);
          y = h0 + hh + 4; doc.lastAutoTable = null;
          return;
        }
        if (t === 'texto') {
          var absT = sec.y !== undefined, savedY = y, savedLast = doc.lastAutoTable;
          var fs = sec.size || 10, lh = fs * 0.3528 * (sec.lineHeight || 1.35);
          var x0 = (sec.x !== undefined ? sec.x : XL) + (sec.indent || 0), maxW = sec.width || (W - XR - x0);
          var al = sec.align || 'left', col = hexRgb(sec.color || '#000000');
          var fontOf = function (r) { return (r.b || sec.bold) && (r.i || sec.italic) ? 'bolditalic' : ((r.b || sec.bold) ? 'bold' : ((r.i || sec.italic) ? 'italic' : 'normal')); };
          var baseFont = sec.font || (layout.page && layout.page.font) || 'helvetica';
          doc.setFontSize(fs); doc.setTextColor(col[0], col[1], col[2]);
          y = absT ? sec.y : Math.max(y, doc.lastAutoTable ? doc.lastAutoTable.finalY : y);
          paragraphsOf(sec, ctx).forEach(function (para) {
            /* palabras con estilo */
            var words = [];
            richRuns(para, { font: baseFont, color: sec.color, link: th.link }).forEach(function (r) {
              r.t.split(/( +)/).forEach(function (w) {
                if (w !== '') { words.push({ t: w, fam: FONTS[r.f][0], f: fontOf(r), sp: /^ +$/.test(w), u: r.u, s: r.s, c: r.c ? hexRgb(r.c) : col, h: r.h }); }
              });
            });
            /* Ancho sin kerning (jsPDF dibuja sin kerning, pero getTextWidth lo aplica): suma por carácter */
            var wOf = function (w) {
              doc.setFont(w.fam, w.f);
              var tw = 0, key = w.fam + w.f + fs;
              for (var ci = 0; ci < w.t.length; ci++) {
                var chK = key + w.t.charAt(ci);
                if (CW[chK] === undefined) { CW[chK] = doc.getTextWidth(w.t.charAt(ci)); }
                tw += CW[chK];
              }
              return tw;
            };
            var lines = [], cur = [], cw = 0;
            words.forEach(function (w) {
              var ww = wOf(w);
              if (!w.sp && cw + ww > maxW && cur.length) {
                while (cur.length && cur[cur.length - 1].sp) { cw -= cur.pop().w; }
                lines.push({ ws: cur, w: cw }); cur = []; cw = 0;
              }
              if (w.sp && !cur.length) { return; }
              w.w = ww; cur.push(w); cw += ww;
            });
            while (cur.length && cur[cur.length - 1].sp) { cw -= cur.pop().w; }
            lines.push({ ws: cur, w: cw, last: true });
            if (!para.trim()) { y += lh; return; }
            lines.forEach(function (ln) {
              if (!absT && y + lh > H - M - 10) { doc.addPage(); y = TOP; }
              var gaps = ln.ws.filter(function (w) { return w.sp; }).length;
              var extra = (al === 'justify' && !ln.last && gaps) ? (maxW - ln.w) / gaps : 0;
              var x = al === 'right' ? x0 + maxW - ln.w : (al === 'center' ? x0 + (maxW - ln.w) / 2 : x0);
              var base = y + lh * 0.75;
              ln.ws.forEach(function (w) {
                var ww = w.w + (w.sp ? extra : 0);
                doc.setTextColor(w.c[0], w.c[1], w.c[2]); doc.setDrawColor(w.c[0], w.c[1], w.c[2]); doc.setLineWidth(fs * 0.012);
                if (!w.sp) { doc.setFont(w.fam, w.f); doc.text(w.t, x, base); }
                if (w.u) { doc.line(x, base + fs * 0.06, x + ww, base + fs * 0.06); }
                if (w.s) { doc.line(x, base - fs * 0.11, x + ww, base - fs * 0.11); }
                if (w.h) { doc.link(x, y, ww, lh, { url: w.h }); }
                x += ww;
              });
              y += lh;
            });
            y += sec.paragraphGap !== undefined ? sec.paragraphGap : lh * 0.5;
          });
          doc.setTextColor(0, 0, 0);
          if (absT) { y = savedY; doc.lastAutoTable = savedLast; } else { doc.lastAutoTable = { finalY: y }; }
          return;
        }
        if (t === 'linea') {
          var lc = hexRgb(sec.color || '#000000');
          doc.setDrawColor(lc[0], lc[1], lc[2]); doc.setLineWidth(sec.thickness || 0.3);
          if (sec.x1 !== undefined) { doc.line(sec.x1, sec.y1, sec.x2 !== undefined ? sec.x2 : sec.x1, sec.y2 !== undefined ? sec.y2 : sec.y1); return; }
          y = Math.max(y, doc.lastAutoTable ? doc.lastAutoTable.finalY : y) + (sec.gapBefore || 0);
          var lw = sec.width || (W - XL - XR), lx = sec.align === 'center' ? XL + (W - XL - XR - lw) / 2 : (sec.align === 'right' ? W - XR - lw : XL);
          doc.line(lx, y, lx + lw, y);
          y += sec.gap !== undefined ? sec.gap : 2; doc.lastAutoTable = { finalY: y };
          return;
        }
        if (t === 'espacio') { y = Math.max(y, doc.lastAutoTable ? doc.lastAutoTable.finalY : y) + (sec.height || 6); doc.lastAutoTable = { finalY: y }; return; }
        if (t === 'imagen') {
          var im = imgOf(sec, ctx);
          if (!im) { return; }
          var szI = imgSize(sec, im), fmtI = im.ext === 'jpg' ? 'JPEG' : 'PNG';
          var ihr = hrefOf(sec, ctx, sec.source ? rowsOf(sec, ctx)[0] : null);
          place(sec, szI.w, szI.h, function (ix, iy) { doc.addImage(im.data, fmtI, ix, iy, szI.w, szI.h); if (ihr) { doc.link(ix, iy, szI.w, szI.h, { url: ihr }); } });
          return;
        }
        if (t === 'grafico') {
          var gi = chartImg(sec, ctx, th);
          if (!gi) { return; }
          place(sec, gi.wmm, gi.hmm, function (gx, gy) { doc.addImage(gi.data, 'PNG', gx, gy, gi.wmm, gi.hmm, undefined, 'FAST'); });
          return;
        }
        if (t === 'codigo') {
          var cd = codeOf(sec, ctx);
          if (!cd) { return; }
          var txH = cd.label ? cd.textSize * 0.3528 * 1.4 : 0;
          place(sec, cd.w, cd.h + txH, function (cx, cy) {
            var mw = cd.w / cd.cols, mh = cd.h / cd.rows, rc = hexRgb(cd.color);
            doc.setFillColor(rc[0], rc[1], rc[2]);
            for (var ry = 0; ry < cd.rows; ry++) {
              for (var rx = 0; rx < cd.cols; rx++) {
                if (!cd.dark(rx, ry)) { continue; }
                var run0 = rx;
                while (rx + 1 < cd.cols && cd.dark(rx + 1, ry)) { rx++; }
                doc.rect(cx + run0 * mw, cy + ry * mh, (rx - run0 + 1) * mw, mh + (ry < cd.rows - 1 ? 0.02 : 0), 'F');
              }
            }
            if (cd.label) {
              doc.setFont('courier', 'normal'); doc.setFontSize(cd.textSize); doc.setTextColor(rc[0], rc[1], rc[2]);
              doc.text(cd.text, cx + cd.w / 2, cy + cd.h + cd.textSize * 0.3528 * 1.1, { align: 'center' });
              doc.setTextColor(0, 0, 0);
            }
          });
          return;
        }
        if (t === 'salto') { doc.addPage(); y = TOP; doc.lastAutoTable = { finalY: TOP }; return; }
        if (t === 'columnas') {
          var fx = XL, fr0 = XR, cs = cellsOf(sec, 'pdf', ctx, W - XL - XR);
          if (!cs.length) { return; }
          var frame = function (c) { XL = fx + c.x; XR = W - (fx + c.x + c.w); };
          /* Medir en un documento borrador: la fila no se parte entre páginas */
          var real = doc, hMax = 0, fits = true, ys = Math.max(y, last());
          cs.forEach(function (c) {
            doc = new window.jspdf.jsPDF({ orientation: page.orientation || 'portrait', unit: 'mm', format: page.size || 'letter' });
            frame(c); y = M; doc.lastAutoTable = null;
            c.secs.forEach(drawSec);
            if (doc.internal.getNumberOfPages() > 1) { fits = false; }
            hMax = Math.max(hMax, Math.max(y, last()) - M);
          });
          doc = real; XL = fx; XR = fr0;
          y = ys; doc.lastAutoTable = { finalY: ys };
          if (!fits) {   /* no cabe ni en una página completa: se apilan las casillas */
            cs.forEach(function (c) { c.secs.forEach(drawSec); });
            return;
          }
          if (y + hMax > H - M - 10) { doc.addPage(); y = TOP; }
          var y0 = y, yEnd = y;
          cs.forEach(function (c) {
            frame(c); y = y0; doc.lastAutoTable = { finalY: y0 };
            c.secs.forEach(drawSec);
            yEnd = Math.max(yEnd, y, last());
          });
          XL = fx; XR = fr0;
          y = yEnd + (sec.gap !== undefined ? sec.gap : 1); doc.lastAutoTable = { finalY: y };
          return;
        }
        if (t === 'grupo') {
          /* 1.19: contenedor con título, fondo, borde y margen interno; con each, uno por fila */
          var gCtx0 = ctx, gSuf0 = suffix, gx0 = XL, gr0 = XR;
          var gPad = sec.padding !== undefined ? Number(sec.padding) : (sec.border || sec.fill ? 3 : 0);
          var gTitle = function (text) {
            doc.autoTable({ startY: Math.max(y, last()), theme: 'plain', margin: mg(), body: [[text]],
                            styles: { fontSize: sec.titleSize || sz + 2, fontStyle: 'bold', cellPadding: 1.6,
                                      fillColor: hexRgb(sec.titleFill || th.primary), textColor: hexRgb(sec.titleColor || th.headText) } });
            y = last();
          };
          /* Dibuja el grupo desde y; devuelve el alto */
          var gDraw = function (inner) {
            var ys0 = Math.max(y, last());
            XL = gx0; XR = gr0; y = ys0;
            if (sec.title) { gTitle(tpl(sec.title, ctx)); }
            y = Math.max(y, last()) + gPad; doc.lastAutoTable = { finalY: y };
            XL = gx0 + gPad; XR = gr0 + gPad;
            inner.forEach(drawSec);
            var ye = Math.max(y, last()) + gPad;
            XL = gx0; XR = gr0;
            return ye - ys0;
          };
          groupCtxs(sec, ctx).forEach(function (g) {
            ctx = g.ctx; suffix = gSuf0 + g.suf;
            var inner = groupSecs(sec, 'pdf', ctx);
            if (!inner.length && !sec.title) { return; }
            /* Medir en un borrador para saber si cabe en una página */
            var real = doc, ys = Math.max(y, last());
            doc = new window.jspdf.jsPDF({ orientation: page.orientation || 'portrait', unit: 'mm', format: page.size || 'letter' });
            y = M; doc.lastAutoTable = null;
            var gh = gDraw(inner), gfit = doc.internal.getNumberOfPages() === 1;
            doc = real; y = ys; doc.lastAutoTable = { finalY: ys };
            if (gfit && sec.keepTogether !== false && y + gh > H - M - 10) { doc.addPage(); y = TOP; doc.lastAutoTable = { finalY: y }; }
            var gy0 = y, gp0 = doc.internal.getCurrentPageInfo().pageNumber, gw = W - gx0 - gr0;
            if (gfit && sec.fill) { var gf = hexRgb(sec.fill); doc.setFillColor(gf[0], gf[1], gf[2]); doc.rect(gx0, gy0, gw, gh, 'F'); }
            var gh2 = gDraw(inner);
            if (sec.border && doc.internal.getCurrentPageInfo().pageNumber === gp0) {
              var gb = hexRgb(sec.borderColor || GRID_LINE);
              doc.setDrawColor(gb[0], gb[1], gb[2]); doc.setLineWidth(sec.borderWidth || 0.3);
              doc.rect(gx0, gy0, gw, gh2, 'S');
              doc.setDrawColor(0, 0, 0);
            }
            y = gy0 + gh2;
            if (doc.internal.getCurrentPageInfo().pageNumber !== gp0) { y = Math.max(y, last()); }
            y += sec.gap !== undefined ? Number(sec.gap) : 3; doc.lastAutoTable = { finalY: y };
          });
          ctx = gCtx0; suffix = gSuf0; XL = gx0; XR = gr0;
          return;
        }
        if (t === 'ficha') {
          var fr = rowsOf(sec, ctx)[0] || {}, n = sec.columns || 3, body = [], cs = {}, hasLk = false;
          slotRows((sec.fields || []).filter(function (f) { return !f.when || cond(f.when, ctx, fr); }), n).forEach(function (row) {
            var cur = [];
            row.forEach(function (sl) {
              var f = sl.f;
              if (sl.empty) { cur.push({ content: '', colSpan: sl.span * 2, styles: { lineWidth: 0, fillColor: false } }); return; }
              var lb0 = labelOf(f, sec), fst0 = fieldStyle(f, ctx, fr), fv0 = fieldText(f, ctx, fr), fh0 = hrefOf(f, ctx, fr);
              if (lb0.pos !== 'left') {    /* 1.16: la casilla es una sola celda (etiqueta arriba o sin etiqueta) */
                var stx = { fontStyle: fst0 && fst0.bold ? 'bold' : 'normal', fillColor: fst0 && fst0.fill ? hexRgb(fst0.fill) : false,
                            textColor: hexRgb((fst0 && fst0.color) || sec.valueColor || '#000000'), halign: (fst0 && fst0.align) || 'left' };
                if (fh0) { if (!(fst0 && fst0.color)) { stx.textColor = hexRgb(th.link); } hasLk = true; }
                var vcl = { content: fv0, colSpan: sl.span * 2, styles: stx, _nrHref: fh0 };
                if (lb0.pos === 'top') { vcl._nrLab = { text: labelText(tpl(f.label, ctx, fr), lb0), lb: lb0, align: lb0.align || stx.halign }; }
                cur.push(vcl);
                return;
              }
              if (fst0 || sl.span > 1 || fh0) {
                var fsx = {};
                if (fh0) { fsx.textColor = hexRgb(th.link); hasLk = true; }
                if (fst0 && fst0.align) { fsx.halign = fst0.align; }
                if (fst0 && fst0.bold) { fsx.fontStyle = 'bold'; }
                if (fst0 && fst0.color) { fsx.textColor = hexRgb(fst0.color); }
                if (fst0 && fst0.fill) { fsx.fillColor = hexRgb(fst0.fill); }
                fv0 = { content: fv0, styles: fsx, _nrHref: fh0 };
                if (sl.span > 1) { fv0.colSpan = sl.span * 2 - 1; }
              }
              var lt0 = tpl(f.label, ctx, fr);
              cur.push(lb0.styled ? { content: labelText(lt0, lb0), styles: pdfLabStyle(lb0) } : lt0, fv0);
            });
            for (var pu = slotUsed(row) * 2; pu < n * 2; pu++) { cur.push(''); }
            body.push(cur);
          });
          var fvw = 0, stk = anyStacked(sec);
          if (hasSlots(sec.fields) || stk) {    /* con huecos o span: columnas de valor del mismo ancho para que la grilla quede pareja */
            var flw = 0; for (var fq = 0; fq < n; fq++) { flw += labelW(sec, fq); }
            fvw = Math.max(10, (W - XL - XR - flw) / n);
          }
          for (var i = 0; i < n * 2; i += 2) {
            cs[i] = { fontStyle: 'bold', cellWidth: labelW(sec, i / 2) };
            if (fvw) { cs[i + 1] = { cellWidth: fvw }; }
            if (sec.labelFill) { cs[i].fillColor = hexRgb(sec.labelFill); }
            if (sec.labelColor) { cs[i].textColor = hexRgb(sec.labelColor); }
            if (sec.valueColor) { cs[i + 1] = cs[i + 1] || {}; cs[i + 1].textColor = hexRgb(sec.valueColor); }
          }
          var fst = { fontSize: sec.size || 8.5, cellPadding: 0.9 };
          if (sec.grid) { fst.cellPadding = 1.6; fst.valign = 'middle'; fst.lineWidth = 0.15; fst.lineColor = hexRgb(sec.borderColor || GRID_LINE); }
          var fto = { startY: y, body: body, theme: 'plain', margin: mg(), styles: fst, columnStyles: cs };
          if (stk) {
            var fsz0 = fst.fontSize, fpd = fst.cellPadding;
            fto.didParseCell = function (d) {
              var L = d.section === 'body' && d.cell.raw && d.cell.raw._nrLab;
              if (L) { d.cell.styles.cellPadding = { top: fpd + pdfLabTop(L.lb, fsz0), right: fpd, bottom: fpd, left: fpd }; }
            };
            fto.didDrawCell = function (d) {
              var L = d.section === 'body' && d.cell.raw && d.cell.raw._nrLab;
              if (L) { pdfLabel(doc, d.cell, L, fsz0, fpd); }
            };
          }
          if (hasLk) {
            var fdd = fto.didDrawCell;
            fto.didDrawCell = function (d) {
              if (d.section === 'body' && d.cell.raw && d.cell.raw._nrHref) { pdfCellLink(doc, d.cell, d.cell.raw._nrHref); }
              if (fdd) { fdd(d); }
            };
          }
          doc.autoTable(fto);
          gap(2);
          return;
        }
        if (t === 'tarjetas') {
          var kd = cardsOf(sec, ctx, th);
          if (!kd.items.length) { return; }
          var kw = (W - XL - XR - kd.cardGap * (kd.n - 1)) / kd.n, kl = kd.labelSize * 0.3528, kv = kd.size * 0.3528;
          var kf = hexRgb(kd.fill), ka = kd.accent ? hexRgb(kd.accent) : null, kpad = ka ? 4 : 3, ktw = kw - kpad - 2;
          y = Math.max(y, last());
          for (var ki = 0; ki < kd.items.length; ki += kd.n) {
            var krow = kd.items.slice(ki, ki + kd.n);
            /* El valor se parte en líneas (como en Word); la fila toma el alto de la tarjeta más alta */
            doc.setFont('helvetica', 'bold'); doc.setFontSize(kd.size);
            var klines = krow.map(function (it) { return doc.splitTextToSize(String(it.value), ktw); });
            var kmax = Math.max.apply(null, klines.map(function (l) { return Math.max(1, l.length); }));
            var kbody = kl * 1.2 + 1.5 + kv * 1.2 * kmax, kh = Math.max(sec.height || 0, 3 + kbody + 3);
            if (y + kh > H - M - 10) { doc.addPage(); y = TOP; }
            krow.forEach(function (it, j) {
              var kx = XL + j * (kw + kd.cardGap), lc2 = hexRgb(kd.labelColor), vc2 = hexRgb(it.color || kd.valueColor);
              doc.setFillColor(kf[0], kf[1], kf[2]); doc.rect(kx, y, kw, kh, 'F');
              if (ka) { doc.setFillColor(ka[0], ka[1], ka[2]); doc.rect(kx, y, 1.2, kh, 'F'); }
              var by = y + (kh - kbody) / 2 + kl;
              doc.setFont('helvetica', 'normal'); doc.setFontSize(kd.labelSize); doc.setTextColor(lc2[0], lc2[1], lc2[2]);
              doc.text(doc.splitTextToSize(String(it.label), ktw)[0] || '', kx + kpad, by);
              doc.setFont('helvetica', 'bold'); doc.setFontSize(kd.size); doc.setTextColor(vc2[0], vc2[1], vc2[2]);
              klines[j].forEach(function (ln, q) { doc.text(ln, kx + kpad, by + 1.5 + kv * 1.05 + q * kv * 1.2); });
            });
            y += kh + (ki + kd.n < kd.items.length ? kd.cardGap : 0);
          }
          doc.setFont('helvetica', 'normal'); doc.setTextColor(0, 0, 0);
          y += sec.gap !== undefined ? sec.gap : 3; doc.lastAutoTable = { finalY: y };
          return;
        }
        if (t === 'formulario') {
          if (!doc.__nrForm) { doc.__nrForm = formNames(); }
          var ffs = formFields(sec, ctx, suffix), nf = sec.columns || 2, fbody = [], fpos = {}, fcs = {}, fsz = sec.size || 8.5;
          slotRows(ffs, nf).forEach(function (row) {
            var fcur = [];
            row.forEach(function (sl) {
              var f = sl.f;
              if (sl.empty) { fcur.push({ content: '', colSpan: sl.span * 2 }); return; }
              doc.__nrForm(f.name);
              if (f.lab.pos !== 'left') {    /* 1.16: etiqueta arriba o sin etiqueta: el campo ocupa la casilla completa */
                fpos[fbody.length + ':' + (sl.col * 2)] = f;
                var fc0 = { content: '', colSpan: sl.span * 2, styles: { fontStyle: 'normal' } };
                if (f.lab.pos === 'top') { fc0._nrLab = { text: labelText(f.label, f.lab), lb: f.lab, align: f.lab.align || 'left' }; }
                fcur.push(fc0);
                return;
              }
              fpos[fbody.length + ':' + (sl.col * 2 + 1)] = f;
              fcur.push(f.lab.styled ? { content: labelText(f.label, f.lab), styles: pdfLabStyle(f.lab) } : f.label,
                        sl.span > 1 ? { content: '', colSpan: sl.span * 2 - 1 } : '');
            });
            for (var pu = slotUsed(row) * 2; pu < nf * 2; pu++) { fcur.push(''); }
            fbody.push(fcur);
          });
          if (!fbody.length) { return; }
          var fvw2 = hasSlots(sec.fields) || anyStacked(sec) ? Math.max(10, (W - XL - XR - (sec.labelWidth || 32) * nf) / nf) : 0;
          for (var fi = 0; fi < nf * 2; fi += 2) { fcs[fi] = { fontStyle: 'bold', cellWidth: sec.labelWidth || 32 }; if (fvw2) { fcs[fi + 1] = { cellWidth: fvw2 }; } }
          var lineH = 0.3528 * fsz * 1.3;
          doc.autoTable({ startY: y, body: fbody, theme: 'plain', margin: mg(), rowPageBreak: 'avoid',
            styles: { fontSize: fsz, cellPadding: 1.2, valign: 'middle' }, columnStyles: fcs,
            didParseCell: function (d) {
              var f = d.section === 'body' && fpos[d.row.index + ':' + d.column.index];
              if (f) {
                var L = d.cell.raw && d.cell.raw._nrLab, lt = L ? pdfLabTop(L.lb, fsz) : 0;
                if (L) { d.cell.styles.cellPadding = { top: 1.2 + lt, right: 1.2, bottom: 1.2, left: 1.2 }; }
                d.cell.styles.minCellHeight = f.lines * lineH + 3 + lt;
              }
            },
            didDrawCell: function (d) {
              var f = d.section === 'body' && fpos[d.row.index + ':' + d.column.index];
              if (!f) { return; }
              var L = d.cell.raw && d.cell.raw._nrLab;
              if (!L) { pdfField(doc, f, d.cell, fsz); return; }
              var lt = pdfLabTop(L.lb, fsz) + 1.2;
              pdfLabel(doc, d.cell, L, fsz, 1.2);
              pdfField(doc, f, { x: d.cell.x, y: d.cell.y + lt - 0.6, width: d.cell.width, height: d.cell.height - lt + 0.6 }, fsz);
            } });
          gap(2);
          return;
        }
        if (t === 'alerta') {
          rowsOf(sec, ctx).filter(function (r) { return cond(sec.when, ctx, r); }).slice(0, sec.each ? 999 : 1).forEach(function (r) {
            doc.autoTable({ startY: y, theme: 'plain', margin: mg(), body: [[tpl(sec.text, ctx, r)]],
                            styles: { fontSize: sec.size || 8, fontStyle: 'bold', cellPadding: 1.4,
                                      fillColor: hexRgb(colorOf(sec.color, ctx, r) || '#E6ECF2') } });
            gap(1);
          });
          return;
        }
        if (t === 'tabla') {
          var rows = rowsOf(sec, ctx);
          if (!rows.length && sec.hideEmpty !== false && !sec.emptyText) { return; }
          var bparts = breakParts(sec, rows);
          if (bparts) {
            bparts.forEach(function (s2, bi) {
              if (bi) { doc.addPage(); y = TOP; doc.lastAutoTable = { finalY: TOP }; }
              drawSec(s2);
            });
            return;
          }
          var cols = columnsOf(sec, ctx, rows), head = [], colSt = {};
          if (sec.title) { head.push([{ content: tpl(sec.title, ctx), colSpan: cols.length, styles: { halign: 'left', fontSize: sz + 1 } }]); }
          if (sec.groups) {
            var g1 = [], g2 = [], vm = { halign: 'center', valign: 'middle' };
            groupsOf(sec, cols).forEach(function (g) {
              for (var gi = g.from; gi < g.from + g.cols; gi++) {
                if (g.gap) { g1.push({ content: cols[gi].label, rowSpan: 2, styles: { halign: headAlignOf(cols[gi], sec), valign: 'middle' } }); }
                else { g2.push({ content: cols[gi].label, styles: { halign: headAlignOf(cols[gi], sec) } }); }
              }
              if (!g.gap) { g1.push({ content: g.label, colSpan: g.cols, styles: vm }); }
            });
            head.push(g1, g2);
          } else {
            head.push(cols.map(function (c) { return { content: c.label, styles: { halign: headAlignOf(c, sec) } }; }));
          }
          cols.forEach(function (c, i) {
            colSt[i] = { halign: c.align };
            if (c.color) { colSt[i].textColor = hexRgb(c.color); }
            if (c.bold) { colSt[i].fontStyle = 'bold'; }
            if (c.width) { colSt[i].cellWidth = c.width; }
          });
          var items = tableItems(sec, rows), sset = subCols(sec), GR = hexRgb(th.group), bodyIt = [], bodyIm = [], bodyLk = [], imW = {};
          var body = rows.length ? [] : [[{ content: tpl(sec.emptyText, ctx), colSpan: cols.length, styles: { halign: 'left', fontStyle: 'italic' } }]];
          if (rows.length) {
            items.forEach(function (it) {   /* bodyIt: ítem de cada fila del cuerpo (un subtotal puede ocupar 2 filas) */
              if (it.k === 'head') { body.push([{ content: breakText(sec, it, ctx), colSpan: cols.length, styles: { halign: 'left', fontStyle: 'bold', fillColor: it.lvl ? hexRgb(groupFill(th, it.lvl)) : GR } }]); bodyIt.push(it); bodyIm.push(null); bodyLk.push(null); return; }
              if (it.k === 'sub') { pdfAgg(aggRow(cols, sset, it.rows, breakText(sec, it, ctx)), cols.length).forEach(function (rw) { body.push(rw); bodyIt.push(it); bodyIm.push(null); bodyLk.push(null); }); return; }
              var rim = null, rlk = null;
              cols.forEach(function (c, ci) { var u = hrefOf(c, ctx, it.r); if (u) { (rlk = rlk || {})[ci] = u; } });
              body.push(cols.map(function (c, ci) {
                if (!c.cell) { return cellText(c, it.r, ctx); }
                var cim = cellImg(c, it.r, ctx, th);
                if (cim) { (rim = rim || {})[ci] = cim; imW[ci] = Math.max(imW[ci] || 0, cim.w); }
                return '';
              }));
              bodyIt.push(it); bodyIm.push(rim); bodyLk.push(rlk);
            });
            Object.keys(imW).forEach(function (ci) { colSt[ci].cellWidth = Math.max(cols[ci].width || 0, imW[ci] + 3); });
          }
          var foot = null, tlist = aggList(sec.totals);
          if (tlist.length && rows.length) {
            var frows = sec._allRows || rows;
            foot = pdfAgg(aggRow(cols, tlist, frows, totText(sec, ctx, frows)), cols.length);
          }
          /* Van / vienen: filas de datos dibujadas por página; el renglón se agrega después de la tabla */
          var cy = rows.length ? carryOf(sec) : null, cyH = (sec.size || sz) * 0.3528 + 2.4, cyDone = {}, cyRows = [], cyPg = [];
          var cyM = mg();
          if (cy) {
            cyM.top = (cyM.top !== undefined ? cyM.top : 40 / doc.internal.scaleFactor) + cyH;
            cyM.bottom = 40 / doc.internal.scaleFactor + cyH;
          }
          var tst = { fontSize: sec.size || sz, cellPadding: sec.grid ? 1.2 : 0.8 }, tva = tableVAlign(sec, cols);
          if (tva) { tst.valign = tva; }
          cols.forEach(function (c, i) { if (c.valign) { colSt[i].valign = c.valign; } });
          if (sec.grid) { tst.lineWidth = 0.15; tst.lineColor = hexRgb(sec.borderColor || GRID_LINE); }
          doc.autoTable({
            startY: y, margin: cyM, head: head, body: body, foot: foot || undefined, rowPageBreak: cy ? 'avoid' : undefined,
            didDrawPage: cy ? function (h) { cyPg.push({ page: h.pageNumber, y: h.cursor.y, n: cyRows.length }); } : undefined,
            showHead: sec.repeatHeader === false ? 'firstPage' : 'everyPage', showFoot: 'lastPage',
            styles: tst,
            headStyles: { fillColor: P, textColor: HT, halign: 'center', fontSize: sec.size || sz },
            footStyles: { fillColor: TT, textColor: sec.totalsColor ? hexRgb(sec.totalsColor) : 0, fontStyle: 'bold', halign: 'right' },
            alternateRowStyles: sec.breakBy ? {} : { fillColor: Z },
            columnStyles: colSt,
            didParseCell: function (h) {
              if (h.section !== 'body' || !rows.length) { return; }
              var it = bodyIt[h.row.index];
              if (!it || it.k === 'head') { return; }
              if (it.k === 'sub') { h.cell.styles.fillColor = TT; h.cell.styles.fontStyle = 'bold'; return; }
              var r = it.r, c = cols[h.column.index];
              if (sec.breakBy) { h.cell.styles.fillColor = it.i % 2 === 1 && sec.zebra !== false ? Z : [255, 255, 255]; }
              if (bodyLk[h.row.index] && bodyLk[h.row.index][h.column.index] && !c.color) { h.cell.styles.textColor = hexRgb(th.link); }
              var rs = styleOf(sec.rowStyle, ctx, r);
              if (rs) {
                if (rs.fill) { h.cell.styles.fillColor = hexRgb(rs.fill); }
                if (rs.color) { h.cell.styles.textColor = hexRgb(rs.color); }
                if (rs.bold) { h.cell.styles.fontStyle = 'bold'; }
              }
              var st = c && styleOf(c.cellStyle, ctx, r);
              if (st) {
                if (st.fill) { h.cell.styles.fillColor = hexRgb(st.fill); }
                if (st.color) { h.cell.styles.textColor = hexRgb(st.color); }
                if (st.bold) { h.cell.styles.fontStyle = 'bold'; }
              }
              var cim = bodyIm[h.row.index] && bodyIm[h.row.index][h.column.index];
              if (cim) { h.cell.styles.minCellHeight = Math.max(h.cell.styles.minCellHeight || 0, cim.h + 2); }
              if (hooks && hooks.pdfCell) { hooks.pdfCell(h, r, c, sec, ctx); }
            },
            didDrawCell: function (h) {
              if (h.section !== 'body') { return; }
              if (cy && !cyDone[h.row.index]) {
                cyDone[h.row.index] = 1;
                if (bodyIt[h.row.index] && bodyIt[h.row.index].k === 'row') { cyRows.push(bodyIt[h.row.index].r); }
              }
              var cim = bodyIm[h.row.index] && bodyIm[h.row.index][h.column.index];
              pdfCellLink(doc, h.cell, bodyLk[h.row.index] && bodyLk[h.row.index][h.column.index], !cols[h.column.index].cell);
              if (!cim) { return; }
              var al = cols[h.column.index].align, x = al === 'left' ? h.cell.x + 1 : (al === 'right' ? h.cell.x + h.cell.width - cim.w - 1 : h.cell.x + (h.cell.width - cim.w) / 2);
              var cva = cols[h.column.index].valign || tva;
              var iy = cva === 'top' ? h.cell.y + 1 : (cva === 'bottom' ? h.cell.y + h.cell.height - cim.h - 1 : h.cell.y + (h.cell.height - cim.h) / 2);
              doc.addImage(cim.im.data, cim.im.ext === 'jpg' ? 'JPEG' : 'PNG', x, iy, cim.w, cim.h, undefined, 'FAST');
            }
          });
          if (cy && cyPg.length > 1) {
            var cyT = doc.lastAutoTable, cyEnd = doc.internal.getCurrentPageInfo().pageNumber, cyX = cyT.settings.margin.left;
            var cyW = cyT.columns.map(function (c) { return c.width; }), cyTW = cyW.reduce(function (a, b) { return a + b; }, 0);
            var cyFs = sec.size || sz, cyTC = sec.totalsColor ? hexRgb(sec.totalsColor) : [0, 0, 0];
            var cyDraw = function (pg, yy, text, rws) {
              doc.setPage(pg);
              doc.setFillColor(TT[0], TT[1], TT[2]); doc.rect(cyX, yy, cyTW, cyH, 'F');
              doc.setFont('helvetica', 'bold'); doc.setFontSize(cyFs); doc.setTextColor(cyTC[0], cyTC[1], cyTC[2]);
              var by = yy + cyH / 2 + cyFs * 0.3528 * 0.35, cx = cyX;
              doc.text(tpl(text, ctx, { COUNT: rws.length }), cyX + 1, by);
              cols.forEach(function (c, ci) {
                if (c.col && aggFind(cy.cols, c.col)) { doc.text(fmt(aggValue(rws, c.col, 'sum'), c.fmt || 'money'), cx + cyW[ci] - 1, by, { align: 'right' }); }
                cx += cyW[ci];
              });
            };
            for (var cpi = 0; cpi < cyPg.length - 1; cpi++) {
              var cpr = cyRows.slice(0, cyPg[cpi].n);
              cyDraw(cyPg[cpi].page, cyPg[cpi].y, cy.label, cpr);
              cyDraw(cyPg[cpi + 1].page, cyM.top - cyH, cy.labelFrom, cpr);
            }
            doc.setPage(cyEnd); doc.setFont('helvetica', 'normal'); doc.setTextColor(0, 0, 0);
          }
          gap(sec.gap || 3);
        }
      });
      rg.to = doc.internal.getNumberOfPages();
    });

    ranges.forEach(function (g) {
      var wm = watermarkOf(layout, g.ctx);
      if (!wm) { return; }
      doc.setFont('helvetica', 'bold'); doc.setFontSize(100);
      var size = wmSize(wm, doc.getTextWidth(wm.text), W, H), a = wm.angle * Math.PI / 180, wc = hexRgb(wm.color);
      doc.setFontSize(size);
      var tw = doc.getTextWidth(wm.text), ch = size * 0.3528 * 0.7;
      var x0 = W / 2 - tw / 2 * Math.cos(a) + ch / 2 * Math.sin(a), y0 = H / 2 + tw / 2 * Math.sin(a) + ch / 2 * Math.cos(a);
      for (var pg = g.from; pg <= g.to; pg++) {
        doc.setPage(pg);
        doc.saveGraphicsState();
        doc.setGState(new doc.GState({ opacity: wm.opacity }));
        doc.setTextColor(wc[0], wc[1], wc[2]);
        doc.text(wm.text, x0, y0, { angle: wm.angle });
        doc.restoreGraphicsState();
      }
      doc.setTextColor(0, 0, 0);
    });

    var ft = layout.footer, n = doc.internal.getNumberOfPages(), c0 = ctxs[0] || { S: {}, T: {} };
    /* {DOCPAGE} / {DOCPAGES}: página y total del documento (en un archivo unido, cada documento cuenta desde 1) */
    var docPg = function (s, p) {
      var g = ranges.filter(function (x) { return p >= x.from && p <= x.to; })[0] || { from: 1, to: n };
      return String(s).replace(/\{DOCPAGES\}/g, g.to - g.from + 1).replace(/\{DOCPAGE\}/g, p - g.from + 1);
    };
    if (PH) {
      var pps = phParts(PH), pLine = PH.line !== false;
      ranges.forEach(function (g) {
        var pim = phImage(PH, g.ctx);
        for (var pg = g.from; pg <= g.to; pg++) {
          if (PH.firstPage === false && pg === g.from) { continue; }
          doc.setPage(pg);
          if (PH.fill) { var pf = hexRgb(PH.fill); doc.setFillColor(pf[0], pf[1], pf[2]); doc.rect(0, PHy, W, PHh, 'F'); }
          var px = M, prx = W - M, pA = pim ? phAlign(PH) : '';
          if (pim) {
            doc.addImage(pim.im.data, pim.im.ext === 'jpg' ? 'JPEG' : 'PNG', pA === 'right' ? W - M - pim.w : (pA === 'center' ? (W - pim.w) / 2 : M), PHy + (PHh - pim.h) / 2, pim.w, pim.h);
            if (pA === 'right') { prx = W - M - pim.w - 3; } else if (pA === 'left') { px = M + pim.w + 3; }
          }
          ['left', 'center', 'right'].forEach(function (k) {
            var pt = pps[k];
            if (!pt || (k === 'center' && pA === 'center')) { return; }   /* imagen al centro: ocupa el lugar del texto central */
            var txt = docPg(tpl(pt.text, g.ctx).replace(/\{PAGES\}/g, n).replace(/\{PAGE\}/g, pg), pg).split('\n');
            var lh = pt.size * 0.3528 * 1.2, by = PHy + (PHh - lh * txt.length) / 2 + pt.size * 0.3528 * 0.9, pc = hexRgb(pt.color);
            doc.setFont('helvetica', pt.bold ? 'bold' : 'normal'); doc.setFontSize(pt.size); doc.setTextColor(pc[0], pc[1], pc[2]);
            txt.forEach(function (ln, li) {
              doc.text(ln, k === 'left' ? px : (k === 'center' ? W / 2 : prx), by + li * lh, { align: k });
            });
          });
          if (pLine) {
            var pl = hexRgb(PH.lineColor || th.primary);
            doc.setDrawColor(pl[0], pl[1], pl[2]); doc.setLineWidth(PH.lineWidth || 0.3);
            doc.line(M, PHy + PHh, W - M, PHy + PHh);
          }
        }
      });
      doc.setFont('helvetica', 'normal'); doc.setTextColor(0, 0, 0); doc.setDrawColor(0, 0, 0);
    }
    if (ft) {
      for (var p = 1; p <= n; p++) {
        doc.setPage(p);
        doc.setFont('helvetica', 'normal'); doc.setFontSize(ft.size || 7);
        var mu = hexRgb(th.muted); doc.setTextColor(mu[0], mu[1], mu[2]);
        var rep = function (s) { return docPg(tpl(s, c0).replace('{PAGE}', p).replace('{PAGES}', n), p); };
        if (ft.left) { var fl = doc.splitTextToSize(rep(ft.left), W * 0.78); doc.text(fl, M, H - 4 - (fl.length - 1) * (ft.size || 7) * 0.4); }
        if (ft.right) { doc.text(rep(ft.right), W - M, H - 5, { align: 'right' }); }
      }
      doc.setTextColor(0, 0, 0);
    }
    if (layout.title) { doc.setProperties({ title: tpl(layout.title, c0) }); }
    pdfFormFix(doc);
    var apx = pdfAppends(layout, ranges);
    if (apx.length) {
      if (!window.PDFLib || !window.PDFLib.PDFDocument) { return Promise.reject(new Error(NRT('libLoad', 'pdf-lib'))); }
      return appendPdfs(doc.output('arraybuffer'), apx);
    }
    return Promise.resolve(doc.output('arraybuffer'));
  }

  /* ================================================================== EXCEL (ExcelJS) */
  function fieldTitle(f) { return String(f.label || f.name).replace(/\s+/g, ' ').substr(0, 32); }
  /* Celda editable: desbloqueada (salvo readOnly), con recuadro, nombre definido y validación según el tipo */
  function xlsxField(c, f, listRef) {
    var ln = { style: 'thin', color: { argb: argb(FORM_LINE) } };
    c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: argb(FORM_FILL) } };
    c.border = { top: ln, left: ln, bottom: ln, right: ln };
    c.protection = { locked: !!f.readOnly };
    c.alignment = { vertical: f.lines > 1 ? 'top' : 'middle', horizontal: f.input === 'checkbox' ? 'center' : 'left', wrapText: f.input === 'multiline' };
    if (f.input === 'checkbox') {
      c.value = f.checked ? BOX_ON : BOX_OFF;
      c.dataValidation = { type: 'list', allowBlank: false, formulae: ['"' + BOX_OFF + ',' + BOX_ON + '"'], showErrorMessage: true,
                           errorTitle: fieldTitle(f), error: 'Elija ' + BOX_OFF + ' o ' + BOX_ON + '.' };
    } else {
      c.value = f.value === '' ? null : f.value;
      c.numFmt = '@';
      if (f.input === 'list') {
        c.dataValidation = { type: 'list', allowBlank: true, formulae: [listRef(f.options)], showErrorMessage: true,
                             errorTitle: fieldTitle(f), error: NRT('pickList') };
      } else if (f.maxLength) {
        c.dataValidation = { type: 'textLength', operator: 'lessThanOrEqual', allowBlank: true, formulae: [f.maxLength], showErrorMessage: true,
                             errorTitle: fieldTitle(f), error: NRT('maxLen', f.maxLength) };
      }
    }
    c.name = f.name;
  }
  /* ExcelJS escribe los nombres definidos sin comillas en el nombre de hoja: se agregan para hojas con espacios */
  function xlsxQuoteNames(wb) {
    var dn = wb.definedNames, d = dn && Object.getOwnPropertyDescriptor(Object.getPrototypeOf(dn), 'model');
    if (!d || !d.get || dn.__nr) { return; }
    Object.defineProperty(dn, 'model', { configurable: true,
      get: function () {
        return d.get.call(this).map(function (m) {
          return { name: m.name, ranges: m.ranges.map(function (rg) { var x = /^([^'!]+)!(.+)$/.exec(rg); return x ? "'" + x[1] + "'!" + x[2] : rg; }) };
        });
      },
      set: function (v) { d.set.call(this, v); } });
    dn.__nr = true;
  }
  function renderXlsx(layout, ctxs, merge, opt) {
    var wb = new window.ExcelJS.Workbook(), th = themeOf(layout), used = {};
    var prot = formProtect(layout, opt), formReg = formNames(), protects = [], lists = { ws: null, n: 0, ref: {} };
    wb.creator = 'novaReport';
    var defs = (layout.xlsx && layout.xlsx.sheets) || [{ name: layout.xlsx && layout.xlsx.sheetName || NRT('sheet') }];
    var secs = sectionsFor(layout, 'xlsx'), page = layout.page || {};
    var fillP = { type: 'pattern', pattern: 'solid', fgColor: { argb: argb(th.primary) } };

    function uniq(name) {
      var base = safeName(name).replace(/[\[\]]/g, '').substr(0, 31) || NRT('sheetN'), n = base, i = 2;
      while (used[n.toLowerCase()]) { n = base.substr(0, 31 - String(i).length - 1) + '_' + i; i++; }
      used[n.toLowerCase()] = true;
      return n;
    }
    function fill(h) { return { type: 'pattern', pattern: 'solid', fgColor: { argb: argb(h) } }; }
    function xlsBorder(color) { var b = { style: 'thin', color: { argb: argb(color || GRID_LINE) } }; return { top: b, left: b, bottom: b, right: b }; }
    /* Origen de una validación de lista: en línea si cabe (255 caracteres, sin comas ni comillas); si no, en una hoja oculta */
    function listRef(opts) {
      var k = opts.join(',');
      if (k.length <= 250 && !/[,"]/.test(opts.join(''))) { return '"' + k + '"'; }
      if (lists.ref[k]) { return lists.ref[k]; }
      if (!lists.ws) { lists.ws = wb.addWorksheet(uniq('nr_listas'), { state: 'hidden' }); }
      var c = ++lists.n;
      opts.forEach(function (o, i) { lists.ws.getCell(i + 1, c).value = o; });
      var L = lists.ws.getColumn(c).letter;
      lists.ref[k] = "'" + lists.ws.name + "'!$" + L + '$1:$' + L + '$' + opts.length;
      return lists.ref[k];
    }

    ctxs.forEach(function (ctx, di) {
      var suffix = ctxs.length > 1 ? '_' + (di + 1) : '';
      defs.forEach(function (sd) {
        var sname = tpl(sd.name, ctx);
        if (merge && ctxs.length > 1) { sname = tpl(sd.mergeName || (defs.length > 1 ? '{DOC.DOC_KEY} ' + sd.name : '{DOC.DOC_KEY}'), ctx); }
        var ws = wb.addWorksheet(uniq(sname), {
          pageSetup: { orientation: page.orientation || 'portrait', paperSize: XL_PAPER[String(page.size || 'letter').toLowerCase()] || 1,
                       fitToPage: true, fitToWidth: 1, fitToHeight: 0 } });
        var list = sd.sections ? sd.sections.map(function (id) {
          return typeof id === 'number' ? secs[id] : secs.filter(function (s) { return s.id === id; })[0];
        }).filter(Boolean) : secs;
        list = pivots(splitForms(list.filter(function (s) { return shown(s, ctx); })).filter(function (s) { return (!s.formats || s.formats.indexOf('xlsx') >= 0) && shown(s, ctx); }), ctx);
        var maxC = 4, r = 1, widths = {}, tables = 0, freezeAt = null, filterRef = null, hasFields = false;
        /* Columnas de hoja que necesita cada casilla de una sección columnas */
        var need = function (secs) {
          return secs.reduce(function (m, x) {
            if (x.type === 'columnas') { return Math.max(m, cellsOf(x, 'xlsx', ctx, 100).reduce(function (a, c) { return a + need(c.secs) + 1; }, -1)); }
            if (x.type === 'grupo') { return Math.max(m, need(groupSecs(x, 'xlsx', ctx))); }
            return Math.max(m, x.type === 'tabla' ? columnsOf(x, ctx, rowsOf(x, ctx)).length : (x.type === 'ficha' ? (x.columns || 3) * 2 : x.type === 'formulario' ? (x.columns || 2) * 2 : x.type === 'tarjetas' ? cardsOf(x, ctx, th).n : (x.type === 'texto' || x.type === 'alerta' ? 4 : 2)));
          }, 2);
        };
        list.forEach(function (s) {
          if (s.type === 'columnas') { maxC = Math.max(maxC, cellsOf(s, 'xlsx', ctx, 100).reduce(function (m, c) { return m + need(c.secs) + 1; }, -1)); }
          if (s.type === 'tabla') { tables++; maxC = Math.max(maxC, columnsOf(s, ctx, rowsOf(s, ctx)).length); }
          if (s.type === 'ficha') { maxC = Math.max(maxC, (s.columns || 3) * 2); }
          if (s.type === 'formulario') { maxC = Math.max(maxC, (s.columns || 2) * 2); }
          if (s.type === 'tarjetas') { maxC = Math.max(maxC, cardsOf(s, ctx, th).n); }
          if (s.type === 'grupo') { maxC = Math.max(maxC, need(groupSecs(s, 'xlsx', ctx))); }
        });
        function setW(c, txt) { var l = String(txt === null || txt === undefined ? '' : txt).length; c += C0; widths[c] = Math.min(60, Math.max(widths[c] || 8, l + 2)); }
        /* Casillas de columnas: C0 desplaza la columna de inicio; maxC es el ancho del bloque */
        var C0 = 0, inCols = false;
        function cellAt(rr, cc) { return ws.getCell(rr, cc + C0); }
        function merge(r1, c1, r2, c2) { ws.mergeCells(r1, c1 + C0, r2, c2 + C0); }
        function rowH(rr, h) { var R = ws.getRow(rr); R.height = Math.max(R.height || 0, h); }
        /* Imagen en la fila actual; avanza las filas que ocupa (20 px por fila) */
        function putImg(im, wmm, hmm, keepNext, url) {
          var id = wb.addImage({ base64: im.data, extension: im.ext === 'jpg' ? 'jpeg' : 'png' });
          ws.addImage(id, { tl: { col: C0, row: r - 1 }, ext: { width: wmm * 3.78, height: hmm * 3.78 }, hyperlinks: url ? { hyperlink: url, tooltip: url } : undefined });
          r += Math.ceil(hmm * 3.78 / 20) + (keepNext ? 0 : 1);
        }
        function band(text, f, font, height) {
          merge(r, 1, r, maxC);
          var cell = cellAt(r, 1);
          cell.value = text; cell.fill = f; cell.font = font; cell.alignment = { vertical: 'middle', wrapText: true };
          if (height) { rowH(r, inCols ? Math.max(height, Math.ceil(String(text || '').length / Math.max(16, maxC * 9)) * 15) : height); }
          r++;
        }
        list.forEach(function drawSec(sec) {
          var t = sec.type;
          if (t === 'columnas') {
            var r0 = r, rEnd = r, c0s = C0, mx = maxC, off = 0, ic0 = inCols;
            inCols = true;
            cellsOf(sec, 'xlsx', ctx, 100).forEach(function (c) {
              var k = need(c.secs);
              C0 = c0s + off; maxC = k; r = r0;
              c.secs.forEach(drawSec);
              rEnd = Math.max(rEnd, r); off += k + 1;
            });
            C0 = c0s; maxC = mx; inCols = ic0; r = rEnd;
            return;
          }
          if (t === 'grupo') {
            /* 1.19: título en banda, secciones, borde exterior y fondo en las celdas vacías */
            var xc0 = ctx, xs0 = suffix;
            groupCtxs(sec, ctx).forEach(function (g) {
              ctx = g.ctx; suffix = xs0 + g.suf;
              var inner = groupSecs(sec, 'xlsx', ctx), rTop = r;
              if (!inner.length && !sec.title) { return; }
              if (sec.title) { band(tpl(sec.title, ctx), fill(sec.titleFill || th.primary), { bold: true, color: { argb: argb(sec.titleColor || th.headText) } }, 20); }
              inner.forEach(drawSec);
              var rBot = Math.max(rTop, r - 1);
              if (sec.fill) {
                for (var fr1 = rTop; fr1 <= rBot; fr1++) { for (var fc1 = 1; fc1 <= maxC; fc1++) { var fx1 = cellAt(fr1, fc1); if (!fx1.fill || fx1.fill.type !== 'pattern') { fx1.fill = fill(sec.fill); } } }
              }
              if (sec.border) {
                var bs = { style: 'thin', color: { argb: argb(sec.borderColor || GRID_LINE) } };
                for (var br1 = rTop; br1 <= rBot; br1++) {
                  for (var bc1 = 1; bc1 <= maxC; bc1++) {
                    if (br1 !== rTop && br1 !== rBot && bc1 !== 1 && bc1 !== maxC) { continue; }
                    var bx = cellAt(br1, bc1), bo = copyOf(bx.border || {});
                    if (br1 === rTop) { bo.top = bs; }
                    if (br1 === rBot) { bo.bottom = bs; }
                    if (bc1 === 1) { bo.left = bs; }
                    if (bc1 === maxC) { bo.right = bs; }
                    bx.border = bo;
                  }
                }
              }
              r = rBot + 1 + (sec.gap === 0 ? 0 : 1);
            });
            ctx = xc0; suffix = xs0;
            return;
          }
          if (t === 'header') {
            var hx = headerOf(sec, th), hxf = sec.fill ? fill(hx.fill) : fillP, hxc = { argb: argb(hx.color) };
            var hxt = { bold: true, size: hx.size, color: hxc }, hxs = { size: sec.subtitle ? hx.subSize : hx.rightSize, color: hxc };
            if (sec.font) { hxt.name = hxs.name = hx.font[1]; }
            band(tpl(sec.title, ctx), hxf, hxt, Math.max(26, Math.round(hx.size * 1.8)));
            if (sec.right || sec.subtitle) {
              band([tpl(sec.subtitle, ctx), tpl(sec.right, ctx)].filter(Boolean).join('   |   '), hxf, hxs, Math.max(16, Math.round(hxs.size * 1.8)));
            }
            r++;
          } else if (t === 'texto') {
            paragraphsOf(sec, ctx).forEach(function (para) {
              merge(r, 1, r, maxC);
              var cx = cellAt(r, 1);
              var xr = richRuns(para, { font: sec.font || (layout.page && layout.page.font), color: sec.color, link: th.link });
              cx.value = { richText: xr.map(function (x) {
                return { text: x.t, font: { bold: !!(x.b || sec.bold), italic: !!(x.i || sec.italic), underline: x.u || undefined, strike: x.s || undefined,
                                            name: FONTS[x.f][1], color: x.c ? { argb: argb(x.c) } : undefined, size: sec.size || 10 } }; }) };
              /* Excel admite un vínculo por celda: el párrafo toma el primero */
              var xh = xr.filter(function (x) { return x.h; })[0];
              if (xh) { cx.value = { text: cx.value, hyperlink: xh.h }; }
              cx.alignment = { wrapText: true, vertical: 'top', horizontal: sec.align === 'justify' ? 'justify' : (sec.align || 'left') };
              rowH(r, Math.max(15, Math.ceil(para.length / (inCols ? Math.max(16, maxC * 9) : 140)) * 15));
              r++;
            });
          } else if (t === 'espacio') {
            r++;
          } else if (t === 'imagen') {
            var imx = imgOf(sec, ctx);
            if (imx) { var szx = imgSize(sec, imx); putImg(imx, szx.w, szx.h, false, hrefOf(sec, ctx, sec.source ? rowsOf(sec, ctx)[0] : null)); }
          } else if (t === 'grafico') {
            var gx = chartImg(sec, ctx, th);
            if (gx) { putImg(gx, gx.wmm, gx.hmm); }
          } else if (t === 'codigo') {
            var cdx = codeOf(sec, ctx);
            if (cdx) {
              var cpx = codePng(cdx);
              putImg(cpx, cpx.wmm, cpx.hmm, cdx.label);
              if (cdx.label) { var ctc = cellAt(r, 1); ctc.value = cdx.text; ctc.font = { name: 'Courier New', size: cdx.textSize }; r += 2; }
            }
          } else if (t === 'salto') {
            r++;
          } else if (t === 'ficha') {
            var fr = rowsOf(sec, ctx)[0] || {}, n = sec.columns || 3, c = 1;
            slotRows((sec.fields || []).filter(function (f) { return !f.when || cond(f.when, ctx, fr); }), n).forEach(function (row, ri) {
              if (ri > 0) { r++; }
              /* 1.16: si algún campo de la fila lleva la etiqueta arriba, la fila ocupa dos filas reales */
              var two = row.some(function (sl) { return !sl.empty && labelOf(sl.f, sec).pos === 'top'; });
              row.forEach(function (sl) {
              if (sl.empty) { return; }
              var f = sl.f; c = 1 + sl.col * 2;
              var lb = labelOf(f, sec), last = c + sl.span * 2 - 1, lc = null, vc, lt = tpl(f.label, ctx, fr);
              if (lb.pos === 'left') {
                lc = cellAt(r, c); vc = cellAt(r, c + 1);
                lc.value = labelText(lt, lb); lc.font = sec.labelColor ? { bold: true, color: { argb: argb(sec.labelColor) } } : { bold: true };
                if (sec.labelFill) { lc.fill = fill(sec.labelFill); }
                if (sec.valueColor) { vc.font = { color: { argb: argb(sec.valueColor) } }; }
                if (sec.grid) { lc.border = vc.border = xlsBorder(sec.borderColor); lc.alignment = { vertical: 'middle', wrapText: true }; }
                if (sl.span > 1 || two) {
                  merge(r, c + 1, two ? r + 1 : r, last);
                  if (sec.grid) { for (var mc = c + 2; mc <= last; mc++) { cellAt(r, mc).border = xlsBorder(sec.borderColor); } }
                }
                if (two) { merge(r, c, r + 1, c); lc.alignment = { vertical: 'middle', wrapText: true }; }
                if (lb.styled) { xlsLab(lc, lb, false); }
              } else {
                var vr = lb.pos === 'top' && two ? r + 1 : r, ve = lb.pos === 'none' && two ? r + 1 : vr;
                if (lb.pos === 'top') {
                  lc = cellAt(r, c); lc.value = labelText(lt, lb);
                  if (last > c) { merge(r, c, r, last); }
                  if (sec.grid) { lc.border = xlsBorder(sec.borderColor); }
                  var fsa = fieldStyle(f, ctx, fr);
                  xlsLab(lc, lb, true, fsa && fsa.align);
                }
                vc = cellAt(vr, c);
                if (last > c || ve > vr) { merge(vr, c, ve, last); }
                if (sec.valueColor) { vc.font = { color: { argb: argb(sec.valueColor) } }; }
                if (sec.grid) { vc.border = xlsBorder(sec.borderColor); }
              }
              var raw = (/^\{[^}|]+\}$/.test(f.value || '') && !f.map) ? lookup(ctx, f.value.slice(1, -1), fr) : null;
              if (isNum(raw) && !textFmt(f.fmt)) { vc.value = raw; if (f.fmt === 'money') { vc.numFmt = '#,##0.00'; } else if (isMask(f.fmt)) { vc.numFmt = maskXl(f.fmt); } vc.alignment = { horizontal: 'left' }; }
              else if (f.fmt === 'date' && parseDate(raw)) { vc.value = parseDate(raw); vc.numFmt = LOC.xl; vc.alignment = { horizontal: 'left' }; }
              else { vc.value = fieldText(f, ctx, fr); }
              var fhx = hrefOf(f, ctx, fr);
              if (fhx) { vc.value = { text: String(fieldText(f, ctx, fr)), hyperlink: fhx }; vc.font = { underline: true, color: { argb: argb(th.link) } }; }
              if (sec.grid) { vc.alignment = { horizontal: 'left', vertical: 'middle', wrapText: true }; }
              var fsy = fieldStyle(f, ctx, fr);
              if (fsy) {
                if (fsy.bold || fsy.color) {
                  var vf = {}; Object.keys(vc.font || {}).forEach(function (q) { vf[q] = vc.font[q]; });
                  if (fsy.bold) { vf.bold = true; }
                  if (fsy.color) { vf.color = { argb: argb(fsy.color) }; }
                  vc.font = vf;
                }
                if (fsy.align) { var va = {}; Object.keys(vc.alignment || {}).forEach(function (q) { va[q] = vc.alignment[q]; }); va.horizontal = fsy.align; vc.alignment = va; }
                if (fsy.fill) { vc.fill = fill(fsy.fill); }
              }
              if (lb.pos === 'left') { setW(c, lt); if (sl.span === 1) { setW(c + 1, fieldText(f, ctx, fr)); } }
              else if (sl.span === 1) { setW(c + 1, String(fieldText(f, ctx, fr)).substr(0, 40)); }
              });
              if (two) { r++; }
            });
            r += 2;
          } else if (t === 'tarjetas') {
            var kx = cardsOf(sec, ctx, th);
            for (var ki = 0; ki < kx.items.length; ki += kx.n) {
              var kl = 1;
              kx.items.slice(ki, ki + kx.n).forEach(function (it, j) {
                var lc = cellAt(r, j + 1), vc = cellAt(r + 1, j + 1);
                var bl = kx.accent ? { left: { style: 'thick', color: { argb: argb(kx.accent) } } } : {};
                lc.value = it.label; lc.font = { size: kx.labelSize + 1, color: { argb: argb(kx.labelColor) } };
                vc.value = it.value; vc.font = { bold: true, size: kx.size, color: { argb: argb(it.color || kx.valueColor) } };
                [lc, vc].forEach(function (c) { c.fill = fill(kx.fill); c.border = bl; c.alignment = { vertical: 'middle', indent: 1, wrapText: true }; });
                setW(j + 1, it.label); setW(j + 1, String(it.value).substr(0, 40) + '      ');
                kl = Math.max(kl, Math.ceil(String(it.value).length / 40));
              });
              rowH(r, 16); rowH(r + 1, Math.round(kx.size * 1.7) * kl);
              r += 3;
            }
          } else if (t === 'formulario') {
            var nfx = sec.columns || 2, fc = 1, ffx = formFields(sec, ctx, suffix);
            slotRows(ffx, nfx).forEach(function (row, ri) {
              if (ri > 0) { r++; }
              var two = row.some(function (sl) { return !sl.empty && sl.f.lab.pos === 'top'; });
              row.forEach(function (sl) {
                if (sl.empty) { return; }
                var f = sl.f, lb = f.lab; fc = 1 + sl.col * 2;
                formReg(f.name);
                var last = fc + sl.span * 2 - 1, wv = f.input === 'checkbox' ? '' : (f.value.length > 20 ? f.value : new Array(21).join('x'));
                if (lb.pos === 'left') {
                  var lc = cellAt(r, fc), vc = cellAt(r, fc + 1);
                  lc.value = labelText(f.label, lb); lc.font = { bold: true }; lc.alignment = { vertical: f.lines > 1 ? 'top' : 'middle' };
                  if (sl.span > 1 || two) { merge(r, fc + 1, two ? r + 1 : r, last); }
                  if (two) { merge(r, fc, r + 1, fc); }
                  if (lb.styled) { xlsLab(lc, lb, false); }
                  xlsxField(vc, f, listRef);
                  if (f.lines > 1) { rowH(two ? r + 1 : r, 15 * f.lines); }
                  setW(fc, f.label);
                  if (sl.span === 1) { setW(fc + 1, wv); }
                  return;
                }
                /* 1.16: etiqueta arriba (fila superior) o sin etiqueta: el campo ocupa la casilla completa */
                var vr = lb.pos === 'top' && two ? r + 1 : r, ve = lb.pos === 'none' && two ? r + 1 : vr;
                if (lb.pos === 'top') {
                  var tc = cellAt(r, fc); tc.value = labelText(f.label, lb);
                  if (last > fc) { merge(r, fc, r, last); }
                  xlsLab(tc, lb, true);
                }
                if (last > fc || ve > vr) { merge(vr, fc, ve, last); }
                xlsxField(cellAt(vr, fc), f, listRef);
                if (f.lines > 1) { rowH(ve, 15 * f.lines); }
                if (sl.span === 1) { setW(fc + 1, wv); }
              });
              if (two) { r++; }
            });
            if (ffx.length) { hasFields = true; r += 2; }
          } else if (t === 'alerta') {
            rowsOf(sec, ctx).filter(function (x) { return cond(sec.when, ctx, x); }).slice(0, sec.each ? 999 : 1).forEach(function (x) {
              band(tpl(sec.text, ctx, x), fill(colorOf(sec.color, ctx, x) || '#E6ECF2'), { bold: true }, 30);
            });
            r++;
          } else if (t === 'tabla') {
            var rows = rowsOf(sec, ctx);
            if (!rows.length && sec.hideEmpty !== false && !sec.emptyText) { return; }
            var cols = columnsOf(sec, ctx, rows);
            if (sec.title) {
              merge(r, 1, r, cols.length);
              var tc = cellAt(r, 1);
              tc.value = tpl(sec.title, ctx); tc.font = { bold: true, color: { argb: argb(th.headText) } }; tc.fill = fillP;
              r++;
            }
            var gTop = r;
            if (sec.groups) {
              var gc = 1;
              groupsOf(sec, cols).forEach(function (g) {
                if (g.cols > 1 && !g.gap) { merge(r, gc, r, gc + g.cols - 1); }
                var gcell = cellAt(r, gc);
                if (g.gap) {
                  for (var gi = 0; gi < g.cols; gi++) {
                    merge(r, gc + gi, r + 1, gc + gi);
                    var gx = cellAt(r, gc + gi);
                    gx.value = cols[g.from + gi].label; gx.fill = fillP; gx.font = { bold: true, color: { argb: argb(th.headText) } };
                    gx.alignment = { horizontal: headAlignOf(cols[g.from + gi], sec), vertical: 'middle', wrapText: true };
                    setW(gc + gi, cols[g.from + gi].label);
                  }
                  gc += g.cols; return;
                }
                gcell.value = g.label || null; gcell.fill = fillP; gcell.font = { bold: true, color: { argb: argb(th.headText) } };
                gcell.alignment = { horizontal: 'center', vertical: 'middle' };
                gc += g.cols;
              });
              r++;
            }
            var hr = r;
            var gapCol = {};
            if (sec.groups) { groupsOf(sec, cols).forEach(function (g) { if (g.gap) { for (var gi = g.from; gi < g.from + g.cols; gi++) { gapCol[gi] = 1; } } }); }
            cols.forEach(function (c, i) {
              if (gapCol[i]) { return; }
              var h = cellAt(r, i + 1);
              h.value = c.label; h.fill = fillP; h.font = { bold: true, color: { argb: argb(th.headText) } };
              h.alignment = { horizontal: headAlignOf(c, sec), vertical: 'middle', wrapText: true };
              setW(i + 1, c.label);
            });
            r++;
            if (!rows.length) {
              merge(r, 1, r, cols.length);
              cellAt(r, 1).value = tpl(sec.emptyText, ctx); cellAt(r, 1).font = { italic: true };
              r += 2; return;
            }
            var first = r, items = tableItems(sec, rows), sset = subCols(sec), gStart = [], nLv = Math.max(1, breakCols(sec).length), xBp = false;
            /* Fila de totales/subtotal con fórmulas; devuelve la siguiente fila libre */
            var xlsAgg = function (r0, list, grows, text, r1, r2, sub) {
              var ar = aggRow(cols, list, grows, text), mixed = aggMixed(list);
              var paint = function (cell) { cell.fill = fill(th.totals); cell.font = sec.totalsColor ? { bold: true, color: { argb: argb(sec.totalsColor) } } : { bold: true }; return cell; };
              if (ar.at > 1 || ar.at === 0) { merge(r0, 1, r0, ar.at || cols.length); }
              var tl = paint(cellAt(r0, 1));
              tl.value = text; tl.alignment = { horizontal: 'left' };
              if (ar.at === 0) { r0++; }
              cols.forEach(function (c, i) {
                if (i < ar.at) { return; }
                var cell = paint(cellAt(r0, i + 1)), a = c.col ? aggFind(list, c.col) : null;
                if (!a) { return; }
                var L = ws.getColumn(i + 1 + C0).letter, rng = L + r1 + ':' + L + r2, v = aggValue(grows, a.col, a.fn);
                var dt = (a.fn === 'min' || a.fn === 'max') && v !== null && !numLike(v) ? parseDate(v) : null;
                var res = v === null || v === undefined ? null : (dt || (numLike(v) ? Math.round(Number(v) * 100) / 100 : String(v)));
                cell.value = { formula: (sub ? 'SUBTOTAL(' + AGG_XL[a.fn] + ',' : AGG_FX[a.fn] + '(') + rng + ')', result: res };
                var nf = a.fn === 'count' ? '#,##0' : (dt ? LOC.xl : (isMask(c.fmt) ? maskXl(c.fmt) : '#,##0.00'));
                cell.numFmt = mixed && aggPre(a.fn) ? '"' + aggPre(a.fn) + ' "' + nf : nf;
                cell.alignment = { horizontal: 'right' };
                if (res !== null && !dt) { setW(i + 1, numLike(res) ? fmt(res, isMask(c.fmt) && a.fn !== 'count' ? c.fmt : 'money') : res); }
              });
              return r0 + 1;
            };
            items.forEach(function (it) {
              if (it.k === 'head') {
                if (sec.breakPage && !it.lvl) { if (xBp) { ws.getRow(r - 1).addPageBreak(); } xBp = true; }
                merge(r, 1, r, cols.length);
                var hx = cellAt(r, 1);
                hx.value = breakText(sec, it, ctx); hx.font = { bold: true }; hx.fill = fill(groupFill(th, it.lvl));
                r++; return;
              }
              if (it.k === 'sub') {
                r = xlsAgg(r, sset, it.rows, breakText(sec, it, ctx), gStart[it.lvl || 0], r - 1, true);
                gStart[it.lvl || 0] = null; return;
              }
              for (var gl = 0; gl < nLv; gl++) { if (gStart[gl] === null || gStart[gl] === undefined) { gStart[gl] = r; } }
              var row = it.r, ri = it.i, xva = tableVAlign(sec, cols);
              var rs = styleOf(sec.rowStyle, ctx, row);
              cols.forEach(function (c, i) {
                var cell = cellAt(r, i + 1), raw = cellRaw(c, row, ctx);
                if (c.cell) {
                  var cim = cellImg(c, row, ctx, th), wc = i + 1 + C0;
                  cell.value = null;
                  if (c.valign || xva) { cell.alignment = { horizontal: c.align, vertical: c.valign || xva }; }
                  if (ri % 2 === 1 && sec.zebra !== false) { cell.fill = fill(th.zebra); }
                  if (cim) {
                    var xid = wb.addImage({ base64: cim.im.data, extension: cim.im.ext === 'jpg' ? 'jpeg' : 'png' });
                    var xiu = hrefOf(c, ctx, row);
                    ws.addImage(xid, { tl: { col: wc - 1 + 0.08, row: r - 1 + 0.08 }, ext: { width: cim.w * 3.78, height: cim.h * 3.78 },
                                       hyperlinks: xiu ? { hyperlink: xiu, tooltip: xiu } : undefined });
                    rowH(r, cim.h * 2.835 + 4);
                    widths[wc] = Math.min(60, Math.max(widths[wc] || 8, Math.ceil(cim.w * 3.78 / 7) + 2));
                  }
                  return;
                }
                if (c.isNum && isNum(raw)) {
                  cell.value = raw;
                  cell.numFmt = xlNumFmt(c.fmt);
                } else if ((c.fmt === 'date' || (sec._types || ctx.T[String(sec.source).toUpperCase()] || {})[c.col] === 'DATE') && parseDate(raw)) {
                  cell.value = parseDate(raw); cell.numFmt = LOC.xl;
                } else {
                  cell.value = raw === null || raw === undefined ? null : (textFmt(c.fmt) && !c.map ? fmt(raw, c.fmt) : String(raw));
                }
                cell.alignment = c.valign || xva ? { horizontal: c.align, vertical: c.valign || xva } : { horizontal: c.align };
                var st = styleOf(c.cellStyle, ctx, row) || rs;
                if (st && st.fill) { cell.fill = fill(st.fill); } else if (ri % 2 === 1 && sec.zebra !== false) { cell.fill = fill(th.zebra); }
                var font = {};
                if (c.bold || (st && st.bold)) { font.bold = true; }
                if ((st && st.color) || c.color) { font.color = { argb: argb((st && st.color) || c.color) }; }
                if (font.bold || font.color) { cell.font = font; }
                var xu = hrefOf(c, ctx, row);
                if (xu && raw !== null && raw !== undefined && raw !== '') {   /* con vínculo la celda pasa a texto con el formato de la columna */
                  cell.value = { text: String(cellText(c, row, ctx)), hyperlink: xu };
                  cell.font = { bold: font.bold, underline: true, color: font.color || { argb: argb(th.link) } };
                }
                setW(i + 1, c.isNum ? fmt(raw, c.fmt) : raw);
              });
              r++;
            });
            var lastData = r - 1, tlist = aggList(sec.totals);
            if (tlist.length) { r = xlsAgg(r, tlist, rows, totText(sec, ctx, rows), first, r - 1, !!sec.breakBy); }
            if (sec.grid) {
              var gb = xlsBorder(sec.borderColor);
              for (var gr = gTop; gr < r; gr++) { for (var gk = 1; gk <= cols.length; gk++) { cellAt(gr, gk).border = gb; } }
            }
            if (tables === 1 && !sec.breakBy && !inCols) {
              filterRef = { from: { row: hr, column: 1 }, to: { row: lastData, column: cols.length } };
              if (list.indexOf(sec) <= 1) { freezeAt = hr; }
            }
            r++;
          }
        });
        Object.keys(widths).forEach(function (c) { ws.getColumn(+c).width = widths[c]; });
        if (filterRef) { ws.autoFilter = filterRef; }
        if (freezeAt) { ws.views = [{ state: 'frozen', ySplit: freezeAt }]; }
        /* Hoja con campos: protegida; solo las celdas de los campos quedan editables */
        if (hasFields && prot.protect) {
          protects.push(ws.protect(prot.password, { selectLockedCells: true, selectUnlockedCells: true, formatColumns: true, formatRows: true }));
        }
        if (layout.footer) {
          ws.headerFooter.oddFooter = '&L&8' + tpl(layout.footer.left, ctx).replace(/&/g, '&&').substr(0, 200) + '&R&8' + NRT('xlPage');
        }
        /* 1.23: encabezado de página como encabezado de impresión (&L &C &R); {PAGE} = &P, {PAGES} = &N */
        if (layout.pageHeader && typeof layout.pageHeader === 'object') {
          var xph = phParts(layout.pageHeader), xhs = '';
          [['left', '&L'], ['center', '&C'], ['right', '&R']].forEach(function (kk) {
            var pt = xph[kk[0]];
            if (!pt) { return; }
            var tx = tpl(pt.text, ctx).replace(/&/g, '&&').replace(/\{(DOC)?PAGES\}/g, '&N').replace(/\{(DOC)?PAGE\}/g, '&P').substr(0, 80);
            xhs += kk[1] + '&' + Math.round(pt.size) + (pt.color && pt.color !== '#000000' ? '&K' + hexNo(pt.color) : '') + (pt.bold ? '&B' + tx + '&B' : tx);
          });
          if (xhs) { ws.headerFooter.oddHeader = xhs; }
          if (layout.pageHeader.firstPage === false) {
            ws.headerFooter.differentFirst = true;
            if (ws.headerFooter.oddFooter) { ws.headerFooter.firstFooter = ws.headerFooter.oddFooter; }
          }
        }
      });
    });
    if (layoutHasForm(layout)) { xlsxQuoteNames(wb); }
    return protects.length ? Promise.all(protects).then(function () { return wb.xlsx.writeBuffer(); }) : wb.xlsx.writeBuffer();
  }

  /* ================================================================== WORD (docx) */
  var PAGES_TW = { letter: [12240, 15840], legal: [12240, 20160], a4: [11906, 16838],
                   a3: [16838, 23811], a5: [8391, 11906], b5: [9979, 14175], tabloid: [15840, 24480], executive: [10440, 15120] };
  /* 1.24: Word acepta los tamaños con nombre y uno propio en mm [ancho, alto] (como el PDF) */
  function pageTw(size) {
    if (Array.isArray(size) && size.length === 2 && size[0] > 0 && size[1] > 0) {
      var a = Math.round(Math.min(size[0], size[1]) * 56.6929), b = Math.round(Math.max(size[0], size[1]) * 56.6929);
      return [a, b];
    }
    return PAGES_TW[String(size || 'letter').toLowerCase()] || PAGES_TW.letter;
  }
  /* Pie de página Word: solo si el diseño trae "footer"; {PAGE} y {PAGES} se vuelven campos de Word */
  /* Texto con {PAGE} {PAGES} {DOCPAGE} {DOCPAGES} como campos de Word ({DOCPAGES} = páginas de la sección) */
  var DOCX_PG = { '{PAGE}': 'CURRENT', '{PAGES}': 'TOTAL_PAGES', '{DOCPAGE}': 'CURRENT', '{DOCPAGES}': 'TOTAL_PAGES_IN_SECTION' };
  function docxRuns(txt, ctx, o) {
    var D = window.docx, r = [];
    tpl(txt, ctx).split(/(\{(?:DOC)?PAGES?\})/).forEach(function (x) {
      if (DOCX_PG[x]) { r.push(new D.TextRun({ children: [D.PageNumber[DOCX_PG[x]]], size: o.size, color: o.color, bold: o.bold || undefined })); }
      else if (x) { r.push(new D.TextRun({ text: x, size: o.size, color: o.color, bold: o.bold || undefined })); }
    });
    return r;
  }
  function usesDocPage(layout) {
    var s = JSON.stringify([layout.footer || null, layout.pageHeader || null]);
    return /\{DOCPAGES?\}/.test(s);
  }
  function docxFooter(ft, ctx, th) {
    var D = window.docx, out = [], sz = Math.round((ft.size || 7) * 2), col = hexNo(th.muted);
    function runs(txt) {
      return docxRuns(txt, ctx, { size: sz, color: col });
    }
    if (ft.left) { out.push(new D.Paragraph({ children: runs(ft.left) })); }
    if (ft.right) { out.push(new D.Paragraph({ alignment: D.AlignmentType.RIGHT, children: runs(ft.right) })); }
    return out.length ? out : [new D.Paragraph({ children: [] })];
  }
  /* ---------- Formulario en Word: controles de contenido (w:sdt) y protección "solo formularios" */
  var FORM_MARK = '⟦NRF:', FORM_END = '⟧';
  function xmlEsc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;'); }
  function randBytes(n) {
    var b = new Uint8Array(n), c = typeof window !== 'undefined' && (window.crypto || window.msCrypto);
    if (c && c.getRandomValues) { c.getRandomValues(b); } else { for (var i = 0; i < n; i++) { b[i] = Math.floor(Math.random() * 256); } }
    return b;
  }
  function docxSdt(f, id, rPr) {
    var pr = '<w:alias w:val="' + xmlEsc(f.label || f.name) + '"/><w:tag w:val="' + xmlEsc(f.name) + '"/><w:id w:val="' + id + '"/>' +
             (f.readOnly ? '<w:lock w:val="sdtContentLocked"/>' : '');
    if (f.input === 'checkbox') {
      var mg = '<w:rFonts w:ascii="MS Gothic" w:eastAsia="MS Gothic" w:hAnsi="MS Gothic" w:cs="MS Gothic"/>';
      var rp = rPr.replace(/<w:rFonts[^>]*\/>/, '').replace('<w:rPr>', '<w:rPr>' + mg);
      return '<w:sdt><w:sdtPr>' + rp + pr + '<w14:checkbox><w14:checked w14:val="' + (f.checked ? 1 : 0) + '"/>' +
             '<w14:checkedState w14:val="2612" w14:font="MS Gothic"/><w14:uncheckedState w14:val="2610" w14:font="MS Gothic"/></w14:checkbox>' +
             '</w:sdtPr><w:sdtContent><w:r>' + rp + '<w:t>' + (f.checked ? BOX_ON : BOX_OFF) + '</w:t></w:r></w:sdtContent></w:sdt>';
    }
    var empty = !f.value;
    var shown = f.value || f.placeholder || (f.input === 'list' ? 'Elija un elemento.' : new Array(9).join('\u2002'));
    var kind = f.input === 'list'
      ? '<w:dropDownList>' + f.options.map(function (o) { return '<w:listItem w:displayText="' + xmlEsc(o) + '" w:value="' + xmlEsc(o) + '"/>'; }).join('') + '</w:dropDownList>'
      : '<w:text' + (f.input === 'multiline' ? ' w:multiLine="1"' : '') + '/>';
    var txt = String(shown).split(/\r?\n/).map(function (l) { return '<w:t xml:space="preserve">' + xmlEsc(l) + '</w:t>'; }).join('<w:br/>');
    return '<w:sdt><w:sdtPr>' + rPr + pr + (empty ? '<w:showingPlcHdr/>' : '') + kind + '</w:sdtPr><w:sdtContent><w:r>' + rPr + txt + '</w:r></w:sdtContent></w:sdt>';
  }
  function docxProtection(xml, prot) {
    xml = xml.replace(/<w:documentProtection[^>]*\/>/g, '');
    if (!prot.protect) { return xml; }
    var tag = '<w:documentProtection w:edit="forms" w:enforcement="1"';
    if (prot.password) {
      var salt = randBytes(16), spin = 100000;
      tag += ' w:cryptProviderType="rsaAES" w:cryptAlgorithmClass="hash" w:cryptAlgorithmType="typeAny" w:cryptAlgorithmSid="14"' +
             ' w:cryptSpinCount="' + spin + '" w:hash="' + toB64(wordHash(prot.password, salt, spin)) + '" w:salt="' + toB64(salt) + '"';
    }
    tag += '/>';
    /* Orden del esquema: documentProtection va antes de evenAndOddHeaders / compat */
    var at = ['<w:evenAndOddHeaders', '<w:compat', '</w:settings>'].map(function (k) { return xml.indexOf(k); }).filter(function (i) { return i >= 0; })[0];
    return xml.substr(0, at) + tag + xml.substr(at);
  }
  /* Reemplaza los marcadores por controles de contenido y aplica la protección en settings.xml */
  function docxForms(buf, fields, prot) {
    if (prot.protect && prot.password) { wordHash(prot.password, new Uint8Array(16), 0); }   /* valida la contraseña antes de abrir el ZIP */
    return window.JSZip.loadAsync(buf).then(function (z) {
      return Promise.all([z.file('word/document.xml').async('string'), z.file('word/settings.xml').async('string')]).then(function (xs) {
        var n = 0;
        var re = new RegExp('<w:r>(<w:rPr>(?:(?!</w:rPr>)[\\s\\S])*</w:rPr>)?<w:t xml:space="preserve">' + FORM_MARK + '(\\d+)' + FORM_END + '</w:t></w:r>', 'g');
        var doc = xs[0].replace(re, function (m, rPr, i) { n++; return docxSdt(fields[+i], 1000 + Number(i), rPr || '<w:rPr></w:rPr>'); });
        if (n !== fields.length) { throw new Error(NRT('wordFields', n, fields.length)); }
        z.file('word/document.xml', doc);
        z.file('word/settings.xml', docxProtection(xs[1], prot));
        return z.generateAsync({ type: 'arraybuffer', compression: 'DEFLATE', compressionOptions: { level: 6 } });
      });
    });
  }
  function renderDocx(layout, ctxs, opt) {
    var D = window.docx, th = themeOf(layout), page = layout.page || {}, fields = [], formReg = formNames();
    var dims = pageTw(page.size), land = page.orientation === 'landscape';
    var mg = Math.round((page.margin || 12.7) * 56.7), usable = (land ? dims[1] : dims[0]) - 2 * mg;
    var none = { style: D.BorderStyle.NONE, size: 0, color: 'FFFFFF' };
    var noB = { top: none, bottom: none, left: none, right: none, insideHorizontal: none, insideVertical: none };
    var thin = { style: D.BorderStyle.SINGLE, size: 2, color: 'BFC9D4' };
    var gridB = { top: thin, bottom: thin, left: thin, right: thin, insideHorizontal: thin, insideVertical: thin };
    function gridOf(color) {
      if (!color) { return gridB; }
      var b = { style: D.BorderStyle.SINGLE, size: 2, color: hexNo(color) };
      return { top: b, bottom: b, left: b, right: b, insideHorizontal: b, insideVertical: b };
    }
    var szT = Math.round((th.fontSize || 7) * 2);

    function run(text, o) {
      o = o || {};
      return new D.TextRun({ text: String(text === null || text === undefined ? '' : text), bold: !!o.bold, italics: !!o.italic, underline: o.underline ? {} : undefined,
                             size: o.size || szT, color: o.color ? hexNo(o.color) : undefined, font: o.font || 'Calibri' });
    }
    /* 1.22: o.link pone el texto dentro de un w:hyperlink (subrayado; color de vínculo si no trae color propio) */
    function para(text, o) {
      o = o || {};
      var ch = run(text, o);
      if (o.link && String(text === null || text === undefined ? '' : text) !== '') {
        var lo = copyOf(o); lo.underline = true; lo.color = o.linkColor || o.color || th.link;
        ch = new D.ExternalHyperlink({ link: o.link, children: [run(text, lo)] });
      }
      return new D.Paragraph({ children: [ch], spacing: { before: 0, after: 0 },
        alignment: o.align === 'right' ? D.AlignmentType.RIGHT : (o.align === 'center' ? D.AlignmentType.CENTER : D.AlignmentType.LEFT) });
    }
    function cell(text, o) {
      o = o || {};
      var pv = o.pad !== undefined ? o.pad : 30;
      return new D.TableCell({ children: [para(text, o)], columnSpan: o.span, margins: { top: pv, bottom: pv, left: 60, right: 60 },
                               verticalAlign: o.middle || o.valign === 'middle' ? D.VerticalAlign.CENTER : (o.valign === 'bottom' ? D.VerticalAlign.BOTTOM : (o.valign === 'top' ? D.VerticalAlign.TOP : undefined)),
                               shading: o.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(o.fill) } : undefined });
    }
    function spacer() { return new D.Paragraph({ children: [], spacing: { before: 60, after: 60 } }); }
    /* 1.16: etiqueta arriba (párrafo propio, sobre el valor) */
    function labPara(text, lb, align) {
      return new D.Paragraph({ children: [run(text, { bold: lb.bold, size: lb.size ? Math.round(lb.size * 2) : 14, color: lb.color })],
        spacing: { before: 0, after: 20 },
        alignment: align === 'right' ? D.AlignmentType.RIGHT : (align === 'center' ? D.AlignmentType.CENTER : D.AlignmentType.LEFT),
        shading: lb.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(lb.fill) } : undefined });
    }
    function imgPara(im, wmm, hmm, sec, after, url) {
      var ir = new D.ImageRun({ type: im.ext === 'jpg' ? 'jpg' : 'png', data: im.buf,
                                transformation: { width: Math.round(wmm * 3.78), height: Math.round(hmm * 3.78) } });
      return new D.Paragraph({
        alignment: sec.align === 'right' ? D.AlignmentType.RIGHT : (sec.align === 'center' ? D.AlignmentType.CENTER : D.AlignmentType.LEFT),
        spacing: { after: after !== undefined ? after : Math.round((sec.gap !== undefined ? sec.gap : 3) * 56.7) },
        children: [url ? new D.ExternalHyperlink({ link: url, children: [ir] }) : ir] });
    }
    var pgW = (land ? dims[1] : dims[0]) / 56.7, pgH = (land ? dims[0] : dims[1]) / 56.7;
    function wmHeader(ctx) {
      var p = wmPara(ctx);
      return p ? new D.Header({ children: [p] }) : null;
    }
    /* 1.23: encabezado de página: tabla sin bordes (imagen | izquierda | centro | derecha) con línea inferior */
    function phHeader(ph, ctx) {
      var pp = phParts(ph), pim = phImage(ph, ctx), cellsW = [], kidsP = [];
      var nb = { style: D.BorderStyle.NONE, size: 0, color: 'FFFFFF' };
      var ln = ph.line !== false ? { style: D.BorderStyle.SINGLE, size: Math.max(2, Math.round((ph.lineWidth || 0.3) * 20)), color: hexNo(ph.lineColor || th.primary) } : nb;
      var shade = ph.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(ph.fill) } : undefined;
      var mk = function (children, wd) {
        cellsW.push(wd);
        return new D.TableCell({ children: children, width: { size: wd, type: D.WidthType.DXA }, verticalAlign: D.VerticalAlign.CENTER,
                                 margins: { top: 0, bottom: 0, left: 0, right: 0 }, shading: shade });
      };
      var txtCell = function (k, al, wd) {
        var pt = pp[k];
        var paras = (pt ? pt.text.split('\n') : ['']).map(function (ln0) {
          return new D.Paragraph({ alignment: al, spacing: { before: 0, after: 0 },
                                   children: pt ? docxRuns(ln0, ctx, { size: Math.round(pt.size * 2), color: hexNo(pt.color), bold: pt.bold }) : [] });
        });
        return mk(paras, wd);
      };
      var pA = pim ? phAlign(ph) : '', iw = pim && pA !== 'center' ? Math.round(pim.w * 56.7) + 170 : 0, rest = usable - iw, pR = pA === 'right';
      var imgCell = function (wd) {
        return mk([new D.Paragraph({ spacing: { before: 0, after: 0 }, alignment: pR ? D.AlignmentType.RIGHT : (pA === 'center' ? D.AlignmentType.CENTER : D.AlignmentType.LEFT),
          children: [new D.ImageRun({ type: pim.im.ext === 'jpg' ? 'jpg' : 'png', data: pim.im.buf,
          transformation: { width: Math.round(pim.w * 3.78), height: Math.round(pim.h * 3.78) } })] })], wd);
      };
      if (pim && pA === 'left') { kidsP.push(imgCell(iw)); }
      var wl = Math.floor(rest * 0.4), wc = Math.floor(rest * 0.3), wr = rest - wl - wc;
      if (pA === 'center') { wc = Math.max(wc, Math.round(pim.w * 56.7) + 170); wl = Math.floor((rest - wc) / 2); wr = rest - wc - wl; }
      kidsP.push(txtCell('left', D.AlignmentType.LEFT, wl), pA === 'center' ? imgCell(wc) : txtCell('center', D.AlignmentType.CENTER, wc), txtCell('right', D.AlignmentType.RIGHT, wr));
      if (pim && pR) { kidsP.push(imgCell(iw)); }
      return new D.Table({ rows: [new D.TableRow({ height: { value: Math.round((Number(ph.height) || 12) * 56.7), rule: D.HeightRule.ATLEAST }, children: kidsP })],
                           width: { size: usable, type: D.WidthType.DXA }, columnWidths: cellsW, layout: D.TableLayoutType.FIXED,
                           borders: { top: nb, left: nb, right: nb, insideHorizontal: nb, insideVertical: nb, bottom: ln } });
    }
    function wmPara(ctx) {
      var wm = watermarkOf(layout, ctx), im;
      if (!wm) { return null; }
      try { im = watermarkPng(wm, pgW, pgH); } catch (e) { return null; }  /* sin canvas (fuera del navegador) */
      return new D.Paragraph({ children: [new D.ImageRun({
        type: 'png', data: im.buf, transformation: { width: Math.round(pgW * 3.78), height: Math.round(pgH * 3.78) },
        floating: { horizontalPosition: { relative: D.HorizontalPositionRelativeFrom.PAGE, align: D.HorizontalPositionAlign.CENTER },
                    verticalPosition: { relative: D.VerticalPositionRelativeFrom.PAGE, align: D.VerticalPositionAlign.CENTER },
                    behindDocument: true, allowOverlap: true, wrap: { type: D.TextWrappingType.NONE } } })] });
    }

    var sections = ctxs.map(function (ctx, di) {
      var kids = [], suffix = ctxs.length > 1 ? '_' + (di + 1) : '';
      sectionsFor(layout, 'docx', ctx).forEach(function drawSec(sec) {
        var t = sec.type;
        if (t === 'columnas') {
          /* Tabla sin bordes, una celda por casilla; dentro, el ancho útil es el de la celda */
          var csd = cellsOf(sec, 'docx', ctx, usable / 56.7);
          if (!csd.length) { return; }
          var saveK = kids, saveU = usable, cgd = Math.round((sec.colGap !== undefined ? Number(sec.colGap) : 4) * 56.7);
          var tcs = [], cwd = [];
          csd.forEach(function (c, i) {
            var lastC = i === csd.length - 1, wd = Math.round(c.w * 56.7);
            kids = []; usable = wd;
            c.secs.forEach(drawSec);
            if (!kids.length || !(kids[kids.length - 1] instanceof D.Paragraph)) { kids.push(para('')); }
            tcs.push(new D.TableCell({ children: kids, width: { size: wd + (lastC ? 0 : cgd), type: D.WidthType.DXA },
                                       margins: { top: 0, bottom: 0, left: 0, right: lastC ? 0 : cgd }, verticalAlign: D.VerticalAlign.TOP }));
            cwd.push(wd + (lastC ? 0 : cgd));
          });
          kids = saveK; usable = saveU;
          kids.push(new D.Table({ rows: [new D.TableRow({ cantSplit: true, children: tcs })], width: { size: usable, type: D.WidthType.DXA },
                                  columnWidths: cwd, borders: noB, layout: D.TableLayoutType.FIXED }), spacer());
          return;
        }
        if (t === 'grupo') {
          /* 1.19: tabla de una celda (título opcional en su propia fila), con fondo, borde y margen interno */
          var wc0 = ctx, ws0 = suffix, wK = kids, wU = usable;
          var wPad = Math.round((sec.padding !== undefined ? Number(sec.padding) : (sec.border || sec.fill ? 3 : 0)) * 56.7);
          var wB = sec.border ? gridOf(sec.borderColor || GRID_LINE) : noB;
          groupCtxs(sec, ctx).forEach(function (g) {
            ctx = g.ctx; suffix = ws0 + g.suf;
            var inner = groupSecs(sec, 'docx', ctx);
            if (!inner.length && !sec.title) { return; }
            kids = []; usable = Math.max(600, wU - 2 * wPad);
            inner.forEach(drawSec);
            if (!kids.length || !(kids[kids.length - 1] instanceof D.Paragraph)) { kids.push(para('')); }
            var rowsG = [];
            if (sec.title) {
              rowsG.push(new D.TableRow({ cantSplit: true, children: [cell(tpl(sec.title, ctx), { bold: true, size: Math.round((sec.titleSize || (th.fontSize || 7) + 2) * 2),
                color: sec.titleColor || th.headText, fill: sec.titleFill || th.primary, pad: 60 })] }));
            }
            rowsG.push(new D.TableRow({ cantSplit: sec.keepTogether !== false, children: [new D.TableCell({ children: kids,
              margins: { top: wPad, bottom: wPad, left: wPad, right: wPad },
              shading: sec.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(sec.fill) } : undefined })] }));
            kids = wK; usable = wU;
            kids.push(new D.Table({ rows: rowsG, width: { size: usable, type: D.WidthType.DXA }, columnWidths: [usable], borders: wB,
                                    layout: D.TableLayoutType.FIXED }), spacer());
          });
          kids = wK; usable = wU; ctx = wc0; suffix = ws0;
          return;
        }
        if (t === 'header') {
          var hw = headerOf(sec, th), hwf = sec.font ? hw.font[1] : undefined;
          var rowsH = [new D.TableRow({ children: [
            cell(tpl(sec.title, ctx), { bold: true, size: Math.round(hw.size * 2), color: hw.color, fill: hw.fill, font: hwf }),
            cell(tpl(sec.right, ctx), { size: Math.round(hw.rightSize * 2), color: hw.color, fill: hw.fill, align: 'right', font: hwf, middle: !!sec.rightSize }) ] })];
          if (sec.subtitle) {
            rowsH.push(new D.TableRow({ children: [cell(tpl(sec.subtitle, ctx), { size: Math.round(hw.subSize * 2), color: hw.color, fill: hw.fill, span: 2, font: hwf })] }));
          }
          kids.push(new D.Table({ rows: rowsH, width: { size: usable, type: D.WidthType.DXA }, columnWidths: [Math.round(usable * 0.7), Math.round(usable * 0.3)], borders: noB }), spacer());
        } else if (t === 'texto') {
          var AL = { right: D.AlignmentType.RIGHT, center: D.AlignmentType.CENTER, justify: D.AlignmentType.JUSTIFIED };
          paragraphsOf(sec, ctx).forEach(function (para) {
            kids.push(new D.Paragraph({
              alignment: AL[sec.align] || D.AlignmentType.LEFT,
              indent: sec.indent ? { left: Math.round(sec.indent * 56.7) } : undefined,
              spacing: { after: sec.paragraphGap !== undefined ? Math.round(sec.paragraphGap * 56.7) : 120, line: Math.round(240 * (sec.lineHeight || 1.15)) },
              children: richRuns(para, { font: sec.font || (layout.page && layout.page.font), color: sec.color, link: th.link }).reduce(function (acc, x) {
                var tr = new D.TextRun({ text: x.t, bold: !!(x.b || sec.bold), italics: !!(x.i || sec.italic), size: (sec.size || 10) * 2,
                                       underline: x.u ? {} : undefined, strike: !!x.s,
                                       color: x.c ? hexNo(x.c) : undefined, font: FONTS[x.f][1] });
                if (!x.h) { acc.push(tr); acc.last = null; return acc; }
                /* runs seguidos con el mismo vínculo van en un solo w:hyperlink */
                if (acc.last && acc.last.h === x.h) { acc.last.runs.push(tr); return acc; }
                acc.last = { h: x.h, runs: [tr] }; acc.push(acc.last); return acc;
              }, []).map(function (e) { return e.runs ? new D.ExternalHyperlink({ link: e.h, children: e.runs }) : e; }) }));
          });
        } else if (t === 'espacio') {
          kids.push(new D.Paragraph({ children: [], spacing: { after: Math.round((sec.height || 6) * 56.7) } }));
        } else if (t === 'linea') {
          if (sec.x1 === undefined) {
            var lwd = Math.round((sec.width || 0) * 56.7), side = lwd ? Math.max(0, Math.round((usable - lwd) / 2)) : 0;
            kids.push(new D.Paragraph({ children: [], spacing: { after: Math.round((sec.gap !== undefined ? sec.gap : 2) * 56.7) },
              indent: sec.align === 'center' ? { left: side, right: side } : (sec.align === 'right' ? { left: side * 2 } : { right: side * 2 }),
              border: { bottom: { style: D.BorderStyle.SINGLE, size: Math.max(2, Math.round((sec.thickness || 0.3) * 20)), color: hexNo(sec.color || '#000000'), space: 1 } } }));
          }
        } else if (t === 'imagen') {
          var imd = imgOf(sec, ctx);
          if (imd) { var szd = imgSize(sec, imd); kids.push(imgPara(imd, szd.w, szd.h, sec, undefined, hrefOf(sec, ctx, sec.source ? rowsOf(sec, ctx)[0] : null))); }
        } else if (t === 'grafico') {
          var gd = chartImg(sec, ctx, th);
          if (gd) { kids.push(imgPara(gd, gd.wmm, gd.hmm, sec)); }
        } else if (t === 'codigo') {
          var cdd = codeOf(sec, ctx);
          if (cdd) {
            var cpd = codePng(cdd);
            kids.push(imgPara(cpd, cpd.wmm, cpd.hmm, sec, cdd.label ? 0 : undefined));
            if (cdd.label) {
              kids.push(new D.Paragraph({ alignment: sec.align === 'right' ? D.AlignmentType.RIGHT : (sec.align === 'center' ? D.AlignmentType.CENTER : D.AlignmentType.LEFT),
                indent: sec.align === 'right' || sec.align === 'center' ? undefined : { left: Math.max(0, Math.round((cpd.wmm - cdd.text.length * cdd.textSize * 0.3528 * 0.6) / 2 * 56.7)) },
                spacing: { after: Math.round((sec.gap !== undefined ? sec.gap : 3) * 56.7) },
                children: [new D.TextRun({ text: cdd.text, font: 'Courier New', size: cdd.textSize * 2, color: hexNo(cdd.color) })] }));
            }
          }
        } else if (t === 'salto') {
          kids.push(new D.Paragraph({ children: [new D.PageBreak()] }));
        } else if (t === 'ficha') {
          var fr = rowsOf(sec, ctx)[0] || {}, n = sec.columns || 3, trs = [], cur = [];
          slotRows((sec.fields || []).filter(function (f) { return !f.when || cond(f.when, ctx, fr); }), n).forEach(function (row) {
           row.forEach(function (sl) {
            var f = sl.f, gd = !!sec.grid, pv = gd ? 60 : undefined;
            if (sl.empty) {
              var nb0 = { style: D.BorderStyle.NONE, size: 0, color: 'FFFFFF' };
              cur.push(new D.TableCell({ children: [new D.Paragraph({ children: [] })], columnSpan: sl.span * 2,
                                         borders: gd ? { top: nb0, bottom: nb0, left: nb0, right: nb0 } : undefined }));
              return;
            }
            var lb = labelOf(f, sec), lt = tpl(f.label, ctx, fr);
            if (lb.pos !== 'left') {    /* 1.16: una sola celda con la etiqueta arriba, o sin etiqueta */
              var fs1 = fieldStyle(f, ctx, fr), ch = [], pv1 = gd ? 60 : 30;
              if (lb.pos === 'top') { ch.push(labPara(labelText(lt, lb), lb, lb.align || (fs1 && fs1.align) || 'left')); }
              ch.push(para(fieldText(f, ctx, fr), { size: 17, color: (fs1 && fs1.color) || sec.valueColor, bold: fs1 ? fs1.bold : undefined, align: fs1 ? fs1.align : undefined,
                                                    link: hrefOf(f, ctx, fr), linkColor: (fs1 && fs1.color) || th.link }));
              cur.push(new D.TableCell({ children: ch, columnSpan: sl.span * 2, margins: { top: pv1, bottom: pv1, left: 60, right: 60 },
                                         verticalAlign: gd ? D.VerticalAlign.CENTER : undefined,
                                         shading: fs1 && fs1.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(fs1.fill) } : undefined }));
              return;
            }
            cur.push(cell(labelText(lt, lb), lb.styled ? { bold: lb.bold, size: lb.size ? Math.round(lb.size * 2) : 17, fill: lb.fill, color: lb.color, align: lb.align, pad: pv, middle: gd }
                                                    : { bold: true, size: 17, fill: sec.labelFill, color: sec.labelColor, pad: pv, middle: gd }),
                     (function (fs) {
                       return cell(fieldText(f, ctx, fr), { size: 17, color: (fs && fs.color) || sec.valueColor, pad: pv, middle: gd,
                                                            bold: fs ? fs.bold : undefined, align: fs ? fs.align : undefined, fill: fs ? fs.fill : undefined,
                                                            link: hrefOf(f, ctx, fr), linkColor: (fs && fs.color) || th.link,
                                                            span: sl.span > 1 ? sl.span * 2 - 1 : undefined });
                     })(fieldStyle(f, ctx, fr)));
           });
           for (var pu = slotUsed(row) * 2; pu < n * 2; pu++) { cur.push(cell('')); }
           trs.push(new D.TableRow({ children: cur })); cur = [];
          });
          if (trs.length) {
            var cw = [];
            if (sec.grid || Array.isArray(sec.labelWidths)) {
              /* Etiquetas con su ancho en mm (como en PDF); los valores se reparten el resto */
              var lws = [], lsum = 0;
              for (var li = 0; li < n; li++) { lws.push(Math.round(labelW(sec, li) * 56.7)); lsum += lws[li]; }
              var vwd = Math.max(600, Math.round((usable - lsum) / n));
              for (li = 0; li < n; li++) { cw.push(lws[li], vwd); }
            } else {
              for (var i = 0; i < n * 2; i++) { cw.push(Math.round(usable / (n * 2))); }
            }
            kids.push(new D.Table({ rows: trs, width: { size: usable, type: D.WidthType.DXA }, columnWidths: cw,
                                    borders: sec.grid ? gridOf(sec.borderColor || GRID_LINE) : noB,
                                    layout: sec.grid ? D.TableLayoutType.FIXED : undefined }), spacer());
          }
        } else if (t === 'tarjetas') {
          var kc = cardsOf(sec, ctx, th);
          if (!kc.items.length) { return; }
          var kgap = Math.round(kc.cardGap * 56.7), kcw = Math.floor((usable - kgap * (kc.n - 1)) / kc.n), krows = [], kws = [];
          for (var kk = 0; kk < kc.n; kk++) { if (kk) { kws.push(kgap); } kws.push(kcw); }
          var nb = { style: D.BorderStyle.NONE, size: 0, color: 'FFFFFF' };
          for (var ki = 0; ki < kc.items.length; ki += kc.n) {
            var kcells = [];
            for (var kj = 0; kj < kc.n; kj++) {
              var it = kc.items[ki + kj];
              if (kj) { kcells.push(new D.TableCell({ children: [para('')], borders: { top: nb, bottom: nb, left: nb, right: nb } })); }
              if (!it) { kcells.push(new D.TableCell({ children: [para('')], borders: { top: nb, bottom: nb, left: nb, right: nb } })); continue; }
              kcells.push(new D.TableCell({
                children: [para(it.label, { size: kc.labelSize * 2, color: kc.labelColor }),
                           new D.Paragraph({ children: [run(it.value, { bold: true, size: kc.size * 2, color: it.color || kc.valueColor })], spacing: { before: 40, after: 0 } })],
                margins: { top: 100, bottom: 100, left: 160, right: 100 }, verticalAlign: D.VerticalAlign.CENTER,
                shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(kc.fill) },
                borders: { top: nb, bottom: nb, right: nb,
                           left: kc.accent ? { style: D.BorderStyle.SINGLE, size: 24, color: hexNo(kc.accent) } : nb } }));
            }
            if (krows.length) { krows.push(new D.TableRow({ height: { value: kgap, rule: D.HeightRule.EXACT }, children: kws.map(function () { return new D.TableCell({ children: [para('')], borders: { top: nb, bottom: nb, left: nb, right: nb } }); }) })); }
            krows.push(new D.TableRow({ cantSplit: true, children: kcells }));
          }
          kids.push(new D.Table({ rows: krows, width: { size: usable, type: D.WidthType.DXA }, columnWidths: kws, borders: noB,
                                  layout: D.TableLayoutType.FIXED }), spacer());
        } else if (t === 'formulario') {
          var nfd = sec.columns || 2, ftrs = [], fcells = [], flines = 1, ffd = formFields(sec, ctx, suffix);
          var fb = { style: D.BorderStyle.SINGLE, size: 4, color: hexNo(FORM_LINE) };
          var frow = function () {
            ftrs.push(new D.TableRow({ children: fcells, cantSplit: true,
              height: flines > 1 ? { value: Math.round(230 * flines + 120), rule: D.HeightRule.ATLEAST } : undefined }));
            fcells = []; flines = 1;
          };
          slotRows(ffd, nfd).forEach(function (row) {
           row.forEach(function (sl) {
            var f = sl.f;
            if (sl.empty) { fcells.push(new D.TableCell({ children: [new D.Paragraph({ children: [] })], columnSpan: sl.span * 2 })); return; }
            formReg(f.name);
            var idx = fields.length;
            fields.push(f);
            flines = Math.max(flines, f.lines);
            var va = f.lines > 1 ? D.VerticalAlign.TOP : D.VerticalAlign.CENTER, lb = f.lab;
            if (lb.pos !== 'left') {    /* 1.16: etiqueta arriba o sin etiqueta: el control va en una caja que ocupa la casilla */
              var box = new D.Table({ width: { size: 100, type: D.WidthType.PERCENTAGE }, borders: noB, rows: [new D.TableRow({
                height: f.lines > 1 ? { value: Math.round(230 * f.lines + 60), rule: D.HeightRule.ATLEAST } : undefined,
                children: [new D.TableCell({ children: [new D.Paragraph({ children: [run(FORM_MARK + idx + FORM_END, { size: 17 })], spacing: { before: 0, after: 0 } })],
                                             verticalAlign: va, margins: { top: 40, bottom: 40, left: 60, right: 60 },
                                             borders: { top: fb, bottom: fb, left: fb, right: fb },
                                             shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(FORM_FILL) } })] })] });
              var ch2 = lb.pos === 'top' ? [labPara(labelText(f.label, lb), lb, lb.align || 'left')] : [];
              ch2.push(box, new D.Paragraph({ children: [], spacing: { before: 0, after: 0, line: 120, lineRule: D.LineRuleType.EXACT } }));
              fcells.push(new D.TableCell({ children: ch2, columnSpan: sl.span * 2, verticalAlign: D.VerticalAlign.TOP,
                                            margins: { top: 30, bottom: 30, left: 60, right: 60 } }));
              return;
            }
            fcells.push(new D.TableCell({ children: [lb.styled ? para(labelText(f.label, lb), { bold: lb.bold, size: lb.size ? Math.round(lb.size * 2) : 17, color: lb.color, align: lb.align })
                                                               : para(f.label, { bold: true, size: 17 })], verticalAlign: va,
                                          shading: lb.styled && lb.fill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(lb.fill) } : undefined,
                                          margins: { top: 30, bottom: 30, left: 60, right: 60 } }),
                        /* Marcador que se reemplaza por un control de contenido (w:sdt) al final */
                        new D.TableCell({ children: [new D.Paragraph({ children: [run(FORM_MARK + idx + FORM_END, { size: 17 })], spacing: { before: 0, after: 0 } })],
                                          columnSpan: sl.span > 1 ? sl.span * 2 - 1 : undefined,
                                          verticalAlign: va, margins: { top: 40, bottom: 40, left: 60, right: 60 },
                                          borders: { top: fb, bottom: fb, left: fb, right: fb },
                                          shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(FORM_FILL) } }));
           });
           for (var pu = slotUsed(row) * 2; pu < nfd * 2; pu++) { fcells.push(cell('')); }
           frow();
          });
          if (ftrs.length) {
            var fcw = [], lw = Math.round((sec.labelWidth || 32) * 56.7), vw = Math.max(600, Math.round((usable - lw * nfd) / nfd));
            if (lw * nfd + 600 * nfd > usable) { lw = vw = Math.round(usable / (nfd * 2)); }
            for (var fk = 0; fk < nfd; fk++) { fcw.push(lw, vw); }
            kids.push(new D.Table({ rows: ftrs, width: { size: usable, type: D.WidthType.DXA }, columnWidths: fcw, borders: noB,
                                    layout: D.TableLayoutType.FIXED }), spacer());
          }
        } else if (t === 'alerta') {
          rowsOf(sec, ctx).filter(function (x) { return cond(sec.when, ctx, x); }).slice(0, sec.each ? 999 : 1).forEach(function (x) {
            kids.push(new D.Table({ rows: [new D.TableRow({ children: [cell(tpl(sec.text, ctx, x), { bold: true, size: 17, fill: colorOf(sec.color, ctx, x) || '#E6ECF2' })] })],
                                    width: { size: usable, type: D.WidthType.DXA }, columnWidths: [usable], borders: noB }), spacer());
          });
        } else if (t === 'tabla') {
          var rows = rowsOf(sec, ctx);
          if (!rows.length && sec.hideEmpty !== false && !sec.emptyText) { return; }
          var wparts = breakParts(sec, rows);
          if (wparts) {
            wparts.forEach(function (s2, bi) {
              if (bi) { kids.push(new D.Paragraph({ children: [new D.PageBreak()] })); }
              drawSec(s2);
            });
            return;
          }
          var cols = columnsOf(sec, ctx, rows), trs2 = [];
          if (sec.title) {
            trs2.push(new D.TableRow({ tableHeader: true, children: [cell(tpl(sec.title, ctx), { bold: true, color: th.headText, fill: th.primary, span: cols.length, size: szT + 2 })] }));
          }
          if (sec.groups) {
            trs2.push(new D.TableRow({ tableHeader: true, children: groupsOf(sec, cols).map(function (g) {
              return cell(g.label || '', { bold: true, color: th.headText, fill: th.primary, align: 'center', span: g.cols }); }) }));
          }
          trs2.push(new D.TableRow({ tableHeader: true, children: cols.map(function (c) {
            return cell(c.label, { bold: true, color: th.headText, fill: th.primary, align: headAlignOf(c, sec) }); }) }));
          if (!rows.length) {
            trs2.push(new D.TableRow({ children: [cell(tpl(sec.emptyText, ctx), { italic: true, span: cols.length })] }));
          }
          var sset = subCols(sec), wImW = {}, wva = tableVAlign(sec, cols);
          /* Fila(s) de totales: texto combinado hasta la primera columna con agregado */
          var wordAgg = function (ar) {
            var lab = cell(ar.text, { bold: true, align: 'left', fill: th.totals, span: ar.at || cols.length, color: sec.totalsColor });
            var vals = ar.cells.slice(ar.at).map(function (t) { return cell(t, { bold: true, align: 'right', fill: th.totals, color: sec.totalsColor }); });
            return ar.at === 0 ? [new D.TableRow({ cantSplit: true, children: [lab] }), new D.TableRow({ cantSplit: true, children: vals })]
                               : [new D.TableRow({ cantSplit: true, children: [lab].concat(vals) })];
          };
          tableItems(sec, rows).forEach(function (it) {
            if (it.k === 'head') {
              trs2.push(new D.TableRow({ cantSplit: true, children: [cell(breakText(sec, it, ctx), { bold: true, fill: groupFill(th, it.lvl), span: cols.length })] }));
              return;
            }
            if (it.k === 'sub') {
              wordAgg(aggRow(cols, sset, it.rows, breakText(sec, it, ctx))).forEach(function (tr) { trs2.push(tr); });
              return;
            }
            var row = it.r, ri = it.i;
            var rs = styleOf(sec.rowStyle, ctx, row);
            trs2.push(new D.TableRow({ cantSplit: true, children: cols.map(function (c, ci) {
              var st = styleOf(c.cellStyle, ctx, row) || rs || {};
              if (c.cell) {
                var cim = cellImg(c, row, ctx, th), cfill = st.fill || (ri % 2 === 1 && sec.zebra !== false ? th.zebra : null);
                if (cim) { wImW[ci] = Math.max(wImW[ci] || 0, cim.w); }
                var cwv = c.valign || wva;
                return new D.TableCell({ verticalAlign: cwv === 'top' ? D.VerticalAlign.TOP : (cwv === 'bottom' ? D.VerticalAlign.BOTTOM : D.VerticalAlign.CENTER), margins: { top: 30, bottom: 30, left: 60, right: 60 },
                  shading: cfill ? { type: D.ShadingType.CLEAR, color: 'auto', fill: hexNo(cfill) } : undefined,
                  children: [new D.Paragraph({ spacing: { before: 0, after: 0 },
                    alignment: c.align === 'right' ? D.AlignmentType.RIGHT : (c.align === 'left' ? D.AlignmentType.LEFT : D.AlignmentType.CENTER),
                    children: cim ? [(function (ir, u) { return u ? new D.ExternalHyperlink({ link: u, children: [ir] }) : ir; })(
                                      new D.ImageRun({ type: cim.im.ext === 'jpg' ? 'jpg' : 'png', data: cim.im.buf,
                                                      transformation: { width: Math.round(cim.w * 3.78), height: Math.round(cim.h * 3.78) } }), hrefOf(c, ctx, row))] : [] })] });
              }
              return cell(cellText(c, row, ctx), { valign: c.valign || wva, align: c.align, bold: c.bold || st.bold, color: st.color || c.color,
                                                   link: hrefOf(c, ctx, row), linkColor: st.color || c.color || th.link,
                                                   fill: st.fill || (ri % 2 === 1 && sec.zebra !== false ? th.zebra : null) });
            }) }));
          });
          if (aggList(sec.totals).length && rows.length) {
            var wfr = sec._allRows || rows;
            wordAgg(aggRow(cols, aggList(sec.totals), wfr, totText(sec, ctx, wfr))).forEach(function (tr) { trs2.push(tr); });
          }
          var wts = cols.map(function (c, ci) { return c.width ? c.width / 20 : (wImW[ci] ? Math.max(1, (wImW[ci] + 4) / 20) : 1); }), tw = wts.reduce(function (a, b) { return a + b; }, 0);
          var cws = wts.map(function (x) { return Math.floor(usable * x / tw); });
          kids.push(new D.Table({ rows: trs2, width: { size: usable, type: D.WidthType.DXA }, columnWidths: cws,
                                  borders: sec.grid === false ? noB : gridOf(sec.grid ? (sec.borderColor || GRID_LINE) : null) }), spacer());
        }
      });
      var ft = layout.footer, wh = wmHeader(ctx), ph = layout.pageHeader && typeof layout.pageHeader === 'object' ? layout.pageHeader : null;
      var props = { page: { size: { width: dims[0], height: dims[1], orientation: land ? D.PageOrientation.LANDSCAPE : D.PageOrientation.PORTRAIT },
                            margin: { top: mg, bottom: mg, left: mg, right: mg } } };
      var hdrs = wh ? { default: wh } : undefined, ftrs = ft ? { default: new D.Footer({ children: docxFooter(ft, ctx, th) }) } : undefined;
      if (ph) {   /* 1.23: encabezado de página (con la marca de agua, si hay) */
        var wp = wmPara(ctx);
        hdrs = { default: new D.Header({ children: (wp ? [wp] : []).concat([phHeader(ph, ctx), new D.Paragraph({ spacing: { before: 0, after: 0 }, children: [] })]) }) };
        if (ph.firstPage === false) {
          props.titlePage = true;
          hdrs.first = wmHeader(ctx) || new D.Header({ children: [new D.Paragraph({ children: [] })] });
          if (ft) { ftrs.first = new D.Footer({ children: docxFooter(ft, ctx, th) }); }
        }
      }
      if (ctxs.length > 1 && usesDocPage(layout)) { props.page.pageNumbers = { start: 1 }; }
      return {
        headers: hdrs,
        properties: props,
        footers: ftrs,
        children: kids.length ? kids : [para('')]
      };
    });
    var d = new D.Document({ creator: 'novaReport', title: tpl(layout.title || '', ctxs[0] || { S: {}, T: {} }), sections: sections });
    var packed = D.Packer.toBlob ? D.Packer.toBlob(d).then(function (b) { return b.arrayBuffer ? b.arrayBuffer() : b; })
                                 : D.Packer.toBuffer(d);
    return fields.length ? packed.then(function (b) { return docxForms(b, fields, formProtect(layout, opt)); }) : packed;
  }

  /* ================================================================== WORD desde plantilla */
  var tplCache = {};
  function getTemplate(url) {
    if (!url) { return Promise.reject(new Error(NRT('tplUrl'))); }
    url = imgUrl(url);   /* #APP_FILES#, #WORKSPACE_FILES#, #IMAGE_PREFIX# */
    if (tplCache[url]) { return Promise.resolve(tplCache[url]); }
    return fetch(url, { credentials: 'same-origin' }).then(function (r) {
      if (!r.ok) { throw new Error(NRT('tplDl', r.status)); }
      return r.arrayBuffer();
    }).then(function (b) { tplCache[url] = b; return b; });
  }
  function tplData(ctx) {
    var d = {}, k;
    for (k in ctx.params || {}) { d[k] = ctx.params[k]; }
    for (k in ctx.doc || {}) { d[k] = ctx.doc[k]; }
    for (k in ctx.S) { d[k] = ctx.S[k]; }
    d.DOC = ctx.doc || {}; d.PARAM = ctx.params || {}; d.NOW = now(); d.TODAY = today();
    return d;
  }
  function tplParser(tag) {
    var parts = tag.split('|'), path = parts[0].trim(), f = parts[1] ? parts[1].trim() : null;
    return {
      get: function (scope, context) {
        if (path === '.') { return scope; }
        var keys = path.split('.'), list = (context && context.scopeList) ? context.scopeList.slice().reverse() : [scope];
        for (var i = 0; i < list.length; i++) {
          var v = list[i], ok = true;
          for (var j = 0; j < keys.length; j++) {
            if (Array.isArray(v) && j > 0) { v = v[0]; }
            if (v === null || v === undefined || typeof v !== 'object' || !(keys[j] in v)) { ok = false; break; }
            v = v[keys[j]];
          }
          if (ok) { return (f && !Array.isArray(v)) ? fmt(v, f) : v; }
        }
        return undefined;
      }
    };
  }
  function renderDocxTemplate(buf, ctx) {
    var zip = new window.PizZip(buf);
    var Dt = window.docxtemplater;
    var d = new Dt(zip, { paragraphLoop: true, linebreaks: true, parser: tplParser, nullGetter: function () { return ''; } });
    d.render(tplData(ctx));
    return Promise.resolve(d.getZip().generate({ type: 'arraybuffer', compression: 'DEFLATE' }));
  }

  /* ================================================================== datos */
  function normalize(data) {
    var S = {}, T = {};
    Object.keys(data || {}).forEach(function (n) {
      var src = data[n], cols = src.cols || [];
      T[n] = {};
      cols.forEach(function (c) { T[n][c.name] = c.type; });
      S[n] = (src.rows || []).map(function (r) {
        var o = {};
        cols.forEach(function (c, i) { o[c.name] = r[i]; });
        return o;
      });
    });
    return { S: S, T: T };
  }
  function contexts(norm, params) {
    var docs = norm.S.DOCS;
    if (!docs) { return [{ S: norm.S, T: norm.T, doc: {}, params: params }]; }
    var by = {};
    Object.keys(norm.S).forEach(function (n) {
      if (n === 'DOCS' || !Object.prototype.hasOwnProperty.call(norm.T[n], 'DOC_KEY')) { return; }
      var g = by[n] = {};
      norm.S[n].forEach(function (r) { var k = String(r.DOC_KEY); (g[k] = g[k] || []).push(r); });
    });
    return docs.map(function (d) {
      var S = {};
      Object.keys(norm.S).forEach(function (n) {
        S[n] = by[n] ? (by[n][String(d.DOC_KEY)] || []) : norm.S[n];
      });
      S.DOCS = [d];
      return { S: S, T: norm.T, doc: d, params: params };
    });
  }

  /* ================================================================== UI */
  function toast(txt) {
    var el = document.getElementById('nr-avance');
    if (!txt) { if (el) { el.remove(); } return; }
    if (!el) {
      el = document.createElement('div');
      el.id = 'nr-avance';
      el.setAttribute('role', 'status');
      el.style.cssText = 'position:fixed;right:24px;bottom:24px;z-index:1000;padding:14px 18px;border-radius:8px;' +
        'background:#1f4e79;color:#fff;font-size:13px;box-shadow:0 8px 24px rgba(0,0,0,.25);max-width:360px';
      document.body.appendChild(el);
    }
    el.innerHTML = '<span class="fa fa-spinner fa-anim-spin" aria-hidden="true"></span>&nbsp; ' +
      String(txt).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; });
  }
  function loaderOpen(msg) {
    var w = window.open('', '_blank');
    if (!w) { return null; }
    if (typeof window.cotLoader === 'function') {
      try { window.cotLoader(w); var h = w.document.getElementsByTagName('h1')[0]; if (h) { h.textContent = NRT('generating'); } } catch (e) {}
    } else {
      w.document.write('<!doctype html><html><head><meta charset="utf-8"><title>' + NRT('generating') + '…</title><style>' +
        'body{margin:0;height:100vh;display:flex;align-items:center;justify-content:center;font-family:system-ui,sans-serif;background:#f4f6f9;color:#1f4e79}' +
        '.b{text-align:center}.s{width:56px;height:56px;border:5px solid #d6e0ea;border-top-color:#1f4e79;border-radius:50%;animation:r 1s linear infinite;margin:0 auto 18px}' +
        '@keyframes r{to{transform:rotate(360deg)}}h1{font-size:20px;margin:0 0 6px}p{margin:0;color:#5b6b7b}</style></head>' +
        '<body><div class="b"><div class="s"></div><h1>' + NRT('generating') + '</h1><p id="msg"></p></div></body></html>');
      w.document.close();
    }
    loaderMsg(w, msg);
    return w;
  }
  function loaderMsg(w, msg) {
    if (!w || w.closed) { return; }
    try {
      if (typeof window.cotLoaderMsg === 'function') { window.cotLoaderMsg(w, msg); }
      else { var p = w.document.getElementById('msg'); if (p) { p.textContent = msg; } }
    } catch (e) {}
  }
  function download(data, name, mime) {
    var blob = data instanceof Blob ? data : new Blob([data], { type: mime || 'application/octet-stream' });
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = name;
    document.body.appendChild(a); a.click();
    setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 4000);
  }
  /* Guardar en el servidor: sube el archivo en base64 (trozos de 30 000 en f01) a un proceso AJAX de la aplicación.
     x01 = nombre, x02 = MIME, x03 = reporte, x04 = parámetros (JSON), x05 = tipo (pdf|xlsx|docx|zip).
     El proceso puede responder { "ok": false, "msg": "..." } para informar un error. */
  function saveServer(out, sv, info) {
    var mime = out.kind === 'zip' ? 'application/zip' : MIME[out.kind] || MIME.docx;
    var blob = out.data instanceof Blob ? out.data : new Blob([out.data], { type: mime });
    return new Promise(function (resolve, reject) {
      var fr = new FileReader();
      fr.onerror = function () { reject(new Error(NRT('readFile'))); };
      fr.onload = function () {
        var b = String(fr.result).replace(/^data:[^,]*,/, ''), parts = [], i;
        for (i = 0; i < b.length; i += 30000) { parts.push(b.substr(i, 30000)); }
        apex.server.process(sv.process, { x01: out.name, x02: mime, x03: info.report === undefined ? '' : String(info.report),
                                          x04: JSON.stringify(info.params || {}), x05: out.kind, f01: parts }, { dataType: 'json' })
          .then(function (r) {
            if (r && r.ok === false) { reject(new Error(r.msg || NRT('notSaved'))); return; }
            resolve(r || {});
          }, function (x, st, e) { reject(new Error(NRT('saveErr', e || st))); });
      };
      fr.readAsDataURL(blob);
    });
  }
  function fire(name, data) {
    try { if (window.apex && apex.event) { apex.event.trigger(document, 'novareport-' + name, data); } } catch (e) {}
  }
  function alertMsg(m) { if (window.apex && apex.message) { apex.message.alert(m); } else { window.alert(m); } }
  function okMsg(m) { if (window.apex && apex.message) { apex.message.showPageSuccess(m); } }

  /* ================================================================== generación */
  var MIME = { pdf: 'application/pdf', xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
               docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' };
  var EXT = { pdf: 'pdf', xlsx: 'xlsx', docx: 'docx', 'docx-template': 'docx' };

  function fileName(layout, ctx, f) {
    var n = tpl(layout.fileName || NRT('fileName'), ctx), ext = EXT[f];
    n = n.replace(/\.(pdf|xlsx|docx)$/i, '');
    return safeName(n) + '.' + ext;
  }
  function renderOne(f, layout, ctxs, opt) {
    if (f === 'pdf') { return renderPdf(layout, ctxs, opt.hooks, opt); }
    if (f === 'xlsx') { return renderXlsx(layout, ctxs, ctxs.length > 1, opt); }
    if (f === 'docx') { return renderDocx(layout, ctxs, opt); }
    if (f === 'docx-template') {
      return getTemplate(opt.templateUrl).then(function (b) { return renderDocxTemplate(b, ctxs[0]); });
    }
    return Promise.reject(new Error(NRT('fmtBad', f)));
  }

  /* Núcleo: recibe datos ya obtenidos (sirve también para pruebas sin APEX) */
  function build(opt, data) {
    var lay = parseLayout(opt.layout), o2 = {}, k;
    setLocale(lay, opt);
    for (k in opt) { o2[k] = opt[k]; }
    o2.layout = lay;
    return Promise.all([preloadImages(lay), preloadPdfs(lay, opt.format || 'pdf')]).then(function () { return buildCore(o2, data); });
  }
  function buildCore(opt, data) {
    var layout = parseLayout(opt.layout), formats = opt.format === 'all' ? ['pdf', 'xlsx', 'docx'] : [opt.format || 'pdf'];
    setLocale(layout, opt);
    var norm = normalize(data), ctxs = contexts(norm, opt.params || {});
    var output = opt.output || 'file';
    if (!ctxs.length) { return Promise.reject(new Error(opt.emptyMessage || layout.emptyMessage || NRT('noData'))); }
    if (layout.batch && layout.batch.maxDocs && ctxs.length > layout.batch.maxDocs) {
      return Promise.reject(new Error(NRT('batchMax', layout.batch.maxDocs)));
    }
    var single = (output === 'file' && ctxs.length === 1 && formats.length === 1) || (output === 'merge' && formats.length === 1 && formats[0] !== 'docx-template');
    if (single) {
      var f0 = formats[0];
      return renderOne(f0, layout, ctxs, opt).then(function (buf) {
        var nm = fileName(layout, ctxs[0], f0);
        if (ctxs.length > 1) {  /* merge: nombre del lote, no del primer documento */
          var mb = (layout.batch && (layout.batch.mergeName || layout.batch.zipName)) || layout.fileName || NRT('fileName');
          nm = fileName({ fileName: String(mb).replace(/\.zip$/i, '') }, { S: norm.S, T: norm.T, doc: {}, params: opt.params || {} }, f0);
        }
        return { kind: f0, data: buf, name: nm, count: ctxs.length };
      });
    }
    /* ZIP: un archivo por documento y formato */
    var zip = new window.JSZip(), files = 0, i = 0, chunk = (layout.batch && layout.batch.chunkSize) || 5;
    var gp = {}, k0;
    for (k0 in opt.params || {}) { gp[k0] = opt.params[k0]; }
    gp.FORMATO = formats.length > 1 ? 'todos' : ({ pdf: 'pdf', xlsx: 'excel', docx: 'word', 'docx-template': 'word' }[formats[0]]);
    var gctx = { S: norm.S, T: norm.T, doc: {}, params: gp }, names = {};
    function add(name, buf) {
      var n = name, k = 2;
      while (names[n.toLowerCase()]) { n = name.replace(/(\.[^.]+)$/, '_' + k + '$1'); k++; }
      names[n.toLowerCase()] = true;
      zip.file(n, buf); files++;
    }
    var start = Promise.resolve();
    var sm = layout.batch && layout.batch.summary;
    if (sm && output === 'zip') {
      start = formats.filter(function (f) { return f !== 'docx-template'; }).reduce(function (p, f) {
        return p.then(function () {
          var sl = sm.layout || { page: layout.page, footer: sm.footer || layout.footer, sections: sm.sections, xlsx: sm.xlsx, fileName: sm.fileName };
          if (!sl.fileName) { sl.fileName = sm.fileName || '00_resumen'; }
          return renderOne(f, sl, [gctx], opt).then(function (b) { add(fileName(sl, gctx, f), b); });
        });
      }, start);
    }
    return start.then(function () {
      return new Promise(function (resolve, reject) {
        function step() {
          var end = Math.min(i + chunk, ctxs.length), p = Promise.resolve();
          for (; i < end; i++) {
            (function (c) {
              formats.forEach(function (f) {
                p = p.then(function () { return renderOne(f, layout, [c], opt).then(function (b) { add(fileName(layout, c, f), b); }); });
              });
            })(ctxs[i]);
          }
          p.then(function () {
            if (opt.onProgress) { opt.onProgress(i, ctxs.length); }
            if (i < ctxs.length) { setTimeout(step, 0); return; }
            if (opt.onProgress) { opt.onProgress(-1, files); }
            zip.generateAsync({ type: opt.zipType || 'blob', compression: 'DEFLATE', compressionOptions: { level: 6 } }).then(function (z) {
              var zn = tpl((layout.batch && layout.batch.zipName) || NRT('zipName'), gctx);
              resolve({ kind: 'zip', data: z, name: safeName(/\.zip$/i.test(zn) ? zn : zn + '.zip'), count: ctxs.length, files: files });
            }, reject);
          }, reject);
        }
        setTimeout(step, 0);
      });
    });
  }

  function libsFor(formats, needZip) {
    var l = [];
    formats.forEach(function (f) { (NEEDS[f] || []).forEach(function (x) { if (l.indexOf(x) < 0) { l.push(x); } }); });
    if (needZip) { l.push('jszip'); }
    return l;
  }
  /* Librerías que pide el diseño: códigos QR y gráficos */
  function layoutLibs(layout) {
    var l = [];
    function scan(list) {
      (list || []).forEach(function (s) {
        if (!s) { return; }
        if (s.type === 'codigo' && String(s.kind || 'qr').toLowerCase() === 'qr' && l.indexOf('qrcode') < 0) { l.push('qrcode'); }
        if (s.type === 'grafico' && l.indexOf('chartjs') < 0) { l.push('chartjs'); }
        if (s.type === 'formulario' && l.indexOf('jszip') < 0) { l.push('jszip'); }   /* Word: controles de contenido */
        if (s.type === 'columnas') { (s.cols || []).forEach(scan); }
        if (SPLIT_TYPES[s.type]) { scan((s.fields || []).map(function (f) { return f && f.block; })); }
        if (s.type === 'grupo') { scan(s.sections); }
        if (s.type === 'tabla') { scan((s.columns || []).map(function (c) { return c && c.cell; })); }
      });
    }
    scan(layout.sections);
    var sm = layout.batch && layout.batch.summary;
    if (sm) { scan(sm.sections); if (sm.layout) { scan(sm.layout.sections); } }
    if (Array.isArray(layout.append) && layout.append.length) { l.push('pdflib'); }   /* 1.23: anexar PDFs */
    return l;
  }
  /* "@NOMBRE" se reemplaza por layout.defs.NOMBRE (reutilizar columnas, estilos, secciones) */
  /* 1.24: nombres de sección en inglés (alias); el motor trabaja con los nombres originales */
  var TYPE_EN = { table: 'tabla', cards: 'tarjetas', details: 'ficha', record: 'ficha', alert: 'alerta', text: 'texto', image: 'imagen',
                  chart: 'grafico', code: 'codigo', barcode: 'codigo', form: 'formulario', line: 'linea', columns: 'columnas',
                  group: 'grupo', space: 'espacio', spacer: 'espacio', pagebreak: 'salto', 'break': 'salto' };
  function resolveDefs(node, defs) {
    if (typeof node === 'string' && node.charAt(0) === '@' && defs && defs[node.substr(1)] !== undefined) {
      return resolveDefs(defs[node.substr(1)], defs);
    }
    if (Array.isArray(node)) {  /* "@X" dentro de un arreglo, si X es arreglo, se expande en su lugar */
      return node.reduce(function (acc, x) {
        var isRef = typeof x === 'string' && x.charAt(0) === '@' && defs && Array.isArray(defs[x.substr(1)]);
        var v = resolveDefs(x, defs);
        return isRef ? acc.concat(v) : acc.concat([v]);
      }, []);
    }
    if (node && typeof node === 'object') {
      var o = {};
      Object.keys(node).forEach(function (k) {
        o[k] = k === 'defs' ? node[k] : resolveDefs(node[k], defs);
        if (k === 'type' && typeof o[k] === 'string' && Object.prototype.hasOwnProperty.call(TYPE_EN, o[k].toLowerCase())) { o[k] = TYPE_EN[o[k].toLowerCase()]; }
      });
      return o;
    }
    return node;
  }
  function parseLayout(v) {
    var o;
    if (v && typeof v === 'object') { o = v; }
    else {
      var s = String(v || '').trim();
      if (s.charAt(0) === '{') { o = JSON.parse(s); }
      else {
        /* Referencia a una variable global: p. ej. misLayouts.planPdf */
        o = s.split('.').reduce(function (a, k) { return a ? a[k] : undefined; }, window);
        if (!o) { throw new Error(NRT('layoutNF', s)); }
      }
    }
    return resolveDefs(o, o.defs);
  }

  /* Ítems a enviar: arreglo, selector jQuery ('#P5_A,#P5_B') o lista de nombres ('P5_A,P5_B', atributo del plugin) */
  function itemsOf(v) {
    if (!v) { return undefined; }
    if (Array.isArray(v) || typeof v !== 'string' || /[#.\[]/.test(v)) { return v; }
    var a = v.split(',').map(function (x) { return x.trim(); }).filter(Boolean);
    return a.length ? a : undefined;
  }
  /* ------------------------------------------------------------------ vista previa (1.25)
     Salida "preview": el documento se arma como "Un solo archivo con todos los documentos" y se muestra en un diálogo
     de APEX, sin descargarlo. PDF con el visor del navegador; Word con docx-preview; Excel con un lector propio
     (valores con su formato, negrita, colores, alineación, anchos y celdas combinadas). Word y Excel se pintan en un
     iframe con sandbox sin scripts. Con formato "all" el diálogo trae una pestaña por formato. */
  var PV = { maxRows: 5000, maxCols: 200, width: 1100 };
  var PV_FRAME_CSS =
    'html,body{margin:0;padding:0}' +
    'body{font:13px/1.4 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:#1f2328;background:#e5e7eb}' +
    '.docx-wrapper{background:transparent!important;padding:16px!important}' +
    '.docx-wrapper>section.docx{box-shadow:0 1px 4px rgba(0,0,0,.25)!important;margin-bottom:16px!important;max-width:100%}' +
    'table.nrp-grid{border-collapse:collapse;background:#fff;font-size:12px;table-layout:fixed}' +
    'table.nrp-grid td,table.nrp-grid th{border:1px solid #d7dbe0;padding:2px 6px;white-space:pre-wrap;vertical-align:bottom;overflow:hidden;overflow-wrap:anywhere}' +
    'table.nrp-grid th{background:#eef0f3;color:#57606a;font-weight:600;text-align:center;position:sticky;top:0;z-index:2}' +
    'table.nrp-grid th.nrp-row{position:sticky;left:0;top:auto;z-index:1;width:36px}' +
    'table.nrp-grid th.nrp-corner{left:0;z-index:3;width:36px}' +
    '.nrp-empty{padding:32px;text-align:center;color:#57606a}';
  var PV_CSS =
    '.nrp-dialog .ui-dialog-content.nrp{display:flex;flex-direction:column;padding:0;overflow:hidden}' +
    '.nrp-bar{display:flex;align-items:center;gap:8px;flex:none;min-height:44px;padding:6px 12px;box-sizing:border-box;' +
      'border-bottom:1px solid var(--ut-component-border-color,#d7dbe0);background:var(--ut-region-background-color,#fff)}' +
    '.nrp-tabs{display:flex;gap:4px;flex:0 1 auto;min-width:0;overflow-x:auto}' +
    '.nrp-tabs.nrp-sheets{flex:1 1 auto}' +
    '.nrp-tabs.nrp-fmts:not(:empty){padding-right:8px;margin-right:4px;border-right:1px solid var(--ut-component-border-color,#d7dbe0)}' +
    '.nrp-tab{flex:none;max-width:220px;padding:5px 12px;border:1px solid transparent;border-radius:4px;background:transparent;' +
      'color:var(--ut-component-text-default-color,#1f2328);font:inherit;font-size:12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;cursor:pointer}' +
    '.nrp-tab:hover{background:var(--ut-component-highlight-background-color,rgba(0,0,0,.05))}' +
    '.nrp-tab.is-active{border-color:var(--ut-component-border-color,#d7dbe0);background:var(--ut-palette-primary-shade,rgba(5,114,206,.1));font-weight:600}' +
    '.nrp-info{flex:none;color:var(--ut-component-text-muted-color,#57606a);font-size:12px;white-space:nowrap}' +
    '.nrp-dl{flex:none;margin-left:auto}' +
    '.nrp-body{position:relative;flex:1 1 auto;min-height:0;background:#e5e7eb}' +
    '.nrp-frame{display:block;width:100%;height:100%;border:0;background:#fff}' +
    '.nrp.is-moving .nrp-frame{pointer-events:none}' +
    '.nrp-msg{padding:48px 24px;text-align:center;color:var(--ut-component-text-muted-color,#57606a)}' +
    '.nrp-body.is-loading::after{content:"";position:absolute;left:50%;top:50%;width:32px;height:32px;margin:-16px 0 0 -16px;' +
      'border:3px solid rgba(0,0,0,.15);border-top-color:rgba(0,0,0,.55);border-radius:50%;animation:nrp-spin .8s linear infinite}' +
    '@keyframes nrp-spin{to{transform:rotate(360deg)}}';

  /* docx-preview se evalúa como módulo CommonJS: su envoltorio UMD dejaría window.docx encima de la librería docx que
     genera los Word. */
  var pvMods = {};
  function loadModule(url) {
    if (!pvMods[url]) {
      pvMods[url] = fetch(imgUrl(url), { credentials: 'same-origin' }).then(function (r) {
        if (!r.ok) { throw new Error(NRT('libLoad', url)); }
        return r.text();
      }).then(function (src) {
        var module = { exports: {} };
        /* jshint evil:true */
        (new Function('module', 'exports', 'require', 'define', src)).call(window, module, module.exports, function (n) {
          return n === 'jszip' ? window.JSZip : undefined;
        }, undefined);
        return module.exports;
      }, function (e) { throw new Error(NRT('libLoad', url) + (e && e.message ? ' (' + e.message + ')' : '')); });
      pvMods[url].catch(function () { delete pvMods[url]; });
    }
    return pvMods[url];
  }
  function pvEl(doc, tag, cls, text) {
    var e = doc.createElement(tag);
    if (cls) { e.className = cls; }
    if (text !== undefined && text !== null) { e.textContent = text; }
    return e;
  }
  function pvCss() {
    if (document.getElementById('nrp-css')) { return; }
    var s = pvEl(document, 'style');
    s.id = 'nrp-css';
    s.textContent = PV_CSS + MAIL_CSS;
    document.head.appendChild(s);
  }
  function pvFrame(host) {
    return new Promise(function (resolve) {
      var f = pvEl(document, 'iframe', 'nrp-frame');
      f.setAttribute('sandbox', 'allow-same-origin');
      f.setAttribute('title', NRT('pvTitle'));
      f.addEventListener('load', function () { resolve(f.contentDocument); }, { once: true });
      f.srcdoc = '<!doctype html><html><head><meta charset="utf-8"><style>' + PV_FRAME_CSS + '</style></head><body></body></html>';
      host.appendChild(f);
    });
  }

  /* ---------- Excel: lector sobre JSZip */
  var PV_FMT = {
    1: '0', 2: '0.00', 3: '#,##0', 4: '#,##0.00', 9: '0%', 10: '0.00%', 11: '0.00E+00',
    14: 'dd/mm/yyyy', 15: 'd-mmm-yy', 16: 'd-mmm', 17: 'mmm-yy', 18: 'h:mm', 19: 'h:mm:ss', 20: 'h:mm', 21: 'h:mm:ss',
    22: 'dd/mm/yyyy h:mm', 37: '#,##0', 38: '#,##0', 39: '#,##0.00', 40: '#,##0.00', 45: 'mm:ss', 46: '[h]:mm:ss', 49: '@'
  };
  function pvXml(t) { return new DOMParser().parseFromString(t, 'application/xml'); }
  function pvText(zip, p) { var f = zip.file(p); return f ? f.async('string') : Promise.resolve(null); }
  function pvKids(n, name) {
    var out = [], c = n ? n.firstElementChild : null;
    while (c) { if (c.localName === name) { out.push(c); } c = c.nextElementSibling; }
    return out;
  }
  function pvKid(n, name) { return pvKids(n, name)[0] || null; }
  function pvCol(ref) {
    var n = 0, i, c;
    for (i = 0; i < ref.length; i++) { c = ref.charCodeAt(i); if (c < 65 || c > 90) { break; } n = n * 26 + (c - 64); }
    return n - 1;
  }
  function pvColName(i) {
    var s = ''; i += 1;
    while (i > 0) { s = String.fromCharCode(65 + ((i - 1) % 26)) + s; i = Math.floor((i - 1) / 26); }
    return s;
  }
  function pv2(n) { return (n < 10 ? '0' : '') + n; }
  function pvKind(code) {
    if (!code || /^general$/i.test(code)) { return 'general'; }
    if (code === '@') { return 'text'; }
    var c = code.replace(/"[^"]*"/g, '').replace(/\\./g, '').replace(/\[[^\]]*\]/g, function (m) { return /^\[(h+|m+|s+)\]$/i.test(m) ? 'h' : ''; });
    if (/[dyhs]/i.test(c) || (/m/i.test(c) && !/[0#]/.test(c))) { return 'date'; }
    return 'number';
  }
  function pvDate(serial, code, d1904) {
    var d = new Date(Math.round((serial + (d1904 ? 1462 : 0) - 25569) * 86400000)),
        c = (code || '').replace(/"[^"]*"/g, '').toLowerCase(), hasTime = /h|s/.test(c),
        hasDate = /d|y/.test(c) || (/m/.test(c) && !hasTime), out = [], mon = NRT('months').split(',');
    if (isNaN(d.getTime())) { return String(serial); }
    if (hasDate || !hasTime) {
      out.push(/mmm/.test(c) ? pv2(d.getUTCDate()) + '-' + mon[d.getUTCMonth()] + '-' + d.getUTCFullYear()
                             : pv2(d.getUTCDate()) + '/' + pv2(d.getUTCMonth() + 1) + '/' + d.getUTCFullYear());
    }
    if (hasTime) { out.push(pv2(d.getUTCHours()) + ':' + pv2(d.getUTCMinutes()) + (/s/.test(c) ? ':' + pv2(d.getUTCSeconds()) : '')); }
    return out.join(' ');
  }
  function pvNumber(n, code) {
    var secs = (code || '').split(';'), neg = n < 0 && secs.length > 1 && secs[1] !== '', sec = neg ? secs[1] : secs[0],
        lit = /"([^"]*)"/.exec(sec), pre = '', post = '', m, dec, grp, pct, s;
    if (lit) { if (sec.indexOf(lit[0]) === 0) { pre = lit[1]; } else { post = lit[1]; } }
    sec = sec.replace(/"[^"]*"/g, '').replace(/\\./g, '').replace(/\[[^\]]*\]/g, '').replace(/_./g, '');
    pct = sec.indexOf('%') >= 0;
    m = /\.([0#?]+)/.exec(sec); dec = m ? m[1].length : 0; grp = /[#0],[#0]/.test(sec);
    if (/e\+/i.test(sec)) { return n.toExponential(dec); }
    if (/^[^0#?]*\$/.test(sec)) { pre = pre || '$'; }
    if (pct) { n = n * 100; }
    s = Math.abs(n).toLocaleString('en-US', { minimumFractionDigits: dec, maximumFractionDigits: dec, useGrouping: grp });
    if (n < 0) {
      if (!neg) { s = '-' + s; }
      else if (/\(/.test(sec)) { s = '(' + s + ')'; }
      else if (/-/.test(sec)) { s = '-' + s; }
    }
    return pre + s + (pct ? '%' : '') + post;
  }
  function pvRgb(n) {
    var v = n && n.getAttribute('rgb');
    return v && /^[0-9A-F]{8}$/i.test(v) ? '#' + v.substr(2) : (v && /^[0-9A-F]{6}$/i.test(v) ? '#' + v : null);
  }
  function pvBook(data) {
    var book = { sheets: [], shared: [], xf: [], date1904: false, zip: null };
    return window.JSZip.loadAsync(data).then(function (zip) {
      book.zip = zip;
      return Promise.all(['xl/workbook.xml', 'xl/_rels/workbook.xml.rels', 'xl/sharedStrings.xml', 'xl/styles.xml'].map(function (p) { return pvText(zip, p); }));
    }).then(function (p) {
      if (!p[0]) { throw new Error('xlsx: xl/workbook.xml'); }
      var wb = pvXml(p[0]).documentElement, rels = {};
      if (p[1]) {
        pvKids(pvXml(p[1]).documentElement, 'Relationship').forEach(function (r) {
          var tg = r.getAttribute('Target') || '';
          rels[r.getAttribute('Id')] = tg.charAt(0) === '/' ? tg.slice(1) : 'xl/' + tg;
        });
      }
      book.date1904 = /^(1|true)$/.test((pvKid(wb, 'workbookPr') || wb).getAttribute('date1904') || '');
      pvKids(pvKid(wb, 'sheets'), 'sheet').forEach(function (s) {
        var rid = s.getAttributeNS('http://schemas.openxmlformats.org/officeDocument/2006/relationships', 'id') || s.getAttribute('r:id');
        if ((s.getAttribute('state') || 'visible') === 'visible' && rels[rid] && /worksheets\//.test(rels[rid])) {
          book.sheets.push({ name: s.getAttribute('name'), path: rels[rid] });
        }
      });
      if (p[2]) {
        pvKids(pvXml(p[2]).documentElement, 'si').forEach(function (si) {
          var s = '', tn = pvKid(si, 't');
          if (tn) { s = tn.textContent; }
          pvKids(si, 'r').forEach(function (r) { var x = pvKid(r, 't'); if (x) { s += x.textContent; } });
          book.shared.push(s);
        });
      }
      if (p[3]) {
        var st = pvXml(p[3]).documentElement, fmts = {}, fonts = [], fills = [];
        pvKids(pvKid(st, 'numFmts'), 'numFmt').forEach(function (f) { fmts[f.getAttribute('numFmtId')] = f.getAttribute('formatCode'); });
        pvKids(pvKid(st, 'fonts'), 'font').forEach(function (f) {
          var sz = pvKid(f, 'sz');
          fonts.push({ b: !!pvKid(f, 'b'), i: !!pvKid(f, 'i'), u: !!pvKid(f, 'u'), color: pvRgb(pvKid(f, 'color')),
                       size: sz ? parseFloat(sz.getAttribute('val')) : null });
        });
        pvKids(pvKid(st, 'fills'), 'fill').forEach(function (f) {
          var pf = pvKid(f, 'patternFill');
          fills.push(pf && pf.getAttribute('patternType') === 'solid' ? pvRgb(pvKid(pf, 'fgColor')) : null);
        });
        pvKids(pvKid(st, 'cellXfs'), 'xf').forEach(function (x) {
          var id = x.getAttribute('numFmtId') || '0', al = pvKid(x, 'alignment');
          book.xf.push({ fmt: fmts[id] || PV_FMT[id] || 'General', font: fonts[+(x.getAttribute('fontId') || 0)] || {},
                         fill: fills[+(x.getAttribute('fillId') || 0)] || null,
                         h: al && al.getAttribute('horizontal'), wrap: !!(al && al.getAttribute('wrapText') === '1') });
        });
      }
      return book;
    });
  }
  function pvSheet(book, sheet) {
    return pvText(book.zip, sheet.path).then(function (text) {
      var d = { rows: [], merges: {}, covered: {}, cols: 0, widths: {}, truncated: false }, root, i, r, rIdx, last = -1;
      if (!text) { return d; }
      root = pvXml(text).documentElement;
      pvKids(pvKid(root, 'cols'), 'col').forEach(function (c) {
        var a = +c.getAttribute('min'), b = Math.min(+c.getAttribute('max'), PV.maxCols), w = parseFloat(c.getAttribute('width'));
        for (i = a; i <= b && !isNaN(w); i++) { d.widths[i - 1] = Math.round(w * 7 + 5); }
      });
      var rows = pvKids(pvKid(root, 'sheetData'), 'row');
      for (i = 0; i < rows.length; i++) {
        r = rows[i];
        rIdx = parseInt(r.getAttribute('r'), 10);
        rIdx = isNaN(rIdx) ? last + 1 : rIdx - 1;
        if (rIdx >= PV.maxRows) { d.truncated = true; break; }
        last = rIdx;
        d.rows[rIdx] = pvRow(book, r, d);
      }
      pvKids(pvKid(root, 'mergeCells'), 'mergeCell').forEach(function (m) {
        var p = (m.getAttribute('ref') || '').split(':'), a, b, r1, c1, r2, c2, x, y;
        if (p.length !== 2) { return; }
        a = /^([A-Z]+)(\d+)$/.exec(p[0]); b = /^([A-Z]+)(\d+)$/.exec(p[1]);
        if (!a || !b) { return; }
        r1 = +a[2] - 1; c1 = pvCol(a[1]); r2 = Math.min(+b[2] - 1, PV.maxRows - 1); c2 = Math.min(pvCol(b[1]), PV.maxCols - 1);
        if (r1 > r2 || c1 > c2) { return; }
        d.merges[r1 + ',' + c1] = { rs: r2 - r1 + 1, cs: c2 - c1 + 1 };
        for (y = r1; y <= r2; y++) { for (x = c1; x <= c2; x++) { if (y !== r1 || x !== c1) { d.covered[y + ',' + x] = true; } } }
        d.cols = Math.max(d.cols, c2 + 1);
      });
      return d;
    });
  }
  function pvRow(book, rowEl, d) {
    var cells = [], next = 0;
    pvKids(rowEl, 'c').forEach(function (c) {
      var ref = c.getAttribute('r'), ci = ref ? pvCol(ref) : next, type = c.getAttribute('t') || 'n',
          vEl = pvKid(c, 'v'), raw = vEl ? vEl.textContent : null, xf = book.xf[parseInt(c.getAttribute('s') || '0', 10)] || { fmt: 'General', font: {} },
          kind, n, out = null, num = false, is;
      next = ci + 1;
      if (ci < 0 || ci >= PV.maxCols) { return; }
      if (type === 's') { out = raw === null ? null : book.shared[parseInt(raw, 10)]; }
      else if (type === 'inlineStr') { is = pvKid(c, 'is'); out = is ? is.textContent : null; }
      else if (type === 'b') { out = raw === '1' ? NRT('yes') : NRT('no'); }
      else if (type === 'str' || type === 'e') { out = raw; }
      else if (raw !== null && raw !== '') {
        n = Number(raw); kind = pvKind(xf.fmt);
        if (isNaN(n) || kind === 'text') { out = raw; }
        else if (kind === 'date') { out = pvDate(n, xf.fmt, book.date1904); }
        else if (kind === 'number') { out = pvNumber(n, xf.fmt); num = true; }
        else { out = String(parseFloat(n.toPrecision(15))); num = true; }
      }
      var styled = xf.fill || xf.font.b || xf.font.i || xf.font.color || xf.h;
      if ((out !== null && out !== undefined && out !== '') || styled) {
        cells[ci] = { v: out === null || out === undefined ? '' : String(out), num: num, xf: xf };
        d.cols = Math.max(d.cols, ci + 1);
      }
    });
    return cells;
  }
  function pvGrid(doc, d) {
    var body = doc.body, table, tr, r, c, cell, td, m, x, n = d.rows.length, cg, col;
    body.textContent = '';
    if (!n || !d.cols) { body.appendChild(pvEl(doc, 'div', 'nrp-empty', NRT('pvEmpty'))); return; }
    table = pvEl(doc, 'table', 'nrp-grid');
    cg = pvEl(doc, 'colgroup');
    col = pvEl(doc, 'col'); col.style.width = '36px'; cg.appendChild(col);
    for (c = 0; c < d.cols; c++) { col = pvEl(doc, 'col'); col.style.width = (d.widths[c] || 69) + 'px'; cg.appendChild(col); }
    table.appendChild(cg);
    tr = pvEl(doc, 'tr');
    tr.appendChild(pvEl(doc, 'th', 'nrp-corner'));
    for (c = 0; c < d.cols; c++) { tr.appendChild(pvEl(doc, 'th', null, pvColName(c))); }
    table.appendChild(tr);
    for (r = 0; r < n; r++) {
      tr = pvEl(doc, 'tr');
      tr.appendChild(pvEl(doc, 'th', 'nrp-row', r + 1));
      for (c = 0; c < d.cols; c++) {
        if (d.covered[r + ',' + c]) { continue; }
        cell = d.rows[r] ? d.rows[r][c] : null;
        td = pvEl(doc, 'td', null, cell ? cell.v : '');
        if (cell) {
          x = cell.xf;
          td.style.textAlign = x.h && /^(left|center|right)$/.test(x.h) ? x.h : (cell.num ? 'right' : '');
          if (cell.num && !x.wrap) { td.style.whiteSpace = 'nowrap'; }
          if (x.fill) { td.style.background = x.fill; }
          if (x.font.b) { td.style.fontWeight = '700'; }
          if (x.font.i) { td.style.fontStyle = 'italic'; }
          if (x.font.u) { td.style.textDecoration = 'underline'; }
          if (x.font.color) { td.style.color = x.font.color; }
          if (x.font.size && x.font.size !== 11) { td.style.fontSize = Math.round(x.font.size * 12 / 11) + 'px'; }
        }
        m = d.merges[r + ',' + c];
        if (m) { if (m.rs > 1) { td.rowSpan = Math.min(m.rs, n - r); } if (m.cs > 1) { td.colSpan = m.cs; } }
        tr.appendChild(td);
      }
      table.appendChild(tr);
    }
    body.appendChild(table);
  }

  /* ---------- diálogo */
  function pvBlob(out) {
    var k = out.kind === 'docx-template' ? 'docx' : out.kind;
    return out.data instanceof Blob ? out.data : new Blob([out.data], { type: MIME[k] || 'application/octet-stream' });
  }
  var PV_LABEL = { pdf: 'PDF', xlsx: 'Excel', docx: 'Word', 'docx-template': 'Word' };
  var PV_RENDER = {
    pdf: function (v, blob) {
      var f = pvEl(document, 'iframe', 'nrp-frame');
      f.setAttribute('title', v.name);
      f.src = v.url(new Blob([blob], { type: MIME.pdf }));
      v.body.appendChild(f);
    },
    docx: function (v, blob) {
      return ensure(['jszip']).then(function () { return loadModule(LIBS.docxpreview.url); }).then(function (dp) {
        return pvFrame(v.body).then(function (doc) {
          /* docx-preview vacía el contenedor de estilos: se le da uno propio para conservar los del marco */
          var styles = pvEl(doc, 'div'), content = pvEl(doc, 'div');
          doc.body.appendChild(styles); doc.body.appendChild(content);
          return dp.renderAsync(blob, content, styles, { inWrapper: true, useBase64URL: true, ignoreLastRenderedPageBreak: true, experimental: false });
        });
      });
    },
    xlsx: function (v, blob) {
      var book, doc;
      function show(i) {
        Array.prototype.forEach.call(v.sheets.children, function (b, n) {
          b.classList.toggle('is-active', n === i); b.setAttribute('aria-selected', n === i ? 'true' : 'false');
        });
        return pvSheet(book, book.sheets[i]).then(function (d) {
          pvGrid(doc, d);
          v.info.textContent = d.truncated ? NRT('pvTrunc', PV.maxRows) : '';
        });
      }
      return ensure(['jszip']).then(function () { return pvBook(blob); }).then(function (b) {
        book = b;
        if (!book.sheets.length) { throw new Error('xlsx'); }
        return pvFrame(v.body);
      }).then(function (d) {
        doc = d;
        if (book.sheets.length > 1) {
          book.sheets.forEach(function (s, i) {
            var b = pvEl(document, 'button', 'nrp-tab', s.name);
            b.type = 'button'; b.setAttribute('role', 'tab');
            b.addEventListener('click', function () { show(i); });
            v.sheets.appendChild(b);
          });
        }
        return show(0);
      });
    }
  };
  function previewOpen(items, mo) {
    var $ = window.apex && apex.jQuery;
    if (!$ || !$.fn || !$.fn.dialog) {   /* sin diálogo de APEX: PDF en pestaña nueva, el resto se descarga */
      items.forEach(function (o) {
        if (o.kind === 'pdf') { window.open(URL.createObjectURL(pvBlob(o)), '_blank'); } else { download(pvBlob(o), o.name); }
      });
      return null;
    }
    pvCss();
    var urls = [], cur = 0, v = {},
        root = pvEl(document, 'div', 'nrp'), bar = pvEl(document, 'div', 'nrp-bar'),
        fmts = pvEl(document, 'div', 'nrp-tabs nrp-fmts'),
        dl = pvEl(document, 'button', 't-Button t-Button--small t-Button--iconLeft nrp-dl');
    v.sheets = pvEl(document, 'div', 'nrp-tabs nrp-sheets');
    v.info = pvEl(document, 'span', 'nrp-info');
    v.body = pvEl(document, 'div', 'nrp-body');
    v.url = function (b) { var u = URL.createObjectURL(b); urls.push(u); return u; };
    fmts.setAttribute('role', 'tablist'); v.sheets.setAttribute('role', 'tablist');
    dl.type = 'button';
    dl.appendChild(pvEl(document, 'span', 't-Icon t-Icon--left fa fa-download'));
    dl.appendChild(pvEl(document, 'span', 't-Button-label', NRT('pvDownload')));
    dl.addEventListener('click', function () { download(pvBlob(items[cur]), items[cur].name); });
    bar.appendChild(fmts); bar.appendChild(v.sheets); bar.appendChild(v.info);
    /* 1.26: enviar por correo (atributo "Send by Email" de la acción) */
    if (mo && mailFields(mo.email) && mo.ajaxIdentifier && apex.server) {
      var mb = pvEl(document, 'button', 't-Button t-Button--small t-Button--iconLeft nrp-mail');
      mb.type = 'button';
      mb.appendChild(pvEl(document, 'span', 't-Icon t-Icon--left fa fa-envelope-o'));
      mb.appendChild(pvEl(document, 'span', 't-Button-label', NRT('mailBtn')));
      mb.addEventListener('click', function () { mailOpen(items, cur, mo); });
      bar.appendChild(mb);
    }
    bar.appendChild(dl);
    root.appendChild(bar); root.appendChild(v.body);

    function show(i) {
      var o = items[i], kind = o.kind === 'docx-template' ? 'docx' : o.kind;
      cur = i; v.name = o.name;
      Array.prototype.forEach.call(fmts.children, function (b, n) {
        b.classList.toggle('is-active', n === i); b.setAttribute('aria-selected', n === i ? 'true' : 'false');
      });
      v.body.textContent = ''; v.sheets.textContent = ''; v.info.textContent = '';
      if (v.$d) { v.$d.dialog('option', 'title', o.name); }
      v.body.classList.add('is-loading');
      return Promise.resolve().then(function () { return PV_RENDER[kind](v, pvBlob(o)); }).catch(function (e) {
        if (window.console) { console.error('novaReport preview', e); }
        v.body.textContent = ''; v.sheets.textContent = '';
        v.body.appendChild(pvEl(document, 'div', 'nrp-msg', NRT('pvError')));
      }).then(function () { v.body.classList.remove('is-loading'); });
    }
    if (items.length > 1) {
      items.forEach(function (o, i) {
        var b = pvEl(document, 'button', 'nrp-tab', PV_LABEL[o.kind] || o.kind);
        b.type = 'button'; b.setAttribute('role', 'tab'); b.title = o.name;
        b.addEventListener('click', function () { if (i !== cur) { show(i); } });
        fmts.appendChild(b);
      });
    }
    function lock(on) { root.classList.toggle('is-moving', on); }
    v.$d = $(root).dialog({
      modal: true, title: items[0].name, dialogClass: 'nrp-dialog',
      width: Math.min(window.innerWidth - 40, PV.width), height: Math.max(window.innerHeight - 40, 320),
      resizeStart: function () { lock(true); }, resizeStop: function () { lock(false); },
      dragStart: function () { lock(true); }, dragStop: function () { lock(false); },
      close: function () { urls.forEach(function (u) { URL.revokeObjectURL(u); }); $(root).dialog('destroy').remove(); fire('preview-close', {}); }
    });
    show(0);
    return v;
  }
  /* Arma un archivo por formato con todos los documentos (Word con plantilla: uno por documento; si hay varios, ZIP) */
  function buildPreview(opt, data) {
    var formats = opt.format === 'all' ? ['pdf', 'xlsx', 'docx'] : [opt.format || 'pdf'];
    return formats.reduce(function (p, f) {
      return p.then(function (list) {
        var o2 = {}, k;
        for (k in opt) { o2[k] = opt[k]; }
        o2.format = f; o2.output = f === 'docx-template' ? 'file' : 'merge';
        return build(o2, data).then(function (out) { list.push(out); return list; });
      });
    }, Promise.resolve([])).then(function (list) {
      return list.length === 1 ? list[0] : { kind: 'multi', items: list, name: list[0].name, count: list[0].count };
    });
  }

  /* ------------------------------------------------------------------ enviar por correo desde la vista previa (1.26)
     Atributo "Send by Email" de la acción: none | to | to_cc | to_cc_bcc. Activo, el diálogo de vista previa trae el
     botón "Enviar por correo": un formulario con Para (y CC / CCO según el atributo), Asunto y Mensaje. El archivo que se
     está viendo (o todos los formatos, con "all") sube en base64 (trozos de 30 000 en f01..f03) al callback AJAX del
     plugin, que lo envía con APEX_MAIL. El servidor vuelve a validar el atributo, los destinatarios, el tipo y el tamaño.
     No se configura desde el diseño (JSON): solo en la acción. */
  var MAIL = { modes: { to: ['to'], to_cc: ['to', 'cc'], to_cc_bcc: ['to', 'cc', 'bcc'] }, maxRcpt: 50, maxMB: 20, maxBody: 4000 };
  var MAIL_CSS =
    '.nrp-mail{flex:none;margin-left:auto}.nrp-mail+.nrp-dl{margin-left:0}' +
    '.nrp-mail-dialog .ui-dialog-content.nrp-mail-form{padding:20px 24px 8px!important;overflow:auto}' +
    '.nrp-mail-form{display:flex;flex-direction:column;gap:14px;padding:20px 24px 8px;box-sizing:border-box}' +
    '.nrp-mail-row{display:flex;flex-direction:column;gap:6px}' +
    '.nrp-mail-row label{font-size:12px;font-weight:600;color:var(--ut-component-text-muted-color,#57606a)}' +
    '.nrp-mail-in{width:100%;box-sizing:border-box;min-height:36px;padding:7px 10px;border:1px solid var(--ut-field-border-color,#c8ccd1);' +
      'border-radius:6px;font:inherit;font-size:13px;background:var(--ut-field-background-color,#fff);color:inherit;outline:0;' +
      'transition:border-color .15s,box-shadow .15s}' +
    '.nrp-mail-in:focus{border-color:var(--ut-palette-primary,#0572ce);box-shadow:0 0 0 3px rgba(5,114,206,.15)}' +
    '.nrp-mail-in:disabled{opacity:.6}' +
    'textarea.nrp-mail-in{resize:vertical;min-height:110px;line-height:1.45}' +
    '.nrp-mail-hint{margin-top:-8px;font-size:11px;color:var(--ut-component-text-muted-color,#57606a)}' +
    '.nrp-mail-foot{display:flex;flex-direction:column;gap:8px;padding:12px 14px;border-radius:6px;' +
      'background:var(--ut-component-highlight-background-color,#f4f6f8)}' +
    '.nrp-mail-att{display:flex;gap:8px;align-items:flex-start;font-size:12px;color:var(--ut-component-text-default-color,#1f2328);overflow-wrap:anywhere}' +
    '.nrp-mail-att .fa{margin-top:2px;color:var(--ut-component-text-muted-color,#57606a)}' +
    '.nrp-mail-all{display:flex;align-items:center;gap:8px;font-size:12px;cursor:pointer}' +
    '.nrp-mail-err{display:flex;gap:8px;align-items:flex-start;padding:10px 12px;border:1px solid #f1b8b4;border-radius:6px;' +
      'background:#fdecea;color:#a1261b;font-size:12px;line-height:1.4}.nrp-mail-err:empty{display:none}' +
    '.nrp-mail-dialog .ui-dialog-buttonpane{padding:12px 24px 16px;border-top:1px solid var(--ut-component-border-color,#e1e4e8);margin-top:12px}';
  var mailSeq = 0;
  /* Lista de direcciones: separadas por coma, punto y coma, espacio o salto de línea */
  function mailList(s) { return String(s || '').split(/[,;\s]+/).filter(Boolean); }
  function mailOk(a) { return /^[^@\s<>,;"'()[\]\\]+@[^@\s<>,;"'()[\]\\]+\.[A-Za-z]{2,}$/.test(String(a)); }
  function mailFields(mode) { return MAIL.modes[mode] || null; }
  function mailB64(blob) {
    return new Promise(function (resolve, reject) {
      var fr = new FileReader();
      fr.onerror = function () { reject(new Error(NRT('readFile'))); };
      fr.onload = function () {
        var b = String(fr.result).replace(/^data:[^,]*,/, ''), parts = [], i;
        for (i = 0; i < b.length; i += 30000) { parts.push(b.substr(i, 30000)); }
        resolve(parts);
      };
      fr.readAsDataURL(blob);
    });
  }
  /* x05 = EMAIL, x04 = idioma, x01 = { to, cc, bcc, subject, body, files: [{ name, kind }] }, f01..f03 = archivos */
  function mailSend(list, f, ajaxId) {
    return Promise.all(list.map(function (o) { return mailB64(pvBlob(o)); })).then(function (parts) {
      var q = { x05: 'EMAIL', x04: LANG, x01: JSON.stringify({ to: f.to, cc: f.cc || '', bcc: f.bcc || '', subject: f.subject, body: f.body,
                files: list.map(function (o) { return { name: o.name, kind: o.kind === 'docx-template' ? 'docx' : o.kind }; }) }) };
      parts.forEach(function (p, i) { q['f0' + (i + 1)] = p; });
      return new Promise(function (resolve, reject) {
        apex.server.plugin(ajaxId, q, { dataType: 'json' }).then(function (r) {
          if (!r || !r.ok) { reject(new Error((r && r.msg) || NRT('mailFail'))); return; }
          resolve(r);
        }, function (x, s, e) { reject(new Error(NRT('commErr', e || s))); });
      });
    });
  }
  function mailOpen(items, cur, mo) {
    var $ = apex.jQuery, fields = mailFields(mo.email), o = items[cur], inp = {}, all = null, busyM = false, $d;
    var form = pvEl(document, 'form', 'nrp-mail-form'), err = pvEl(document, 'div', 'nrp-mail-err'), seq = ++mailSeq;
    form.setAttribute('novalidate', '');
    err.setAttribute('role', 'alert');
    form.appendChild(err);   /* el error va arriba: siempre visible */
    function row(key, label, el) {
      var w = pvEl(document, 'div', 'nrp-mail-row'), l = pvEl(document, 'label', null, label);
      el.id = 'nrp-mail-' + seq + '-' + key; l.htmlFor = el.id;
      w.appendChild(l); w.appendChild(el); form.appendChild(w);
      return el;
    }
    fields.forEach(function (k) {
      var e = pvEl(document, 'input', 'nrp-mail-in');
      e.type = 'text'; e.setAttribute('inputmode', 'email'); e.setAttribute('autocomplete', 'email'); e.spellcheck = false;
      inp[k] = row(k, NRT('mail_' + k), e);
    });
    form.appendChild(pvEl(document, 'div', 'nrp-mail-hint', NRT('mailHint')));
    inp.subject = row('subject', NRT('mailSubject'), pvEl(document, 'input', 'nrp-mail-in'));
    inp.subject.type = 'text'; inp.subject.maxLength = 200; inp.subject.value = String(o.name).replace(/\.[^.]+$/, '');
    inp.body = row('body', NRT('mailBody'), pvEl(document, 'textarea', 'nrp-mail-in'));
    inp.body.rows = 6; inp.body.maxLength = MAIL.maxBody;
    var foot = pvEl(document, 'div', 'nrp-mail-foot'), att = pvEl(document, 'div', 'nrp-mail-att'), attTxt = pvEl(document, 'span', null, o.name);
    att.appendChild(pvEl(document, 'span', 'fa fa-paperclip')); att.appendChild(attTxt);
    foot.appendChild(att);
    if (items.length > 1) {
      var lb = pvEl(document, 'label', 'nrp-mail-all');
      all = pvEl(document, 'input'); all.type = 'checkbox';
      lb.appendChild(all); lb.appendChild(document.createTextNode(NRT('mailAll')));
      all.addEventListener('change', function () {
        attTxt.textContent = (all.checked ? items : [o]).map(function (x) { return x.name; }).join(', ');
      });
      foot.appendChild(lb);
    }
    form.appendChild(foot);
    function fail(m, el) {
      err.textContent = '';
      err.appendChild(pvEl(document, 'span', 'fa fa-exclamation-circle'));
      err.appendChild(pvEl(document, 'span', null, m));
      if (err.scrollIntoView) { err.scrollIntoView({ block: 'nearest' }); }
      if (el) { el.focus(); }
    }
    function lock(on) {
      busyM = on;
      var bs = $d.parent().find('.ui-dialog-buttonpane button');
      bs.prop('disabled', on);
      bs.last().text(NRT(on ? 'mailSending' : 'mailSend'));
      Object.keys(inp).forEach(function (k) { inp[k].disabled = on; });
      if (all) { all.disabled = on; }
    }
    function send() {
      if (busyM) { return; }
      err.textContent = '';
      var f = { subject: inp.subject.value.trim(), body: inp.body.value }, n = 0, bad = null;
      fields.forEach(function (k) {
        var l = mailList(inp[k].value);
        n += l.length;
        l.forEach(function (a) { if (!bad && !mailOk(a)) { bad = { a: a, el: inp[k] }; } });
        f[k] = l.join(',');
      });
      if (!f.to) { fail(NRT('mailToReq'), inp.to); return; }
      if (bad) { fail(NRT('mailBad', bad.a), bad.el); return; }
      if (n > MAIL.maxRcpt) { fail(NRT('mailMax', MAIL.maxRcpt)); return; }
      if (!f.subject) { fail(NRT('mailSubjReq'), inp.subject); return; }
      var list = all && all.checked ? items : [o];
      if (list.reduce(function (s, x) { return s + pvBlob(x).size; }, 0) > MAIL.maxMB * 1048576) { fail(NRT('mailSize', MAIL.maxMB)); return; }
      lock(true);
      var sp = apex.util && apex.util.showSpinner ? apex.util.showSpinner($d.parent()) : null;
      fire('email-start', { to: f.to, cc: f.cc, bcc: f.bcc, subject: f.subject });
      mailSend(list, f, mo.ajaxIdentifier).then(function (r) {
        if (sp) { sp.remove(); sp = null; }
        busyM = false;
        $d.dialog('close');
        okMsg(NRT('mailSent', f.to.split(',').join(', ')));
        fire('email-sent', { to: f.to, cc: f.cc, bcc: f.bcc, subject: f.subject, files: list.map(function (x) { return x.name; }), id: r.id });
      }, function (e) {
        if (sp) { sp.remove(); }
        lock(false);
        fail(NRT('mailErr', e.message));
        fire('email-error', { message: e.message });
      });
    }
    form.addEventListener('submit', function (e) { e.preventDefault(); send(); });
    $d = $(form).dialog({
      modal: true, title: NRT('mailTitle'), dialogClass: 'nrp-mail-dialog', width: Math.min(window.innerWidth - 40, 560),
      height: 'auto', maxHeight: window.innerHeight - 40, resizable: false,
      buttons: [{ text: NRT('mailCancel'), click: function () { if (!busyM) { $d.dialog('close'); } } },
                { text: NRT('mailSend'), 'class': 'ui-button--hot', click: send }],
      beforeClose: function () { return !busyM; },
      close: function () { $d.dialog('destroy').remove(); }
    });
    inp.to.focus();
    return $d;
  }

  /* API pública: novaReport.run({...}) */
  /* Mensaje de espera: el valor por defecto del atributo hasta 1.23 ("Consultando datos...") se traduce */
  function waitMsg(m) { return !m || (LANG !== 'es' && /^Consultando datos(\.\.\.|…)$/.test(String(m))) ? NRT('querying') : m; }
  function run(o) {
    LANG = pickLang(o.lang) || autoLang();
    var formats = o.format === 'all' ? ['pdf', 'xlsx', 'docx'] : [o.format || 'pdf'];
    var preview = o.output === 'preview';   /* 1.25: vista previa en un diálogo */
    var openPdf = !preview && formats.length === 1 && formats[0] === 'pdf' && o.output !== 'zip' && o.pdfAction !== 'download';
    var w = openPdf && o.loader !== false ? loaderOpen(waitMsg(o.message)) : null;
    var sp = (window.apex && apex.util) ? apex.util.showSpinner() : null;
    /* Origen "resolver": el diseño y las fuentes los decide el servidor a partir de o.report + o.params */
    var resolver = o.origin === 'resolver' && !o.data;
    /* Origen "query" (1.17): el diseño puede venir de la consulta del reporte; si no, del atributo */
    var query = o.origin === 'query' && !o.data;
    var layout;
    if (!resolver && !query) {
      try { layout = parseLayout(o.layout); } catch (e) { if (sp) { sp.remove(); } if (w) { w.close(); } alertMsg(NRT('layoutBad', e.message)); return Promise.reject(e); }
    }
    var opt = { layout: layout, format: o.format, output: o.output, params: o.params || {}, templateUrl: o.templateUrl, hooks: o.hooks || {},
                formPassword: o.formPassword, pdfPassword: o.pdfPassword, lang: o.lang };
    fire('start', { format: o.format, output: o.output, report: resolver ? o.report : undefined });
    var needZip = o.output !== 'merge';
    var libs = ensure(libsFor(formats, needZip).concat(resolver || query ? [] : layoutLibs(layout)));
    var req = o.data ? Promise.resolve({ data: o.data }) : new Promise(function (resolve, reject) {
      var q = { x01: JSON.stringify(opt.params), x02: o.output === 'zip' ? 'Y' : 'N', x04: LANG, pageItems: itemsOf(o.items) };
      if (resolver) {
        if (o.report === undefined || o.report === null || o.report === '') { reject(new Error(NRT('reportReq'))); return; }
        q.x03 = String(o.report);
      }
      apex.server.plugin(o.ajaxIdentifier, q, { dataType: 'json' }).then(function (r) {
        if (!r || !r.ok) { reject(new Error((r && r.msg) || NRT('dataErr'))); return; }
        resolve(r);
      }, function (x, s, e) { reject(new Error(NRT('commErr', e || s))); });
    });
    return Promise.all([req, libs]).then(function (res) {
      var r = res[0], more = Promise.resolve();
      if (resolver) {
        try { layout = parseLayout(r.layout); } catch (e) { throw new Error(NRT('layoutBad', e.message)); }
        opt.layout = layout;
        if (r.params) { opt.params = r.params; }
        if (r.templateUrl) { opt.templateUrl = r.templateUrl; }
        more = ensure(layoutLibs(layout));
      } else if (query) {
        var lv = r.layout || o.layout;
        if (!lv) { throw new Error(NRT('layoutMissing')); }
        try { layout = parseLayout(lv); } catch (e) { throw new Error(NRT('layoutBad', e.message)); }
        opt.layout = layout;
        if (r.templateUrl) { opt.templateUrl = r.templateUrl; }
        more = ensure(layoutLibs(layout));
      }
      return more.then(function () { return r.data; });
    }).then(function (raw) {
      if (sp) { sp.remove(); sp = null; }
      var data = o.transform ? (o.transform(raw) || raw) : raw;
      loaderMsg(w, NRT('building'));
      opt.onProgress = function (n, total) {
        if (n === -1) { toast(NRT('zipping', total)); }
        else { toast(NRT('genN', n, total)); fire('progress', { done: n, total: total }); }
      };
      return preview ? buildPreview(opt, data) : build(opt, data);
    }).then(function (out) {
      var sv = o.save || (opt.layout && opt.layout.save);
      if (!sv || !sv.process) { return out; }
      if (!(window.apex && apex.server)) { throw new Error(NRT('needApex')); }
      toast(NRT('saving'));
      var list = out.kind === 'multi' ? out.items : [out];
      return list.reduce(function (p, x) {
        return p.then(function () {
          return saveServer(x, sv, { report: o.report, params: opt.params }).then(function (r) {
            x.saved = r;
            fire('saved', { name: x.name, kind: x.kind, response: r });
          });
        });
      }, Promise.resolve()).then(function () {
        out.saved = list[0].saved; out.only = sv.mode === 'only';
        return out;
      });
    }).then(function (out) {
      toast();
      if (out.only) {
        if (w) { w.close(); }
        okMsg((out.saved && out.saved.msg) || NRT('saved', out.name));
      } else if (preview && out.kind !== 'zip') {
        if (w) { w.close(); }
        previewOpen(out.kind === 'multi' ? out.items : [out], { email: o.email, ajaxIdentifier: o.ajaxIdentifier });
      } else if (out.kind === 'pdf' && openPdf) {
        var url = URL.createObjectURL(new Blob([out.data], { type: MIME.pdf }));
        if (w && !w.closed) { w.location.href = url; } else { window.open(url, '_blank'); }
      } else {
        if (w) { w.close(); }
        download(out.data, out.name, out.kind === 'zip' ? 'application/zip' : MIME[out.kind] || MIME.docx);
        if (out.kind === 'zip') { okMsg(NRT('zipDone', out.files, out.count)); }
      }
      fire('end', { name: out.name, count: out.count, files: out.files });
      return out;
    }).catch(function (e) {
      if (sp) { sp.remove(); }
      toast();
      if (w && !w.closed) { w.close(); }
      if (window.console) { console.error(e); }
      fire('error', { message: e.message });
      alertMsg(e.message || NRT('failed'));
      throw e;
    });
  }

  /* Punto de entrada de la Acción Dinámica.
     APEX 26.1 (API v2): novaReport.da recibe un objeto con la configuración (function_param).
     Compatible con v1: this.action.attributeNN + función init. */
  var busy = false, lastEl = null;
  if (typeof document !== 'undefined' && document.addEventListener) {
    document.addEventListener('click', function (e) {
      lastEl = e.target && e.target.closest ? (e.target.closest('a,button,[data-output],[data-format]') || e.target) : e.target;
    }, true);
  }
  function da(p) {
    var self = (this && this.action) ? this : {}, a = self.action || {};
    var el = self.triggeringElement || lastEl, ev = self.browserEvent;
    if (ev && ev.preventDefault) { ev.preventDefault(); }
    if (busy) { return; }
    var cfg = (p && typeof p === 'object') ? p : {};
    var init = typeof p === 'function' ? p : cfg.init;
    var params = {}, ds = (el && el.dataset) || {}, report = cfg.report;
    var out = cfg.output || a.attribute03 || 'file', fmtV = cfg.format || a.attribute02 || 'pdf';
    Object.keys(ds).forEach(function (k) {
      if (k === 'output') { out = ds[k]; return; }
      if (k === 'format') { fmtV = ds[k]; return; }
      if (k === 'report') { report = ds[k]; return; }
      params[k.replace(/([A-Z])/g, '_$1').toUpperCase()] = ds[k];
    });
    var o = { layout: cfg.layout || a.attribute01, format: fmtV, output: out, items: cfg.items || a.attribute04 || '',
              pdfAction: cfg.pdfAction || a.attribute05 || 'open', templateUrl: cfg.templateUrl || a.attribute06,
              message: cfg.message || a.attribute07, params: params, ajaxIdentifier: cfg.ajaxIdentifier || a.ajaxIdentifier,
              origin: cfg.origin || 'attributes', report: report, save: cfg.save, lang: cfg.lang, email: cfg.email };
    if (typeof init === 'function') {
      var r0 = init(o);
      if (r0 === false) { return; }           /* init puede cancelar (p. ej. validación de un formulario) */
      o = r0 || o;
    }
    busy = true;
    run(o).then(function () { busy = false; }, function () { busy = false; });
  }

  return { version: VERSION, libs: LIBS, run: run, da: da, preview: function (items, mo) { return previewOpen([].concat(items), mo); }, lang: function () { return LANG; }, build: build, ensure: ensure, layoutLibs: layoutLibs,
           _internals: { IMG: IMG, imgDims: imgDims, tpl: tpl, cond: cond, fmt: fmt, normalize: normalize, contexts: contexts,
                         code128: code128, png1: png1, layoutLibs: layoutLibs,
                         sha512: sha512, wordLegacyKey: wordLegacyKey, wordHash: wordHash, formName: formName, setLocale: setLocale, T: NRT, words: words, mailList: mailList, mailOk: mailOk } };
})();
