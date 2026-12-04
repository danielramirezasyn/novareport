# Referencia de la API

Esta página documenta todo lo que novaReport expone: los atributos de la Acción Dinámica, el formato de las fuentes SQL, el protocolo entre el navegador y el servidor y la API JavaScript (`window.novaReport`).

El diseño JSON (secciones, columnas, estilos) está en [DISENO.md](DISENO.md).

- [1. Cómo funciona](#1-cómo-funciona)
- [2. Atributos de la Acción Dinámica](#2-atributos-de-la-acción-dinámica)
- [3. Fuentes SQL](#3-fuentes-sql)
- [4. Documentos: `DOCS` y `DOC_KEY`](#4-documentos-docs-y-doc_key)
- [5. Parámetros `data-*`](#5-parámetros-data-)
- [6. Formato y salida](#6-formato-y-salida)
- [7. API JavaScript](#7-api-javascript)
- [8. Código de inicialización](#8-código-de-inicialización)
- [9. Eventos](#9-eventos)
- [10. Protocolo AJAX](#10-protocolo-ajax)
- [11. Errores](#11-errores)
- [12. Límites](#12-límites)
- [13. Seguridad](#13-seguridad)

---

## 1. Cómo funciona

```
 clic en botón / enlace
        │
        ▼
 novaReport.da()  ── lee data-*, data-format, data-output del elemento
        │
        ├─► apex.server.plugin()  ──►  PL/SQL (ajax)  ── ejecuta las Fuentes SQL
        │                                              con apex_exec y devuelve JSON
        │
        ├─► carga bajo demanda jsPDF / ExcelJS / docx / JSZip (CDN o rutas locales)
        │
        ▼
 motor de diseño (navegador)  ──►  PDF · XLSX · DOCX · ZIP  ──►  abrir / descargar
```

1. El servidor **solo ejecuta las consultas**: el texto SQL vive en los atributos del plugin y nunca viaja al navegador.
2. El navegador recibe filas y tipos, aplica el diseño y arma el archivo.
3. No hay servidor de impresión ni tablas propias. Funciona en Autonomous Database y en APEX Free Tier.

## 2. Atributos de la Acción Dinámica

Desde 1.24 el Builder muestra los atributos en inglés (*SQL Sources*, *Layout (JSON)*, *Format*, *Output*, *Items to Submit*, *Single-Document PDF*, *Word Template (URL)*, *Wait Message*, *Origin*, *Resolver Function*, *Report Query* y *Language*). La clave interna no cambió.

| # | Atributo | Clave interna | Tipo | Valor por defecto | Descripción |
|---|---|---|---|---|---|
| 0 | **Origen** | `origin` | Lista | `attributes` | `attributes`: fuentes y diseño en esta acción. `query`: el diseño y/o las fuentes salen de una consulta a una tabla ([§3.2](#32-origen-consulta)). `resolver`: los decide una función PL/SQL por ID de reporte ([§3.1](#31-origen-resolver)). |
| 0 | **Función resolver** | `resolver` | Texto | `mi_pkg.resolver` | Solo con origen `resolver`. |
| 0 | **Consulta del reporte** | `report_query` | Textarea | — | Solo con origen `query`. Devuelve una fila con `LAYOUT` y/o `SOURCES`. Ver [§3.2](#32-origen-consulta). |
| 1 | **Fuentes SQL** | `sources` | Textarea | — | Una o varias consultas, cada una precedida de `--@NOMBRE`. Ver [§3](#3-fuentes-sql). |
| 2 | **Diseño (JSON)** | `layout` | Textarea | — | El diseño en JSON, o la ruta a una variable JavaScript global que lo contenga (`misDisenos.carta`). |
| 3 | **Formato** | `format` | Lista | `pdf` | `pdf`, `xlsx`, `docx`, `docx-template` o `all` (PDF + Excel + Word). |
| 4 | **Salida** | `output` | Lista | `file` | `file`, `zip`, `merge` o `preview`. Ver [§6](#6-formato-y-salida). |
| 5 | **Ítems a enviar** | `items` | Ítems de página | — | Ítems cuyo valor se envía a la sesión antes de ejecutar las consultas (como *Items to Submit*). Ver la nota abajo. |
| 6 | **PDF de un documento** | `pdf_action` | Lista | `open` | `open`: abre el PDF en una pestaña nueva con pantalla de espera. `download`: lo descarga. |
| 7 | **Plantilla Word (URL)** | `template_url` | Texto | — | URL del `.docx` usado por `docx-template`. Ver la nota abajo. |
| 8 | **Wait Message** (Mensaje de espera) | `message` | Texto | — | Texto de la pantalla de espera del PDF. Vacío: `Fetching data…` o `Consultando datos…` según el idioma. |
| 13 | **Send by Email** | `email` | Lista | `none` | Botón **Enviar por correo** en la vista previa: `none`, `to` (Para), `to_cc` (Para + CC) o `to_cc_bcc` (Para + CC + CCO). Ver [§6.1](#61-enviar-por-correo). |
| 14 | **Email From** | `email_from` | Texto | — | Remitente. Vacío: *Application Email From Address* (`&APP_EMAIL.`). Acepta sustituciones. |
| 12 | **Language** | `language` | Lista | `auto` | Idioma de los textos propios del plugin: `auto` (español si la sesión de APEX está en español; inglés en los demás casos), `en` o `es`. `"lang"` en el diseño tiene prioridad. Ver [DISENO.md](DISENO.md#idioma-y-formato-regional). |
| — | *Initialization JavaScript Code* | estándar de APEX | Función JS | — | Permite modificar las opciones antes de ejecutar. Ver [§8](#8-código-de-inicialización). |

> **Diseños de más de 4000 caracteres.** Los atributos de APEX admiten 4000 caracteres (`VARCHAR2(4000)`). Para diseños o fuentes más grandes use el origen **Consulta** ([§3.2](#32-origen-consulta)) y guárdelos en una tabla (CLOB). También puede definir el JSON en *Function and Global Variable Declaration* de la página (o en un archivo estático) y escribir en el atributo el nombre de la variable:
>
> ```js
> var misDisenos = { plan: { "page": { "size": "legal" }, "sections": [ ... ] } };
> ```
> Atributo **Diseño**: `misDisenos.plan`

> **Ítems a enviar.** En las versiones 1.6.1 a 1.8.0 el atributo se pasa a `apex.server.plugin` tal como lo guarda APEX (`P5_A,P5_B`), y ese texto se interpreta como selector jQuery, por lo que los ítems **no** se envían. Mientras se corrige, conviértalo en el código de inicialización:
> ```js
> function (o) { if (o.items) { o.items = o.items.split(','); } return o; }
> ```
> Alternativa sin código: una acción *Execute Server-side Code* previa con *Items to Submit*, o ítems ya guardados en sesión.

> **Plantilla Word y `#APP_FILES#`.** En las versiones 1.6.1 a 1.8.0 el atributo **Plantilla Word (URL)** se usa tal cual: no reemplaza `#APP_FILES#` ni las sustituciones de APEX. Use una URL completa o arme la ruta en el código de inicialización:
> ```js
> function (o) { o.templateUrl = apex.env.APP_FILES + 'plantillas/carta.docx'; return o; }
> ```

## 3. Fuentes SQL

```sql
--@DOCS
select e.empno doc_key, e.ename, e.job
  from emp e
 where (:EMPNO is null or e.empno = :EMPNO)
--@DETALLE
select e.empno doc_key, p.periodo, p.monto
  from pagos p join emp e on e.empno = p.empno
--@RESUMEN summary
select count(*) total from emp
```

| Regla | Detalle |
|---|---|
| Encabezado | Cada fuente empieza con una línea `--@NOMBRE`. El nombre se pasa a mayúsculas y es el que se usa en `"source"` del diseño. |
| Banderas | Texto después del nombre. Hoy existe `summary`: la fuente solo se ejecuta cuando la salida es `zip` (resumen del lote). |
| Texto antes de la primera fuente | Se ignora. Sirve para comentarios. |
| Terminadores | Se eliminan `;` y `/` al final de cada consulta. |
| Columnas | Se usan los alias en mayúsculas: `e.ename` → `ENAME`. |
| Error si no hay fuentes | `Defina al menos una fuente con una línea "--@NOMBRE" antes del SELECT.` |

### Tipos de dato

| Tipo Oracle | Llega al navegador como | Notas |
|---|---|---|
| `NUMBER` | número | Se formatea con `fmt`. En Excel queda como número real. |
| `DATE` | texto `DD/MM/YYYY` | **Sin hora.** En Excel se convierte a fecha real con formato `dd/mm/yyyy`. Si necesita la hora, use `to_char(fecha, 'DD/MM/YYYY HH24:MI')`. |
| `BLOB` | base64 | Para la sección `imagen` con `"field"` (PNG o JPG). |
| `CLOB` | texto | |
| Otros (`VARCHAR2`, `TIMESTAMP`, …) | texto | `TIMESTAMP` usa el formato NLS de la sesión. |

### Binds

| Bind | Valor |
|---|---|
| Ítem de página o de aplicación (`:P5_ID`, `:APP_USER`, `:APP_ID`…) | Valor en sesión. Se enlaza automáticamente. Envíe con **Ítems a enviar** los que cambian en pantalla. |
| Cualquier otro (`:EMPNO`, `:DET`) | Atributo `data-*` del elemento que disparó la acción ([§5](#5-parámetros-data-)), o `NULL` si no existe. |

Un bind se considera ítem si existe en la página actual, en la página 0 o como ítem de aplicación. Los binds dentro de literales (`'...'`) y comentarios (`--`) se ignoran.

### 3.1 Origen "Resolver"

Con **Origen** = `resolver` el navegador **solo envía el ID del reporte y los parámetros**; las fuentes SQL y el diseño nunca viajan desde el navegador. El plugin llama a la función configurada en **Función resolver**:

```sql
function resolver(p_id in varchar2, p_params in clob) return clob;
-- p_id:     ID del reporte (data-report del elemento, o o.report en Initialization Code)
-- p_params: {"NOMBRE": "valor", ...} tal como llega del navegador
```

La función valida acceso y parámetros (levanta un error si no corresponde) y devuelve:

```json
{ "sources": "--@DOCS\nselect ...",
  "layout":  { "sections": [] },
  "params":  { "EMPLEADO": 7, "DESDE": "2026-10-01", "CUENTA": "1001-22" },
  "types":   { "EMPLEADO": "number", "DESDE": "date", "CUENTA": "text" },
  "templateUrl": "opcional, para docx-template" }
```

| Bind en las fuentes | Valor en modo resolver |
|---|---|
| `:APP_*` | Valor de sesión |
| Nombre presente en `params` | Valor devuelto por la función: `number` → NUMBER, `date` (`YYYY-MM-DD`) → DATE, otro → VARCHAR2 |
| Cualquier otro (incluidos ítems de página) | `NULL` (no hay enlace automático de ítems) |

Los `params` devueltos llegan al diseño como `{PARAM.X}`. El protocolo AJAX agrega `x03` = ID y la respuesta incluye `layout`, `params` y `templateUrl`.

El plugin no crea ni exige tablas: cualquier función con este contrato sirve. Una implementación típica guarda las plantillas en una tabla, verifica que el reporte esté publicado y que el usuario tenga acceso (por roles), y valida cada parámetro (obligatorio, número, fecha, valor de lista). [novaReport Designer](../README.md#novareport-designer) trae una implementación completa de este tipo.

```javascript
// Initialization JavaScript Code: armar ID y parámetros; devolver false cancela
function (o) { o.report = 21; o.params = { CUENTA: $v('P5_CUENTA') }; return o; }
```

### 3.2 Origen "Consulta"

Con **Origen** = `query` el diseño y/o las fuentes SQL se leen de **una tabla suya** (CLOB, sin el límite de 4000 caracteres). No hace falta función, resolver ni el Designer: solo una consulta en el atributo **Consulta del reporte** que devuelva **una fila**.

```sql
-- Tabla de ejemplo (el nombre y las columnas son libres)
create table mis_reportes (
  codigo  varchar2(50) primary key,
  layout  clob check (layout is json),
  fuentes clob
);
```

```sql
-- Atributo "Consulta del reporte"
select layout, fuentes as sources
  from mis_reportes
 where codigo = :P5_REPORTE
```

| Columna (alias) | Contenido | Si no viene |
|---|---|---|
| `LAYOUT` | Diseño JSON | Se usa el atributo **Diseño (JSON)** |
| `SOURCES` | Fuentes SQL con líneas `--@NOMBRE` | Se usa el atributo **Fuentes SQL** |
| `TEMPLATE_URL` | URL de la plantilla Word (admite `#APP_FILES#`) | Se usa el atributo **Plantilla Word** |

- La consulta debe devolver al menos `LAYOUT` o `SOURCES`. Puede guardar solo el diseño (y dejar las fuentes en el atributo), solo las fuentes, o ambos.
- Binds: como en las fuentes SQL ([§3](#binds)). Los ítems de APEX se enlazan solos (envíelos con **Ítems a enviar**) y los demás binds toman su valor de `data-*` (`data-reporte="PLAN"` → `:REPORTE`).
- La consulta y las fuentes se ejecutan en la misma llamada AJAX. Las fuentes SQL no viajan al navegador; el diseño sí, como siempre.
- Errores: 0 filas, más de una fila, sin `LAYOUT` ni `SOURCES`, o `LAYOUT` que no es JSON válido ([§11](#11-errores)).

> **Seguridad.** El SQL guardado en la tabla se ejecuta con los privilegios del esquema de análisis. Quien pueda escribir en esa tabla puede ejecutar cualquier consulta: limite `INSERT`/`UPDATE` a los desarrolladores. Si cada usuario debe ver solo ciertos reportes, filtre en la propia consulta (`and exists (select 1 from acceso … :APP_USER …)`) o use el origen Resolver.

## 4. Documentos: `DOCS` y `DOC_KEY`

Si existe una fuente llamada **`DOCS`**, cada fila es **un documento** y la fuente debe tener la columna **`DOC_KEY`**.

| Fuente | ¿Tiene `DOC_KEY`? | Comportamiento |
|---|---|---|
| `DOCS` | obligatoria | Una fila = un documento. En plantillas se accede como `{DOC.COL}` o `{COL}`. |
| Otra fuente | sí | Sus filas se reparten: cada documento solo ve las filas con su `DOC_KEY`. |
| Otra fuente | no | Se comparte completa en todos los documentos. |
| Sin `DOCS` | — | Todo el reporte es un único documento con todas las fuentes. |

```sql
--@DOCS
select c.id_cotizacion doc_key, c.cliente, c.monto from cotizacion c where c.id_lote = :P4_LOTE
--@PLAN                      -- se reparte por documento
select p.id_cotizacion doc_key, p.nro, p.cuota from plan p where p.id_lote = :P4_LOTE
--@EMPRESA                   -- se comparte
select nombre, ruc from empresa
```

Si `DOCS` no devuelve filas, se muestra `emptyMessage` del diseño o `No hay datos para generar el reporte.`

## 5. Parámetros `data-*`

Todos los atributos `data-*` del elemento que disparó la acción se convierten en parámetros:

| Atributo HTML | Parámetro | Uso en SQL | Uso en el diseño |
|---|---|---|---|
| `data-empno="7788"` | `EMPNO` | `:EMPNO` | `{PARAM.EMPNO}` |
| `data-id-carga="15"` | `ID_CARGA` | `:ID_CARGA` | `{PARAM.ID_CARGA}` |
| `data-format="xlsx"` | — | — | Sobrescribe **Formato** |
| `data-output="zip"` | — | — | Sobrescribe **Salida** |

`data-id-carga` → `dataset.idCarga` → `ID_CARGA` (los guiones pasan a `_` y todo a mayúsculas). Todos los valores llegan como texto.

**Patrón: un archivo por fila de un reporte.**

```sql
select empno, ename,
       '<a href="javascript:void(0)" class="js-nr-pdf" data-empno="' || empno || '">'
       || '<span class="fa fa-file-pdf-o"></span></a>' pdf
  from emp
```

- Columna `PDF` con *Escape special characters* = **No**.
- Acción Dinámica *Click* con *Selection Type* = **jQuery Selector** `.js-nr-pdf` y *Event Scope* = **Dynamic**.

**Patrón: un botón para la fila y otro para el lote.** Use la misma acción y el mismo SQL `(:EMPNO is null or e.empno = :EMPNO)`:

```html
<a class="js-nr-pdf" data-empno="7788">Solo SCOTT</a>
<button class="js-nr-pdf" data-output="zip">Todos (ZIP)</button>
```

**Patrón: botón de APEX.** En *Advanced → Custom Attributes* del botón, use sustituciones: `data-det="&P5_ID_DET." data-esc="&P5_ESCENARIO."`.

## 6. Formato y salida

| Salida | 1 documento, 1 formato | Varios documentos | `format = all` |
|---|---|---|---|
| `file` | Un archivo (PDF se abre o descarga según **PDF de un documento**) | ZIP con un archivo por documento | ZIP |
| `zip` | ZIP | ZIP + resumen (`batch.summary`) + fuentes `summary` | ZIP + resumen por formato |
| `merge` | Un archivo | **Un solo archivo**: PDF con todas las páginas, Word con una sección por documento, Excel con una hoja por documento | ZIP |
| `preview` | Diálogo con el archivo | Diálogo con el archivo de `merge` | Diálogo con una pestaña por formato |

- `docx-template` con varios documentos siempre produce ZIP (no se une), y no genera resumen. En `preview` ese ZIP se descarga.
- `preview` (1.25): el archivo se muestra en un diálogo de APEX sin descargarlo, con un botón **Descargar**. PDF con el visor del navegador; Excel con un lector propio (valores con formato, negrita, colores, alineación, anchos, celdas combinadas y una pestaña por hoja, hasta 5000 filas); Word con [docx-preview](https://github.com/VolodymyrBaydalka/docxjs) 0.4.1, que se carga solo al previsualizar un Word. Excel y Word se pintan en un `iframe` con `sandbox` sin scripts. El atributo **PDF de un documento** no aplica. `save` funciona igual (con `mode: 'only'` no se muestra el diálogo). Al cerrar el diálogo se dispara `novareport-preview-close`. Fuera de APEX (sin diálogo de jQuery UI) el PDF se abre en una pestaña y el resto se descarga.
- Nombres de archivo: `fileName` (por documento), `batch.zipName` (ZIP), `batch.mergeName` o `batch.zipName` (merge). Se limpian los caracteres `\ / : * ? " < > |`; por eso `{TODAY}` (`19/10/2026`) queda `19_10_2026`.
- Nombres repetidos dentro del ZIP reciben sufijo `_2`, `_3`…
- En el nombre del ZIP está disponible `{PARAM.FORMATO}` / `{FORMATO}`: `pdf`, `excel`, `word` o `todos`.

### 6.1 Enviar por correo

Desde 1.26. Con el atributo **Send by Email** distinto de `none`, el diálogo de `preview` trae el botón **Enviar por correo** junto a **Descargar**. El formulario pide:

- **Para** y, según el atributo, **CC** y **CCO**. Varias direcciones separadas por coma o punto y coma; hasta 50 en total.
- **Asunto** (por defecto, el nombre del archivo) y **Mensaje** (texto, hasta 4000 caracteres).
- Con formato `all`: **Adjuntar todos los formatos**. Si no, se adjunta el archivo de la pestaña activa.

El archivo sube en base64 al callback AJAX del plugin y se envía con `APEX_MAIL.SEND`, `ADD_ATTACHMENT` y `PUSH_QUEUE`. El servidor valida que el atributo esté activo y permita CC / CCO, las direcciones, el tipo de archivo (PDF, Excel, Word o ZIP, comprobando su firma) y el tamaño total (20 MB, `c_mail_max_bytes`). El remitente sale del atributo **Email From** o de *Application Email From Address*; nunca del navegador. Requiere el servidor de correo de la instancia (en Autonomous Database, OCI Email Delivery con un remitente aprobado).

No se configura desde el diseño (JSON) ni desde el Designer. Desde la API: `novaReport.preview(out, { email: 'to_cc', ajaxIdentifier: '…' })` (el servidor aplica igualmente el atributo de la acción dueña del `ajaxIdentifier`).

## 7. API JavaScript

El archivo `novareport.js` define el objeto global `window.novaReport`.

| Miembro | Tipo | Descripción |
|---|---|---|
| `version` | `string` | Versión del motor, p. ej. `"1.8.0"`. |
| `lang()` | `string` | Idioma (`en` o `es`) del último reporte generado (1.24). |
| `run(opciones)` | `Promise<Resultado>` | Pide los datos al servidor (o usa `opciones.data`), genera y entrega el archivo con UI (espera, avance, mensajes). |
| `build(opciones, datos)` | `Promise<Resultado>` | Solo genera: sin AJAX, sin UI, sin descargar. Para pruebas o integraciones propias. |
| `da(config)` | `void` | Punto de entrada que APEX llama desde la Acción Dinámica. No lo invoque directamente. |
| `ensure(nombres)` | `Promise` | Carga librerías por nombre: `novaReport.ensure(['exceljs'])`. |
| `libs` | `object` | Catálogo de librerías: `{ jspdf, autotable, exceljs, jszip, docx, pizzip, docxtemplater, qrcode, chartjs }`, cada una con `url` y `ok()`. |
| `_internals` | `object` | Funciones internas expuestas para pruebas (`tpl`, `cond`, `fmt`, `normalize`, `contexts`…). **No es API estable.** |

### `novaReport.run(opciones)`

```js
novaReport.run({
  ajaxIdentifier: '...',            // de la acción (ver §8); omítalo si pasa data
  layout: 'misDisenos.carta',       // objeto, JSON en texto o ruta a variable global
  format: 'pdf',                    // pdf | xlsx | docx | docx-template | all
  output: 'file',                   // file | zip | merge | preview
  params: { EMPNO: '7788' },        // binds no-ítem y {PARAM.X}
  items: ['P5_DEPTNO', 'P5_DESDE'], // ítems a enviar (arreglo o selector '#P5_DEPTNO,#P5_DESDE')
  pdfAction: 'open',                // open | download
  templateUrl: '/ruta/plantilla.docx',
  message: 'Consultando datos…',
  loader: true,                     // false: no abre la pestaña de espera del PDF
  hooks: { pdfCell: function (h, fila, col, seccion, ctx) {} },
  save: { process: 'NR_GUARDAR', mode: 'only' }, // subir el archivo a un proceso On Demand
  transform: function (datos) { return datos; },
  data: null                        // datos ya obtenidos: se omite el AJAX
}).then(function (r) { console.log(r.name); });
```

| Opción | Tipo | Defecto | Descripción |
|---|---|---|---|
| `ajaxIdentifier` | string | — | Identificador AJAX del plugin. Obligatorio si no se pasa `data`. |
| `layout` | object \| string | — | Diseño. Ver [DISENO.md](DISENO.md). |
| `format` | string | `pdf` | Formato. |
| `output` | string | `file` | Salida. |
| `params` | object | `{}` | Parámetros. Las claves deben ir en mayúsculas para coincidir con los binds. |
| `items` | array \| string | — | Ítems que se envían a la sesión: arreglo de nombres (`['P5_A','P5_B']`) o selector jQuery (`'#P5_A,#P5_B'`). Se pasa tal cual a `pageItems` de `apex.server.plugin`. |
| `pdfAction` | string | `open` | `download` evita abrir pestaña. |
| `templateUrl` | string | — | Solo `docx-template`. |
| `message` | string | según el idioma | Texto de la pantalla de espera. |
| `lang` | string | `auto` | `en`, `es` o `auto` (idioma de la sesión de APEX). `"lang"` en el diseño tiene prioridad. |
| `loader` | boolean | `true` | Pantalla de espera en pestaña nueva (solo PDF de un documento con `open`). |
| `hooks` | object | `{}` | Hoy existe `pdfCell` (ver abajo). |
| `formPassword` | string | — | Contraseña de la protección de las secciones `formulario` (Word y Excel). Tiene prioridad sobre `form.password` del diseño. |
| `pdfPassword` | string | — | Contraseña para abrir el PDF. Tiene prioridad sobre `pdf.password` del diseño ([DISENO.md](DISENO.md#pdf-con-contraseña)). |
| `save` | object | — | Guardar en el servidor: `{ process, mode }`. Tiene prioridad sobre `save` del diseño. Ver [DISENO.md](DISENO.md#guardar-en-el-servidor). |
| `transform` | function | — | Recibe los datos crudos del servidor ([§10](#10-protocolo-ajax)) y puede devolver otros. |
| `data` | object | — | Datos en el formato del [§10](#10-protocolo-ajax). Si se pasa, no se llama al servidor. |

**Resultado** (`Promise` resuelta):

| Campo | Descripción |
|---|---|
| `kind` | `pdf`, `xlsx`, `docx` o `zip` |
| `data` | `ArrayBuffer` o `Blob` |
| `name` | Nombre del archivo entregado |
| `count` | Documentos generados |
| `files` | Archivos dentro del ZIP (solo `zip`) |
| `saved` | Respuesta del proceso de guardado (solo con `save`) |

Si falla, la promesa se rechaza, se muestra `apex.message.alert` y se dispara `novareport-error`.

### `hooks.pdfCell(h, fila, col, seccion, ctx)`

Se llama por cada celda del cuerpo de una `tabla` en PDF, después de aplicar `rowStyle` y `cellStyle`.

| Argumento | Contenido |
|---|---|
| `h` | Objeto `didParseCell` de jsPDF-AutoTable (`h.cell.styles`, `h.cell.text`…) |
| `fila` | Fila de datos (`{ COL: valor }`) |
| `col` | Definición resuelta de la columna (`col`, `label`, `fmt`, `align`…) |
| `seccion` | La sección `tabla` del diseño |
| `ctx` | Contexto del documento (`doc`, `params`, `S` fuentes, `T` tipos) |

```js
hooks: { pdfCell: function (h, fila, col) {
  if (col.col === 'SALDO' && fila.SALDO < 0) { h.cell.styles.textColor = [170, 30, 30]; }
} }
```

### `novaReport.build(opciones, datos)`

Mismas opciones de diseño que `run` (`layout`, `format`, `output`, `params`, `templateUrl`, `hooks`) más:

| Opción | Descripción |
|---|---|
| `zipType` | Tipo que devuelve JSZip: `blob` (defecto), `arraybuffer`, `nodebuffer`… |
| `onProgress(n, total)` | Avance del lote. `n = -1` al comprimir. |

Las librerías deben estar cargadas (`novaReport.ensure([...])`). Es lo que usa `test/run.js` para generar los ejemplos en Node.

### Librerías locales (sin internet)

Suba los archivos a *Static Application Files* y cambie las rutas antes del primer uso (por ejemplo en *Execute when Page Loads* o en un archivo JS de la aplicación):

```js
novaReport.libs.jspdf.url         = '#APP_FILES#lib/jspdf.umd.min.js';
novaReport.libs.autotable.url     = '#APP_FILES#lib/jspdf.plugin.autotable.min.js';
novaReport.libs.exceljs.url       = '#APP_FILES#lib/exceljs.min.js';
novaReport.libs.jszip.url         = '#APP_FILES#lib/jszip.min.js';
novaReport.libs.docx.url          = '#APP_FILES#lib/docx.iife.js';
novaReport.libs.pizzip.url        = '#APP_FILES#lib/pizzip.min.js';
novaReport.libs.docxtemplater.url = '#APP_FILES#lib/docxtemplater.min.js';
novaReport.libs.pdflib.url        = '#APP_FILES#lib/pdf-lib.min.js';
```

En estas rutas sí se resuelven `#APP_FILES#`, `#WORKSPACE_FILES#` e `#IMAGE_PREFIX#`. Las versiones esperadas están en [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).

| Formato | Librerías |
|---|---|
| `pdf` | `jspdf`, `autotable` |
| `xlsx` | `exceljs` |
| `docx` | `docx` |
| `docx-template` | `pizzip`, `docxtemplater` |
| ZIP | `jszip` (se carga salvo en `merge`; también para secciones `formulario` en Word) |
| Diseño | `qrcode` (sección `codigo` QR), `chartjs` (sección `grafico`) y `pdflib` (`append`), solo si el diseño los usa |
| Vista previa | `docxpreview` (Word en salida `preview`); se carga como módulo para no tapar `window.docx` |

## 8. Código de inicialización

En *Initialization JavaScript Code* de la acción puede escribir una función que recibe las opciones ya armadas (las de `run`) y devuelve las finales:

```js
function (o) {
  o.params.FECHA = apex.item('P5_FECHA').getValue();       // parámetro extra (:FECHA)
  o.format = apex.item('P5_FORMATO').getValue() || o.format; // formato elegido en pantalla
  o.templateUrl = apex.env.APP_FILES + 'plantillas/carta.docx';
  o.hooks = { pdfCell: function (h, fila) { if (fila.ESTADO === 'VENCIDO') { h.cell.styles.fillColor = [255, 228, 228]; } } };
  return o;
}
```

`o.ajaxIdentifier` ya viene cargado: no lo cambie.

## 9. Eventos

Se disparan en `document` con `apex.event.trigger`. Puede escucharlos con una Acción Dinámica *Custom Event* (selector `document`) o con jQuery.

| Evento | `this.data` | Cuándo |
|---|---|---|
| `novareport-start` | `{ format, output }` | Al iniciar |
| `novareport-progress` | `{ done, total }` | Cada bloque de un lote (`batch.chunkSize`) |
| `novareport-saved` | `{ name, kind, response }` | Al guardar en el servidor (`save`) |
| `novareport-end` | `{ name, count, files }` | Al entregar el archivo |
| `novareport-error` | `{ message }` | Si falla |
| `novareport-preview-close` | `{}` | Al cerrar el diálogo de vista previa |
| `novareport-email-start` | `{ to, cc, bcc, subject }` | Al enviar el formulario de correo (1.26) |
| `novareport-email-sent` | `{ to, cc, bcc, subject, files, id }` | Correo encolado y enviado (`id` de `APEX_MAIL`) |
| `novareport-email-error` | `{ message }` | Si el envío falla |

```js
$(document).on('novareport-end', function (e, d) { apex.message.showPageSuccess('Generado: ' + d.name); });
```

Mientras una acción está en curso, los clics nuevos en cualquier acción novaReport se ignoran.

## 10. Protocolo AJAX

**Petición** (`apex.server.plugin`):

| Campo | Contenido |
|---|---|
| `x01` | JSON con los parámetros: `{"EMPNO":"7788"}` |
| `x02` | `Y` si la salida es `zip` (se ejecutan las fuentes `summary`), si no `N` |
| `x04` | Idioma resuelto por el navegador (`en` o `es`) para los mensajes de error del servidor (1.24) |
| `pageItems` | **Ítems a enviar** |

**Envío por correo** (1.26): `x05 = EMAIL`, `x04` = idioma, `x01` = `{ "to", "cc", "bcc", "subject", "body", "files": [{ "name", "kind" }] }` y cada archivo en base64 en `f01`, `f02` y `f03` (trozos de 30 000). Respuesta: `{ "ok": true, "id": 123 }`.

**Respuesta correcta:**

```json
{
  "ok": true,
  "data": {
    "DOCS": {
      "cols": [ { "name": "DOC_KEY", "type": "NUMBER" }, { "name": "ENAME", "type": "VARCHAR2" },
                { "name": "HIREDATE", "type": "DATE" } ],
      "rows": [ [7788, "SCOTT", "09/12/1982"] ]
    }
  }
}
```

`type` es `NUMBER`, `DATE`, `BLOB`, `CLOB` o `VARCHAR2`. Este mismo formato es el que acepta `opciones.data` y el segundo argumento de `build`.

**Respuesta con error:**

```json
{ "ok": false, "msg": "ORA-00942: table or view does not exist" }
```

El prefijo `ORA-nnnnn:` del primer error se elimina antes de mostrarlo.

## 11. Errores

| Mensaje | Causa |
|---|---|
| `Defina al menos una fuente con una línea "--@NOMBRE" antes del SELECT.` | **Fuentes SQL** sin encabezados `--@`. |
| `El reporte supera el máximo de 250000 filas.` | Límite del servidor ([§12](#12-límites)). |
| `No hay datos para generar el reporte.` / `emptyMessage` | `DOCS` sin filas. |
| `El lote supera el máximo de N documentos.` | `batch.maxDocs`. |
| `Diseño inválido: …` | JSON mal formado. |
| `No se encontró el diseño: misDisenos.x` | La variable global no existe al ejecutar. |
| `No se pudo cargar la librería: URL` | CDN bloqueado o ruta local incorrecta. |
| `No se pudo cargar la imagen URL (404)` | Imagen de una sección `imagen`. |
| `Formato de imagen no soportado (use PNG o JPG).` | Imagen en otro formato (GIF, SVG, WEBP). |
| `Defina la URL de la plantilla Word (atributo "Plantilla Word").` | `docx-template` sin URL. |
| `No se pudo descargar la plantilla (404)` | URL de plantilla incorrecta. |
| `Formato no soportado: X` | Valor de `format` / `data-format` inválido. |
| `Error de comunicación: …` | Falla HTTP del AJAX (sesión expirada, error 500). |
| `No se pudo cargar el PDF URL (404)` | PDF de `append` con `url` incorrecta. |
| `No se pudo anexar el PDF: …` | Un PDF de `append` está dañado o no es PDF. |
| `No se puede anexar PDFs a un PDF con contraseña.` | `pdf.password` (o `pdfPassword`) junto con `append`. |
| `Configure la consulta del reporte (origen Consulta).` | Origen `query` con el atributo vacío. |
| `La consulta del reporte no devolvió filas.` / `…devolvió más de una fila.` | La consulta del reporte debe devolver exactamente una fila. |
| `La consulta del reporte debe devolver las columnas LAYOUT y/o SOURCES.` | Faltan los alias reconocidos. |
| `La columna LAYOUT no es un JSON válido: …` | JSON mal formado en la tabla. |
| `Falta el diseño: la consulta del reporte no devolvió LAYOUT y el atributo Diseño está vacío.` | Origen `query` sin diseño en ninguno de los dos lados. |
| `El envío por correo no está habilitado en esta acción.` | Petición de correo con **Send by Email** en `none`. |
| `La acción no permite copia (CC / CCO).` | CC o CCO con un modo que no los permite. |
| `Dirección de correo inválida: …` / `Máximo 50 destinatarios.` | Validación de destinatarios. |
| `Configure el remitente: …` | **Email From** vacío y la aplicación sin *Application Email From Address*. |
| `Tipo de archivo no permitido.` / `Los adjuntos superan el máximo de 20 MB.` | Adjunto que no es PDF, Excel, Word o ZIP, o demasiado grande. |
| `El servidor de correo (SMTP) de la instancia de APEX no está configurado (SMTP_HOST_ADDRESS).` | Falta configurar el SMTP de la instancia. |

## 12. Límites

| Límite | Valor | Dónde |
|---|---|---|
| Correo | 50 destinatarios y 20 MB de adjuntos | `c_mail_max_rcpt` y `c_mail_max_bytes` en `plugin.plsql` |
| Filas por petición | **250,000** en total, sumando todas las fuentes | `c_max_rows` en `plugin.plsql` |
| Documentos por lote | `batch.maxDocs` (sin límite si no se define) | Diseño |
| Documentos por bloque | `batch.chunkSize` (defecto 5) | Diseño. Bloques chicos mantienen la página receptiva. |
| Texto de atributos | 4000 caracteres | APEX. Use el origen Consulta ([§3.2](#32-origen-consulta)) o una variable global. |
| Memoria | La del navegador | Todo el lote y el ZIP se arman en memoria. |
| Gráficos en celdas | Uno por fila | `tabla.columns[].cell` de tipo `grafico` dibuja un gráfico (canvas → PNG) por fila: úselo con decenas de filas, no miles. |

## 13. Seguridad

- **El SQL no viaja al navegador** y no puede alterarse desde el cliente.
- **Los `data-*` sí.** Cualquier usuario puede cambiar `data-empno="7788"` por otro valor en las herramientas del navegador. Cada fuente debe validar que el usuario tenga acceso a lo que pide:

  ```sql
  where e.empno = :EMPNO
    and exists (select 1 from acceso a where a.usuario = :APP_USER and a.deptno = e.deptno)
  ```
- Un `data-*` no puede reemplazar un ítem de APEX: si el bind existe como ítem, siempre se usa el valor de sesión. Para valores sensibles use ítems con *Session State Protection*.
- Las consultas corren con los privilegios del esquema de análisis de la aplicación, igual que cualquier región.
- Con el origen Consulta, el SQL guardado en su tabla se ejecuta igual que el de los atributos: restrinja la escritura en esa tabla a los desarrolladores.
- **Enviar por correo** (1.26): el servidor vuelve a validar el atributo, los destinatarios, el tipo, la firma y el tamaño del archivo, y fija el remitente. Los destinatarios los escribe el usuario: habilítelo solo en páginas con usuarios autenticados.
- Las librerías se cargan desde cdnjs y jsDelivr. Si su política lo exige, sírvalas localmente ([§7](#librerías-locales-sin-internet)).
