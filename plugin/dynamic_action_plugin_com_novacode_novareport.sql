prompt --application/set_environment
set define off verify off feedback off
whenever sqlerror exit sql.sqlcode rollback
--------------------------------------------------------------------------------
--
-- Oracle APEX export file
--
-- You should run this script using a SQL client connected to the database as
-- the owner (parsing schema) of the application or as a database user with the
-- APEX_ADMINISTRATOR_ROLE role.
--
-- This export file has been automatically generated. Modifying this file is not
-- supported by Oracle and can lead to unexpected application and/or instance
-- behavior now or in the future.
--
-- NOTE: Calls to apex_application_install override the defaults below.
--
--------------------------------------------------------------------------------
begin
wwv_flow_imp.import_begin (
 p_version_yyyy_mm_dd=>'2026.03.30'
,p_release=>'26.1.5'
,p_default_workspace_id=>9121565152053401
,p_default_application_id=>118
,p_default_id_offset=>0
,p_default_owner=>'WKSP_AQS'
);
end;
/
 
prompt APPLICATION 118 - novaReport Designer
--
-- Application Export:
--   Application:     118
--   Name:            novaReport Designer
--   Date and Time:   17:37 Wednesday October 28, 2026
--   Exported By:     ADMIN
--   Flashback:       0
--   Export Type:     Component Export
--   Manifest
--     PLUGIN: 71250679706175467
--   Manifest End
--   Version:         26.1.5
--   Instance ID:     8407602466908909
--

begin
  -- replace components
  wwv_flow_imp.g_mode := 'REPLACE';
end;
/
prompt --application/shared_components/plugins/dynamic_action/com_novacode_novareport
begin
wwv_flow_imp_shared.create_plugin(
 p_id=>wwv_flow_imp.id(71250679706175467)
,p_plugin_type=>'DYNAMIC ACTION'
,p_name=>'COM.NOVACODE.NOVAREPORT'
,p_display_name=>'NovaCode Report (PDF / Excel / Word)'
,p_apexlang_name=>'novacodeReportPdfExcelWord'
,p_category=>'EXECUTE'
,p_plsql_code=>wwv_flow_string.join(wwv_flow_t_varchar2(
unistr('-- novaReport: c\00F3digo PL/SQL del plugin (render + ajax)'),
'c_max_rows constant pls_integer := 250000;',
unistr('-- 1.26: l\00EDmites del env\00EDo por correo (destinatarios y tama\00F1o total de los adjuntos)'),
'c_mail_max_rcpt  constant pls_integer := 50;',
'c_mail_max_bytes constant pls_integer := 20 * 1024 * 1024;',
'-- 1.24: idioma de los mensajes del servidor (''es'' | ''en''); lo fija ajax',
'g_nr_lang varchar2(2) := ''en'';',
'',
'function nr_t(p_es in varchar2, p_en in varchar2) return varchar2 is',
'begin',
'    return case when g_nr_lang = ''es'' then p_es else p_en end;',
'end nr_t;',
'',
unistr('-- Idioma: el que resolvi\00F3 el navegador (x04) > atributo Language > idioma de la sesi\00F3n; espa\00F1ol -> ''es'', el resto -> ''en'''),
'function nr_lang(p_attr in varchar2) return varchar2 is',
'    l_x varchar2(10) := lower(substr(apex_application.g_x04, 1, 2));',
'    l_a varchar2(10) := lower(substr(p_attr, 1, 2));',
'begin',
'    if l_x in (''es'', ''en'') then',
'        return l_x;',
'    elsif l_a in (''es'', ''en'') then',
'        return l_a;',
'    end if;',
'    return case when lower(nvl(apex_util.get_session_lang, apex_application.g_browser_language)) like ''es%'' then ''es'' else ''en'' end;',
'end nr_lang;',
'',
'function nr_is_item(p_name in varchar2) return boolean is',
'    l_n pls_integer;',
'begin',
'    if p_name like ''APP\_%'' escape ''\'' or p_name in (''DEBUG'', ''REQUEST'', ''SESSION'', ''USER'', ''WORKSPACE_ID'') then',
'        return true;',
'    end if;',
'    select count(*)',
'      into l_n',
'      from (select item_name from apex_application_page_items',
'             where application_id = v(''APP_ID'') and page_id in (v(''APP_PAGE_ID''), 0) and item_name = p_name',
'            union all',
'            select item_name from apex_application_items',
'             where application_id = v(''APP_ID'') and item_name = p_name);',
'    return l_n > 0;',
'end nr_is_item;',
'',
unistr('-- Origen "Resolver": llama a la funci\00F3n configurada; el navegador solo env\00EDa ID + par\00E1metros.'),
'-- Contrato: function f(p_id in varchar2, p_params in clob) return clob',
'--   -> { "sources": "--@X ...", "layout": {..} | "..", "params": {"P": valor}, "types": {"P": "text|number|date"}, "templateUrl": ".." }',
'function nr_resolve(p_fn in varchar2, p_id in varchar2, p_params in clob) return json_object_t is',
'    l_fn  varchar2(400) := trim(p_fn);',
'    l_res clob;',
'begin',
'    if l_fn is null or not regexp_like(l_fn, ''^[A-Za-z][A-Za-z0-9_$#]*(\.[A-Za-z][A-Za-z0-9_$#]*){0,2}$'') then',
unistr('        raise_application_error(-20003, nr_t(''Configure la funci\00F3n resolver del plugin (p. ej. nrd_catalogo_pkg.resolver).'', ''Configure the plugin resolver function (e.g. nrd_catalogo_pkg.resolver).''));'),
'    end if;',
'    if trim(p_id) is null then',
'        raise_application_error(-20004, nr_t(''Indique el reporte a generar (data-report).'', ''Specify the report to generate (data-report).''));',
'    end if;',
'    execute immediate ''begin :r := '' || dbms_assert.qualified_sql_name(l_fn) || ''(p_id => :i, p_params => :p); end;''',
'        using out l_res, in trim(p_id), in p_params;',
'    if l_res is null then',
unistr('        raise_application_error(-20005, nr_t(''La funci\00F3n resolver no devolvi\00F3 el reporte.'', ''The resolver function did not return the report.''));'),
'    end if;',
'    return json_object_t.parse(l_res);',
'end nr_resolve;',
'',
unistr('-- Origen "Consulta" (1.17): una consulta devuelve UNA fila con el dise\00F1o y/o las fuentes SQL, desde la tabla que sea.'),
'-- Columnas reconocidas por su alias: LAYOUT (JSON), SOURCES (fuentes "--@X ..."), TEMPLATE_URL.',
unistr('-- Binds: \00EDtems de APEX (autom\00E1tico) y data-* del elemento, como en las fuentes SQL.'),
'procedure nr_query(p_sql in varchar2, p_params in clob,',
'                   p_layout out clob, p_sources out clob, p_tpl out varchar2) is',
'    l_sql   varchar2(32767) := regexp_replace(rtrim(trim(p_sql), '' '' || chr(9) || chr(10) || chr(13)), ''[;/]+$'', '''');',
'    l_vals  apex_json.t_values;',
'    l_parms apex_exec.t_parameters;',
'    l_ctx   apex_exec.t_context;',
'    l_scan  varchar2(32767);',
'    l_bind  varchar2(128);',
'    l_seen  varchar2(4000) := '','';',
'    l_name  varchar2(128);',
'    l_found boolean := false;',
'    l_known boolean := false;',
'    l_chk   json_object_t;',
'    function val(c in pls_integer) return clob is',
'    begin',
'        if apex_exec.get_column(l_ctx, c).data_type = apex_exec.c_data_type_clob then',
'            return apex_exec.get_clob(l_ctx, c);',
'        end if;',
'        return apex_exec.get_varchar2(l_ctx, c);',
'    end val;',
'begin',
'    if l_sql is null then',
'        raise_application_error(-20007, nr_t(''Configure la consulta del reporte (origen Consulta).'', ''Configure the report query (Query origin).''));',
'    end if;',
'    if p_params is not null then',
'        apex_json.parse(l_vals, p_params);',
'    end if;',
'    l_scan := regexp_replace(l_sql, ''''''[^'''']*'''''', '' '');',
'    l_scan := regexp_replace(l_scan, ''--[^'' || chr(10) || '']*'', '' '');',
'    for b in 1 .. regexp_count(l_scan, '':[A-Za-z][A-Za-z0-9_$#]*'') loop',
'        l_bind := upper(substr(regexp_substr(l_scan, '':[A-Za-z][A-Za-z0-9_$#]*'', 1, b), 2));',
'        if instr(l_seen, '','' || l_bind || '','') = 0 then',
'            l_seen := l_seen || l_bind || '','';',
'            if not nr_is_item(l_bind) then',
'                apex_exec.add_parameter(l_parms, l_bind,',
'                    case when p_params is not null then apex_json.get_varchar2(p_path => l_bind, p_values => l_vals) end);',
'            end if;',
'        end if;',
'    end loop;',
'    l_ctx := apex_exec.open_query_context(',
'                 p_location        => apex_exec.c_location_local_db,',
'                 p_sql_query       => l_sql,',
'                 p_sql_parameters  => l_parms,',
'                 p_auto_bind_items => true);',
'    while apex_exec.next_row(l_ctx) loop',
'        if l_found then',
unistr('            raise_application_error(-20008, nr_t(''La consulta del reporte devolvi\00F3 m\00E1s de una fila.'', ''The report query returned more than one row.''));'),
'        end if;',
'        l_found := true;',
'        for c in 1 .. apex_exec.get_column_count(l_ctx) loop',
'            l_name := upper(apex_exec.get_column(l_ctx, c).name);',
'            if l_name = ''LAYOUT'' then',
'                p_layout := val(c); l_known := true;',
'            elsif l_name = ''SOURCES'' then',
'                p_sources := val(c); l_known := true;',
'            elsif l_name = ''TEMPLATE_URL'' then',
'                p_tpl := dbms_lob.substr(val(c), 4000, 1); l_known := true;',
'            end if;',
'        end loop;',
'    end loop;',
'    apex_exec.close(l_ctx);',
'    l_ctx := null;',
'    if not l_found then',
unistr('        raise_application_error(-20009, nr_t(''La consulta del reporte no devolvi\00F3 filas.'', ''The report query returned no rows.''));'),
'    end if;',
'    if not l_known then',
'        raise_application_error(-20010, nr_t(''La consulta del reporte debe devolver las columnas LAYOUT y/o SOURCES.'', ''The report query must return the LAYOUT and/or SOURCES columns.''));',
'    end if;',
'    if p_layout is not null and dbms_lob.getlength(p_layout) > 0 then',
'        begin',
'            l_chk := json_object_t.parse(p_layout);',
'        exception',
'            when others then',
unistr('                raise_application_error(-20011, nr_t(''La columna LAYOUT no es un JSON v\00E1lido: '', ''The LAYOUT column is not valid JSON: '') || regexp_replace(sqlerrm, ''^ORA-\005Cd+: '', ''''));'),
'        end;',
'    end if;',
'exception',
'    when others then',
'        if l_ctx is not null then',
'            apex_exec.close(l_ctx);',
'        end if;',
'        raise;',
'end nr_query;',
'',
'procedure nr_write_json(p_sources in clob, p_params in varchar2, p_summary in boolean,',
'                        p_res in json_object_t default null, p_layout in clob default null, p_tpl in varchar2 default null) is',
'    type t_src is record (name varchar2(128), flags varchar2(400), sql_text varchar2(32767));',
'    type t_srcs is table of t_src index by pls_integer;',
'    l_srcs   t_srcs;',
'    l_n      pls_integer := 0;',
'    l_lines  apex_t_varchar2;',
'    l_vals   apex_json.t_values;',
'    l_ctx    apex_exec.t_context;',
'    l_parms  apex_exec.t_parameters;',
'    l_cols   pls_integer;',
'    l_types  apex_t_varchar2 := apex_t_varchar2();',
'    l_scan   varchar2(32767);',
'    l_bind   varchar2(128);',
'    l_seen   varchar2(4000);',
'    l_rows   pls_integer := 0;',
'    l_dt     varchar2(64);',
'    l_blob   blob;',
unistr('    l_rp     json_object_t;   -- resolver: par\00E1metros validados'),
'    l_rt     json_object_t;   -- resolver: tipos',
'    l_ty     varchar2(30);',
'    l_el     json_element_t;',
'    l_keys   json_key_list;',
'begin',
'    if p_res is not null then',
'        l_rp := case when p_res.has(''params'') then p_res.get_object(''params'') else json_object_t() end;',
'        l_rt := case when p_res.has(''types'') then p_res.get_object(''types'') else json_object_t() end;',
'    elsif p_params is not null then',
'        apex_json.parse(l_vals, p_params);',
'    end if;',
'    l_lines := apex_string.split(p_sources, chr(10));',
'    for i in 1 .. l_lines.count loop',
'        if regexp_like(l_lines(i), ''^\s*--@'') then',
'            l_n := l_n + 1;',
'            l_srcs(l_n).name  := upper(regexp_substr(l_lines(i), ''--@\s*([A-Za-z0-9_]+)'', 1, 1, null, 1));',
'            l_srcs(l_n).flags := lower(regexp_replace(l_lines(i), ''^\s*--@\s*[A-Za-z0-9_]+'', ''''));',
'        elsif l_n > 0 then',
'            l_srcs(l_n).sql_text := l_srcs(l_n).sql_text || rtrim(l_lines(i), chr(13)) || chr(10);',
'        end if;',
'    end loop;',
'    if l_n = 0 then',
unistr('        raise_application_error(-20001, nr_t(''Defina al menos una fuente con una l\00EDnea "--@NOMBRE" antes del SELECT.'', ''Define at least one source with a "--@NAME" line before the SELECT.''));'),
'    end if;',
'',
'    apex_json.open_object;',
'    apex_json.write(''ok'', true);',
'    apex_json.open_object(''data'');',
'    for s in 1 .. l_n loop',
'        continue when instr(l_srcs(s).flags, ''summary'') > 0 and not p_summary;',
'        l_srcs(s).sql_text := regexp_replace(rtrim(l_srcs(s).sql_text, '' '' || chr(9) || chr(10) || chr(13)), ''[;/]+$'', '''');',
'',
unistr('        -- Binds que no son \00EDtems de APEX: se toman de los par\00E1metros (data-* del elemento) o NULL'),
'        l_parms.delete;',
'        l_seen := '','';',
'        l_scan := regexp_replace(l_srcs(s).sql_text, ''''''[^'''']*'''''', '' '');',
'        l_scan := regexp_replace(l_scan, ''--[^'' || chr(10) || '']*'', '' '');',
'        for b in 1 .. regexp_count(l_scan, '':[A-Za-z][A-Za-z0-9_$#]*'') loop',
'            l_bind := upper(substr(regexp_substr(l_scan, '':[A-Za-z][A-Za-z0-9_$#]*'', 1, b), 2));',
'            if instr(l_seen, '','' || l_bind || '','') = 0 then',
'                l_seen := l_seen || l_bind || '','';',
'                if p_res is not null then',
unistr('                    -- Resolver: solo APP_* (sesi\00F3n) y los par\00E1metros validados por la funci\00F3n; el resto NULL'),
'                    l_ty := case when l_rt.has(l_bind) then l_rt.get_string(l_bind) end;',
'                    if l_bind like ''APP\_%'' escape ''\'' then',
'                        apex_exec.add_parameter(l_parms, l_bind, v(l_bind));',
'                    elsif not l_rp.has(l_bind) or l_rp.get(l_bind).is_null then',
'                        apex_exec.add_parameter(l_parms, l_bind, to_char(null));',
'                    elsif l_ty = ''number'' then',
'                        apex_exec.add_parameter(l_parms, l_bind, l_rp.get_number(l_bind));',
'                    elsif l_ty = ''date'' then',
'                        apex_exec.add_parameter(l_parms, l_bind, to_date(l_rp.get_string(l_bind), ''YYYY-MM-DD''));',
'                    else',
'                        apex_exec.add_parameter(l_parms, l_bind, l_rp.get_string(l_bind));',
'                    end if;',
'                elsif not nr_is_item(l_bind) then',
'                    apex_exec.add_parameter(l_parms, l_bind,',
'                        case when p_params is not null then apex_json.get_varchar2(p_path => l_bind, p_values => l_vals) end);',
'                end if;',
'            end if;',
'        end loop;',
'',
'        l_ctx := apex_exec.open_query_context(',
'                     p_location        => apex_exec.c_location_local_db,',
'                     p_sql_query       => l_srcs(s).sql_text,',
'                     p_sql_parameters  => l_parms,',
'                     p_auto_bind_items => p_res is null);',
'        l_cols := apex_exec.get_column_count(l_ctx);',
'        l_types := apex_t_varchar2();',
'        apex_json.open_object(l_srcs(s).name);',
'        apex_json.open_array(''cols'');',
'        for c in 1 .. l_cols loop',
'            l_dt := apex_exec.get_column(l_ctx, c).data_type;',
'            l_types.extend;',
'            l_types(c) := case',
'                              when l_dt = apex_exec.c_data_type_number then ''NUMBER''',
'                              when l_dt = apex_exec.c_data_type_date then ''DATE''',
'                              when l_dt = apex_exec.c_data_type_blob then ''BLOB''',
'                              when l_dt = apex_exec.c_data_type_clob then ''CLOB''',
'                              else ''VARCHAR2''',
'                          end;',
'            apex_json.open_object;',
'            apex_json.write(''name'', apex_exec.get_column(l_ctx, c).name);',
'            apex_json.write(''type'', l_types(c));',
'            apex_json.close_object;',
'        end loop;',
'        apex_json.close_array;',
'        apex_json.open_array(''rows'');',
'        while apex_exec.next_row(l_ctx) loop',
'            l_rows := l_rows + 1;',
'            if l_rows > c_max_rows then',
unistr('                raise_application_error(-20002, nr_t(''El reporte supera el m\00E1ximo de '' || c_max_rows || '' filas.'', ''The report exceeds the maximum of '' || c_max_rows || '' rows.''));'),
'            end if;',
'            apex_json.open_array;',
'            for c in 1 .. l_cols loop',
'                if l_types(c) = ''NUMBER'' then',
'                    apex_json.write(apex_exec.get_number(l_ctx, c));',
'                elsif l_types(c) = ''DATE'' then',
'                    apex_json.write(to_char(apex_exec.get_date(l_ctx, c), ''DD/MM/YYYY''));',
'                elsif l_types(c) = ''BLOB'' then',
unistr('                    -- Im\00E1genes u otros binarios: viajan en base64 (sin saltos de l\00EDnea)'),
'                    l_blob := apex_exec.get_blob(l_ctx, c);',
'                    if l_blob is null or dbms_lob.getlength(l_blob) = 0 then',
'                        apex_json.write(to_char(null));',
'                    else',
'                        apex_json.write(apex_web_service.blob2clobbase64(p_blob => l_blob, p_newlines => ''N'', p_padding => ''Y''));',
'                    end if;',
'                elsif l_types(c) = ''CLOB'' then',
'                    apex_json.write(apex_exec.get_clob(l_ctx, c));',
'                else',
'                    apex_json.write(apex_exec.get_varchar2(l_ctx, c));',
'                end if;',
'            end loop;',
'            apex_json.close_array;',
'        end loop;',
'        apex_json.close_array;',
'        apex_json.close_object;',
'        apex_exec.close(l_ctx);',
'    end loop;',
'    apex_json.close_object;',
'    if p_res is not null then',
unistr('        -- Dise\00F1o y par\00E1metros (para {PARAM.X}); las fuentes SQL nunca viajan al navegador'),
'        l_el := p_res.get(''layout'');',
'        if l_el is null then',
unistr('            raise_application_error(-20006, nr_t(''La funci\00F3n resolver no devolvi\00F3 el dise\00F1o.'', ''The resolver function did not return the layout.''));'),
'        end if;',
'        apex_json.write(''layout'', case when l_el.is_object then treat(l_el as json_object_t).to_clob else p_res.get_clob(''layout'') end);',
'        if p_res.has(''templateUrl'') then',
'            apex_json.write(''templateUrl'', p_res.get_string(''templateUrl''));',
'        end if;',
'        apex_json.open_object(''params'');',
'        l_keys := l_rp.get_keys;',
'        if l_keys is not null then',
'            for k in 1 .. l_keys.count loop',
'                apex_json.write(l_keys(k), case when not l_rp.get(l_keys(k)).is_null then l_rp.get_string(l_keys(k)) end, p_write_null => true);',
'            end loop;',
'        end if;',
'        apex_json.close_object;',
'    elsif p_layout is not null and dbms_lob.getlength(p_layout) > 0 then',
unistr('        -- Origen "Consulta": el dise\00F1o le\00EDdo de la tabla (las fuentes SQL tampoco viajan al navegador)'),
'        apex_json.write(''layout'', p_layout);',
'    end if;',
'    if p_res is null and p_tpl is not null then',
'        apex_json.write(''templateUrl'', p_tpl);',
'    end if;',
'    apex_json.close_object;',
'exception',
'    when others then',
'        if l_ctx is not null then',
'            apex_exec.close(l_ctx);',
'        end if;',
'        raise;',
'end nr_write_json;',
'',
'-- 1.26: enviar por correo desde la vista previa (APEX_MAIL).',
unistr('-- Atributo "email": none | to | to_cc | to_cc_bcc; "email_from": remitente (vac\00EDo: Application Email From Address).'),
unistr('-- El navegador env\00EDa x01 = { to, cc, bcc, subject, body, files: [{ name, kind }] } y los archivos en base64 en f01..f03.'),
'',
'-- Valida una lista de direcciones (coma, punto y coma o espacios) y la devuelve separada por comas',
'function nr_mail_list(p_list in varchar2, p_count in out pls_integer) return varchar2 is',
'    l_out varchar2(32767);',
'    l_a   varchar2(320);',
'begin',
'    for i in 1 .. regexp_count(nvl(p_list, '' ''), ''[^,;[:space:]]+'') loop',
'        l_a := regexp_substr(p_list, ''[^,;[:space:]]+'', 1, i);',
'        if length(l_a) > 254 or not regexp_like(l_a, ''^[^@[:space:]<>,;"''''()\\]+@[^@[:space:]<>,;"''''()\\]+\.[A-Za-z]{2,}$'') then',
unistr('            raise_application_error(-20021, nr_t(''Direcci\00F3n de correo inv\00E1lida: '', ''Invalid email address: '') || substr(l_a, 1, 100));'),
'        end if;',
'        p_count := p_count + 1;',
'        l_out := l_out || case when l_out is not null then '','' end || l_a;',
'    end loop;',
'    return l_out;',
'end nr_mail_list;',
'',
'procedure nr_mail(p_mode in varchar2, p_from in varchar2) is',
'    l_req   json_object_t;',
'    l_files json_array_t;',
'    l_file  json_object_t;',
'    l_n     pls_integer := 0;',
'    l_to    varchar2(32767);',
'    l_cc    varchar2(32767);',
'    l_bcc   varchar2(32767);',
'    l_subj  varchar2(4000);',
'    l_body  varchar2(32767);',
'    l_from  varchar2(4000) := trim(p_from);',
'    l_id    number;',
'    l_b64   clob;',
'    l_blob  blob;',
'    l_tot   number := 0;',
'    l_kind  varchar2(10);',
'    l_name  varchar2(400);',
'    l_mime  varchar2(200);',
'    l_head  raw(4);',
'    l_parts apex_application_global.vc_arr2;',
'    type t_blobs is table of blob index by pls_integer;',
'    l_blobs t_blobs;',
'    type t_names is table of varchar2(400) index by pls_integer;',
'    l_names t_names;',
'    l_mimes t_names;',
'begin',
'    if nvl(p_mode, ''none'') not in (''to'', ''to_cc'', ''to_cc_bcc'') then',
unistr('        raise_application_error(-20020, nr_t(''El env\00EDo por correo no est\00E1 habilitado en esta acci\00F3n.'', ''Sending by email is not enabled on this action.''));'),
'    end if;',
'    l_req := json_object_t.parse(apex_application.g_x01);',
'    l_to  := nr_mail_list(l_req.get_string(''to''), l_n);',
'    l_cc  := nr_mail_list(l_req.get_string(''cc''), l_n);',
'    l_bcc := nr_mail_list(l_req.get_string(''bcc''), l_n);',
'    if l_to is null then',
'        raise_application_error(-20022, nr_t(''Indique al menos un destinatario en Para.'', ''Enter at least one recipient in To.''));',
'    end if;',
'    if (l_cc is not null and p_mode = ''to'') or (l_bcc is not null and p_mode <> ''to_cc_bcc'') then',
unistr('        raise_application_error(-20023, nr_t(''La acci\00F3n no permite copia (CC / CCO).'', ''The action does not allow copies (CC / BCC).''));'),
'    end if;',
'    if l_n > c_mail_max_rcpt then',
unistr('        raise_application_error(-20024, nr_t(''M\00E1ximo '' || c_mail_max_rcpt || '' destinatarios.'', ''Maximum '' || c_mail_max_rcpt || '' recipients.''));'),
'    end if;',
'    l_subj := substr(regexp_replace(trim(l_req.get_string(''subject'')), ''[[:cntrl:]]'', '' ''), 1, 200);',
'    if l_subj is null then',
'        raise_application_error(-20025, nr_t(''Indique el asunto.'', ''Enter the subject.''));',
'    end if;',
'    l_body := substr(l_req.get_string(''body''), 1, 4000);',
'    if l_from is null then',
'        l_from := trim(apex_plugin_util.replace_substitutions(p_value => ''&APP_EMAIL.'', p_escape => false));',
'    end if;',
'    if l_from is null or l_from = ''&APP_EMAIL.'' then',
unistr('        raise_application_error(-20026, nr_t(''Configure el remitente: atributo "Email From" de la acci\00F3n o "Application Email From Address" de la aplicaci\00F3n.'','),
'                                             ''Configure the sender: "Email From" attribute of the action or the application''''s "Application Email From Address".''));',
'    end if;',
'',
'    -- Archivos: f01..f03, tipo y firma verificados (PDF: %PDF; Excel, Word y ZIP: PK)',
'    l_files := l_req.get_array(''files'');',
'    if l_files is null or l_files.get_size = 0 or l_files.get_size > 3 then',
'        raise_application_error(-20027, nr_t(''No hay archivo para adjuntar.'', ''There is no file to attach.''));',
'    end if;',
'    for i in 0 .. l_files.get_size - 1 loop',
'        l_file := treat(l_files.get(i) as json_object_t);',
'        l_kind := lower(l_file.get_string(''kind''));',
'        l_mime := case l_kind',
'                      when ''pdf''  then ''application/pdf''',
'                      when ''xlsx'' then ''application/vnd.openxmlformats-officedocument.spreadsheetml.sheet''',
'                      when ''docx'' then ''application/vnd.openxmlformats-officedocument.wordprocessingml.document''',
'                      when ''zip''  then ''application/zip''',
'                  end;',
'        if l_mime is null then',
'            raise_application_error(-20028, nr_t(''Tipo de archivo no permitido.'', ''File type not allowed.''));',
'        end if;',
'        if i = 0 then',
'            l_parts := apex_application.g_f01;',
'        elsif i = 1 then',
'            l_parts := apex_application.g_f02;',
'        else',
'            l_parts := apex_application.g_f03;',
'        end if;',
'        dbms_lob.createtemporary(l_b64, true);',
'        for p in 1 .. l_parts.count loop',
'            if l_parts(p) is not null then',
'                dbms_lob.writeappend(l_b64, length(l_parts(p)), l_parts(p));',
'            end if;',
'        end loop;',
'        if dbms_lob.getlength(l_b64) = 0 then',
'            raise_application_error(-20027, nr_t(''No hay archivo para adjuntar.'', ''There is no file to attach.''));',
'        end if;',
'        l_blob := apex_web_service.clobbase642blob(l_b64);',
'        dbms_lob.freetemporary(l_b64);',
'        l_tot  := l_tot + dbms_lob.getlength(l_blob);',
'        if l_tot > c_mail_max_bytes then',
unistr('            raise_application_error(-20029, nr_t(''Los adjuntos superan el m\00E1ximo de '' || c_mail_max_bytes / 1048576 || '' MB.'','),
'                                                 ''The attachments exceed the maximum of '' || c_mail_max_bytes / 1048576 || '' MB.''));',
'        end if;',
'        l_head := dbms_lob.substr(l_blob, 4, 1);',
'        if (l_kind = ''pdf'' and l_head <> hextoraw(''25504446'')) or (l_kind <> ''pdf'' and l_head <> hextoraw(''504B0304'')) then',
'            raise_application_error(-20028, nr_t(''Tipo de archivo no permitido.'', ''File type not allowed.''));',
'        end if;',
unistr('        -- Nombre sin rutas ni caracteres de control; la extensi\00F3n la decide el tipo'),
'        l_name := substr(ltrim(regexp_replace(regexp_replace(nvl(l_file.get_string(''name''), ''report''), ''[\/:*?"<>|[:cntrl:]]'', ''_''),',
'                                        ''\.(pdf|xlsx|docx|zip)$'', '''', 1, 1, ''i''), ''. ''), 1, 180);',
'        l_names(i + 1) := nvl(l_name, ''report'') || ''.'' || l_kind;',
'        l_mimes(i + 1) := l_mime;',
'        l_blobs(i + 1) := l_blob;',
'    end loop;',
'',
'    begin',
'    l_id := apex_mail.send(',
'                p_to        => l_to,',
'                p_cc        => l_cc,',
'                p_bcc       => l_bcc,',
'                p_from      => l_from,',
'                p_subj      => l_subj,',
'                p_body      => nvl(l_body, '' ''),',
'                p_body_html => ''<div style="font-family:Arial,Helvetica,sans-serif;font-size:14px;white-space:pre-wrap">''',
'                               || apex_escape.html(l_body) || ''</div>'');',
'    for i in 1 .. l_blobs.count loop',
'        apex_mail.add_attachment(p_mail_id => l_id, p_attachment => l_blobs(i), p_filename => l_names(i), p_mime_type => l_mimes(i));',
'    end loop;',
'    apex_mail.push_queue;',
'    exception',
'        when others then',
'            if sqlerrm like ''%SMTP_HOST_ADDRESS%'' then',
unistr('                raise_application_error(-20030, nr_t(''El servidor de correo (SMTP) de la instancia de APEX no est\00E1 configurado (SMTP_HOST_ADDRESS).'','),
'                                                     ''The APEX instance mail server (SMTP) is not configured (SMTP_HOST_ADDRESS).''));',
'            end if;',
'            raise;',
'    end;',
'',
'    apex_json.open_object;',
'    apex_json.write(''ok'', true);',
'    apex_json.write(''id'', l_id);',
'    apex_json.close_object;',
'end nr_mail;',
'',
'function render(p_dynamic_action in apex_plugin.t_dynamic_action,',
'                p_plugin         in apex_plugin.t_plugin)',
'    return apex_plugin.t_dynamic_action_render_result is',
'    l_r    apex_plugin.t_dynamic_action_render_result;',
'    l_init varchar2(32767) := trim(p_dynamic_action.init_javascript_code);',
'begin',
'    apex_javascript.add_library(p_name => ''novareport'', p_directory => p_plugin.file_prefix,',
'                                p_check_to_add_minified => false);',
'    l_r.ajax_identifier := apex_plugin.get_ajax_identifier;',
'    l_r.function_name   := ''novaReport.da'';',
'    l_r.function_param.open_object;',
'    l_r.function_param.put(''ajaxIdentifier'', l_r.ajax_identifier);',
'    l_r.function_param.put(''layout'',      p_dynamic_action.attributes.get_varchar2(''layout''));',
'    l_r.function_param.put(''format'',      p_dynamic_action.attributes.get_varchar2(''format''));',
'    l_r.function_param.put(''output'',      p_dynamic_action.attributes.get_varchar2(''output''));',
'    l_r.function_param.put(''items'',       p_dynamic_action.attributes.get_varchar2(''items''));',
'    l_r.function_param.put(''pdfAction'',   p_dynamic_action.attributes.get_varchar2(''pdf_action''));',
'    l_r.function_param.put(''templateUrl'', p_dynamic_action.attributes.get_varchar2(''template_url''));',
'    l_r.function_param.put(''message'',     p_dynamic_action.attributes.get_varchar2(''message''));',
'    l_r.function_param.put(''origin'',      nvl(p_dynamic_action.attributes.get_varchar2(''origin''), ''attributes''));',
'    l_r.function_param.put(''lang'',        nvl(p_dynamic_action.attributes.get_varchar2(''language''), ''auto''));',
'    l_r.function_param.put(''email'',       nvl(p_dynamic_action.attributes.get_varchar2(''email''), ''none''));',
'    if l_init is not null then',
'        l_r.function_param.put_function(p_key => ''init'', p_code => l_init, p_type => apex_javascript.c_type_function);',
'    end if;',
'    l_r.function_param.close_object;',
'    return l_r;',
'end render;',
'',
'function ajax(p_dynamic_action in apex_plugin.t_dynamic_action,',
'              p_plugin         in apex_plugin.t_plugin)',
'    return apex_plugin.t_dynamic_action_ajax_result is',
'    l_r   apex_plugin.t_dynamic_action_ajax_result;',
'    l_out clob;',
'    l_res json_object_t;',
'    l_lay clob;',
'    l_src clob;',
'    l_tpl varchar2(4000);',
'begin',
'    g_nr_lang := nr_lang(p_dynamic_action.attributes.get_varchar2(''language''));',
'    begin',
'        if apex_application.g_x05 = ''EMAIL'' then',
'            -- 1.26: enviar por correo el archivo de la vista previa',
'            apex_json.initialize_clob_output;',
'            nr_mail(p_mode => p_dynamic_action.attributes.get_varchar2(''email''),',
'                    p_from => p_dynamic_action.attributes.get_varchar2(''email_from''));',
'        elsif nvl(p_dynamic_action.attributes.get_varchar2(''origin''), ''attributes'') = ''resolver'' then',
unistr('            -- Nunca se acepta SQL ni dise\00F1o del navegador: solo ID (x03) + par\00E1metros (x01)'),
'            l_res := nr_resolve(p_fn     => p_dynamic_action.attributes.get_varchar2(''resolver''),',
'                                p_id     => apex_application.g_x03,',
'                                p_params => apex_application.g_x01);',
'            apex_json.initialize_clob_output;',
'            nr_write_json(p_sources => l_res.get_clob(''sources''),',
'                          p_params  => null,',
'                          p_summary => apex_application.g_x02 = ''Y'',',
'                          p_res     => l_res);',
'        elsif p_dynamic_action.attributes.get_varchar2(''origin'') = ''query'' then',
unistr('            -- Dise\00F1o y/o fuentes desde una consulta; lo que no devuelva se toma de los atributos'),
'            nr_query(p_sql     => p_dynamic_action.attributes.get_varchar2(''report_query''),',
'                     p_params  => apex_application.g_x01,',
'                     p_layout  => l_lay,',
'                     p_sources => l_src,',
'                     p_tpl     => l_tpl);',
'            apex_json.initialize_clob_output;',
'            nr_write_json(p_sources => case when l_src is not null and dbms_lob.getlength(l_src) > 0 then l_src',
'                                            else to_clob(p_dynamic_action.attributes.get_varchar2(''sources'')) end,',
'                          p_params  => apex_application.g_x01,',
'                          p_summary => apex_application.g_x02 = ''Y'',',
'                          p_layout  => l_lay,',
'                          p_tpl     => l_tpl);',
'        else',
'            apex_json.initialize_clob_output;',
'            nr_write_json(p_sources => p_dynamic_action.attributes.get_varchar2(''sources''),',
'                          p_params  => apex_application.g_x01,',
'                          p_summary => apex_application.g_x02 = ''Y'');',
'        end if;',
'        l_out := apex_json.get_clob_output;',
'        apex_json.free_output;',
'    exception',
'        when others then',
'            apex_json.free_output;',
'            apex_json.initialize_clob_output;',
'            apex_json.open_object;',
'            apex_json.write(''ok'', false);',
unistr('            -- sin el prefijo ORA-nnnnn ni la pila (ORA-06512) de la funci\00F3n resolver'),
'            apex_json.write(''msg'', regexp_replace(regexp_replace(sqlerrm, ''^ORA-\d+: '', ''''), ''\s*ORA-06512:.*$'', '''', 1, 1, ''n''));',
'            apex_json.close_object;',
'            l_out := apex_json.get_clob_output;',
'            apex_json.free_output;',
'    end;',
'    apex_util.prn(l_out, false);',
'    return l_r;',
'end ajax;',
''))
,p_api_version=>2
,p_render_function=>'render'
,p_ajax_function=>'ajax'
,p_standard_attributes=>'INIT_JAVASCRIPT_CODE'
,p_substitute_attributes=>true
,p_help_text=>'<p>Generates PDF, styled Excel and Word reports from SQL sources and a JSON layout. Batch mode: one file per document inside a ZIP, with an optional summary. Built-in texts in English or Spanish (Language attribute, <code>lang</code> in the layout or the APEX session language). Libraries load on demand.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('<p>Genera reportes PDF, Excel con estilos y Word desde fuentes SQL y un dise\00F1o JSON. Modo lote: un archivo por documento dentro de un ZIP, con resumen opcional. Librer\00EDas (jsPDF, autotable, ExcelJS, docx, docxtemplater, JSZip) se cargan bajo demanda.')
||'</p>'
,p_version_identifier=>'1.26.0'
,p_about_url=>'https://github.com/danielramirezasyn/novareport'
,p_files_version=>41
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175479)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>3
,p_display_sequence=>30
,p_static_id=>'format'
,p_prompt=>'Format'
,p_apexlang_name=>'formato'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'pdf'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>'<p>Format to generate. Can be overridden with <code>data-format</code> on the triggering element.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('Formato a generar. Puede sobrescribirse con <code>data-format</code> en el elemento que dispara la acci\00F3n.')
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175498)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_display_sequence=>20
,p_display_value=>'Excel (styled .xlsx)'
,p_return_value=>'xlsx'
,p_apexlang_name=>'excelXlsxConEstilos'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175497)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_display_sequence=>10
,p_display_value=>'PDF'
,p_return_value=>'pdf'
,p_apexlang_name=>'pdf'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175501)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_display_sequence=>50
,p_display_value=>'All (PDF + Excel + Word)'
,p_return_value=>'all'
,p_apexlang_name=>'todosPdfExcelWord'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175500)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_display_sequence=>40
,p_display_value=>'Word from template'
,p_return_value=>'docx-template'
,p_apexlang_name=>'wordDesdePlantilla'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175499)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_display_sequence=>30
,p_display_value=>'Word (.docx)'
,p_return_value=>'docx'
,p_apexlang_name=>'wordDocx'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175481)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>5
,p_display_sequence=>50
,p_static_id=>'items'
,p_prompt=>'Items to Submit'
,p_apexlang_name=>'temsAEnviar'
,p_attribute_type=>'PAGE ITEMS'
,p_is_required=>false
,p_is_translatable=>false
,p_help_text=>'<p>Items whose current on-screen value is submitted before the queries run.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('\00CDtems cuyo valor actual de pantalla se env\00EDa antes de ejecutar las consultas.')
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175478)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>2
,p_display_sequence=>20
,p_static_id=>'layout'
,p_prompt=>'Layout (JSON)'
,p_apexlang_name=>'diseoJson'
,p_attribute_type=>'TEXTAREA'
,p_is_required=>false
,p_display_length=>80
,p_max_length=>4000
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'NOT_EQUALS'
,p_depending_on_expression=>'resolver'
,p_help_text=>'<p>Layout as JSON (or the name of a global JavaScript variable holding it). Section types accept the original names (tabla, ficha, texto...) or their English aliases (table, details, text...). See docs/DISENO.md.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('Dise\00F1o en JSON (o el nombre de una variable JavaScript global con el dise\00F1o). Secciones: header, ficha, tabla, alerta, texto, salto. Plantillas {COL}, {FUENTE.COL}, {DOC.COL}, {ITEM.P1_X}, {NOW}, {PAGE}/{PAGES}; formatos {COL|money}, |int, |num:3, |p')
||'ct, |date, |upper. Reutilice bloques con "defs" y "@NOMBRE". Para Excel use "xlsx.sheets"; para lotes "batch" (zipName, summary, chunkSize, maxDocs).'
||unistr(' Con origen Consulta es opcional: se usa si la consulta no devuelve LAYOUT.')
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175484)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>8
,p_display_sequence=>80
,p_static_id=>'message'
,p_prompt=>'Wait Message'
,p_apexlang_name=>'mensajeDeEspera'
,p_attribute_type=>'TEXT'
,p_is_required=>false
,p_max_length=>200
,p_is_translatable=>false
,p_help_text=>'Text shown while the data is fetched. Empty: "Fetching data..." / "Consultando datos..." according to the language.'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175485)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>9
,p_display_sequence=>5
,p_static_id=>'origin'
,p_prompt=>'Origin'
,p_apexlang_name=>'origen'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'attributes'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>'<p><b>Attributes</b>: SQL sources and layout are set on this action. <b>Query</b>: a query returns one row with the layout and/or sources stored in your own table. <b>Resolver</b>: the browser only sends the report ID (<code>data-report</code>) and a PL/SQL function returns sources and layout.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('<p><b>Atributos</b>: las fuentes SQL y el dise\00F1o se configuran en esta acci\00F3n.</p><p><b>Resolver</b>: el navegador solo env\00EDa el ID del reporte (<code>data-report</code> u <code>o.report</code> en Initialization Code) y los par\00E1metros; una funci\00F3n PL')
||unistr('/SQL valida el acceso y devuelve fuentes y dise\00F1o. Nunca se acepta SQL desde el navegador.</p><p><b>Consulta</b>: una consulta (sobre la tabla que usted elija) devuelve una fila con las columnas <code>LAYOUT</code> y/o <code>SOURCES</code> (y opcional <code>TEMP')
||unistr('LATE_URL</code>). Lo que no devuelva se toma de los atributos de esta acci\00F3n.</p>')
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175527)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_display_sequence=>10
,p_display_value=>'Attributes (sources and layout here)'
,p_return_value=>'attributes'
,p_apexlang_name=>'atributos'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175530)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_display_sequence=>15
,p_display_value=>'Query (layout and/or SQL from a table)'
,p_return_value=>'query'
,p_apexlang_name=>'consulta'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175528)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_display_sequence=>20
,p_display_value=>'Resolver (PL/SQL function by report ID)'
,p_return_value=>'resolver'
,p_apexlang_name=>'resolver'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175480)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>4
,p_display_sequence=>40
,p_static_id=>'output'
,p_prompt=>'Output'
,p_apexlang_name=>'salida'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'file'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>'<p><b>Preview</b> shows the document in a dialog (PDF, Excel and Word) with a Download button, without downloading it; with several documents it shows one file with all of them.</p><p>Can be overridden with <code>data-output</code> on the element (e.g. a button with data-output="zip" or data-output="preview").</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('<p><b>Vista previa</b> muestra el documento en un di\00E1logo (PDF, Excel y Word) con un bot\00F3n Descargar, sin descargarlo; con varios documentos muestra un solo archivo con todos.</p><p>Puede sobrescribirse con <code>data-output</code> en el elemento (p. ej. un bot\00F3n con data-output="zip" o data-output="preview").</p>')
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175507)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175480)
,p_display_sequence=>10
,p_display_value=>'File (ZIP when there are several documents)'
,p_return_value=>'file'
,p_apexlang_name=>'archivoZipSiHayVariosDocumentos'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175509)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175480)
,p_display_sequence=>30
,p_display_value=>'One file with all documents'
,p_return_value=>'merge'
,p_apexlang_name=>'unSoloArchivoConTodosLosDocumentos'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175510)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175480)
,p_display_sequence=>40
,p_display_value=>'Preview (dialog)'
,p_return_value=>'preview'
,p_apexlang_name=>'vistaPrevia'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175508)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175480)
,p_display_sequence=>20
,p_display_value=>'ZIP: one file per document + summary'
,p_return_value=>'zip'
,p_apexlang_name=>'zipUnArchivoPorDocumentoResumen'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175482)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>6
,p_display_sequence=>60
,p_static_id=>'pdf_action'
,p_prompt=>'Single-Document PDF'
,p_apexlang_name=>'pdfDeUnDocumento'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'open'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175517)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175482)
,p_display_sequence=>10
,p_display_value=>'Open in a new tab (with wait screen)'
,p_return_value=>'open'
,p_apexlang_name=>'abrirEnUnaPestaaNuevaConPantallaDeEspera'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706175518)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706175482)
,p_display_sequence=>20
,p_display_value=>'Download'
,p_return_value=>'download'
,p_apexlang_name=>'descargar'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(67617776389830689)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>12
,p_display_sequence=>90
,p_static_id=>'language'
,p_prompt=>'Language'
,p_apexlang_name=>'language'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'auto'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>'<p>Language of the plugin''s own texts (messages, <i>Totals</i>, <i>Subtotal</i>, <i>Yes/No</i>, <i>Page X of Y</i>...). <b>Automatic</b>: Spanish when the APEX session language is Spanish, English otherwise. <code>"lang": "en" | "es"</code> in the layout overrides this attribute.</p><p><i>Espa'||unistr('\00F1')||'ol:</i> idioma de los textos propios del plugin. <b>Autom'||unistr('\00E1')||'tico</b>: espa'||unistr('\00F1')||'ol si la sesi'||unistr('\00F3')||'n de APEX est'||unistr('\00E1')||' en espa'||unistr('\00F1')||'ol; ingl'||unistr('\00E9')||'s en los dem'||unistr('\00E1')||'s casos.</p>'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(67617876609830689)
,p_plugin_attribute_id=>wwv_flow_imp.id(67617776389830689)
,p_display_sequence=>10
,p_display_value=>'Automatic (APEX session language)'
,p_return_value=>'auto'
,p_apexlang_name=>'automatic'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(67617914710830689)
,p_plugin_attribute_id=>wwv_flow_imp.id(67617776389830689)
,p_display_sequence=>20
,p_display_value=>'English'
,p_return_value=>'en'
,p_apexlang_name=>'english'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(67618067864830689)
,p_plugin_attribute_id=>wwv_flow_imp.id(67617776389830689)
,p_display_sequence=>30
,p_display_value=>unistr('Espa\00F1ol')
,p_return_value=>'es'
,p_apexlang_name=>'espanol'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175486)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>10
,p_display_sequence=>6
,p_static_id=>'resolver'
,p_prompt=>'Resolver Function'
,p_apexlang_name=>'funcionResolver'
,p_attribute_type=>'TEXT'
,p_is_required=>true
,p_default_value=>'nrd_catalogo_pkg.resolver'
,p_display_length=>60
,p_max_length=>400
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'EQUALS'
,p_depending_on_expression=>'resolver'
,p_help_text=>'<p>Function <code>f(p_id in varchar2, p_params in clob) return clob</code> returning <code>{ "sources", "layout", "params", "types" }</code>. It must validate role and parameters. See docs/API.md.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||unistr('Funci\00F3n <code>f(p_id in varchar2, p_params in clob) return clob</code> que devuelve <code>{ "sources": "--@X ...", "layout": {...}, "params": {...}, "types": {"P": "text|number|date"} }</code>. Debe validar rol y par\00E1metros. Ver docs/API.md.')
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175529)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>11
,p_display_sequence=>7
,p_static_id=>'report_query'
,p_prompt=>'Report Query'
,p_apexlang_name=>'consultaDelReporte'
,p_attribute_type=>'TEXTAREA'
,p_is_required=>true
,p_display_length=>80
,p_max_length=>4000
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'EQUALS'
,p_depending_on_expression=>'query'
,p_examples=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select layout, fuentes as sources',
'  from mis_reportes',
' where codigo = :P5_REPORTE'))
,p_help_text=>'<p>Query returning <b>one row</b> with the layout and/or SQL sources stored in a table. Recognized column aliases: <code>LAYOUT</code> (JSON, CLOB), <code>SOURCES</code> (SQL sources with <code>--@NAME</code> lines) and <code>TEMPLATE_URL</code> (optional). Anything not returned is taken from the Layout and SQL Sources attributes. The saved SQL runs with the schema privileges: restrict who can change that table.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||wwv_flow_string.join(wwv_flow_t_varchar2(
unistr('<p>Consulta que devuelve <b>una fila</b> con el dise\00F1o y/o las fuentes SQL guardados en una tabla. Columnas reconocidas por su alias:</p>'),
unistr('<ul><li><code>LAYOUT</code>: dise\00F1o JSON (CLOB).</li><li><code>SOURCES</code>: fuentes SQL con l\00EDneas <code>--@NOMBRE</code> (CLOB).</li><li><code>TEMPLATE_URL</code>: plantilla Word (opcional).</li></ul>'),
unistr('<p>Lo que no devuelva se toma de los atributos Dise\00F1o y Fuentes SQL. Admite \00EDtems de APEX (:P5_X) y binds desde <code>data-*</code>. Las fuentes SQL no viajan al navegador.</p>'),
unistr('<p><b>Seguridad</b>: el SQL guardado se ejecuta con los privilegios del schema; restrinja INSERT/UPDATE sobre esa tabla a los desarrolladores.</p>')))
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175477)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>1
,p_display_sequence=>10
,p_static_id=>'sources'
,p_prompt=>'SQL Sources'
,p_apexlang_name=>'fuentesSql'
,p_attribute_type=>'TEXTAREA'
,p_is_required=>false
,p_display_length=>80
,p_max_length=>4000
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706175485)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'NOT_EQUALS'
,p_depending_on_expression=>'resolver'
,p_help_text=>'<p>One or more queries. Each starts with a <code>--@NAME</code> line (add <code>summary</code> to run it only for ZIP downloads with a summary). <b>DOCS</b> (optional): one row per document, <code>DOC_KEY</code> column required. Other sources with a <code>DOC_KEY</code> column are split per document. APEX items bind automatically (:P1_X); other binds (:DET) take their value from <code>data-*</code> attributes of the triggering element.</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||wwv_flow_string.join(wwv_flow_t_varchar2(
unistr('Una o varias consultas. Cada una inicia con una l\00EDnea <code>--@NOMBRE</code> (agregue <code>summary</code> para que solo se ejecute en descargas ZIP con resumen).'),
'<ul><li><b>DOCS</b> (opcional): una fila por documento; columna <code>DOC_KEY</code> obligatoria.</li>',
unistr('<li>Las dem\00E1s fuentes con columna <code>DOC_KEY</code> se reparten por documento; sin ella, se comparten.</li>'),
unistr('<li>Los \00EDtems de APEX se enlazan solos (:P1_X). Otros binds (:DET) toman su valor de los atributos <code>data-*</code> del elemento que dispara la acci\00F3n (data-det) o quedan en NULL.</li></ul>'),
'<p>Con origen Consulta es opcional: se usa si la consulta no devuelve SOURCES.</p>'))
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706175483)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>7
,p_display_sequence=>70
,p_static_id=>'template_url'
,p_prompt=>'Word Template (URL)'
,p_apexlang_name=>'plantillaWordUrl'
,p_attribute_type=>'TEXT'
,p_is_required=>true
,p_display_length=>80
,p_max_length=>4000
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706175479)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'EQUALS'
,p_depending_on_expression=>'docx-template'
,p_help_text=>'<p>URL of the .docx with placeholders {FIELD}, {SOURCE.FIELD}, loops {#SOURCE}...{/SOURCE} and formats {FIELD|money}. E.g.: #APP_FILES#templates/letter.docx</p><p><i>Espa'||unistr('\00F1')||'ol:</i></p>'||'URL del .docx con marcadores {CAMPO}, {FUENTE.CAMPO}, bucles {#FUENTE}...{/FUENTE} y formatos {CAMPO|money}. Ej.: #APP_FILES#plantillas/carta.docx'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706176001)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>13
,p_display_sequence=>45
,p_static_id=>'email'
,p_prompt=>'Send by Email'
,p_apexlang_name=>'enviarPorCorreo'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'none'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>unistr('<p>Adds a <b>Send by email</b> button to the <b>Preview</b> dialog (Output = Preview or <code>data-output="preview"</code>). The value sets the recipient fields of the form: <b>To</b>, <b>To + CC</b> or <b>To + CC + BCC</b>. The file being viewed (or all formats, with Format = All) is sent from the server with <code>APEX_MAIL</code>; the server checks this attribute, the addresses (up to 50), the file type and size (up to 20 MB). Requires the instance mail server (SMTP) to be configured. Not available from the layout (JSON).</p><p><i>Espa\00F1ol:</i> agrega el bot\00F3n <b>Enviar por correo</b> al di\00E1logo de <b>Vista previa</b> (Output = Preview o <code>data-output="preview"</code>). El valor define los campos de destinatarios del formulario: <b>Para</b>, <b>Para + CC</b> o <b>Para + CC + CCO</b>. El archivo que se est\00E1 viendo (o todos los formatos, con Format = All) se env\00EDa desde el servidor con <code>APEX_MAIL</code>; el servidor valida este atributo, las direcciones (hasta 50), el tipo y el tama\00F1o del archivo (hasta 20 MB). Requiere el servidor de correo (SMTP) de la instancia configurado. No se configura desde el dise\00F1o (JSON).</p>')
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706176003)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706176001)
,p_display_sequence=>10
,p_display_value=>'Disabled'
,p_return_value=>'none'
,p_apexlang_name=>'deshabilitado'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706176004)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706176001)
,p_display_sequence=>20
,p_display_value=>'To'
,p_return_value=>'to'
,p_apexlang_name=>'para'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706176005)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706176001)
,p_display_sequence=>30
,p_display_value=>'To + CC'
,p_return_value=>'to_cc'
,p_apexlang_name=>'paraCc'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(71250679706176006)
,p_plugin_attribute_id=>wwv_flow_imp.id(71250679706176001)
,p_display_sequence=>40
,p_display_value=>'To + CC + BCC'
,p_return_value=>'to_cc_bcc'
,p_apexlang_name=>'paraCcBcc'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(71250679706176002)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>14
,p_display_sequence=>46
,p_static_id=>'email_from'
,p_prompt=>'Email From'
,p_apexlang_name=>'remitente'
,p_attribute_type=>'TEXT'
,p_is_required=>false
,p_max_length=>320
,p_is_translatable=>false
,p_depending_on_attribute_id=>wwv_flow_imp.id(71250679706176001)
,p_depending_on_has_to_exist=>true
,p_depending_on_condition_type=>'NOT_EQUALS'
,p_depending_on_expression=>'none'
,p_help_text=>unistr('<p>Sender address. Empty: the application''s <b>Application Email From Address</b> (<code>&amp;APP_EMAIL.</code>). Accepts substitutions (<code>&amp;P0_EMAIL.</code>). It is always set on the server, never from the browser.</p><p><i>Espa\00F1ol:</i> direcci\00F3n del remitente. Vac\00EDo: <b>Application Email From Address</b> de la aplicaci\00F3n (<code>&amp;APP_EMAIL.</code>). Acepta sustituciones (<code>&amp;P0_EMAIL.</code>). Siempre se fija en el servidor, nunca desde el navegador.</p>')
);
end;
/
begin
wwv_flow_imp.g_varchar2_table := wwv_flow_imp.empty_varchar2_table;
wwv_flow_imp.g_varchar2_table(1) := '2F2A210A202A206E6F76615265706F727420312E32362E30202D20504446202F20457863656C202F20576F7264207265706F72747320666F72204F7261636C6520415045582028454E202F204553290A202A2068747470733A2F2F6769746875622E636F';
wwv_flow_imp.g_varchar2_table(2) := '6D2F64616E69656C72616D6972657A6173796E2F6E6F76617265706F7274202D204C6963656E636961204D49540A202A204E6F7661436F6465202D20706C7567696E2064652041636369C3B36E2044696EC3A16D69636120434F4D2E4E4F5641434F4445';
wwv_flow_imp.g_varchar2_table(3) := '2E4E4F56415245504F52540A202A0A202A204D6F746F72206465206C61796F75743A20756E206D69736D6F2064697365C3B16F20284A534F4E29207920756E6173206D69736D6173206675656E7465732053514C2067656E6572616E0A202A2050444620';
wwv_flow_imp.g_varchar2_table(4) := '286A73504446202B206175746F7461626C65292C20457863656C20636F6E20657374696C6F732028457863656C4A53292C20576F72642028646F637829206F20576F72642064657364650A202A20706C616E74696C6C612028646F637874656D706C6174';
wwv_flow_imp.g_varchar2_table(5) := '6572292E204D6F646F206C6F74653A20756E206172636869766F20706F7220646F63756D656E746F20656E20756E205A495020284A535A6970292E0A202A2F0A77696E646F772E6E6F76615265706F72743D66756E6374696F6E28297B22757365207374';
wwv_flow_imp.g_varchar2_table(6) := '72696374223B76617220653D7B6A737064663A7B75726C3A2268747470733A2F2F63646E6A732E636C6F7564666C6172652E636F6D2F616A61782F6C6962732F6A737064662F342E322E312F6A737064662E756D642E6D696E2E6A73222C6F6B3A66756E';
wwv_flow_imp.g_varchar2_table(7) := '6374696F6E28297B72657475726E21282177696E646F772E6A737064667C7C2177696E646F772E6A737064662E6A73504446297D7D2C6175746F7461626C653A7B75726C3A2268747470733A2F2F63646E6A732E636C6F7564666C6172652E636F6D2F61';
wwv_flow_imp.g_varchar2_table(8) := '6A61782F6C6962732F6A737064662D6175746F7461626C652F332E382E342F6A737064662E706C7567696E2E6175746F7461626C652E6D696E2E6A73222C6F6B3A66756E6374696F6E28297B72657475726E21212877696E646F772E6A73706466262677';
wwv_flow_imp.g_varchar2_table(9) := '696E646F772E6A737064662E6A73504446262677696E646F772E6A737064662E6A735044462E4150492E6175746F5461626C65297D7D2C657863656C6A733A7B75726C3A2268747470733A2F2F63646E6A732E636C6F7564666C6172652E636F6D2F616A';
wwv_flow_imp.g_varchar2_table(10) := '61782F6C6962732F657863656C6A732F342E342E302F657863656C6A732E6D696E2E6A73222C6F6B3A66756E6374696F6E28297B72657475726E212177696E646F772E457863656C4A537D7D2C6A737A69703A7B75726C3A2268747470733A2F2F63646E';
wwv_flow_imp.g_varchar2_table(11) := '6A732E636C6F7564666C6172652E636F6D2F616A61782F6C6962732F6A737A69702F332E31302E312F6A737A69702E6D696E2E6A73222C6F6B3A66756E6374696F6E28297B72657475726E212177696E646F772E4A535A69707D7D2C646F63783A7B7572';
wwv_flow_imp.g_varchar2_table(12) := '6C3A2268747470733A2F2F63646E2E6A7364656C6976722E6E65742F6E706D2F646F637840392E352E312F646973742F696E6465782E696966652E6A73222C6F6B3A66756E6374696F6E28297B72657475726E21282177696E646F772E646F63787C7C21';
wwv_flow_imp.g_varchar2_table(13) := '77696E646F772E646F63782E446F63756D656E74297D7D2C70697A7A69703A7B75726C3A2268747470733A2F2F63646E2E6A7364656C6976722E6E65742F6E706D2F70697A7A697040332E312E382F646973742F70697A7A69702E6D696E2E6A73222C6F';
wwv_flow_imp.g_varchar2_table(14) := '6B3A66756E6374696F6E28297B72657475726E212177696E646F772E50697A5A69707D7D2C646F637874656D706C617465723A7B75726C3A2268747470733A2F2F63646E2E6A7364656C6976722E6E65742F6E706D2F646F637874656D706C6174657240';
wwv_flow_imp.g_varchar2_table(15) := '332E36302E302F6275696C642F646F637874656D706C617465722E6D696E2E6A73222C6F6B3A66756E6374696F6E28297B72657475726E212177696E646F772E646F637874656D706C617465727D7D2C7172636F64653A7B75726C3A2268747470733A2F';
wwv_flow_imp.g_varchar2_table(16) := '2F63646E2E6A7364656C6976722E6E65742F6E706D2F7172636F64652D67656E657261746F7240312E342E342F7172636F64652E6A73222C6F6B3A66756E6374696F6E28297B72657475726E2266756E6374696F6E223D3D747970656F662077696E646F';
wwv_flow_imp.g_varchar2_table(17) := '772E7172636F64657D7D2C63686172746A733A7B75726C3A2268747470733A2F2F63646E2E6A7364656C6976722E6E65742F6E706D2F63686172742E6A7340342E342E392F646973742F63686172742E756D642E6A73222C6F6B3A66756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(18) := '297B72657475726E21282177696E646F772E43686172747C7C2177696E646F772E43686172742E7265676973746572297D7D2C7064666C69623A7B75726C3A2268747470733A2F2F63646E6A732E636C6F7564666C6172652E636F6D2F616A61782F6C69';
wwv_flow_imp.g_varchar2_table(19) := '62732F7064662D6C69622F312E31372E312F7064662D6C69622E6D696E2E6A73222C6F6B3A66756E6374696F6E28297B72657475726E21282177696E646F772E5044464C69627C7C2177696E646F772E5044464C69622E504446446F63756D656E74297D';
wwv_flow_imp.g_varchar2_table(20) := '7D2C646F6378707265766965773A7B75726C3A2268747470733A2F2F63646E2E6A7364656C6976722E6E65742F6E706D2F646F63782D7072657669657740302E342E312F646973742F646F63782D707265766965772E6D696E2E6A73222C6F6B3A66756E';
wwv_flow_imp.g_varchar2_table(21) := '6374696F6E28297B72657475726E21317D7D7D2C743D7B7064663A5B226A73706466222C226175746F7461626C65225D2C786C73783A5B22657863656C6A73225D2C646F63783A5B22646F6378225D2C22646F63782D74656D706C617465223A5B227069';
wwv_flow_imp.g_varchar2_table(22) := '7A7A6970222C22646F637874656D706C61746572225D2C7A69703A5B226A737A6970225D7D3B66756E6374696F6E20722874297B72657475726E20742E7265647563652866756E6374696F6E28742C72297B72657475726E20742E7468656E2866756E63';
wwv_flow_imp.g_varchar2_table(23) := '74696F6E28297B72657475726E20655B725D2E6F6B28293F6E756C6C3A28743D6B7428655B725D2E75726C292C6E65772050726F6D6973652866756E6374696F6E28652C72297B766172206E3D77696E646F772E646566696E653B77696E646F772E6465';
wwv_flow_imp.g_varchar2_table(24) := '66696E653D766F696420303B766172206F3D646F63756D656E742E637265617465456C656D656E74282273637269707422293B6F2E7372633D742C6F2E6F6E6C6F61643D66756E6374696F6E28297B77696E646F772E646566696E653D6E2C6528297D2C';
wwv_flow_imp.g_varchar2_table(25) := '6F2E6F6E6572726F723D66756E6374696F6E28297B77696E646F772E646566696E653D6E2C72286E6577204572726F72286128226C69624C6F6164222C742929297D2C646F63756D656E742E686561642E617070656E644368696C64286F297D29293B76';
wwv_flow_imp.g_varchar2_table(26) := '617220747D297D2C50726F6D6973652E7265736F6C76652829297D766172206E3D22656E222C6F3D7B65733A7B6C69624C6F61643A224E6F207365207075646F20636172676172206C61206C6962726572C3AD613A207B307D222C7965733A2253C3AD22';
wwv_flow_imp.g_varchar2_table(27) := '2C6E6F3A224E6F222C696D674261643A226E6F76615265706F72743A20696D6167656E20696E76C3A16C69646120656E207B307D222C6167674176673A2250726F6D2E222C6167674D696E3A224DC3AD6E2E222C6167674D61783A224DC3A1782E222C61';
wwv_flow_imp.g_varchar2_table(28) := '6767436F756E743A2243616E742E222C746F74616C733A22546F74616C6573222C746F74616C3A22546F74616C222C737562746F74616C3A22537562746F74616C222C63617272793A2256616E222C636172727946726F6D3A225669656E656E222C6669';
wwv_flow_imp.g_varchar2_table(29) := '656C644261643A274E6F6D6272652064652063616D706F20696E76C3A16C69646F3A20227B307D222E20557365206C65747261732C206EC3BA6D65726F732079205F202868617374612034302C2073696E206573706163696F73206E692070756E746F73';
wwv_flow_imp.g_varchar2_table(30) := '29207920717565206E6F20706172657A636120756E612063656C646120646520457863656C202841312C2052314331292E272C6669656C644475703A274E6F6D6272652064652063616D706F20726570657469646F20656E20656C20646F63756D656E74';
wwv_flow_imp.g_varchar2_table(31) := '6F3A20227B307D222E272C6669656C64547970653A275469706F2064652063616D706F206E6F20736F706F727461646F3A20227B307D222028746578742C206D756C74696C696E652C206C6973742C20636865636B626F78292E272C6C697374456D7074';
wwv_flow_imp.g_varchar2_table(32) := '793A27456C2063616D706F20227B307D2220657320756E61206C697374612073696E206F7063696F6E657320286F7074696F6E732075206F7074696F6E7346726F6D292E272C776F726450773A224C6120636F6E7472617365C3B1612064652070726F74';
wwv_flow_imp.g_varchar2_table(33) := '65636369C3B36E20646520576F72642061646D697465206465203120612031352063617261637465726573204153434949202873696E2074696C646573206E6920C3B1292E222C7064664C6F61643A224E6F207365207075646F2063617267617220656C';
wwv_flow_imp.g_varchar2_table(34) := '20504446207B307D20287B317D29222C706466417070656E643A224E6F207365207075646F20616E6578617220656C205044463A207B307D222C696D674C6F61643A224E6F207365207075646F20636172676172206C6120696D6167656E207B307D2028';
wwv_flow_imp.g_varchar2_table(35) := '7B317D29222C696D67466D743A22466F726D61746F20646520696D6167656E206E6F20736F706F727461646F202875736520504E47206F204A5047292E222C63616E7661733A22536520726571756965726520756E206E6176656761646F72202863616E';
wwv_flow_imp.g_varchar2_table(36) := '7661732920706172612067656E65726172206772C3A16669636F732E222C71724C69623A224E6F2073652063617267C3B3206C61206C6962726572C3AD612064652063C3B36469676F732051522E222C636F64654B696E643A225469706F2064652063C3';
wwv_flow_imp.g_varchar2_table(37) := 'B36469676F206E6F20736F706F727461646F3A207B307D2028757365207172206F20636F6465313238292E222C63686172744C69623A224E6F2073652063617267C3B3206C61206C6962726572C3AD61206465206772C3A16669636F7320284368617274';
wwv_flow_imp.g_varchar2_table(38) := '2E6A73292E222C617070656E6450773A224E6F20736520707565646520616E657861722050444673206120756E2050444620636F6E20636F6E7472617365C3B1612E222C7069636B4C6973743A22456C696A6120756E2076616C6F72206465206C61206C';
wwv_flow_imp.g_varchar2_table(39) := '697374612E222C6D61784C656E3A224DC3A178696D6F207B307D20636172616374657265732E222C786C506167653A2250C3A167696E6120265020646520264E222C776F72644669656C64733A22576F72643A206E6F207365207075646965726F6E2063';
wwv_flow_imp.g_varchar2_table(40) := '6F6C6F63617220746F646F73206C6F732063616D706F732064656C20666F726D756C6172696F20287B307D206465207B317D292E222C74706C55726C3A27446566696E61206C612055524C206465206C6120706C616E74696C6C6120576F726420286174';
wwv_flow_imp.g_varchar2_table(41) := '72696275746F2022506C616E74696C6C6120576F726422292E272C74706C446C3A224E6F207365207075646F20646573636172676172206C6120706C616E74696C6C6120287B307D29222C67656E65726174696E673A2247656E6572616E646F20726570';
wwv_flow_imp.g_varchar2_table(42) := '6F727465222C7265616446696C653A224E6F207365207075646F206C65657220656C206172636869766F2067656E657261646F2E222C736176654572723A224E6F207365207075646F206775617264617220656E20656C207365727669646F723A207B30';
wwv_flow_imp.g_varchar2_table(43) := '7D222C6E6F7453617665643A22456C207365727669646F72206E6F206775617264C3B320656C20646F63756D656E746F2E222C666D744261643A22466F726D61746F206E6F20736F706F727461646F3A207B307D222C6E6F446174613A224E6F20686179';
wwv_flow_imp.g_varchar2_table(44) := '206461746F7320706172612067656E6572617220656C207265706F7274652E222C62617463684D61783A22456C206C6F74652073757065726120656C206DC3A178696D6F206465207B307D20646F63756D656E746F732E222C6C61796F75744E463A224E';
wwv_flow_imp.g_varchar2_table(45) := '6F20736520656E636F6E7472C3B320656C2064697365C3B16F3A207B307D222C7175657279696E673A22436F6E73756C74616E646F206461746F73E280A6222C6C61796F75744261643A2244697365C3B16F20696E76C3A16C69646F3A207B307D222C72';
wwv_flow_imp.g_varchar2_table(46) := '65706F72745265713A22496E646971756520656C207265706F72746520612067656E657261722028646174612D7265706F7274292E222C646174614572723A224572726F7220616C206F6274656E6572206C6F73206461746F732E222C636F6D6D457272';
wwv_flow_imp.g_varchar2_table(47) := '3A224572726F7220646520636F6D756E6963616369C3B36E3A207B307D222C6C61796F75744D697373696E673A2246616C746120656C2064697365C3B16F3A206C6120636F6E73756C74612064656C207265706F727465206E6F206465766F6C7669C3B3';
wwv_flow_imp.g_varchar2_table(48) := '204C41594F5554207920656C20617472696275746F2044697365C3B16F20657374C3A120766163C3AD6F2E222C6275696C64696E673A2241726D616E646F20656C20646F63756D656E746FE280A6222C7A697070696E673A22436F6D7072696D69656E64';
wwv_flow_imp.g_varchar2_table(49) := '6F207B307D206172636869766F73E280A6222C67656E4E3A2247656E6572616E646F207B307D206465207B317DE280A6222C6E656564417065783A224775617264617220656E20656C207365727669646F7220726571756965726520415045582E222C73';
wwv_flow_imp.g_varchar2_table(50) := '6176696E673A224775617264616E646F20656E20656C207365727669646F72E280A6222C73617665643A22446F63756D656E746F20677561726461646F3A207B307D222C7A6970446F6E653A225A49502067656E657261646F3A207B307D206172636869';
wwv_flow_imp.g_varchar2_table(51) := '766F73206465207B317D20646F63756D656E746F732E222C6661696C65643A224E6F207365207075646F2067656E6572617220656C207265706F7274652E222C66696C654E616D653A227265706F727465222C7A69704E616D653A227265706F72746573';
wwv_flow_imp.g_varchar2_table(52) := '2E7A6970222C73686565743A225265706F727465222C73686565744E3A22486F6A61222C66696C653A226172636869766F222C6D6F6E7468733A22656E652C6665622C6D61722C6162722C6D61792C6A756E2C6A756C2C61676F2C7365702C6F63742C6E';
wwv_flow_imp.g_varchar2_table(53) := '6F762C646963222C70765469746C653A22566973746120707265766961222C7076446F776E6C6F61643A22446573636172676172222C7076456D7074793A224C6120686F6A6120657374C3A120766163C3AD612E222C70765472756E633A225365206D75';
wwv_flow_imp.g_varchar2_table(54) := '65737472616E206C6173207072696D65726173207B307D2066696C61732E222C70764572726F723A224E6F207365207075646F206D6F7374726172206C61207669737461207072657669612E205573652044657363617267617220706172612061627269';
wwv_flow_imp.g_varchar2_table(55) := '7220656C206172636869766F2E222C6D61696C42746E3A22456E7669617220706F7220636F7272656F222C6D61696C5469746C653A22456E7669617220706F7220636F7272656F222C6D61696C5F746F3A2250617261222C6D61696C5F63633A22434322';
wwv_flow_imp.g_varchar2_table(56) := '2C6D61696C5F6263633A2243434F222C6D61696C5375626A6563743A224173756E746F222C6D61696C426F64793A224D656E73616A65222C6D61696C48696E743A225365706172652076617269617320646972656363696F6E657320636F6E20636F6D61';
wwv_flow_imp.g_varchar2_table(57) := '206F2070756E746F207920636F6D612E222C6D61696C416C6C3A2241646A756E74617220746F646F73206C6F7320666F726D61746F73222C6D61696C4174746163683A2241646A756E746F3A207B307D222C6D61696C53656E643A22456E76696172222C';
wwv_flow_imp.g_varchar2_table(58) := '6D61696C43616E63656C3A2243616E63656C6172222C6D61696C546F5265713A22496E646971756520616C206D656E6F7320756E2064657374696E61746172696F20656E20506172612E222C6D61696C4261643A2244697265636369C3B36E2064652063';
wwv_flow_imp.g_varchar2_table(59) := '6F7272656F20696E76C3A16C6964613A207B307D222C6D61696C4D61783A224DC3A178696D6F207B307D2064657374696E61746172696F732E222C6D61696C5375626A5265713A22496E646971756520656C206173756E746F2E222C6D61696C53697A65';
wwv_flow_imp.g_varchar2_table(60) := '3A224C6F732061646A756E746F73207375706572616E20656C206DC3A178696D6F206465207B307D204D422E222C6D61696C53656E64696E673A22456E7669616E646FE280A6222C6D61696C53656E743A22436F7272656F20656E766961646F2061207B';
wwv_flow_imp.g_varchar2_table(61) := '307D2E222C6D61696C4572723A224E6F207365207075646F20656E7669617220656C20636F7272656F3A207B307D222C6D61696C4661696C3A22456C207365727669646F72206E6F20656E7669C3B320656C20636F7272656F2E227D2C656E3A7B6C6962';
wwv_flow_imp.g_varchar2_table(62) := '4C6F61643A22436F756C64206E6F74206C6F6164206C6962726172793A207B307D222C7965733A22596573222C6E6F3A224E6F222C696D674261643A226E6F76615265706F72743A20696E76616C696420696D61676520696E207B307D222C6167674176';
wwv_flow_imp.g_varchar2_table(63) := '673A224176672E222C6167674D696E3A224D696E2E222C6167674D61783A224D61782E222C616767436F756E743A22436F756E74222C746F74616C733A22546F74616C73222C746F74616C3A22546F74616C222C737562746F74616C3A22537562746F74';
wwv_flow_imp.g_varchar2_table(64) := '616C222C63617272793A224361727269656420666F7277617264222C636172727946726F6D3A2242726F7567687420666F7277617264222C6669656C644261643A27496E76616C6964206669656C64206E616D653A20227B307D222E20557365206C6574';
wwv_flow_imp.g_varchar2_table(65) := '746572732C206E756D6265727320616E64205F2028757020746F2034302C206E6F20737061636573206F7220646F74732920616E642061766F6964206E616D65732074686174206C6F6F6B206C696B6520616E20457863656C2063656C6C202841312C20';
wwv_flow_imp.g_varchar2_table(66) := '52314331292E272C6669656C644475703A274475706C6963617465206669656C64206E616D6520696E2074686520646F63756D656E743A20227B307D222E272C6669656C64547970653A27556E737570706F72746564206669656C6420747970653A2022';
wwv_flow_imp.g_varchar2_table(67) := '7B307D222028746578742C206D756C74696C696E652C206C6973742C20636865636B626F78292E272C6C697374456D7074793A274669656C6420227B307D222069732061206C6973742077697468206E6F206F7074696F6E7320286F7074696F6E73206F';
wwv_flow_imp.g_varchar2_table(68) := '72206F7074696F6E7346726F6D292E272C776F726450773A2254686520576F72642070726F74656374696F6E2070617373776F7264206D757374206265203120746F203135204153434949206368617261637465727320286E6F20616363656E74656420';
wwv_flow_imp.g_varchar2_table(69) := '6C657474657273292E222C7064664C6F61643A22436F756C64206E6F74206C6F616420504446207B307D20287B317D29222C706466417070656E643A22436F756C64206E6F7420617070656E6420746865205044463A207B307D222C696D674C6F61643A';
wwv_flow_imp.g_varchar2_table(70) := '22436F756C64206E6F74206C6F616420696D616765207B307D20287B317D29222C696D67466D743A22556E737570706F7274656420696D61676520666F726D6174202875736520504E47206F72204A5047292E222C63616E7661733A22412062726F7773';
wwv_flow_imp.g_varchar2_table(71) := '6572202863616E7661732920697320726571756972656420746F2072656E646572206368617274732E222C71724C69623A2254686520515220636F6465206C69627261727920776173206E6F74206C6F616465642E222C636F64654B696E643A22556E73';
wwv_flow_imp.g_varchar2_table(72) := '7570706F7274656420636F646520747970653A207B307D2028757365207172206F7220636F6465313238292E222C63686172744C69623A22546865206368617274206C696272617279202843686172742E6A732920776173206E6F74206C6F616465642E';
wwv_flow_imp.g_varchar2_table(73) := '222C617070656E6450773A22504446732063616E6E6F7420626520617070656E64656420746F20612070617373776F72642D70726F746563746564205044462E222C7069636B4C6973743A2243686F6F736520612076616C75652066726F6D2074686520';
wwv_flow_imp.g_varchar2_table(74) := '6C6973742E222C6D61784C656E3A224D6178696D756D207B307D20636861726163746572732E222C786C506167653A2250616765202650206F6620264E222C776F72644669656C64733A22576F72643A206E6F7420616C6C20666F726D206669656C6473';
wwv_flow_imp.g_varchar2_table(75) := '20636F756C6420626520706C6163656420287B307D206F66207B317D292E222C74706C55726C3A275365742074686520576F72642074656D706C6174652055524C202822576F72642054656D706C6174652220617474726962757465292E272C74706C44';
wwv_flow_imp.g_varchar2_table(76) := '6C3A22436F756C64206E6F7420646F776E6C6F6164207468652074656D706C61746520287B307D29222C67656E65726174696E673A2247656E65726174696E67207265706F7274222C7265616446696C653A22436F756C64206E6F742072656164207468';
wwv_flow_imp.g_varchar2_table(77) := '652067656E6572617465642066696C652E222C736176654572723A22436F756C64206E6F742073617665206F6E20746865207365727665723A207B307D222C6E6F7453617665643A225468652073657276657220646964206E6F74207361766520746865';
wwv_flow_imp.g_varchar2_table(78) := '20646F63756D656E742E222C666D744261643A22556E737570706F7274656420666F726D61743A207B307D222C6E6F446174613A225468657265206973206E6F206461746120746F2067656E657261746520746865207265706F72742E222C6261746368';
wwv_flow_imp.g_varchar2_table(79) := '4D61783A22546865206261746368206578636565647320746865206D6178696D756D206F66207B307D20646F63756D656E74732E222C6C61796F75744E463A224C61796F7574206E6F7420666F756E643A207B307D222C7175657279696E673A22466574';
wwv_flow_imp.g_varchar2_table(80) := '6368696E672064617461E280A6222C6C61796F75744261643A22496E76616C6964206C61796F75743A207B307D222C7265706F72745265713A225370656369667920746865207265706F727420746F2067656E65726174652028646174612D7265706F72';
wwv_flow_imp.g_varchar2_table(81) := '74292E222C646174614572723A224572726F72206665746368696E672074686520646174612E222C636F6D6D4572723A22436F6D6D756E69636174696F6E206572726F723A207B307D222C6C61796F75744D697373696E673A224D697373696E67206C61';
wwv_flow_imp.g_varchar2_table(82) := '796F75743A20746865207265706F72742071756572792072657475726E6564206E6F204C41594F555420616E6420746865204C61796F75742061747472696275746520697320656D7074792E222C6275696C64696E673A224275696C64696E6720746865';
wwv_flow_imp.g_varchar2_table(83) := '20646F63756D656E74E280A6222C7A697070696E673A22436F6D7072657373696E67207B307D2066696C6573E280A6222C67656E4E3A2247656E65726174696E67207B307D206F66207B317DE280A6222C6E656564417065783A22536176696E67206F6E';
wwv_flow_imp.g_varchar2_table(84) := '207468652073657276657220726571756972657320415045582E222C736176696E673A22536176696E67206F6E2074686520736572766572E280A6222C73617665643A22446F63756D656E742073617665643A207B307D222C7A6970446F6E653A225A49';
wwv_flow_imp.g_varchar2_table(85) := '502067656E6572617465643A207B307D2066696C65732066726F6D207B317D20646F63756D656E74732E222C6661696C65643A22546865207265706F727420636F756C64206E6F742062652067656E6572617465642E222C66696C654E616D653A227265';
wwv_flow_imp.g_varchar2_table(86) := '706F7274222C7A69704E616D653A227265706F7274732E7A6970222C73686565743A225265706F7274222C73686565744E3A225368656574222C66696C653A2266696C65222C6D6F6E7468733A224A616E2C4665622C4D61722C4170722C4D61792C4A75';
wwv_flow_imp.g_varchar2_table(87) := '6E2C4A756C2C4175672C5365702C4F63742C4E6F762C446563222C70765469746C653A2250726576696577222C7076446F776E6C6F61643A22446F776E6C6F6164222C7076456D7074793A2254686520736865657420697320656D7074792E222C707654';
wwv_flow_imp.g_varchar2_table(88) := '72756E633A2253686F77696E6720746865206669727374207B307D20726F77732E222C70764572726F723A22546865207072657669657720636F756C64206E6F742062652073686F776E2E2055736520446F776E6C6F616420746F206F70656E20746865';
wwv_flow_imp.g_varchar2_table(89) := '2066696C652E222C6D61696C42746E3A2253656E6420627920656D61696C222C6D61696C5469746C653A2253656E6420627920656D61696C222C6D61696C5F746F3A22546F222C6D61696C5F63633A224343222C6D61696C5F6263633A22424343222C6D';
wwv_flow_imp.g_varchar2_table(90) := '61696C5375626A6563743A225375626A656374222C6D61696C426F64793A224D657373616765222C6D61696C48696E743A225365706172617465207365766572616C206164647265737365732077697468206120636F6D6D61206F722073656D69636F6C';
wwv_flow_imp.g_varchar2_table(91) := '6F6E2E222C6D61696C416C6C3A2241747461636820616C6C20666F726D617473222C6D61696C4174746163683A224174746163686D656E743A207B307D222C6D61696C53656E643A2253656E64222C6D61696C43616E63656C3A2243616E63656C222C6D';
wwv_flow_imp.g_varchar2_table(92) := '61696C546F5265713A22456E746572206174206C65617374206F6E6520726563697069656E7420696E20546F2E222C6D61696C4261643A22496E76616C696420656D61696C20616464726573733A207B307D222C6D61696C4D61783A224D6178696D756D';
wwv_flow_imp.g_varchar2_table(93) := '207B307D20726563697069656E74732E222C6D61696C5375626A5265713A22456E74657220746865207375626A6563742E222C6D61696C53697A653A22546865206174746163686D656E74732065786365656420746865206D6178696D756D206F66207B';
wwv_flow_imp.g_varchar2_table(94) := '307D204D422E222C6D61696C53656E64696E673A2253656E64696E67E280A6222C6D61696C53656E743A22456D61696C2073656E7420746F207B307D2E222C6D61696C4572723A2254686520656D61696C20636F756C64206E6F742062652073656E743A';
wwv_flow_imp.g_varchar2_table(95) := '207B307D222C6D61696C4661696C3A225468652073657276657220646964206E6F742073656E642074686520656D61696C2E227D7D3B66756E6374696F6E20612865297B76617220743D286F5B6E5D7C7C6F2E656E295B655D2C723D617267756D656E74';
wwv_flow_imp.g_varchar2_table(96) := '733B72657475726E20766F696420303D3D3D74262628743D6F2E656E5B655D292C537472696E672874292E7265706C616365282F5C7B285C64295C7D2F672C66756E6374696F6E28652C74297B766172206E3D725B2B742B315D3B72657475726E206E75';
wwv_flow_imp.g_varchar2_table(97) := '6C6C3D3D6E3F22223A537472696E67286E297D297D66756E6374696F6E206C2865297B72657475726E20653D537472696E6728657C7C2222292E746F4C6F7765724361736528292C2F5E65732F2E746573742865293F226573223A2F5E656E2F2E746573';
wwv_flow_imp.g_varchar2_table(98) := '742865293F22656E223A6E756C6C7D66756E6374696F6E206928297B76617220653D22223B7472797B77696E646F772E617065782626617065782E6C6F63616C652626617065782E6C6F63616C652E6765744C616E6775616765262628653D617065782E';
wwv_flow_imp.g_varchar2_table(99) := '6C6F63616C652E6765744C616E677561676528297C7C2222297D63617463682865297B7D7472797B2165262622756E646566696E656422213D747970656F6620646F63756D656E742626646F63756D656E742E646F63756D656E74456C656D656E742626';
wwv_flow_imp.g_varchar2_table(100) := '28653D646F63756D656E742E646F63756D656E74456C656D656E742E6C616E677C7C2222297D63617463682865297B7D72657475726E2F5E65732F692E7465737428537472696E67286529293F226573223A22656E227D76617220733D7B6465633A222E';
wwv_flow_imp.g_varchar2_table(101) := '222C6772703A222C222C646174653A6E756C6C2C786C3A2264642F6D6D2F79797979227D3B66756E6374696F6E206328652C74297B6E3D6C28652626652E6C616E67297C7C6C28742626742E6C616E67297C7C6928293B76617220722C6F3D6526262865';
wwv_flow_imp.g_varchar2_table(102) := '2E6C6F63616C657C7C652E706167652626652E706167652E6C6F63616C65292C613D222E222C633D222C222C753D6E756C6C3B69662822737472696E67223D3D747970656F66206F26266F262622756E646566696E656422213D747970656F6620496E74';
wwv_flow_imp.g_varchar2_table(103) := '6C297472797B6E657720496E746C2E4E756D626572466F726D6174286F292E666F726D6174546F506172747328313233343536372E35292E666F72456163682866756E6374696F6E2865297B22646563696D616C223D3D3D652E747970653F613D652E76';
wwv_flow_imp.g_varchar2_table(104) := '616C75653A2267726F7570223D3D3D652E74797065262628633D2F5C732F2E7465737428652E76616C7565293F2220223A652E76616C7565297D292C753D6E657720496E746C2E4461746554696D65466F726D6174286F2C7B6461793A22322D64696769';
wwv_flow_imp.g_varchar2_table(105) := '74222C6D6F6E74683A22322D6469676974222C796561723A226E756D65726963222C74696D655A6F6E653A22555443227D292E666F726D6174546F5061727473286E6577204461746528446174652E55544328323030312C31302C32322929292E6D6170';
wwv_flow_imp.g_varchar2_table(106) := '2866756E6374696F6E2865297B72657475726E22646179223D3D3D652E747970653F226464223A226D6F6E7468223D3D3D652E747970653F226D6D223A2279656172223D3D3D652E747970653F2279797979223A226C69746572616C223D3D3D652E7479';
wwv_flow_imp.g_varchar2_table(107) := '70653F652E76616C75653A22227D292E6A6F696E282222297D63617463682865297B613D222E222C633D222C222C753D6E756C6C7D656C7365206F2626226F626A656374223D3D747970656F66206F2626286F2E646563696D616C262628613D53747269';
wwv_flow_imp.g_varchar2_table(108) := '6E67286F2E646563696D616C292E636861724174283029292C766F69642030213D3D6F2E74686F7573616E647326266E756C6C213D3D6F2E74686F7573616E64733F633D537472696E67286F2E74686F7573616E6473292E6368617241742830293A222C';
wwv_flow_imp.g_varchar2_table(109) := '223D3D3D61262628633D222E22292C6F2E64617465262628753D537472696E67286F2E646174652929293B752626212F64642F692E74657374287529262628753D6E756C6C292C723D753F752E7265706C616365282F797979797C79797C6D6D6D7C6D6F';
wwv_flow_imp.g_varchar2_table(110) := '6E7C6D6D7C64642F67692C66756E6374696F6E2865297B72657475726E226D6F6E223D3D3D28653D652E746F4C6F776572436173652829293F226D6D6D223A657D293A2264642F6D6D2F79797979222C733D7B6465633A612C6772703A632C646174653A';
wwv_flow_imp.g_varchar2_table(111) := '7526262264642F6D6D2F7979797922213D3D752E746F4C6F7765724361736528293F753A6E756C6C2C786C3A727D7D66756E6374696F6E20752865297B72657475726E222E223D3D3D732E6465632626222C223D3D3D732E6772703F653A537472696E67';
wwv_flow_imp.g_varchar2_table(112) := '2865292E7265706C616365282F5B2C2E5D2F672C66756E6374696F6E2865297B72657475726E222C223D3D3D653F732E6772703A732E6465637D297D66756E6374696F6E20662865297B69662821732E646174652972657475726E20653B76617220743D';
wwv_flow_imp.g_varchar2_table(113) := '2F5E285C647B327D295C2F285C647B327D295C2F285C647B347D29242F2E6578656328537472696E67286529293B72657475726E20743F732E646174652E7265706C616365282F797979797C79797C6D6D6D7C6D6F6E7C6D6D7C64642F67692C66756E63';
wwv_flow_imp.g_varchar2_table(114) := '74696F6E2865297B72657475726E2279797979223D3D3D28653D652E746F4C6F776572436173652829293F745B335D3A227979223D3D3D653F745B335D2E7375627374722832293A226464223D3D3D653F745B315D3A226D6D223D3D3D653F745B325D3A';
wwv_flow_imp.g_varchar2_table(115) := '6128226D6F6E74687322292E73706C697428222C22295B2B745B325D2D315D7D293A657D76617220643D7B7072696D6172793A2223314634453739222C68656164546578743A2223464646464646222C7A656272613A2223463546374641222C746F7461';
wwv_flow_imp.g_varchar2_table(116) := '6C733A2223453645434632222C746578743A2223303030303030222C6D757465643A2223373837383738222C666F6E7453697A653A372C67726F75703A2223444345364630222C6C696E6B3A2223303536334331227D3B66756E6374696F6E2070286529';
wwv_flow_imp.g_varchar2_table(117) := '7B72657475726E226E756D626572223D3D747970656F66206526262169734E614E2865297D66756E6374696F6E20682865297B72657475726E20333D3D3D28653D537472696E6728657C7C222330303030303022292E7265706C616365282223222C2222';
wwv_flow_imp.g_varchar2_table(118) := '29292E6C656E677468262628653D652E7265706C616365282F282E292F672C22243124312229292C5B7061727365496E7428652E73756273747228302C32292C3136292C7061727365496E7428652E73756273747228322C32292C3136292C7061727365';
wwv_flow_imp.g_varchar2_table(119) := '496E7428652E73756273747228342C32292C3136295D7D66756E6374696F6E206D2865297B72657475726E224646222B537472696E6728657C7C222330303030303022292E7265706C616365282223222C2222292E746F55707065724361736528297D66';
wwv_flow_imp.g_varchar2_table(120) := '756E6374696F6E20672865297B72657475726E20537472696E6728657C7C222330303030303022292E7265706C616365282223222C2222292E746F55707065724361736528297D66756E6374696F6E20762865297B72657475726E28653C31303F223022';
wwv_flow_imp.g_varchar2_table(121) := '3A2222292B657D66756E6374696F6E206228297B76617220653D6E657720446174653B72657475726E2066287628652E676574446174652829292B222F222B7628652E6765744D6F6E746828292B31292B222F222B652E67657446756C6C596561722829';
wwv_flow_imp.g_varchar2_table(122) := '292B2220222B7628652E676574486F7572732829292B223A222B7628652E6765744D696E757465732829297D66756E6374696F6E207728297B76617220653D6228293B72657475726E20652E73756273747228302C652E6C617374496E6465784F662822';
wwv_flow_imp.g_varchar2_table(123) := '202229297D66756E6374696F6E20782865297B76617220743D537472696E672865292E746F4C6F7765724361736528292E7265706C616365282F5F2F672C222022293B72657475726E20742E6368617241742830292E746F55707065724361736528292B';
wwv_flow_imp.g_varchar2_table(124) := '742E736C6963652831297D66756E6374696F6E20792865297B76617220743D2F5E285C647B327D295C2F285C647B327D295C2F285C647B347D29242F2E6578656328537472696E6728657C7C222229293B72657475726E20743F6E657720446174652844';
wwv_flow_imp.g_varchar2_table(125) := '6174652E555443282B745B335D2C2B745B325D2D312C2B745B315D29293A6E756C6C7D66756E6374696F6E20452865297B72657475726E20537472696E6728657C7C61282266696C652229292E7265706C616365282F5B5C5C5C2F3A2A3F223C3E7C5D2B';
wwv_flow_imp.g_varchar2_table(126) := '2F672C225F22292E7472696D28297D66756E6374696F6E204328652C74297B6966286E756C6C3D3D657C7C22223D3D3D652972657475726E22223B69662821742972657475726E20732E646174653F6628537472696E67286529293A537472696E672865';
wwv_flow_imp.g_varchar2_table(127) := '293B6966286B2874292972657475726E2066756E6374696F6E28652C74297B76617220723D4E756D6265722865293B6966286E756C6C3D3D657C7C22223D3D3D657C7C69734E614E2872292972657475726E206E756C6C3D3D653F22223A537472696E67';
wwv_flow_imp.g_varchar2_table(128) := '2865293B766172206E3D4E2874292C6F3D6E5B305D2C613D21313B723C3026266E2E6C656E6774683E3126266E5B315D2E746F6B732E6C656E6774683F286F3D6E5B315D2C723D2D72293A723C30262628613D21302C723D2D72293B303D3D3D7226266E';
wwv_flow_imp.g_varchar2_table(129) := '2E6C656E6774683E322626286F3D6E5B325D2C613D2131293B6F2E706374262628722A3D313030293B722F3D6F2E7363616C653B766172206C3D4E756D62657228722E746F4669786564286F2E6D617844656329293B303D3D3D6C262628613D2131293B';
wwv_flow_imp.g_varchar2_table(130) := '76617220693D6C2E746F4C6F63616C65537472696E672822656E2D5553222C7B75736547726F7570696E673A6F2E67726F75702C6D696E696D756D496E74656765724469676974733A4D6174682E6D617828312C4D6174682E6D696E2832312C6F2E6D69';
wwv_flow_imp.g_varchar2_table(131) := '6E496E7429292C6D696E696D756D4672616374696F6E4469676974733A6F2E6D696E4465632C6D6178696D756D4672616374696F6E4469676974733A6F2E6D61784465637D293B216F2E6D696E496E7426262F5E30285C2E7C24292F2E74657374286929';
wwv_flow_imp.g_varchar2_table(132) := '262628693D692E736C696365283129293B222E223D3D3D6F2E6465632626222C223D3D3D6F2E6772707C7C28693D692E7265706C616365282F5B2E2C5D2F672C66756E6374696F6E2865297B72657475726E222E223D3D3D653F6F2E6465633A6F2E6772';
wwv_flow_imp.g_varchar2_table(133) := '707D29293B76617220733D6F2E746F6B732E6D61702866756E6374696F6E2865297B72657475726E226E223D3D3D652E743F693A2278223D3D3D652E743F22223A652E767D292E6A6F696E282222293B72657475726E20613F222D222B733A737D28652C';
wwv_flow_imp.g_varchar2_table(134) := '74293B76617220723D742E73706C697428223A22292C6E3D725B305D3B696628226D6F6E6579223D3D3D6E7C7C226E756D223D3D3D6E297B766172206F3D766F69642030213D3D725B315D3F2B725B315D3A322C6C3D4E756D6265722865293B72657475';
wwv_flow_imp.g_varchar2_table(135) := '726E2069734E614E286C293F537472696E672865293A75286C2E746F4C6F63616C65537472696E672822656E2D5553222C7B6D696E696D756D4672616374696F6E4469676974733A6F2C6D6178696D756D4672616374696F6E4469676974733A6F7D2929';
wwv_flow_imp.g_varchar2_table(136) := '7D72657475726E22696E74223D3D3D6E3F69734E614E284E756D626572286529293F537472696E672865293A75284D6174682E726F756E64284E756D626572286529292E746F4C6F63616C65537472696E672822656E2D55532229293A2264617465223D';
wwv_flow_imp.g_varchar2_table(137) := '3D3D6E3F6628537472696E67286529293A22706374223D3D3D6E3F4328652C226E756D3A222B28725B315D7C7C3229292B2225223A227570706572223D3D3D6E3F537472696E672865292E746F55707065724361736528293A226C6F776572223D3D3D6E';
wwv_flow_imp.g_varchar2_table(138) := '3F537472696E672865292E746F4C6F7765724361736528293A22796E223D3D3D6E3F2259223D3D3D657C7C2253223D3D3D653F61282279657322293A224E223D3D3D653F6128226E6F22293A537472696E672865293A226C6574726173223D3D3D6E3F69';
wwv_flow_imp.g_varchar2_table(139) := '734E614E284E756D626572286529293F537472696E672865293A66756E6374696F6E28652C74297B76617220723D653C302C6E3D4D6174682E726F756E64283130302A4D6174682E616273286529292C6F3D4D6174682E666C6F6F72286E2F313030292C';
wwv_flow_imp.g_varchar2_table(140) := '613D6E253130302C6C3D44286F293B69662874297B2F284D494C4CC3934E7C4D494C4C4F4E45537C42494C4CC3934E7C42494C4C4F4E455329242F2E74657374286C292626286C2B3D2220444522293B76617220693D537472696E672874292E746F5570';
wwv_flow_imp.g_varchar2_table(141) := '7065724361736528292E73706C697428222F22293B6C2B3D2220222B28313D3D3D6F2626692E6C656E6774683E313F695B305D3A695B692E6C656E6774682D315D297D656C7365206C3D6C2E7265706C616365282FC39A4E242F2C22554E4F22292E7265';
wwv_flow_imp.g_varchar2_table(142) := '706C616365282F20554E247C5E554E242F2C66756E6374696F6E2865297B72657475726E20652B224F227D293B72657475726E28723F224D454E4F5320223A2222292B6C2B2220434F4E20222B28613C31303F2230223A2222292B612B222F313030227D';
wwv_flow_imp.g_varchar2_table(143) := '284E756D6265722865292C722E736C6963652831292E6A6F696E28223A2229293A22776F726473223D3D3D6E3F69734E614E284E756D626572286529293F537472696E672865293A42284E756D6265722865292C722E736C6963652831292E6A6F696E28';
wwv_flow_imp.g_varchar2_table(144) := '223A2229293A537472696E672865297D66756E6374696F6E20532865297B72657475726E2F5E2875707065727C6C6F7765727C796E7C6C65747261737C776F72647329283A7C24292F2E7465737428657C7C2222297D76617220543D7B7D3B66756E6374';
wwv_flow_imp.g_varchar2_table(145) := '696F6E20412865297B666F722876617220743D5B5D2C723D22222C6E3D21312C6F3D303B6F3C652E6C656E6774683B6F2B2B297B76617220613D652E636861724174286F293B225C5C22213D3D617C7C6E3F282722273D3D3D612626286E3D216E292C22';
wwv_flow_imp.g_varchar2_table(146) := '3B22213D3D617C7C6E3F722B3D613A28742E707573682872292C723D222229293A28722B3D612B28652E636861724174286F2B31297C7C2222292C6F2B2B297D72657475726E20742E707573682872292C747D66756E6374696F6E207A2865297B766172';
wwv_flow_imp.g_varchar2_table(147) := '20742C722C6E3D5B5D2C6F3D6E756C6C2C613D21312C6C3D22222C693D21312C733D66756E6374696F6E28297B6C2626286E2E70757368287B743A226C222C763A6C7D292C6C3D2222297D3B666F7228743D303B743C652E6C656E6774683B742B2B2969';
wwv_flow_imp.g_varchar2_table(148) := '6628272227213D3D28723D652E6368617241742874292929696628225C5C22213D3D72297B696628225B223D3D3D72297B76617220633D652E696E6465784F6628225D222C74293B696628633E30297B7328292C6E2E70757368287B743A2278222C763A';
wwv_flow_imp.g_varchar2_table(149) := '652E736C69636528742C632B31297D292C743D633B636F6E74696E75657D7D225F22213D3D723F222A22213D3D723F216126262F5B23303F2C2E5D2F2E746573742872292626286E756C6C213D3D6F7C7C2F5B23303F5D2F2E746573742872297C7C222E';
wwv_flow_imp.g_varchar2_table(150) := '223D3D3D7226262F5B23303F5D2F2E7465737428652E63686172417428742B312929293F286E756C6C3D3D3D6F2626287328292C6F3D22222C6E2E70757368287B743A226E227D29292C6F2B3D72293A286E756C6C213D3D6F262628613D2130292C2225';
wwv_flow_imp.g_varchar2_table(151) := '223D3D3D72262628693D2130292C6C2B3D72293A742B2B3A286C2B3D2220222C742B2B297D656C7365206C2B3D652E63686172417428742B31292C742B2B3B656C73657B76617220753D652E696E6465784F66282722272C742B31293B753C3026262875';
wwv_flow_imp.g_varchar2_table(152) := '3D652E6C656E677468292C6C2B3D652E736C69636528742B312C75292C743D757D7328293B76617220663D286F3D6F7C7C2222292E6C617374496E6465784F6628222C22292C643D21313B663E3D3026262F5E5B23303F5D2B242F2E74657374286F2E73';
wwv_flow_imp.g_varchar2_table(153) := '6C69636528662B312929262628643D6F2E696E6465784F6628222E22293E3D303F6F2E6C617374496E6465784F6628222E22293C663A6F2E6C656E6774682D662D31213D33292C642626286F3D6F2E7265706C616365282F5B2E2C5D2F672C66756E6374';
wwv_flow_imp.g_varchar2_table(154) := '696F6E2865297B72657475726E222E223D3D3D653F222C223A222E227D29293B76617220703D282F2C2B242F2E65786563286F297C7C5B22225D295B305D2E6C656E6774682C683D6F2E736C69636528302C6F2E6C656E6774682D70292C6D3D682E696E';
wwv_flow_imp.g_varchar2_table(155) := '6465784F6628222E22292C673D6D3C303F683A682E736C69636528302C6D292C763D6D3C303F22223A682E736C696365286D2B31292C623D282F2C2B242F2E657865632867297C7C5B22225D295B305D2E6C656E6774682B703B72657475726E20673D67';
wwv_flow_imp.g_varchar2_table(156) := '2E736C69636528302C672E6C656E6774682D62292C7B746F6B733A6E2C7261773A6F2C6861734E756D3A21216F2C7063743A692C7363616C653A4D6174682E706F77283165332C62292C67726F75703A672E696E6465784F6628222C22293E3D302C6D69';
wwv_flow_imp.g_varchar2_table(157) := '6E496E743A28672E6D61746368282F302F67297C7C5B5D292E6C656E6774682C6D61784465633A28762E6D61746368282F5B23303F5D2F67297C7C5B5D292E6C656E6774682C6D696E4465633A28762E6D61746368282F302F67297C7C5B5D292E6C656E';
wwv_flow_imp.g_varchar2_table(158) := '6774682C6465633A643F222C223A222E222C6772703A643F222E223A222C227D7D66756E6374696F6E204E2865297B696628653D537472696E672865292C21545B655D296966282F5E6F72613A2F2E74657374286529297B76617220743D66756E637469';
wwv_flow_imp.g_varchar2_table(159) := '6F6E2865297B76617220742C722C6E3D5B5D2C6F3D22222C613D22223B666F7228743D303B743C652E6C656E6774683B742B2B29723D652E6368617241742874292C613F723D3D3D613F613D22223A6F2B3D723A222722213D3D722626272227213D3D72';
wwv_flow_imp.g_varchar2_table(160) := '3F223B22213D3D723F6F2B3D723A286E2E70757368286F292C6F3D2222293A613D723B6E2E70757368286F293B766172206C3D6E2E736869667428292E7472696D28292E746F55707065724361736528292C693D2F5E464D2F2E74657374286C292C733D';
wwv_flow_imp.g_varchar2_table(161) := '7B6E6C733A222E2C222C6375723A2224222C69736F3A22555344227D3B6E2E666F72456163682866756E6374696F6E2865297B76617220743D652E696E6465784F6628223D22293B743E30262628735B652E736C69636528302C74292E7472696D28292E';
wwv_flow_imp.g_varchar2_table(162) := '746F4C6F7765724361736528295D3D652E736C69636528742B3129297D292C6C3D6C2E7265706C616365282F5E464D2F2C2222293B76617220633D2F5052242F2E74657374286C292C753D216326262F4D49242F2E74657374286C293B28637C7C752926';
wwv_flow_imp.g_varchar2_table(163) := '26286C3D6C2E736C69636528302C2D3229293B76617220663D2F5E532F2E74657374286C292C643D2166262621632626217526262F53242F2E74657374286C293B663F6C3D6C2E736C6963652831293A642626286C3D6C2E736C69636528302C2D312929';
wwv_flow_imp.g_varchar2_table(164) := '3B76617220703D6C2E696E6465784F6628224222293E3D302C683D22222C6D3D22222C673D22222C763D22222C623D21312C773D21313B666F72286C3D6C2E7265706C616365282F422F672C2222292C743D303B743C6C2E6C656E6774683B742B2B2969';
wwv_flow_imp.g_varchar2_table(165) := '66282239223D3D3D28723D6C2E636861724174287429297C7C2230223D3D3D7229773D21302C623F762B3D2239223D3D3D722626693F2223223A2230223A672B3D723B656C7365206966282247223D3D3D727C7C222C223D3D3D7229627C7C28672B3D22';
wwv_flow_imp.g_varchar2_table(166) := '2C22293B656C7365206966282244223D3D3D727C7C222E223D3D3D7229623D21303B656C736520696628224C223D3D3D727C7C2255223D3D3D727C7C2243223D3D3D727C7C2224223D3D3D72297B76617220783D2243223D3D3D723F732E69736F3A2224';
wwv_flow_imp.g_varchar2_table(167) := '223D3D3D723F2224223A732E6375723B773F6D2B3D783A682B3D787D76617220793D672E696E6465784F6628223022292C453D28673D672E7265706C616365282F5B39305D2F672C66756E6374696F6E28652C74297B72657475726E20793E3D30262674';
wwv_flow_imp.g_varchar2_table(168) := '3E3D793F2230223A2223227D292E7265706C616365282F5E2C2B2F2C222229292B28763F222E222B763A2222297C7C2223222C433D66756E6374696F6E2865297B72657475726E20653F2722272B537472696E672865292E7265706C616365282F222F67';
wwv_flow_imp.g_varchar2_table(169) := '2C2222292B2722273A22227D2C533D432868292B452B43286D292C543D533B633F543D532B223B222B4328223C222B68292B452B43286D2B223E22293A753F543D532B223B222B432868292B452B43286D2B222D22293A663F543D4328222B222B68292B';
wwv_flow_imp.g_varchar2_table(170) := '452B43286D292B223B222B4328222D222B68292B452B43286D293A64262628543D432868292B452B43286D2B222B22292B223B222B432868292B452B43286D2B222D2229292C70262628543D3D3D53262628542B3D223B222B4328222D222B68292B452B';
wwv_flow_imp.g_varchar2_table(171) := '43286D29292C542B3D273B222227293B76617220413D537472696E6728732E6E6C737C7C222E2C22293B72657475726E7B7372633A542C6465633A412E6368617241742830297C7C222E222C6772703A412E6368617241742831297C7C222C227D7D2865';
wwv_flow_imp.g_varchar2_table(172) := '2E736C696365283429293B545B655D3D4128742E737263292E6D61702866756E6374696F6E2865297B76617220723D7A2865293B72657475726E20722E6465633D742E6465632C722E6772703D742E6772702C727D297D656C736520545B655D3D412866';
wwv_flow_imp.g_varchar2_table(173) := '756E6374696F6E2865297B72657475726E20653D537472696E672865292C2F5E6D61736B3A2F2E746573742865293F652E736C6963652835293A657D286529292E6D6170287A293B72657475726E20545B655D7D66756E6374696F6E20462865297B7265';
wwv_flow_imp.g_varchar2_table(174) := '7475726E204E2865292E6D61702866756E6374696F6E2865297B72657475726E20652E746F6B732E6D61702866756E6374696F6E2874297B72657475726E226E223D3D3D742E743F652E7261773A2278223D3D3D742E743F742E763A742E762E73706C69';
wwv_flow_imp.g_varchar2_table(175) := '7428222522292E6D61702866756E6374696F6E2865297B72657475726E20653F2722272B652E7265706C616365282F222F672C2222292B2722273A22227D292E6A6F696E28222522297D292E6A6F696E282222297C7C272222277D292E6A6F696E28223B';
wwv_flow_imp.g_varchar2_table(176) := '22297D76617220503D2F5E286D6F6E65797C6E756D7C696E747C7063747C646174657C75707065727C6C6F7765727C796E7C6C65747261737C776F72647329283A7C24292F3B66756E6374696F6E206B2865297B72657475726E2F5E286D61736B7C6F72';
wwv_flow_imp.g_varchar2_table(177) := '61293A2F2E7465737428653D657C7C2222297C7C21502E7465737428652926262F5B23305D2F2E746573742865297D766172204D3D5B22222C22554E222C22444F53222C2254524553222C2243554154524F222C2243494E434F222C2253454953222C22';
wwv_flow_imp.g_varchar2_table(178) := '5349455445222C224F43484F222C224E55455645222C224449455A222C224F4E4345222C22444F4345222C225452454345222C224341544F524345222C225155494E4345222C22444945434953C3894953222C2244494543495349455445222C22444945';
wwv_flow_imp.g_varchar2_table(179) := '43494F43484F222C2244494543494E55455645222C225645494E5445222C225645494E5449C39A4E222C225645494E544944C39353222C225645494E54495452C38953222C225645494E544943554154524F222C225645494E544943494E434F222C2256';
wwv_flow_imp.g_varchar2_table(180) := '45494E544953C3894953222C225645494E54495349455445222C225645494E54494F43484F222C225645494E54494E55455645225D2C4C3D5B22222C22222C22222C22545245494E5441222C2243554152454E5441222C2243494E4355454E5441222C22';
wwv_flow_imp.g_varchar2_table(181) := '534553454E5441222C22534554454E5441222C224F4348454E5441222C224E4F56454E5441225D2C6A3D5B22222C224349454E544F222C22444F534349454E544F53222C22545245534349454E544F53222C2243554154524F4349454E544F53222C2251';
wwv_flow_imp.g_varchar2_table(182) := '55494E49454E544F53222C22534549534349454E544F53222C22534554454349454E544F53222C224F43484F4349454E544F53222C224E4F56454349454E544F53225D3B66756E6374696F6E204F2865297B6966283130303D3D3D652972657475726E22';
wwv_flow_imp.g_varchar2_table(183) := '4349454E223B76617220743D4D6174682E666C6F6F7228652F313030292C723D65253130302C6E3D5B5D3B72657475726E207426266E2E70757368286A5B745D292C7226266E2E7075736828723C33303F4D5B725D3A4C5B4D6174682E666C6F6F722872';
wwv_flow_imp.g_varchar2_table(184) := '2F3130295D2B28722531303F22205920222B4D5B722531305D3A222229292C6E2E6A6F696E28222022297D66756E6374696F6E20442865297B696628303D3D3D652972657475726E224345524F223B76617220743D5B5D3B5B5B316531322C2242494C4C';
wwv_flow_imp.g_varchar2_table(185) := 'C3934E222C2242494C4C4F4E4553225D2C5B3165362C224D494C4CC3934E222C224D494C4C4F4E4553225D5D2E666F72456163682866756E6374696F6E2872297B766172206E3D4D6174682E666C6F6F7228652F725B305D293B6E262628742E70757368';
wwv_flow_imp.g_varchar2_table(186) := '28313D3D3D6E3F22554E20222B725B315D3A44286E292B2220222B725B325D292C652D3D6E2A725B305D297D293B76617220723D4D6174682E666C6F6F7228652F316533292C6E3D65253165333B72657475726E20722626742E7075736828313D3D3D72';
wwv_flow_imp.g_varchar2_table(187) := '3F224D494C223A4F2872292B22204D494C22292C6E2626742E70757368284F286E29292C742E6A6F696E28222022297D76617220493D5B22222C224F4E45222C2254574F222C225448524545222C22464F5552222C2246495645222C22534958222C2253';
wwv_flow_imp.g_varchar2_table(188) := '4556454E222C224549474854222C224E494E45222C2254454E222C22454C4556454E222C225457454C5645222C22544849525445454E222C22464F55525445454E222C224649465445454E222C225349585445454E222C22534556454E5445454E222C22';
wwv_flow_imp.g_varchar2_table(189) := '454947485445454E222C224E494E455445454E225D2C523D5B22222C22222C225457454E5459222C22544849525459222C22464F525459222C224649465459222C225349585459222C22534556454E5459222C22454947485459222C224E494E45545922';
wwv_flow_imp.g_varchar2_table(190) := '5D3B66756E6374696F6E20552865297B696628303D3D3D652972657475726E225A45524F223B76617220743D5B5D3B72657475726E5B5B316531322C225452494C4C494F4E225D2C5B3165392C2242494C4C494F4E225D2C5B3165362C224D494C4C494F';
wwv_flow_imp.g_varchar2_table(191) := '4E225D2C5B3165332C2254484F5553414E44225D5D2E666F72456163682866756E6374696F6E2872297B766172206E3D4D6174682E666C6F6F7228652F725B305D293B6E262628742E707573682855286E292B2220222B725B315D292C652D3D6E2A725B';
wwv_flow_imp.g_varchar2_table(192) := '305D297D292C652626742E707573682866756E6374696F6E2865297B76617220743D4D6174682E666C6F6F7228652F313030292C723D65253130302C6E3D5B5D3B72657475726E207426266E2E7075736828495B745D2B222048554E4452454422292C72';
wwv_flow_imp.g_varchar2_table(193) := '26266E2E7075736828723C32303F495B725D3A525B4D6174682E666C6F6F7228722F3130295D2B28722531303F222D222B495B722531305D3A222229292C6E2E6A6F696E28222022297D286529292C742E6A6F696E28222022297D66756E6374696F6E20';
wwv_flow_imp.g_varchar2_table(194) := '4228652C74297B76617220723D653C302C6E3D4D6174682E726F756E64283130302A4D6174682E616273286529292C6F3D4D6174682E666C6F6F72286E2F313030292C613D6E253130302C6C3D55286F293B69662874297B76617220693D537472696E67';
wwv_flow_imp.g_varchar2_table(195) := '2874292E746F55707065724361736528292E73706C697428222F22293B6C2B3D2220222B28313D3D3D6F2626692E6C656E6774683E313F695B305D3A695B692E6C656E6774682D315D297D72657475726E28723F224D494E555320223A2222292B6C2B22';
wwv_flow_imp.g_varchar2_table(196) := '20414E4420222B28613C31303F2230223A2222292B612B222F313030227D66756E6374696F6E205F28652C742C72297B766172206E3D537472696E672874292E746F55707065724361736528292C6F3D6E2E696E6465784F6628222E22293B6966286F3E';
wwv_flow_imp.g_varchar2_table(197) := '30297B76617220613D6E2E73756273747228302C6F292C6C3D6E2E737562737472286F2B31293B69662822444F43223D3D3D612972657475726E20652E646F633F652E646F635B6C5D3A766F696420303B69662822504152414D223D3D3D612972657475';
wwv_flow_imp.g_varchar2_table(198) := '726E20652E706172616D733F652E706172616D735B6C5D3A766F696420303B696628224954454D223D3D3D612972657475726E2066756E6374696F6E2865297B7472797B72657475726E2077696E646F772E617065782626617065782E6974656D3F6170';
wwv_flow_imp.g_varchar2_table(199) := '65782E6974656D2865292E67657456616C756528293A22227D63617463682865297B72657475726E22227D7D286C293B76617220693D28652E535B615D7C7C5B5D295B305D3B72657475726E20693F695B6C5D3A766F696420307D72657475726E224E4F';
wwv_flow_imp.g_varchar2_table(200) := '57223D3D3D6E3F6228293A22544F444159223D3D3D6E3F7728293A2250414745223D3D3D6E7C7C225041474553223D3D3D6E7C7C22444F4350414745223D3D3D6E7C7C22444F435041474553223D3D3D6E3F227B222B6E2B227D223A7226264F626A6563';
wwv_flow_imp.g_varchar2_table(201) := '742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28722C6E293F725B6E5D3A652E646F6326264F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28652E646F632C6E293F652E646F63';
wwv_flow_imp.g_varchar2_table(202) := '5B6E5D3A652E706172616D733F652E706172616D735B6E5D3A766F696420307D66756E6374696F6E204728652C742C72297B72657475726E206E756C6C3D3D653F22223A537472696E672865292E7265706C616365282F5C7B285B412D5A612D7A302D39';
wwv_flow_imp.g_varchar2_table(203) := '5F24232E5D2B29283F3A5C7C28283F3A6D61736B7C6F7261293A5B5E7D5D2B7C5B412D5A612D7A302D393A2FC381C389C38DC393C39AC391C39CC3A1C3A9C3ADC3B3C3BAC3B1C3BC5D2B7C5B5E7D5D2A5B23305D5B5E7D5D2A29293F5C7D2F672C66756E';
wwv_flow_imp.g_varchar2_table(204) := '6374696F6E28652C6E2C6F297B76617220613D5F28742C6E2C72293B72657475726E206E756C6C3D3D613F22223A4328612C6F297D297D66756E6374696F6E204828652C742C72297B766172206E3D2F5E5C732A28213F295C732A285B412D5A612D7A30';
wwv_flow_imp.g_varchar2_table(205) := '2D395F24232E5D2B295C732A283D3D7C213D7C3E3D7C3C3D7C3E7C3C293F5C732A282E2A29242F2E657865632865293B696628216E2972657475726E21313B766172206F3D5F28742C6E5B325D2C72293B696628216E5B335D297B76617220613D21286E';
wwv_flow_imp.g_varchar2_table(206) := '756C6C3D3D6F7C7C22223D3D3D6F7C7C303D3D3D6F7C7C224E223D3D3D6F293B72657475726E206E5B315D3F21613A617D766172206C2C693D286C3D286C3D6E5B345D292E7472696D28292C2F5E272E2A27242F2E74657374286C297C7C2F5E222E2A22';
wwv_flow_imp.g_varchar2_table(207) := '242F2E74657374286C293F6C2E736C69636528312C2D31293A226E756C6C223D3D3D6C3F6E756C6C3A22223D3D3D6C7C7C69734E614E284E756D626572286C29293F766F696420303A4E756D626572286C29293B766F696420303D3D3D69262628693D5F';
wwv_flow_imp.g_varchar2_table(208) := '28742C6E5B345D2E7472696D28292C7229293B76617220733D6E756C6C3D3D6F7C7C22223D3D3D6F3F6E756C6C3D3D3D697C7C22223D3D3D693A537472696E67286F293D3D3D537472696E672869293B737769746368286E5B335D297B63617365223D3D';
wwv_flow_imp.g_varchar2_table(209) := '223A72657475726E20733B6361736522213D223A72657475726E21733B63617365223E223A72657475726E204E756D626572286F293E4E756D6265722869293B63617365223C223A72657475726E204E756D626572286F293C4E756D6265722869293B63';
wwv_flow_imp.g_varchar2_table(210) := '617365223E3D223A72657475726E204E756D626572286F293E3D4E756D6265722869293B63617365223C3D223A72657475726E204E756D626572286F293C3D4E756D6265722869297D72657475726E21317D66756E6374696F6E205728652C742C72297B';
wwv_flow_imp.g_varchar2_table(211) := '72657475726E206E756C6C3D3D657C7C22223D3D3D657C7C282266756E6374696F6E223D3D747970656F6620653F21216528722C74293A537472696E672865292E73706C697428227C7C22292E736F6D652866756E6374696F6E2865297B72657475726E';
wwv_flow_imp.g_varchar2_table(212) := '20652E73706C69742822262622292E65766572792866756E6374696F6E2865297B72657475726E204828652C742C72297D297D29297D66756E6374696F6E202428652C74297B696628652E5F726F77732972657475726E20652E5F726F77733B76617220';
wwv_flow_imp.g_varchar2_table(213) := '723D742E535B537472696E6728652E736F757263657C7C2222292E746F55707065724361736528295D7C7C5B5D3B72657475726E20652E66696C7465723F722E66696C7465722866756E6374696F6E2872297B72657475726E205728652E66696C746572';
wwv_flow_imp.g_varchar2_table(214) := '2C742C72297D293A727D66756E6374696F6E205628652C742C72297B69662821652972657475726E206E756C6C3B69662822737472696E67223D3D747970656F6620652972657475726E20653B766172206E3D5F28742C652E62792C72293B7265747572';
wwv_flow_imp.g_varchar2_table(215) := '6E20652E76616C7565732626652E76616C7565735B6E5D7C7C652E64656661756C747C7C6E756C6C7D66756E6374696F6E207128652C742C72297B766172206E3D6E756C6C3B72657475726E28657C7C5B5D292E736F6D652866756E6374696F6E286529';
wwv_flow_imp.g_varchar2_table(216) := '7B72657475726E21215728652E7768656E2C742C72292626286E3D652C2130297D292C6E7D76617220593D7B68656C7665746963613A5B2268656C766574696361222C22417269616C225D2C617269616C3A5B2268656C766574696361222C2241726961';
wwv_flow_imp.g_varchar2_table(217) := '6C225D2C74696D65733A5B2274696D6573222C2254696D6573204E657720526F6D616E225D2C73657269663A5B2274696D6573222C2254696D6573204E657720526F6D616E225D2C636F75726965723A5B22636F7572696572222C22436F757269657220';
wwv_flow_imp.g_varchar2_table(218) := '4E6577225D2C6D6F6E6F3A5B22636F7572696572222C22436F7572696572204E6577225D7D3B66756E6374696F6E205A2865297B6966282128653D537472696E67286E756C6C3D3D653F22223A65292E7472696D2829292972657475726E206E756C6C3B';
wwv_flow_imp.g_varchar2_table(219) := '6966282F5E7777775C2E2F692E74657374286529262628653D2268747470733A2F2F222B65292C2F5E2868747470733F3A7C6D61696C746F3A7C74656C3A7C6674703A292F692E746573742865292972657475726E20652E7265706C616365282F202F67';
wwv_flow_imp.g_varchar2_table(220) := '2C2225323022293B6966282F5E5B412D5A612D7A5D5B412D5A612D7A302D392B2E2D5D2A3A2F2E746573742865292972657475726E206E756C6C3B7472797B69662877696E646F772E6C6F636174696F6E26262F5E68747470733F3A2F2E746573742877';
wwv_flow_imp.g_varchar2_table(221) := '696E646F772E6C6F636174696F6E2E68726566292972657475726E206E65772055524C28652C77696E646F772E6C6F636174696F6E2E68726566292E687265667D63617463682865297B7D72657475726E206E756C6C7D66756E6374696F6E205828652C';
wwv_flow_imp.g_varchar2_table(222) := '742C72297B72657475726E20652626652E687265663F5A284728652E687265662C742C7229293A6E756C6C7D66756E6374696F6E204A28652C742C722C6E297B69662872297B652E6C696E6B28742E782C742E792C742E77696474682C742E6865696768';
wwv_flow_imp.g_varchar2_table(223) := '742C7B75726C3A727D293B766172206F3D41727261792E6973417272617928742E74657874293F742E746578743A5B742E746578745D3B6966282131213D3D6E26266F2E6A6F696E28222229297B76617220613D652E696E7465726E616C2E676574466F';
wwv_flow_imp.g_varchar2_table(224) := '6E7453697A6528292F652E696E7465726E616C2E7363616C65466163746F722C6C3D612A28652E6765744C696E65486569676874466163746F723F652E6765744C696E65486569676874466163746F7228293A312E3135292C693D742E67657454657874';
wwv_flow_imp.g_varchar2_table(225) := '506F7328292C733D742E7374796C65732E76616C69676E2C633D742E7374796C65732E68616C69676E2C753D692E792B612A28322D312E3135293B226D6964646C65223D3D3D733F752D3D6F2E6C656E6774682F322A6C3A22626F74746F6D223D3D3D73';
wwv_flow_imp.g_varchar2_table(226) := '262628752D3D6F2E6C656E6774682A6C293B76617220663D742E7374796C65732E74657874436F6C6F723B69662841727261792E6973417272617928662929652E73657444726177436F6C6F7228665B305D2C665B315D2C665B325D293B656C73652069';
wwv_flow_imp.g_varchar2_table(227) := '662822737472696E67223D3D747970656F66206626262F5E232F2E74657374286629297B76617220643D682866293B652E73657444726177436F6C6F7228645B305D2C645B315D2C645B325D297D656C736520652E73657444726177436F6C6F7228667C';
wwv_flow_imp.g_varchar2_table(228) := '7C30293B652E7365744C696E655769647468282E3033352A61292C6F2E666F72456163682866756E6374696F6E28742C72297B766172206E3D652E676574537472696E67556E6974576964746828537472696E67287429292A612C6F3D22726967687422';
wwv_flow_imp.g_varchar2_table(229) := '3D3D3D633F692E782D6E3A2263656E746572223D3D3D633F692E782D6E2F323A692E782C733D752B722A6C2B2E31372A613B6E3E302626652E6C696E65286F2C732C6F2B6E2C73297D297D7D7D66756E6374696F6E204B2865297B72657475726E20653D';
wwv_flow_imp.g_varchar2_table(230) := '537472696E6728657C7C2268656C76657469636122292E746F4C6F7765724361736528292C595B655D3F653A2268656C766574696361227D66756E6374696F6E205128652C74297B76617220722C6E3D5B5D2C6F3D7B623A21312C693A21312C753A2131';
wwv_flow_imp.g_varchar2_table(231) := '2C733A21317D2C613D5B28743D747C7C7B7D292E666F6E747C7C2268656C766574696361225D2C6C3D5B742E636F6C6F727C7C6E756C6C5D2C693D5B5D2C733D22222C633D303B66756E6374696F6E207528297B69662873297B76617220653D695B692E';
wwv_flow_imp.g_varchar2_table(232) := '6C656E6774682D315D2C723D6C5B6C2E6C656E6774682D315D3B652626652E75726C26266C2E6C656E6774683C3D652E6364262628723D742E6C696E6B7C7C642E6C696E6B292C6E2E70757368287B743A732C623A6F2E622C693A6F2E692C753A6F2E75';
wwv_flow_imp.g_varchar2_table(233) := '7C7C212821657C7C21652E75726C292C733A6F2E732C663A4B28615B612E6C656E6774682D315D292C633A722C683A653F652E75726C3A6E756C6C7D292C733D22227D7D666F7228653D537472696E67286E756C6C3D3D653F22223A65293B633C652E6C';
wwv_flow_imp.g_varchar2_table(234) := '656E6774683B297B76617220663D652E7375627374722863293B225C5C223D3D3D662E6368617241742830292626662E6C656E6774683E313F28732B3D662E6368617241742831292C632B3D32293A28723D2F5E5C5B663D285B412D5A612D7A5D2B295C';
wwv_flow_imp.g_varchar2_table(235) := '5D2F2E65786563286629293F287528292C612E7075736828725B315D292C632B3D725B305D2E6C656E677468293A225B2F665D22213D3D662E73756273747228302C34293F28723D2F5E5C5B633D28235B302D39412D46612D665D7B332C367D295C5D2F';
wwv_flow_imp.g_varchar2_table(236) := '2E65786563286629293F287528292C6C2E7075736828725B315D292C632B3D725B305D2E6C656E677468293A225B2F635D22213D3D662E73756273747228302C34293F28723D2F5E5C5B613D285B5E5C5D5C735D2A295C5D2F2E65786563286629293F28';
wwv_flow_imp.g_varchar2_table(237) := '7528292C692E70757368287B75726C3A5A28725B315D292C63643A6C2E6C656E6774687D292C632B3D725B305D2E6C656E677468293A225B2F615D22213D3D662E73756273747228302C34293F222A2A2A22213D3D662E73756273747228302C33293F22';
wwv_flow_imp.g_varchar2_table(238) := '2A2A22213D3D662E73756273747228302C32293F227E7E22213D3D662E73756273747228302C32293F222B2B22213D3D662E73756273747228302C32293F222A22213D3D662E6368617241742830293F28732B3D662E6368617241742830292C632B2B29';
wwv_flow_imp.g_varchar2_table(239) := '3A287528292C6F2E693D216F2E692C632B3D31293A287528292C6F2E753D216F2E752C632B3D32293A287528292C6F2E733D216F2E732C632B3D32293A287528292C6F2E623D216F2E622C632B3D32293A287528292C6F2E623D216F2E622C6F2E693D21';
wwv_flow_imp.g_varchar2_table(240) := '6F2E692C632B3D33293A287528292C692E706F7028292C632B3D34293A287528292C6C2E6C656E6774683E3126266C2E706F7028292C632B3D34293A287528292C612E6C656E6774683E312626612E706F7028292C632B3D34297D72657475726E207528';
wwv_flow_imp.g_varchar2_table(241) := '292C6E7D66756E6374696F6E20656528652C74297B76617220723D652E736F757263653F2428652C74295B305D3A6E756C6C3B72657475726E2841727261792E6973417272617928652E74657874293F652E746578743A537472696E6728766F69642030';
wwv_flow_imp.g_varchar2_table(242) := '3D3D3D652E746578743F22223A652E74657874292E73706C697428225C6E2229292E6D61702866756E6374696F6E2865297B72657475726E204728652C742C72297D297D66756E6374696F6E20746528652C742C72297B766172206E3D537472696E6728';
wwv_flow_imp.g_varchar2_table(243) := '652E736F757263657C7C2222292E746F55707065724361736528292C6F3D652E5F74797065737C7C742E545B6E5D7C7C7B7D2C613D652E636F6C756D6E733B72657475726E20612626612E6C656E6774687C7C28613D4F626A6563742E6B657973286F29';
wwv_flow_imp.g_varchar2_table(244) := '2E66696C7465722866756E6374696F6E2865297B72657475726E22444F435F4B455922213D3D657D292E6D61702866756E6374696F6E2865297B72657475726E7B636F6C3A657D7D29292C28613D612E66696C7465722866756E6374696F6E2865297B72';
wwv_flow_imp.g_varchar2_table(245) := '657475726E22737472696E67223D3D747970656F6620657C7C21652E7768656E7C7C5728652E7768656E2C742C6E756C6C297D29292E6D61702866756E6374696F6E2865297B76617220743D28653D22737472696E67223D3D747970656F6620653F7B63';
wwv_flow_imp.g_varchar2_table(246) := '6F6C3A657D3A65292E636F6C3F537472696E6728652E636F6C292E746F55707065724361736528293A6E756C6C2C6E3D743F6F5B745D3A6E756C6C2C613D652E666D743B617C7C224E554D42455222213D3D6E7C7C652E76616C75657C7C28613D722E73';
wwv_flow_imp.g_varchar2_table(247) := '6F6D652866756E6374696F6E2865297B72657475726E207028655B745D2926264D6174682E726F756E6428655B745D29213D3D655B745D7D293F226D6F6E6579223A6E756C6C293B766172206C3D652E63656C6C262661655B652E63656C6C2E74797065';
wwv_flow_imp.g_varchar2_table(248) := '5D3F652E63656C6C3A6E756C6C3B72657475726E7B636F6C3A742C76616C75653A766F69642030213D3D652E76616C75653F652E76616C75653A652E63656C6C262622746578746F223D3D3D652E63656C6C2E747970653F652E63656C6C2E746578743A';
wwv_flow_imp.g_varchar2_table(249) := '766F696420302C6C6162656C3A766F69642030213D3D652E6C6162656C3F652E6C6162656C3A7828747C7C2222292C63656C6C3A6C2C76616C69676E3A2F5E28746F707C6D6964646C657C626F74746F6D29242F2E7465737428537472696E6728652E76';
wwv_flow_imp.g_varchar2_table(250) := '616C69676E7C7C2222292E746F4C6F776572436173652829293F537472696E6728652E76616C69676E292E746F4C6F7765724361736528293A6E756C6C2C666D743A612C6D61703A652E6D61702C626F6C643A2121652E626F6C642C77696474683A652E';
wwv_flow_imp.g_varchar2_table(251) := '77696474682C616C69676E3A652E616C69676E7C7C286C3F2263656E746572223A6E756C6C297C7C28532861293F226C656674223A224E554D424552223D3D3D6E7C7C226D6F6E6579223D3D3D617C7C22696E74223D3D3D617C7C226E756D223D3D3D61';
wwv_flow_imp.g_varchar2_table(252) := '7C7C6B2861293F227269676874223A2244415445223D3D3D6E7C7C2264617465223D3D3D613F2263656E746572223A226C65667422292C63656C6C5374796C653A652E63656C6C5374796C652C636F6C6F723A652E636F6C6F722C68656164416C69676E';
wwv_flow_imp.g_varchar2_table(253) := '3A652E68656164416C69676E2C687265663A652E687265667C7C652E63656C6C2626652E63656C6C2E687265667C7C6E756C6C2C69734E756D3A216C26262153286129262628224E554D424552223D3D3D6E262621652E6D6170262621652E76616C7565';
wwv_flow_imp.g_varchar2_table(254) := '7C7C226D6F6E6579223D3D3D617C7C22696E74223D3D3D617C7C2F5E6E756D2F2E7465737428617C7C2222297C7C6B286129297D7D297D66756E6374696F6E20726528652C74297B76617220723D5B5D2C6E3D303B72657475726E28652E67726F757073';
wwv_flow_imp.g_varchar2_table(255) := '7C7C5B5D292E666F72456163682866756E6374696F6E2865297B766172206F3D4D6174682E6D617828312C4D6174682E6D696E28652E636F6C737C7C312C742E6C656E6774682D6E29293B6E3C742E6C656E677468262628722E70757368287B6C616265';
wwv_flow_imp.g_varchar2_table(256) := '6C3A652E6C6162656C7C7C22222C636F6C733A6F2C66726F6D3A6E2C6761703A21652E6C6162656C7D292C6E2B3D6F297D292C6E3C742E6C656E6774682626722E70757368287B6C6162656C3A22222C636F6C733A742E6C656E6774682D6E2C66726F6D';
wwv_flow_imp.g_varchar2_table(257) := '3A6E2C6761703A21307D292C727D66756E6374696F6E206E6528652C742C72297B696628766F69642030213D3D652E76616C75652972657475726E204728652E76616C75652C722C74293B766172206E3D745B652E636F6C5D3B72657475726E20652E6D';
wwv_flow_imp.g_varchar2_table(258) := '617026266E756C6C213D6E2626766F69642030213D3D652E6D61705B6E5D3F652E6D61705B6E5D3A6E7D66756E6374696F6E206F6528652C742C72297B766172206E3D6E6528652C742C72293B72657475726E20652E6D61702626766F69642030213D3D';
wwv_flow_imp.g_varchar2_table(259) := '652E6D61705B745B652E636F6C5D5D3F537472696E67286E293A43286E2C652E666D74297D7661722061653D7B636F6469676F3A312C696D6167656E3A312C6772616669636F3A317D3B66756E6374696F6E206C652865297B76617220742C723D7B7D3B';
wwv_flow_imp.g_varchar2_table(260) := '666F72287420696E2065294F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28652C7429262628725B745D3D655B745D293B72657475726E20727D66756E6374696F6E20696528652C74297B76617220723D5374';
wwv_flow_imp.g_varchar2_table(261) := '72696E6728652E76616C69676E7C7C2222292E746F4C6F7765724361736528293B72657475726E22746F70223D3D3D727C7C226D6964646C65223D3D3D727C7C22626F74746F6D223D3D3D723F723A742E736F6D652866756E6374696F6E2865297B7265';
wwv_flow_imp.g_varchar2_table(262) := '7475726E20652E63656C6C7D293F226D6964646C65223A6E756C6C7D66756E6374696F6E20736528652C742C722C6E297B766172206F3D652E63656C6C3B696628216F2972657475726E206E756C6C3B69662822636F6469676F223D3D3D6F2E74797065';
wwv_flow_imp.g_varchar2_table(263) := '297B766172206C3D6C65286F293B6C2E73697A657C7C286C2E73697A653D3134292C6C2E77696474687C7C286C2E77696474683D3330292C6C2E6865696768747C7C286C2E6865696768743D38293B76617220693D7174286C2C722C74293B6966282169';
wwv_flow_imp.g_varchar2_table(264) := '2972657475726E206E756C6C3B76617220733D59742869293B72657475726E7B696D3A732C773A732E776D6D2C683A732E686D6D7D7D69662822696D6167656E223D3D3D6F2E74797065297B76617220633D6F2E6669656C643F745B537472696E67286F';
wwv_flow_imp.g_varchar2_table(265) := '2E6669656C64292E746F55707065724361736528295D3A6E756C6C2C753D6E756C6C3B7472797B753D633F4F742863293A6F2E75726C2626216F2E6669656C643F7A745B6B742847286F2E75726C2C722C7429295D3A6E756C6C7D63617463682865297B';
wwv_flow_imp.g_varchar2_table(266) := '77696E646F772E636F6E736F6C652626636F6E736F6C652E7761726E28612822696D67426164222C6F2E6669656C64292C65297D69662821752972657475726E206E756C6C3B76617220663D4974287B77696474683A6F2E77696474687C7C286F2E6865';
wwv_flow_imp.g_varchar2_table(267) := '696768743F766F696420303A3135292C6865696768743A6F2E6865696768747D2C75293B72657475726E7B696D3A752C773A662E772C683A662E687D7D76617220643D6C65286F293B64656C65746520642E66696C7465722C64656C65746520642E6C69';
wwv_flow_imp.g_varchar2_table(268) := '6E6B2C642E77696474687C7C28642E77696474683D3430292C642E6865696768747C7C28642E6865696768743D3135293B76617220703D587428642C66756E6374696F6E28652C742C72297B766172206E3D537472696E6728652E736F757263657C7C22';
wwv_flow_imp.g_varchar2_table(269) := '22292E746F55707065724361736528292C6F3D652E6C696E6B7C7C7B7D2C613D652E66696C7465723F4728652E66696C7465722C742C72293A6E756C6C2C6C3D28742E535B6E5D7C7C5B5D292E66696C7465722866756E6374696F6E2865297B666F7228';
wwv_flow_imp.g_varchar2_table(270) := '766172206E20696E206F296966284F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C286F2C6E292626537472696E6728655B6E2E746F55707065724361736528295D29213D3D537472696E6728725B537472696E';
wwv_flow_imp.g_varchar2_table(271) := '67286F5B6E5D292E746F55707065724361736528295D292972657475726E21313B72657475726E21617C7C5728612C742C65297D292C693D6C652874293B72657475726E20692E533D6C6528742E53292C692E535B6E5D3D6C2C697D286F2C722C74292C';
wwv_flow_imp.g_varchar2_table(272) := '6E293B72657475726E20703F7B696D3A702C773A702E776D6D2C683A702E686D6D7D3A6E756C6C7D7661722063653D7B666F726D756C6172696F3A312C66696368613A312C7461726A657461733A317D3B66756E6374696F6E2075652865297B76617220';
wwv_flow_imp.g_varchar2_table(273) := '743D5B5D3B72657475726E28657C7C5B5D292E666F72456163682866756E6374696F6E2865297B69662865262663655B652E747970655D262628652E6669656C64737C7C5B5D292E736F6D652866756E6374696F6E2865297B72657475726E2065262665';
wwv_flow_imp.g_varchar2_table(274) := '2E626C6F636B7D29297B76617220723D6E756C6C2C6E3D302C6F3D66756E6374696F6E28297B722626722E6669656C64732E6C656E6774682626742E707573682872292C723D6E756C6C7D3B652E6669656C64732E666F72456163682866756E6374696F';
wwv_flow_imp.g_varchar2_table(275) := '6E2861297B696628612626612E626C6F636B297B766172206C3D612E626C6F636B3B696628216C7C7C2178745B6C2E747970655D7C7C22666F726D756C6172696F223D3D3D6C2E747970652972657475726E3B72657475726E206F28292C21286C3D6C65';
wwv_flow_imp.g_varchar2_table(276) := '286C29292E736F757263652626652E736F757263652626226C696E656122213D3D6C2E747970652626226573706163696F22213D3D6C2E747970652626286C2E736F757263653D652E736F75726365292C612E7768656E2626216C2E7768656E2626286C';
wwv_flow_imp.g_varchar2_table(277) := '2E7768656E3D612E7768656E292C6E7C7C21652E7469746C657C7C227461626C6122213D3D6C2E747970657C7C6C2E7469746C657C7C286C2E7469746C653D652E7469746C65292C742E70757368286C292C766F6964206E2B2B7D727C7C2828723D6C65';
wwv_flow_imp.g_varchar2_table(278) := '286529292E6669656C64733D5B5D2C6E262664656C65746520722E7469746C652C6E2B2B292C722E6669656C64732E707573682861297D292C6F28297D656C736520742E707573682865297D292C747D7661722066653D7B6C65747465723A312C746162';
wwv_flow_imp.g_varchar2_table(279) := '6C6F69643A332C6C6567616C3A352C6578656375746976653A372C61333A382C61343A392C61353A31312C62353A31337D2C64653D7B73756D3A392C6176673A312C6D696E3A352C6D61783A342C636F756E743A337D2C70653D7B73756D3A2253554D22';
wwv_flow_imp.g_varchar2_table(280) := '2C6176673A2241564552414745222C6D696E3A224D494E222C6D61783A224D4158222C636F756E743A22434F554E5441227D2C68653D7B6176673A22616767417667222C6D696E3A226167674D696E222C6D61783A226167674D6178222C636F756E743A';
wwv_flow_imp.g_varchar2_table(281) := '22616767436F756E74227D3B66756E6374696F6E206D652865297B72657475726E2068655B655D3F612868655B655D293A22227D66756E6374696F6E2067652865297B72657475726E2841727261792E697341727261792865293F653A5B5D292E6D6170';
wwv_flow_imp.g_varchar2_table(282) := '2866756E6374696F6E2865297B76617220743D652626226F626A656374223D3D747970656F6620653F653A7B636F6C3A657D2C723D537472696E6728742E666E7C7C2273756D22292E746F4C6F7765724361736528293B72657475726E7B636F6C3A5374';
wwv_flow_imp.g_varchar2_table(283) := '72696E6728742E636F6C7C7C2222292E746F55707065724361736528292C666E3A64655B725D3F723A2273756D227D7D292E66696C7465722866756E6374696F6E2865297B72657475726E20652E636F6C7D297D66756E6374696F6E20766528652C7429';
wwv_flow_imp.g_varchar2_table(284) := '7B666F722876617220723D303B723C652E6C656E6774683B722B2B29696628655B725D2E636F6C3D3D3D742972657475726E20655B725D3B72657475726E206E756C6C7D66756E6374696F6E2062652865297B72657475726E20652E736F6D652866756E';
wwv_flow_imp.g_varchar2_table(285) := '6374696F6E2865297B72657475726E2273756D22213D3D652E666E7D297D66756E6374696F6E2077652865297B72657475726E20702865297C7C22737472696E67223D3D747970656F66206526262222213D3D652E7472696D282926262169734E614E28';
wwv_flow_imp.g_varchar2_table(286) := '4E756D626572286529297D66756E6374696F6E20786528652C742C72297B766172206E3D652E6D61702866756E6374696F6E2865297B72657475726E20655B745D7D292E66696C7465722866756E6374696F6E2865297B72657475726E206E756C6C213D';
wwv_flow_imp.g_varchar2_table(287) := '6526262222213D3D657D293B69662822636F756E74223D3D3D722972657475726E206E2E6C656E6774683B6966282273756D223D3D3D727C7C22617667223D3D3D72297B766172206F3D6E2E66696C746572287765292E6D6170284E756D626572292C61';
wwv_flow_imp.g_varchar2_table(288) := '3D6F2E7265647563652866756E6374696F6E28652C74297B72657475726E20652B747D2C30293B72657475726E2273756D223D3D3D723F613A6F2E6C656E6774683F612F6F2E6C656E6774683A6E756C6C7D766172206C3D6E756C6C2C693D6E756C6C3B';
wwv_flow_imp.g_varchar2_table(289) := '72657475726E206E2E666F72456163682866756E6374696F6E2865297B76617220743D77652865293F6E756C6C3A792865292C6E3D77652865293F4E756D6265722865293A743F742E67657454696D6528293A537472696E672865293B286E756C6C3D3D';
wwv_flow_imp.g_varchar2_table(290) := '3D697C7C28226D696E223D3D3D723F6E3C693A6E3E6929292626286C3D652C693D6E297D292C6C7D66756E6374696F6E20796528652C742C722C6E297B766172206F3D62652874292C613D2D312C6C3D652E6D61702866756E6374696F6E28652C6E297B';
wwv_flow_imp.g_varchar2_table(291) := '766172206C3D652E636F6C3F766528742C652E636F6C293A6E756C6C3B72657475726E206C2626613C30262628613D6E292C6C3F66756E6374696F6E28652C742C722C6E297B766172206F2C613D786528722C742E636F6C2C742E666E293B7265747572';
wwv_flow_imp.g_varchar2_table(292) := '6E286F3D6E756C6C3D3D613F22223A22636F756E74223D3D3D742E666E3F4328612C22696E7422293A226D696E223D3D3D742E666E7C7C226D6178223D3D3D742E666E3F77652861293F4328612C652E666D747C7C226D6F6E657922293A4328612C652E';
wwv_flow_imp.g_varchar2_table(293) := '666D74293A22617667223D3D3D742E666E3F4328612C652E666D74262622696E7422213D3D652E666D743F652E666D743A226D6F6E657922293A4328612C652E666D747C7C226D6F6E657922292926266E26266D6528742E666E293F6D6528742E666E29';
wwv_flow_imp.g_varchar2_table(294) := '2B2220222B6F3A6F7D28652C6C2C722C6F293A22227D293B72657475726E7B61743A613C303F652E6C656E6774683A612C63656C6C733A6C2C746578743A6E7D7D66756E6374696F6E20456528652C742C72297B72657475726E204728652E746F74616C';
wwv_flow_imp.g_varchar2_table(295) := '734C6162656C7C7C612822746F74616C7322292C742C7B434F554E543A722E6C656E6774687D297D66756E6374696F6E20436528652C74297B76617220723D7B636F6E74656E743A652E746578742C636F6C5370616E3A652E61747C7C742C7374796C65';
wwv_flow_imp.g_varchar2_table(296) := '733A7B68616C69676E3A226C656674227D7D3B72657475726E20303D3D3D652E61743F5B5B725D2C652E63656C6C732E736C69636528295D3A5B5B725D2E636F6E63617428652E63656C6C732E736C69636528652E617429295D7D66756E6374696F6E20';
wwv_flow_imp.g_varchar2_table(297) := '53652865297B72657475726E21313D3D3D652E627265616B546F74616C733F5B5D3A67652841727261792E6973417272617928652E627265616B546F74616C73293F652E627265616B546F74616C733A652E746F74616C73297D66756E6374696F6E2054';
wwv_flow_imp.g_varchar2_table(298) := '652865297B76617220743D652E627265616B42793B72657475726E20743F2841727261792E697341727261792874293F743A5B745D292E6D61702866756E6374696F6E2865297B72657475726E20537472696E6728657C7C2222292E746F557070657243';
wwv_flow_imp.g_varchar2_table(299) := '61736528297D292E66696C74657228426F6F6C65616E293A5B5D7D66756E6374696F6E20416528652C74297B72657475726E2041727261792E697341727261792865293F655B745D3A657D66756E6374696F6E207A6528652C74297B76617220723D5465';
wwv_flow_imp.g_varchar2_table(300) := '2865293B69662821722E6C656E6774687C7C21742E6C656E6774682972657475726E20742E6D61702866756E6374696F6E28652C74297B72657475726E7B6B3A22726F77222C723A652C693A747D7D293B766172206E3D5B5D2C6F3D5B5D2C613D302C6C';
wwv_flow_imp.g_varchar2_table(301) := '3D53652865292E6C656E6774683E303B66756E6374696F6E20692874297B666F72283B6F2E6C656E6774683E743B297B76617220723D6F2E706F7028293B6C26262131213D3D416528652E627265616B4C6162656C2C6F2E6C656E6774682926266E2E70';
wwv_flow_imp.g_varchar2_table(302) := '757368287B6B3A22737562222C6C766C3A6F2E6C656E6774682C636F6C3A722E636F6C2C723A722E722C726F77733A722E726F77737D297D7D72657475726E20742E666F72456163682866756E6374696F6E2874297B666F7228766172206C3D722E6D61';
wwv_flow_imp.g_varchar2_table(303) := '702866756E6374696F6E2865297B72657475726E20537472696E67286E756C6C3D3D3D745B655D7C7C766F696420303D3D3D745B655D3F22223A745B655D297D292C733D303B733C6F2E6C656E67746826266F5B735D2E6B65793D3D3D6C5B735D3B2973';
wwv_flow_imp.g_varchar2_table(304) := '2B2B3B666F7228692873293B733C722E6C656E6774683B732B2B297B76617220633D7B6B65793A6C5B735D2C636F6C3A725B735D2C723A742C726F77733A5B5D7D3B6F2E707573682863292C2131213D3D416528652E627265616B5469746C652C732926';
wwv_flow_imp.g_varchar2_table(305) := '266E2E70757368287B6B3A2268656164222C6C766C3A732C636F6C3A725B735D2C723A742C726F77733A632E726F77737D297D6F2E666F72456163682866756E6374696F6E2865297B652E726F77732E707573682874297D292C6E2E70757368287B6B3A';
wwv_flow_imp.g_varchar2_table(306) := '22726F77222C723A742C693A612B2B7D297D292C692830292C6E7D66756E6374696F6E204E6528652C74297B76617220723D54652865295B305D3B69662821652E627265616B506167657C7C21727C7C652E5F706172747C7C742E6C656E6774683C3229';
wwv_flow_imp.g_varchar2_table(307) := '72657475726E206E756C6C3B766172206E3D5B5D2C6F3D6E756C6C3B72657475726E20742E666F72456163682866756E6374696F6E2865297B76617220743D537472696E67286E756C6C3D3D3D655B725D7C7C766F696420303D3D3D655B725D3F22223A';
wwv_flow_imp.g_varchar2_table(308) := '655B725D293B6E2E6C656E6774682626743D3D3D6F7C7C286E2E70757368285B5D292C6F3D74292C6E5B6E2E6C656E6774682D315D2E707573682865297D292C6E2E6C656E6774683C323F6E756C6C3A6E2E6D61702866756E6374696F6E28722C6F297B';
wwv_flow_imp.g_varchar2_table(309) := '76617220613D6C652865292C6C3D6F3D3D3D6E2E6C656E6774682D313B72657475726E20612E5F726F77733D722C612E5F706172743D21302C612E5F616C6C526F77733D742C766F696420303D3D3D612E627265616B546F74616C73262628612E627265';
wwv_flow_imp.g_varchar2_table(310) := '616B546F74616C733D652E746F74616C73292C6C7C7C28612E746F74616C733D6E756C6C292C6F3E302626652E7469746C654F6E6365262664656C65746520612E7469746C652C617D297D66756E6374696F6E20466528652C74297B6966282174297265';
wwv_flow_imp.g_varchar2_table(311) := '7475726E20652E67726F75703B76617220723D6828652E67726F7570292C6E3D4D6174682E6D696E282E37352C2E342A74293B72657475726E2223222B722E6D61702866756E6374696F6E2865297B76617220743D4D6174682E726F756E6428652B2832';
wwv_flow_imp.g_varchar2_table(312) := '35352D65292A6E292E746F537472696E67283136293B72657475726E20742E6C656E6774683C323F2230222B743A747D292E6A6F696E282222292E746F55707065724361736528297D66756E6374696F6E20506528652C742C72297B766172206E2C6F3D';
wwv_flow_imp.g_varchar2_table(313) := '7B7D2C6C3D742E636F6C7C7C54652865295B305D3B666F72286E20696E20742E72296F5B6E5D3D742E725B6E5D3B6F2E434F554E543D742E726F77732E6C656E6774683B76617220693D4165282268656164223D3D3D742E6B3F652E627265616B546974';
wwv_flow_imp.g_varchar2_table(314) := '6C653A652E627265616B4C6162656C2C742E6C766C7C7C30293B72657475726E206E756C6C213D6926262130213D3D697C7C28693D2268656164223D3D3D742E6B3F227B222B6C2B227D223A612822737562746F74616C22292B22207B222B6C2B227D22';
wwv_flow_imp.g_varchar2_table(315) := '292C4728692C722C6F297D66756E6374696F6E206B6528652C742C72297B696628652E6D6170297B766172206E3D5F28742C537472696E6728652E76616C7565292E7265706C616365282F5B7B7D5D2F672C2222292E73706C697428227C22295B305D2C';
wwv_flow_imp.g_varchar2_table(316) := '72293B72657475726E20766F69642030213D3D652E6D61705B6E5D3F652E6D61705B6E5D3A537472696E67286E7C7C2222297D766172206F3D652E76616C75653B72657475726E20652E666D7426262F5E5C7B5B5E7D7C5D2B5C7D242F2E74657374286F';
wwv_flow_imp.g_varchar2_table(317) := '7C7C2222293F43285F28742C6F2E736C69636528312C2D31292C72292C652E666D74293A47286F2C742C72297D766172204D653D7B746578743A312C6D756C74696C696E653A312C6C6973743A312C636865636B626F783A317D2C4C653D222346324636';
wwv_flow_imp.g_varchar2_table(318) := '4641222C6A653D2223424643394434222C4F653D22E29892222C44653D22E29890223B66756E6374696F6E2049652865297B76617220743D537472696E67286E756C6C3D3D653F22223A65293B696628212F5E5B412D5A612D7A5F5D5B412D5A612D7A30';
wwv_flow_imp.g_varchar2_table(319) := '2D395F5D7B302C33397D242F2E746573742874297C7C2F5E5B412D5A612D7A5D7B312C337D5B302D395D2B242F2E746573742874297C7C2F5E5B527243635D242F2E746573742874297C7C2F5E5B52725D5B302D395D2A5B43635D5B302D395D2A242F2E';
wwv_flow_imp.g_varchar2_table(320) := '74657374287429297468726F77206E6577204572726F72286128226669656C64426164222C7429293B72657475726E20747D66756E6374696F6E20526528297B76617220653D7B7D3B72657475726E2066756E6374696F6E2874297B76617220723D742E';
wwv_flow_imp.g_varchar2_table(321) := '746F4C6F7765724361736528293B696628655B725D297468726F77206E6577204572726F72286128226669656C64447570222C7429293B72657475726E20655B725D3D312C747D7D66756E6374696F6E20556528652C742C72297B766172206E3D242865';
wwv_flow_imp.g_varchar2_table(322) := '2C74295B305D7C7C7B7D3B72657475726E28652E6669656C64737C7C5B5D292E66696C7465722866756E6374696F6E2865297B72657475726E206526262821652E7768656E7C7C5728652E7768656E2C742C6E29297D292E6D61702866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(323) := '286F297B6966286F2E656D7074792972657475726E7B656D7074793A21302C7370616E3A6F2E7370616E7D3B766172206C3D537472696E67286F2E696E7075747C7C227465787422292E746F4C6F7765724361736528293B696628214D655B6C5D297468';
wwv_flow_imp.g_varchar2_table(324) := '726F77206E6577204572726F72286128226669656C6454797065222C6F2E696E70757429293B76617220693D4965286F2E6E616D65292B28727C7C2222292C733D766F696420303D3D3D6F2E76616C75657C7C6E756C6C3D3D3D6F2E76616C75653F2222';
wwv_flow_imp.g_varchar2_table(325) := '3A537472696E67286B65286F2C742C6E29292C633D226C697374223D3D3D6C3F66756E6374696F6E28652C74297B76617220723D5B5D3B66756E6374696F6E206E2865297B2222213D3D28653D537472696E67286E756C6C3D3D653F22223A6529292626';
wwv_flow_imp.g_varchar2_table(326) := '722E696E6465784F662865293C302626722E707573682865297D6966282841727261792E6973417272617928652E6F7074696F6E73293F652E6F7074696F6E733A5B5D292E666F7245616368286E292C652E6F7074696F6E7346726F6D297B766172206F';
wwv_flow_imp.g_varchar2_table(327) := '3D537472696E6728652E6F7074696F6E7346726F6D292E73706C697428222E22292C613D6F5B315D3F6F5B315D2E746F55707065724361736528293A6E756C6C3B24287B736F757263653A6F5B305D7D2C74292E666F72456163682866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(328) := '2865297B6E28613F655B615D3A655B4F626A6563742E6B6579732865295B305D5D297D297D72657475726E20727D286F2C74293A5B5D3B696628226C697374223D3D3D6C262621632E6C656E677468297468726F77206E6577204572726F72286128226C';
wwv_flow_imp.g_varchar2_table(329) := '697374456D707479222C6929293B76617220752C663D282274657874223D3D3D6C7C7C226D756C74696C696E65223D3D3D6C2926264E756D626572286F2E6D61784C656E677468293E303F4D6174682E666C6F6F72284E756D626572286F2E6D61784C65';
wwv_flow_imp.g_varchar2_table(330) := '6E67746829293A303B72657475726E226D756C74696C696E6522213D3D6C262628733D732E7265706C616365282F5C723F5C6E2F672C22202229292C226C697374223D3D3D6C2626632E696E6465784F662873293C30262628733D2222292C6626262873';
wwv_flow_imp.g_varchar2_table(331) := '3D732E73756273747228302C6629292C7B6C6162656C3A47286F2E6C6162656C2C742C6E292C6E616D653A692C696E7075743A6C2C6F7074696F6E733A632C76616C75653A22636865636B626F78223D3D3D6C3F22223A732C636865636B65643A226368';
wwv_flow_imp.g_varchar2_table(332) := '65636B626F78223D3D3D6C262628753D732C21303D3D3D757C7C2F5E28737C73697C73C3AD7C797C7965737C317C787C747275657C6F6E29242F692E7465737428537472696E67286E756C6C3D3D753F22223A75292E7472696D282929292C6D61784C65';
wwv_flow_imp.g_varchar2_table(333) := '6E6774683A662C726561644F6E6C793A21303D3D3D6F2E726561644F6E6C792C6C696E65733A226D756C74696C696E65223D3D3D6C3F4D6174682E6D617828322C4D6174682E6D696E2832302C4E756D626572286F2E6C696E6573297C7C3329293A312C';
wwv_flow_imp.g_varchar2_table(334) := '706C616365686F6C6465723A6F2E706C616365686F6C6465723F47286F2E706C616365686F6C6465722C742C6E293A22222C7370616E3A6F2E7370616E2C6C61623A6E74286F2C65297D7D297D66756E6374696F6E20426528652C74297B76617220723D';
wwv_flow_imp.g_varchar2_table(335) := '652E666F726D7C7C7B7D2C6E3D742626766F69642030213D3D742E666F726D50617373776F726426266E756C6C213D3D742E666F726D50617373776F72643F742E666F726D50617373776F72643A722E70617373776F72643B72657475726E7B70726F74';
wwv_flow_imp.g_varchar2_table(336) := '6563743A2131213D3D722E70726F746563742C70617373776F72643A6E3F537472696E67286E293A22227D7D66756E6374696F6E205F652865297B72657475726E28657C7C5B5D292E736F6D652866756E6374696F6E2865297B72657475726E20652626';
wwv_flow_imp.g_varchar2_table(337) := '2822666F726D756C6172696F223D3D3D652E747970657C7C22636F6C756D6E6173223D3D3D652E74797065262628652E636F6C737C7C5B5D292E736F6D65285F65297C7C22677275706F223D3D3D652E7479706526265F6528652E73656374696F6E7329';
wwv_flow_imp.g_varchar2_table(338) := '297D297D66756E6374696F6E2047652865297B76617220743D652626652E62617463682626652E62617463682E73756D6D6172793B72657475726E205F6528652626652E73656374696F6E73297C7C212821747C7C21285F6528742E73656374696F6E73';
wwv_flow_imp.g_varchar2_table(339) := '297C7C742E6C61796F757426265F6528742E6C61796F75742E73656374696F6E732929297D7661722048653D5B313131363335323430382C333630393736373435382C313839393434373434312C3630323839313732352C333034393332333437312C33';
wwv_flow_imp.g_varchar2_table(340) := '3936343438343339392C333932313030393537332C323137333239353534382C3936313938373136332C343038313632383437322C313530383937303939332C333035333833343236352C323435333633353734382C323933373637313537392C323837';
wwv_flow_imp.g_varchar2_table(341) := '303736333232312C333636343630393536302C333632343338313038302C323733343838333339342C3331303539383430312C313136343939363534322C3630373232353237382C313332333631303736342C313432363838313938372C333539303330';
wwv_flow_imp.g_varchar2_table(342) := '343939342C313932353037383338382C343036383138323338332C323136323037383230362C3939313333363131332C323631343838383130332C3633333830333331372C333234383232323538302C333437393737343836382C333833353339303430';
wwv_flow_imp.g_varchar2_table(343) := '312C323636363631333435382C343032323232343737342C3934343731313133392C3236343334373037382C323334313236323737332C3630343830373632382C323030373830303933332C3737303235353938332C313439353939303930312C313234';
wwv_flow_imp.g_varchar2_table(344) := '393135303132322C313835363433313233352C313535353038313639322C333137353231383133322C313939363036343938362C323139383935303833372C323535343232303838322C333939393731393333392C323832313833343334392C37363637';
wwv_flow_imp.g_varchar2_table(345) := '38343031362C323935323939363830382C323536363539343837392C333231303331333637312C333230333333373935362C333333363537313839312C313033343435373032362C333538343532383731312C323436363934383930312C313133393236';
wwv_flow_imp.g_varchar2_table(346) := '3939332C333735383332363338332C3333383234313839352C3136383731373933362C3636363330373230352C313138383137393936342C3737333532393931322C313534363034353733342C313239343735373337322C313532323830353438352C31';
wwv_flow_imp.g_varchar2_table(347) := '3339363138323239312C323634333833333832332C313639353138333730302C323334333532373339302C313938363636313035312C313031343437373438302C323137373032363335302C313230363735393134322C323435363935363033372C3334';
wwv_flow_imp.g_varchar2_table(348) := '343037373632372C323733303438353932312C313239303836333436302C323832303330323431312C333135383435343237332C333235393733303830302C333530353935323635372C333334353736343737312C3130363231373030382C3335313630';
wwv_flow_imp.g_varchar2_table(349) := '36353831372C333630363030383334342C333630303335323830342C313433323732353737362C343039343537313930392C313436373033313539342C3237353432333334342C3835313136393732302C3433303232373733342C333130303832333735';
wwv_flow_imp.g_varchar2_table(350) := '322C3530363934383631362C313336333235383139352C3635393036303535362C333735303638353539332C3838333939373837372C333738353035303238302C3935383133393537312C333331383330373432372C313332323832323231382C333831';
wwv_flow_imp.g_varchar2_table(351) := '323732333430332C313533373030323036332C323030333033343939352C313734373837333737392C333630323033363839392C313935353536323232322C313537353939303031322C323032343130343831352C313132353539323932382C32323237';
wwv_flow_imp.g_varchar2_table(352) := '3733303435322C323731363930343330362C323336313835323432342C3434323737363034342C323432383433363437342C3539333639383334342C323735363733343138372C333733333131303234392C333230343033313437392C32393939333531';
wwv_flow_imp.g_varchar2_table(353) := '3537332C333332393332353239382C333831353932303432372C333339313536393631342C333932383338333930302C333531353236373237312C3536363238303731312C333934303138373630362C333435343036393533342C343131383633303237';
wwv_flow_imp.g_varchar2_table(354) := '312C343030303233393939322C3131363431383437342C313931343133383535342C3137343239323432312C323733313035353237302C3238393338303335362C333230333939333030362C3436303339333236392C3332303632303331352C36383534';
wwv_flow_imp.g_varchar2_table(355) := '37313733332C3538373439363833362C3835323134323937312C313038363739323835312C313031373033363239382C3336353534333130302C313132363030303538302C323631383239373637362C313238383033333437302C333430393835353135';
wwv_flow_imp.g_varchar2_table(356) := '382C313530313530353934382C343233343530393836362C313630373136373931352C3938373136373436382C313831363430323331362C313234363138393539315D3B66756E6374696F6E2057652865297B76617220742C722C6E3D5B313737393033';
wwv_flow_imp.g_varchar2_table(357) := '333730332C343038393233353732302C333134343133343237372C323232373837333539352C313031333930343234322C343237313137353732332C323737333438303736322C313539353735303132392C313335393839333131392C32393137353635';
wwv_flow_imp.g_varchar2_table(358) := '3133372C323630303832323932342C3732353531313139392C3532383733343633352C343231353338393534372C313534313435393232352C3332373033333230395D2C6F3D652E6C656E6774682C613D6F2B31372B3132373E3E373C3C372C6C3D6E65';
wwv_flow_imp.g_varchar2_table(359) := '772055696E743841727261792861292C693D6E657720496E743332417272617928313630293B6C2E7365742865292C6C5B6F5D3D3132383B76617220733D382A6F3B6C5B612D315D3D32353526732C6C5B612D325D3D733E3E3E38263235352C6C5B612D';
wwv_flow_imp.g_varchar2_table(360) := '335D3D733E3E3E3136263235352C6C5B612D345D3D733E3E3E3234263235352C6C5B612D355D3D323535264D6174682E666C6F6F7228732F34323934393637323936293B666F722876617220633D343239343936373239362C753D303B753C613B752B3D';
wwv_flow_imp.g_varchar2_table(361) := '313238297B666F7228743D303B743C33323B742B2B29723D752B342A742C695B745D3D6C5B725D3C3C32347C6C5B722B315D3C3C31367C6C5B722B325D3C3C387C6C5B722B335D3B666F7228743D33323B743C3136303B742B3D32297B76617220663D69';
wwv_flow_imp.g_varchar2_table(362) := '5B742D33305D2C643D695B742D32395D2C703D695B742D345D2C683D695B742D335D2C6D3D28663E3E3E317C643C3C3331295E28663E3E3E387C643C3C3234295E663E3E3E372C673D28703E3E3E31397C683C3C3133295E28683E3E3E32397C703C3C33';
wwv_flow_imp.g_varchar2_table(363) := '295E703E3E3E362C763D28683E3E3E31397C703C3C3133295E28703E3E3E32397C683C3C33295E28683E3E3E367C703C3C3236292C623D282828643E3E3E317C663C3C3331295E28643E3E3E387C663C3C3234295E28643E3E3E377C663C3C323529293E';
wwv_flow_imp.g_varchar2_table(364) := '3E3E30292B28695B742D31335D3E3E3E30292B28763E3E3E30292B28695B742D33315D3E3E3E30292C773D6D2B695B742D31345D2B672B695B742D33325D2B4D6174682E666C6F6F7228622F63297C303B695B745D3D772C695B742B315D3D307C627D76';
wwv_flow_imp.g_varchar2_table(365) := '617220783D6E5B305D2C793D6E5B315D2C453D6E5B325D2C433D6E5B335D2C533D6E5B345D2C543D6E5B355D2C413D6E5B365D2C7A3D6E5B375D2C4E3D6E5B385D2C463D6E5B395D2C503D6E5B31305D2C6B3D6E5B31315D2C4D3D6E5B31325D2C4C3D6E';
wwv_flow_imp.g_varchar2_table(366) := '5B31335D2C6A3D6E5B31345D2C4F3D6E5B31355D3B666F7228743D303B743C3136303B742B3D32297B76617220443D284E3E3E3E31347C463C3C3138295E284E3E3E3E31387C463C3C3134295E28463E3E3E397C4E3C3C3233292C493D4E26505E7E4E26';
wwv_flow_imp.g_varchar2_table(367) := '4D2C523D284F3E3E3E30292B282828463E3E3E31347C4E3C3C3138295E28463E3E3E31387C4E3C3C3134295E284E3E3E3E397C463C3C323329293E3E3E30292B282846266B5E7E46264C293E3E3E30292B2848655B742B315D3E3E3E30292B28695B742B';
wwv_flow_imp.g_varchar2_table(368) := '315D3E3E3E30292C553D6A2B442B492B48655B745D2B695B745D2B4D6174682E666C6F6F7228522F63297C303B527C3D303B76617220423D282828793E3E3E32387C783C3C34295E28783E3E3E327C793C3C3330295E28783E3E3E377C793C3C32352929';
wwv_flow_imp.g_varchar2_table(369) := '3E3E3E30292B28287926435E7926545E432654293E3E3E30292C5F3D2828783E3E3E32387C793C3C34295E28793E3E3E327C783C3C3330295E28793E3E3E377C783C3C323529292B287826455E7826535E452653292B4D6174682E666C6F6F7228422F63';
wwv_flow_imp.g_varchar2_table(370) := '297C303B427C3D302C6A3D4D2C4F3D4C2C4D3D502C4C3D6B2C503D4E2C6B3D463B76617220473D287A3E3E3E30292B28523E3E3E30293B4E3D412B552B4D6174682E666C6F6F7228472F63297C302C463D307C472C413D532C7A3D542C533D452C543D43';
wwv_flow_imp.g_varchar2_table(371) := '2C453D782C433D792C473D28523E3E3E30292B28423E3E3E30292C783D552B5F2B4D6174682E666C6F6F7228472F63297C302C793D307C477D76617220483D5B782C792C452C432C532C542C412C7A2C4E2C462C502C6B2C4D2C4C2C6A2C4F5D3B666F72';
wwv_flow_imp.g_varchar2_table(372) := '28743D303B743C31363B742B3D32297B76617220573D286E5B742B315D3E3E3E30292B28485B742B315D3E3E3E30293B6E5B745D3D6E5B745D2B485B745D2B4D6174682E666C6F6F7228572F63297C302C6E5B742B315D3D307C577D7D76617220243D6E';
wwv_flow_imp.g_varchar2_table(373) := '65772055696E74384172726179283634293B666F7228743D303B743C31363B742B2B29245B342A745D3D6E5B745D3E3E3E32342C245B342A742B315D3D6E5B745D3E3E3E3136263235352C245B342A742B325D3D6E5B745D3E3E3E38263235352C245B34';
wwv_flow_imp.g_varchar2_table(374) := '2A742B335D3D323535266E5B745D3B72657475726E20247D7661722024653D5B35373834302C373433392C35323338302C33333938342C343336342C333630302C36313930322C31323630362C363235382C35373635372C35343238372C33343034312C';
wwv_flow_imp.g_varchar2_table(375) := '31303235322C34333337302C32303136335D2C56653D5B5B34343739362C31393932392C33393835382C31303035332C32303130362C34303231322C31303736315D2C5B33313538352C36333137302C36343933332C36303236372C35303933352C3430';
wwv_flow_imp.g_varchar2_table(376) := '3339392C31313139395D2C5B31373736332C33353532362C313435332C323930362C353831322C31313632342C32333234385D2C5B3838352C313737302C333534302C373038302C31343136302C32383332302C35363634305D2C5B35353336392C3431';
wwv_flow_imp.g_varchar2_table(377) := '3133392C32303830372C34313631342C32313832312C34333634322C31373632315D2C5B32383438352C35363937302C34343334312C31393031392C33383033382C31343630352C32393231305D2C5B36303139352C35303739312C34303137352C3130';
wwv_flow_imp.g_varchar2_table(378) := '3735312C32313530322C34333030342C32343533375D2C5B31383338372C33363737342C333934392C373839382C31353739362C33313539322C36333138345D2C5B34373230312C32343830332C34393630362C33373830352C31343230332C32383430';
wwv_flow_imp.g_varchar2_table(379) := '362C35363831325D2C5B31373832342C33353634382C313639372C333339342C363738382C31333537362C32373135325D2C5B34333630312C31373533392C33353037382C3535372C313131342C323232382C343435365D2C5B33303338382C36303737';
wwv_flow_imp.g_varchar2_table(380) := '362C35313935332C33343234332C373037392C31343135382C32383331365D2C5B31343132382C32383235362C35363531322C34333432352C31373235312C33343530322C373539375D2C5B31333130352C32363231302C35323432302C33353234312C';
wwv_flow_imp.g_varchar2_table(381) := '3838332C313736362C333533325D2C5B343132392C383235382C31363531362C33333033322C343635372C393331342C31383632385D5D3B66756E6374696F6E2071652865297B76617220742C722C6E3D5B5D2C6F3D66756E6374696F6E2865297B7265';
wwv_flow_imp.g_varchar2_table(382) := '7475726E28653C31363F2230223A2222292B652E746F537472696E67283136292E746F55707065724361736528297D3B666F7228743D303B743C652E6C656E6774683B742B2B297B76617220613D652E63686172436F646541742874293B6E2E70757368';
wwv_flow_imp.g_varchar2_table(383) := '2832353526617C7C613E3E3826323535297D766172206C3D24655B6E2E6C656E6774682D315D2C693D31352D6E2E6C656E6774682C733D303B666F7228743D303B743C6E2E6C656E6774683B742B2B297B76617220633D6E5B745D2C753D56655B692B2B';
wwv_flow_imp.g_varchar2_table(384) := '5D3B666F7228723D303B723C373B722B2B293126632626286C5E3D755B725D292C633E3E3D317D66756E6374696F6E20662865297B72657475726E20653E3E313426317C653C3C312633323736377D666F7228743D6E2E6C656E6774682D313B743E3D30';
wwv_flow_imp.g_varchar2_table(385) := '3B742D2D29733D662873295E6E5B745D3B72657475726E206F283235352628733D662873295E6E2E6C656E6774685E353238313129292B6F28733E3E3826323535292B6F28323535266C292B6F286C3E3E3826323535297D66756E6374696F6E20596528';
wwv_flow_imp.g_varchar2_table(386) := '652C742C72297B696628212F5E5B5C7832302D5C7837455D7B312C31357D242F2E74657374286529297468726F77206E6577204572726F7228612822776F726450772229293B766172206E2C6F3D71652865292C6C3D6E65772055696E74384172726179';
wwv_flow_imp.g_varchar2_table(387) := '28742E6C656E6774682B322A6F2E6C656E677468293B666F72286C2E7365742874292C6E3D303B6E3C6F2E6C656E6774683B6E2B2B296C5B742E6C656E6774682B322A6E5D3D6F2E63686172436F64654174286E293B76617220693D5765286C292C733D';
wwv_flow_imp.g_varchar2_table(388) := '6E65772055696E74384172726179283638293B666F72286E3D303B6E3C723B6E2B2B29732E7365742869292C735B36345D3D323535266E2C735B36355D3D6E3E3E3E38263235352C735B36365D3D6E3E3E3E3136263235352C735B36375D3D6E3E3E3E32';
wwv_flow_imp.g_varchar2_table(389) := '34263235352C693D57652873293B72657475726E20697D766172205A653D2223443544434533223B66756E6374696F6E20586528652C74297B76617220723D652E6C6162656C5769647468733B72657475726E2041727261792E69734172726179287229';
wwv_flow_imp.g_varchar2_table(390) := '26264E756D62657228725B745D293E303F4E756D62657228725B745D293A652E6C6162656C57696474687C7C33327D66756E6374696F6E204A6528652C74297B76617220723D652E68656164416C69676E7C7C742E68656164416C69676E7C7C2263656E';
wwv_flow_imp.g_varchar2_table(391) := '746572223B72657475726E226175746F223D3D3D723F652E616C69676E3A727D66756E6374696F6E204B6528652C74297B76617220723D5B5D2C6E3D5B5D2C6F3D303B72657475726E20652E666F72456163682866756E6374696F6E2865297B76617220';
wwv_flow_imp.g_varchar2_table(392) := '613D65262622726F77223D3D3D652E7370616E3F742D6F3A4D6174682E6D617828312C4D6174682E6D696E28742C4D6174682E666C6F6F72284E756D62657228652626652E7370616E29297C7C3129293B6F2B613E74262628722E70757368286E292C6E';
wwv_flow_imp.g_varchar2_table(393) := '3D5B5D2C6F3D30292C6E2E70757368287B663A652C636F6C3A6F2C7370616E3A612C656D7074793A212821657C7C21652E656D707479297D292C286F2B3D61293D3D3D74262628722E70757368286E292C6E3D5B5D2C6F3D30297D292C6E2E6C656E6774';
wwv_flow_imp.g_varchar2_table(394) := '682626722E70757368286E292C727D66756E6374696F6E2051652865297B72657475726E28657C7C5B5D292E736F6D652866756E6374696F6E2865297B72657475726E2065262628652E656D7074797C7C652E7370616E262631213D3D652E7370616E29';
wwv_flow_imp.g_varchar2_table(395) := '7D297D66756E6374696F6E2065742865297B72657475726E20652E7265647563652866756E6374696F6E28652C74297B72657475726E20652B742E7370616E7D2C30297D66756E6374696F6E20747428652C742C72297B72657475726E2065262628652E';
wwv_flow_imp.g_varchar2_table(396) := '616C69676E7C7C652E626F6C647C7C652E636F6C6F727C7C652E66696C6C293F7B616C69676E3A2F5E286C6566747C63656E7465727C726967687429242F2E7465737428652E616C69676E7C7C2222293F652E616C69676E3A6E756C6C2C626F6C643A21';
wwv_flow_imp.g_varchar2_table(397) := '21652E626F6C642C636F6C6F723A652E636F6C6F723F5628652E636F6C6F722C742C72293A6E756C6C2C66696C6C3A652E66696C6C7C7C6E756C6C7D3A6E756C6C7D7661722072743D7B6C6566743A312C746F703A312C6E6F6E653A317D3B66756E6374';
wwv_flow_imp.g_varchar2_table(398) := '696F6E206E7428652C74297B66756E6374696F6E20722872297B72657475726E20652626766F69642030213D3D655B725D26266E756C6C213D3D655B725D26262222213D3D655B725D3F655B725D3A745B725D7D766172206E3D537472696E6728722822';
wwv_flow_imp.g_varchar2_table(399) := '6C6162656C506F736974696F6E22297C7C226C65667422292E746F4C6F7765724361736528292C6F3D7228226C6162656C416C69676E22292C613D7228226C6162656C426F6C6422292C6C3D7B706F733A72745B6E5D3F6E3A226C656674222C73697A65';
wwv_flow_imp.g_varchar2_table(400) := '3A4E756D626572287228226C6162656C53697A652229293E303F4E756D626572287228226C6162656C53697A652229293A302C636F6C6F723A7228226C6162656C436F6C6F7222297C7C6E756C6C2C626F6C643A6E756C6C3D3D617C7C2131213D3D6126';
wwv_flow_imp.g_varchar2_table(401) := '262266616C736522213D3D612C75707065723A227570706572223D3D3D537472696E67287228226C6162656C4361736522297C7C2222292E746F4C6F7765724361736528292C616C69676E3A2F5E286C6566747C63656E7465727C726967687429242F2E';
wwv_flow_imp.g_varchar2_table(402) := '74657374286F7C7C2222293F6F3A6E756C6C2C66696C6C3A7228226C6162656C46696C6C22297C7C6E756C6C7D3B72657475726E206C2E7374796C65643D212821657C7C2128652E6C6162656C53697A657C7C652E6C6162656C436F6C6F727C7C766F69';
wwv_flow_imp.g_varchar2_table(403) := '642030213D3D652E6C6162656C426F6C6426266E756C6C213D3D652E6C6162656C426F6C647C7C652E6C6162656C436173657C7C652E6C6162656C416C69676E7C7C652E6C6162656C46696C6C29297C7C212128742E6C6162656C53697A657C7C766F69';
wwv_flow_imp.g_varchar2_table(404) := '642030213D3D742E6C6162656C426F6C6426266E756C6C213D3D742E6C6162656C426F6C647C7C742E6C6162656C436173657C7C742E6C6162656C416C69676E292C6C7D66756E6374696F6E206F7428652C742C722C6E297B766172206F3D7B626F6C64';
wwv_flow_imp.g_varchar2_table(405) := '3A742E626F6C647D3B28742E73697A657C7C72292626286F2E73697A653D742E73697A657C7C39292C742E636F6C6F722626286F2E636F6C6F723D7B617267623A6D28742E636F6C6F72297D292C652E666F6E743D6F3B76617220613D742E616C69676E';
wwv_flow_imp.g_varchar2_table(406) := '7C7C28723F6E3A6E756C6C293B696628617C7C72297B766172206C3D7B7D3B4F626A6563742E6B65797328652E616C69676E6D656E747C7C7B7D292E666F72456163682866756E6374696F6E2874297B6C5B745D3D652E616C69676E6D656E745B745D7D';
wwv_flow_imp.g_varchar2_table(407) := '292C612626286C2E686F72697A6F6E74616C3D61292C722626286C2E766572746963616C3D22626F74746F6D22292C652E616C69676E6D656E743D6C7D742E66696C6C262628652E66696C6C3D7B747970653A227061747465726E222C7061747465726E';
wwv_flow_imp.g_varchar2_table(408) := '3A22736F6C6964222C6667436F6C6F723A7B617267623A6D28742E66696C6C297D7D297D66756E6374696F6E20617428652C74297B72657475726E20742E75707065723F537472696E672865292E746F55707065724361736528293A657D66756E637469';
wwv_flow_imp.g_varchar2_table(409) := '6F6E206C742865297B72657475726E28652E6669656C64737C7C5B5D292E736F6D652866756E6374696F6E2874297B72657475726E2074262621742E656D7074792626226C65667422213D3D6E7428742C65292E706F737D297D66756E6374696F6E2069';
wwv_flow_imp.g_varchar2_table(410) := '7428652C74297B72657475726E20652E73697A657C7C4D6174682E6D617828352C4D6174682E726F756E6428312E372A74292F32297D66756E6374696F6E20737428652C74297B72657475726E2E333532382A697428652C74292A312E322B2E347D6675';
wwv_flow_imp.g_varchar2_table(411) := '6E6374696F6E2063742865297B76617220743D7B666F6E745374796C653A652E626F6C643F22626F6C64223A226E6F726D616C227D3B72657475726E20652E73697A65262628742E666F6E7453697A653D652E73697A65292C652E636F6C6F7226262874';
wwv_flow_imp.g_varchar2_table(412) := '2E74657874436F6C6F723D6828652E636F6C6F7229292C652E66696C6C262628742E66696C6C436F6C6F723D6828652E66696C6C29292C652E616C69676E262628742E68616C69676E3D652E616C69676E292C747D66756E6374696F6E20757428652C74';
wwv_flow_imp.g_varchar2_table(413) := '2C722C6E2C6F297B76617220613D722E6C622C6C3D697428612C6E292C693D2E333532382A6C3B696628612E66696C6C297B76617220733D6828612E66696C6C293B652E73657446696C6C436F6C6F7228735B305D2C735B315D2C735B325D292C652E72';
wwv_flow_imp.g_varchar2_table(414) := '65637428742E782B2E312C742E792B2E312C742E77696474682D2E322C6F2B312E322A692B2E312C224622297D76617220633D6828612E636F6C6F727C7C222330303030303022292C753D4D6174682E6D617828352C742E77696474682D322A6F293B65';
wwv_flow_imp.g_varchar2_table(415) := '2E736574466F6E74282268656C766574696361222C612E626F6C643F22626F6C64223A226E6F726D616C22292C652E736574466F6E7453697A65286C292C652E73657454657874436F6C6F7228635B305D2C635B315D2C635B325D293B76617220663D22';
wwv_flow_imp.g_varchar2_table(416) := '7269676874223D3D3D722E616C69676E3F742E782B742E77696474682D6F3A2263656E746572223D3D3D722E616C69676E3F742E782B742E77696474682F323A742E782B6F3B652E7465787428652E73706C697454657874546F53697A6528537472696E';
wwv_flow_imp.g_varchar2_table(417) := '6728722E74657874292C75295B305D7C7C22222C662C742E792B6F2B2E39352A692C7B616C69676E3A227269676874223D3D3D722E616C69676E7C7C2263656E746572223D3D3D722E616C69676E3F722E616C69676E3A226C656674227D292C652E7365';
wwv_flow_imp.g_varchar2_table(418) := '74466F6E74282268656C766574696361222C226E6F726D616C22292C652E73657454657874436F6C6F7228302C302C30297D66756E6374696F6E20667428652C74297B72657475726E7B73697A653A652E73697A657C7C31342C73756253697A653A652E';
wwv_flow_imp.g_varchar2_table(419) := '7375627469746C6553697A657C7C392C726967687453697A653A652E726967687453697A657C7C392C666F6E743A595B4B28652E666F6E74295D2C66696C6C3A652E66696C6C7C7C742E7072696D6172792C636F6C6F723A652E636F6C6F727C7C742E68';
wwv_flow_imp.g_varchar2_table(420) := '656164546578747D7D66756E6374696F6E20647428652C742C72297B766172206E3D2428652C74295B305D7C7C7B7D2C6F3D28652E6669656C64737C7C652E6974656D737C7C5B5D292E66696C7465722866756E6374696F6E2865297B72657475726E20';
wwv_flow_imp.g_varchar2_table(421) := '65262621652E656D70747926262821652E7768656E7C7C5728652E7768656E2C742C6E29297D292E6D61702866756E6374696F6E2865297B72657475726E7B6C6162656C3A4728652E6C6162656C2C742C6E292C76616C75653A6B6528652C742C6E292C';
wwv_flow_imp.g_varchar2_table(422) := '636F6C6F723A652E636F6C6F723F5628652E636F6C6F722C742C6E293A6E756C6C7D7D293B72657475726E7B6974656D733A6F2C6E3A4D6174682E6D617828312C4D6174682E6D696E28362C4E756D62657228652E636F6C756D6E73297C7C4D6174682E';
wwv_flow_imp.g_varchar2_table(423) := '6D696E286F2E6C656E6774682C36297C7C3129292C66696C6C3A652E66696C6C7C7C2223463146344632222C616363656E743A766F696420303D3D3D652E616363656E743F722E7072696D6172793A652E616363656E742C6C6162656C436F6C6F723A65';
wwv_flow_imp.g_varchar2_table(424) := '2E6C6162656C436F6C6F727C7C2223373837383738222C76616C7565436F6C6F723A652E76616C7565436F6C6F727C7C722E7072696D6172792C6C6162656C53697A653A652E6C6162656C53697A657C7C372C73697A653A652E73697A657C7C31312C63';
wwv_flow_imp.g_varchar2_table(425) := '6172644761703A766F69642030213D3D652E636172644761703F4E756D62657228652E63617264476170293A337D7D66756E6374696F6E2070742865297B76617220743D7B7D3B72657475726E5B226C656674222C2263656E746572222C227269676874';
wwv_flow_imp.g_varchar2_table(426) := '225D2E666F72456163682866756E6374696F6E2872297B766172206E3D655B725D3B6966286E756C6C213D6E26262222213D3D6E297B766172206F3D226F626A65637422213D747970656F66206E7C7C41727261792E69734172726179286E293F7B7465';
wwv_flow_imp.g_varchar2_table(427) := '78743A6E7D3A6E2C613D41727261792E69734172726179286F2E74657874293F6F2E746578742E6A6F696E28225C6E22293A6F2E746578743B6E756C6C213D6126262222213D3D61262628745B725D3D7B746578743A537472696E672861292C73697A65';
wwv_flow_imp.g_varchar2_table(428) := '3A4E756D626572286F2E73697A657C7C652E73697A65297C7C382C626F6C643A766F69642030213D3D6F2E626F6C643F21216F2E626F6C643A2121652E626F6C642C636F6C6F723A6F2E636F6C6F727C7C652E636F6C6F727C7C2223303030303030227D';
wwv_flow_imp.g_varchar2_table(429) := '297D7D292C747D66756E6374696F6E2068742865297B76617220743D537472696E6728652E696D6167652626652E696D6167652E616C69676E7C7C2222292E746F4C6F7765724361736528293B72657475726E227269676874223D3D3D747C7C2263656E';
wwv_flow_imp.g_varchar2_table(430) := '746572223D3D3D743F743A226C656674227D66756E6374696F6E206D7428652C74297B69662821652E696D6167652972657475726E206E756C6C3B76617220723D6C6528652E696D616765292C6E3D447428722C74293B696628216E2972657475726E20';
wwv_flow_imp.g_varchar2_table(431) := '6E756C6C3B722E77696474687C7C722E6865696768747C7C28722E6865696768743D4D6174682E6D617828342C284E756D62657228652E686569676874297C7C3132292D3229293B766172206F3D497428722C6E293B72657475726E7B696D3A6E2C773A';
wwv_flow_imp.g_varchar2_table(432) := '6F2E772C683A6F2E687D7D7661722067743D7B73756D3A312C6176673A312C6D696E3A312C6D61783A312C636F756E743A317D3B66756E6374696F6E20767428652C74297B76617220723D4E756D6265722865292C6E3D4E756D6265722874293B726574';
wwv_flow_imp.g_varchar2_table(433) := '75726E22223D3D3D657C7C22223D3D3D747C7C69734E614E2872297C7C69734E614E286E293F653C743F2D313A653E743F313A303A722D6E7D66756E6374696F6E20627428652C74297B72657475726E28657C7C5B5D292E6D61702866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(434) := '2865297B72657475726E20652626227069766F74223D3D3D652E747970653F66756E6374696F6E28652C74297B76617220723D537472696E6728652E736F757263657C7C2222292E746F55707065724361736528292C6E3D2428652C74292C6F3D742E54';
wwv_flow_imp.g_varchar2_table(435) := '5B725D7C7C7B7D2C6C3D2841727261792E6973417272617928652E726F7773293F652E726F77733A5B652E726F77735D292E66696C74657228426F6F6C65616E292E6D61702866756E6374696F6E2865297B72657475726E20537472696E672865292E74';
wwv_flow_imp.g_varchar2_table(436) := '6F55707065724361736528297D292C693D537472696E6728652E636F6C737C7C2222292E746F55707065724361736528292C733D537472696E6728652E76616C75657C7C2222292E746F55707065724361736528292C633D537472696E6728652E666E7C';
wwv_flow_imp.g_varchar2_table(437) := '7C2273756D22292E746F4C6F7765724361736528293B67745B635D7C7C28633D2273756D22293B76617220753D5B5D2C663D7B7D2C643D5B5D2C703D7B7D2C683D66756E6374696F6E2865297B72657475726E22636F756E7422213D3D637C7C733F7865';
wwv_flow_imp.g_varchar2_table(438) := '28652C732C63293A652E6C656E6774687D3B6966286E2E666F72456163682866756E6374696F6E2865297B76617220743D537472696E67286E756C6C3D3D3D655B695D7C7C766F696420303D3D3D655B695D3F22223A655B695D293B4F626A6563742E70';
wwv_flow_imp.g_varchar2_table(439) := '726F746F747970652E6861734F776E50726F70657274792E63616C6C28662C74297C7C28665B745D3D652C752E70757368287429293B76617220723D6C2E6D61702866756E6374696F6E2874297B72657475726E20537472696E67286E756C6C3D3D3D65';
wwv_flow_imp.g_varchar2_table(440) := '5B745D7C7C766F696420303D3D3D655B745D3F22223A655B745D297D292E6A6F696E28220122292C6E3D705B725D3B6E7C7C286E3D705B725D3D7B723A652C62793A7B7D2C616C6C3A5B5D7D2C642E70757368286E29292C286E2E62795B745D3D6E2E62';
wwv_flow_imp.g_varchar2_table(441) := '795B745D7C7C5B5D292E707573682865292C6E2E616C6C2E707573682865297D292C41727261792E6973417272617928652E636F6C4F7264657229297B766172206D3D652E636F6C4F726465722E6D617028537472696E67292E66696C7465722866756E';
wwv_flow_imp.g_varchar2_table(442) := '6374696F6E2865297B72657475726E204F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28662C65297D293B753D6D2E636F6E63617428752E66696C7465722866756E6374696F6E2865297B72657475726E206D';
wwv_flow_imp.g_varchar2_table(443) := '2E696E6465784F662865293C307D29297D656C736520652E736F7274436F6C732626752E736F7274287674293B4E756D62657228652E6D6178436F6C73293E30262628753D752E736C69636528302C4E756D62657228652E6D6178436F6C732929293B76';
wwv_flow_imp.g_varchar2_table(444) := '617220673D6C652865292C763D7B7D2C623D5B5D2C773D2131213D3D652E726F77546F74616C732626752E6C656E6774683E313B5B22726F7773222C22636F6C73222C2276616C7565222C22666E222C22636F6C4F72646572222C22736F7274436F6C73';
wwv_flow_imp.g_varchar2_table(445) := '222C22636F6C4C6162656C222C22726F774C6162656C73222C22726F77546F74616C73222C22636F6C546F74616C73222C22746F74616C4C6162656C222C22656D707479222C226D6178436F6C73222C2266696C746572225D2E666F7245616368286675';
wwv_flow_imp.g_varchar2_table(446) := '6E6374696F6E2865297B64656C65746520675B655D7D292C672E747970653D227461626C61222C6C2E666F72456163682866756E6374696F6E28742C72297B765B745D3D6F5B745D7C7C225641524348415232223B766172206E3D28652E726F774C6162';
wwv_flow_imp.g_varchar2_table(447) := '656C737C7C5B5D295B725D3B622E7075736828766F69642030213D3D6E3F7B636F6C3A742C6C6162656C3A6E7D3A7B636F6C3A747D297D293B76617220783D652E666D747C7C2822636F756E74223D3D3D633F22696E74223A766F69642030293B696628';
wwv_flow_imp.g_varchar2_table(448) := '752E666F72456163682866756E6374696F6E28722C6E297B766172206F3D224E52505F222B286E2B31293B765B6F5D3D224E554D424552222C622E70757368287B636F6C3A6F2C6C6162656C3A4728652E636F6C4C6162656C7C7C227B222B692B227D22';
wwv_flow_imp.g_varchar2_table(449) := '2C742C665B725D292C666D743A782C616C69676E3A227269676874227D297D292C77262628762E4E52505F544F54414C3D224E554D424552222C622E70757368287B636F6C3A224E52505F544F54414C222C6C6162656C3A652E746F74616C4C6162656C';
wwv_flow_imp.g_varchar2_table(450) := '7C7C612822746F74616C22292C666D743A782C626F6C643A21302C616C69676E3A227269676874227D29292C672E636F6C756D6E733D622C672E5F74797065733D762C672E5F726F77733D642E6D61702866756E6374696F6E2874297B76617220723D7B';
wwv_flow_imp.g_varchar2_table(451) := '7D3B72657475726E206C2E666F72456163682866756E6374696F6E2865297B725B655D3D742E725B655D7D292C752E666F72456163682866756E6374696F6E286E2C6F297B725B224E52505F222B286F2B31295D3D742E62795B6E5D3F6828742E62795B';
wwv_flow_imp.g_varchar2_table(452) := '6E5D293A766F69642030213D3D652E656D7074793F652E656D7074793A6E756C6C7D292C77262628722E4E52505F544F54414C3D6828742E616C6C29292C727D292C2131213D3D652E636F6C546F74616C73262621672E746F74616C73297B7661722079';
wwv_flow_imp.g_varchar2_table(453) := '3D22636F756E74223D3D3D633F2273756D223A633B672E746F74616C733D622E736C696365286C2E6C656E677468292E6D61702866756E6374696F6E2865297B72657475726E7B636F6C3A652E636F6C2C666E3A797D7D297D72657475726E20766F6964';
wwv_flow_imp.g_varchar2_table(454) := '20303D3D3D672E746F74616C734C6162656C2626652E746F74616C4C6162656C262628672E746F74616C734C6162656C3D652E746F74616C4C6162656C292C677D28652C74293A657D297D66756E6374696F6E20777428652C742C72297B766172206E3D';
wwv_flow_imp.g_varchar2_table(455) := '66756E6374696F6E2865297B72657475726E2821652E666F726D6174737C7C652E666F726D6174732E696E6465784F662874293E3D302926262821727C7C547428652C7229297D2C6F3D28652E73656374696F6E737C7C5B5D292E66696C746572286E29';
wwv_flow_imp.g_varchar2_table(456) := '3B72657475726E20723F6274287565286F292E66696C746572286E292C72293A6F7D7661722078743D7B66696368613A312C666F726D756C6172696F3A312C7461726A657461733A312C746578746F3A312C696D6167656E3A312C636F6469676F3A312C';
wwv_flow_imp.g_varchar2_table(457) := '616C657274613A312C6C696E65613A312C7461626C613A312C6772616669636F3A312C6573706163696F3A312C7069766F743A312C636F6C756D6E61733A312C677275706F3A317D2C79743D7B6C696E65613A312C6573706163696F3A312C636F6C756D';
wwv_flow_imp.g_varchar2_table(458) := '6E61733A312C677275706F3A317D3B66756E6374696F6E20457428652C742C72297B766172206E3D66756E6374696F6E2865297B72657475726E2065262678745B652E747970655D26262821652E666F726D6174737C7C652E666F726D6174732E696E64';
wwv_flow_imp.g_varchar2_table(459) := '65784F662874293E3D30292626547428652C72297D3B72657475726E206274287565282841727261792E6973417272617928652E73656374696F6E73293F652E73656374696F6E733A5B5D292E66696C746572286E292E6D61702866756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(460) := '74297B696628742E736F757263657C7C21652E736F757263657C7C79745B742E747970655D2972657475726E20743B76617220723D6C652874293B72657475726E20722E736F757263653D652E736F757263652C727D29292E66696C746572286E292C72';
wwv_flow_imp.g_varchar2_table(461) := '297D66756E6374696F6E20437428652C74297B69662821652E656163687C7C21652E736F757263652972657475726E5B7B6374783A742C7375663A22227D5D3B76617220723D537472696E6728652E736F75726365292E746F5570706572436173652829';
wwv_flow_imp.g_varchar2_table(462) := '2C6E3D2428652C74292C6F3D652E6C696E6B7C7C7B7D3B72657475726E204E756D62657228652E6D6178293E302626286E3D6E2E736C69636528302C4E756D62657228652E6D61782929292C6E2E6D61702866756E6374696F6E28652C6E297B76617220';
wwv_flow_imp.g_varchar2_table(463) := '612C6C3D6C652874292C693D6C6528742E646F637C7C7B7D293B666F72286120696E206C2E533D6C6528742E53292C6C2E535B725D3D5B655D2C4F626A6563742E6B657973286F292E666F72456163682866756E6374696F6E2872297B766172206E3D6F';
wwv_flow_imp.g_varchar2_table(464) := '5B725D7C7C7B7D2C613D537472696E672872292E746F55707065724361736528293B6C2E535B615D3D28742E535B615D7C7C5B5D292E66696C7465722866756E6374696F6E2874297B72657475726E204F626A6563742E6B657973286E292E6576657279';
wwv_flow_imp.g_varchar2_table(465) := '2866756E6374696F6E2872297B72657475726E20537472696E6728745B722E746F55707065724361736528295D293D3D3D537472696E6728655B537472696E67286E5B725D292E746F55707065724361736528295D297D297D297D292C65294F626A6563';
wwv_flow_imp.g_varchar2_table(466) := '742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28652C6129262628695B615D3D655B615D293B72657475726E206C2E646F633D692C7B6374783A6C2C7375663A225F222B286E2B31297D7D297D66756E6374696F6E205374';
wwv_flow_imp.g_varchar2_table(467) := '28652C742C722C6E297B766172206F3D2841727261792E6973417272617928652E636F6C73293F652E636F6C733A5B5D292E736C69636528302C33292C613D6F2E6C656E6774683B69662821612972657475726E5B5D3B766172206C3D6F2E6D61702866';
wwv_flow_imp.g_varchar2_table(468) := '756E6374696F6E28742C72297B766172206E3D4E756D6265722828652E7769647468737C7C5B5D295B725D293B72657475726E206E3E303F6E3A3130302F617D292C693D6C2E7265647563652866756E6374696F6E28652C74297B72657475726E20652B';
wwv_flow_imp.g_varchar2_table(469) := '747D2C30292C733D766F69642030213D3D652E636F6C4761703F4E756D62657228652E636F6C476170293A342C633D6E2D732A28612D31292C753D303B72657475726E206F2E6D61702866756E6374696F6E28652C6E297B766172206F3D632A6C5B6E5D';
wwv_flow_imp.g_varchar2_table(470) := '2F692C613D7565282841727261792E697341727261792865293F653A5B5D292E66696C7465722866756E6374696F6E2865297B72657475726E206526262821652E666F726D6174737C7C652E666F726D6174732E696E6465784F662874293E3D30297D29';
wwv_flow_imp.g_varchar2_table(471) := '292E66696C7465722866756E6374696F6E2865297B72657475726E2065262678745B652E747970655D26262821652E666F726D6174737C7C652E666F726D6174732E696E6465784F662874293E3D30292626547428652C72297D292E6D61702866756E63';
wwv_flow_imp.g_varchar2_table(472) := '74696F6E2865297B72657475726E2066756E6374696F6E28652C74297B76617220722C6E3D7B7D3B666F72287220696E2065294F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28652C72292626286E5B725D3D';
wwv_flow_imp.g_varchar2_table(473) := '655B725D293B6966285B2278222C2279222C227831222C227931222C227832222C227932225D2E666F72456163682866756E6374696F6E2865297B64656C657465206E5B655D7D292C22696D6167656E223D3D3D6E2E747970652626286E2E5F6D617857';
wwv_flow_imp.g_varchar2_table(474) := '3D74292C226772616669636F223D3D3D6E2E74797065297B766172206F3D6E2E77696474687C7C3132302C613D6E2E6865696768747C7C37303B6F3E742626286E2E77696474683D742C6E2E6865696768743D612A742F6F297D72657475726E22636F64';
wwv_flow_imp.g_varchar2_table(475) := '69676F223D3D3D6E2E74797065262628227172223D3D3D537472696E67286E2E6B696E647C7C22717222292E746F4C6F7765724361736528292626286E2E73697A657C7C3330293E742626286E2E73697A653D74292C6E2E776964746826266E2E776964';
wwv_flow_imp.g_varchar2_table(476) := '74683E742626286E2E77696474683D7429292C28226C696E6561223D3D3D6E2E747970657C7C22746578746F223D3D3D6E2E747970652926266E2E776964746826266E2E77696474683E742626286E2E77696474683D74292C6E7D28652C6F297D293B61';
wwv_flow_imp.g_varchar2_table(477) := '3D627428612C72293B76617220663D7B783A752C773A6F2C736563733A617D3B72657475726E20752B3D6F2B732C667D297D66756E6374696F6E20547428652C74297B72657475726E22616C65727461223D3D3D652E747970657C7C21652E7768656E7C';
wwv_flow_imp.g_varchar2_table(478) := '7C5728652E7768656E2C742C6E756C6C297D66756E6374696F6E2041742865297B76617220742C723D7B7D3B666F72287420696E206429725B745D3D645B745D3B766172206E3D652E706167652626652E706167652E7468656D657C7C7B7D3B666F7228';
wwv_flow_imp.g_varchar2_table(479) := '7420696E206E29725B745D3D6E5B745D3B72657475726E20727D766172207A743D7B7D2C4E743D7B7D2C46743D7B7D3B7661722050743D7B7072696E743A312C6D6F646966793A312C636F70793A312C22616E6E6F742D666F726D73223A317D3B66756E';
wwv_flow_imp.g_varchar2_table(480) := '6374696F6E206B742865297B76617220743D77696E646F772E617065782626617065782E656E767C7C7B7D3B72657475726E20537472696E6728657C7C2222292E7265706C6163652822234150505F46494C455323222C742E4150505F46494C45537C7C';
wwv_flow_imp.g_varchar2_table(481) := '2222292E7265706C6163652822234150505F494D4147455323222C742E4150505F46494C45537C7C2222292E7265706C616365282223574F524B53504143455F46494C455323222C742E574F524B53504143455F46494C45537C7C2222292E7265706C61';
wwv_flow_imp.g_varchar2_table(482) := '6365282223494D4147455F50524546495823222C742E415045585F46494C45537C7C2222297D66756E6374696F6E204D742865297B76617220743D6E65772055696E743841727261792865293B6966283133373D3D3D745B305D262638303D3D3D745B31';
wwv_flow_imp.g_varchar2_table(483) := '5D2972657475726E7B773A28745B31365D3C3C32347C745B31375D3C3C31367C745B31385D3C3C387C745B31395D293E3E3E302C683A28745B32305D3C3C32347C745B32315D3C3C31367C745B32325D3C3C387C745B32335D293E3E3E302C6578743A22';
wwv_flow_imp.g_varchar2_table(484) := '706E67227D3B6966283235353D3D3D745B305D26263231363D3D3D745B315D29666F722876617220723D323B723C742E6C656E6774683B296966283235353D3D3D745B725D297B766172206E3D745B722B315D2C6F3D745B722B325D3C3C387C745B722B';
wwv_flow_imp.g_varchar2_table(485) := '335D3B6966286E3E3D31393226266E3C3D3230372626313936213D3D6E2626323030213D3D6E2626323034213D3D6E2972657475726E7B683A745B722B355D3C3C387C745B722B365D2C773A745B722B375D3C3C387C745B722B385D2C6578743A226A70';
wwv_flow_imp.g_varchar2_table(486) := '67227D3B722B3D322B6F7D656C736520722B2B3B7468726F77206E6577204572726F7228612822696D67466D742229297D66756E6374696F6E204C742865297B666F722876617220743D6E65772055696E743841727261792865292C723D22222C6E3D30';
wwv_flow_imp.g_varchar2_table(487) := '3B6E3C742E6C656E6774683B6E2B3D333237363829722B3D537472696E672E66726F6D43686172436F64652E6170706C79286E756C6C2C742E7375626172726179286E2C6E2B333237363829293B72657475726E2062746F612872297D66756E6374696F';
wwv_flow_imp.g_varchar2_table(488) := '6E206A742865297B72657475726E2050726F6D6973652E616C6C2866756E6374696F6E2865297B76617220743D5B5D3B66756E6374696F6E20722865297B28657C7C5B5D292E666F72456163682866756E6374696F6E2865297B65262622696D6167656E';
wwv_flow_imp.g_varchar2_table(489) := '223D3D3D652E747970652626652E75726C262621652E6669656C642626742E7075736828652E75726C292C65262622636F6C756D6E6173223D3D3D652E74797065262628652E636F6C737C7C5B5D292E666F72456163682872292C65262663655B652E74';
wwv_flow_imp.g_varchar2_table(490) := '7970655D2626722828652E6669656C64737C7C5B5D292E6D61702866756E6374696F6E2865297B72657475726E20652626652E626C6F636B7D29292C65262622677275706F223D3D3D652E7479706526267228652E73656374696F6E73292C6526262274';
wwv_flow_imp.g_varchar2_table(491) := '61626C61223D3D3D652E74797065262628652E636F6C756D6E737C7C5B5D292E666F72456163682866756E6374696F6E2865297B652626652E63656C6C262622696D6167656E223D3D3D652E63656C6C2E747970652626652E63656C6C2E75726C262621';
wwv_flow_imp.g_varchar2_table(492) := '652E63656C6C2E6669656C642626537472696E6728652E63656C6C2E75726C292E696E6465784F6628227B22293C302626742E7075736828652E63656C6C2E75726C297D297D297D7228652E73656374696F6E73292C652E62617463682626652E626174';
wwv_flow_imp.g_varchar2_table(493) := '63682E73756D6D6172792626287228652E62617463682E73756D6D6172792E73656374696F6E73292C652E62617463682E73756D6D6172792E6C61796F757426267228652E62617463682E73756D6D6172792E6C61796F75742E73656374696F6E732929';
wwv_flow_imp.g_varchar2_table(494) := '3B766172206E3D652E706167654865616465722626652E706167654865616465722E696D6167653B72657475726E206E26266E2E75726C2626216E2E6669656C642626742E70757368286E2E75726C292C747D2865292E6D61702866756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(495) := '65297B76617220743D6B742865293B72657475726E207A745B745D3F6E756C6C3A666574636828742C7B63726564656E7469616C733A2273616D652D6F726967696E227D292E7468656E2866756E6374696F6E2865297B69662821652E6F6B297468726F';
wwv_flow_imp.g_varchar2_table(496) := '77206E6577204572726F7228612822696D674C6F6164222C742C652E73746174757329293B72657475726E20652E617272617942756666657228297D292E7468656E2866756E6374696F6E2865297B76617220723D4D742865293B7A745B745D3D7B6275';
wwv_flow_imp.g_varchar2_table(497) := '663A652C773A722E772C683A722E682C6578743A722E6578742C646174613A22646174613A696D6167652F222B28226A7067223D3D3D722E6578743F226A706567223A22706E6722292B223B6261736536342C222B4C742865297D7D297D29297D66756E';
wwv_flow_imp.g_varchar2_table(498) := '6374696F6E204F742865297B76617220743D537472696E672865292E7265706C616365282F5E646174613A5B5E2C5D2A2C2F2C2222292E7265706C616365282F5C732B2F672C2222293B69662821742972657475726E206E756C6C3B76617220723D2262';
wwv_flow_imp.g_varchar2_table(499) := '36343A222B742E6C656E6774682B223A222B742E73756273747228302C3634292B742E737562737472282D3634293B6966287A745B725D2972657475726E207A745B725D3B666F7228766172206E3D61746F622874292C6F3D6E65772055696E74384172';
wwv_flow_imp.g_varchar2_table(500) := '726179286E2E6C656E677468292C613D303B613C6E2E6C656E6774683B612B2B296F5B615D3D6E2E63686172436F646541742861293B766172206C3D4D74286F2E627566666572293B72657475726E207A745B725D3D7B6275663A6F2E6275666665722C';
wwv_flow_imp.g_varchar2_table(501) := '773A6C2E772C683A6C2E682C6578743A6C2E6578742C646174613A22646174613A696D6167652F222B28226A7067223D3D3D6C2E6578743F226A706567223A22706E6722292B223B6261736536342C222B747D2C7A745B725D7D66756E6374696F6E2044';
wwv_flow_imp.g_varchar2_table(502) := '7428652C74297B696628652E6669656C64297B76617220723D2828652E736F757263653F2428652C74295B305D3A742E646F63297C7C7B7D295B537472696E6728652E6669656C64292E746F55707065724361736528295D3B7472797B72657475726E20';
wwv_flow_imp.g_varchar2_table(503) := '723F4F742872293A6E756C6C7D63617463682874297B72657475726E2077696E646F772E636F6E736F6C652626636F6E736F6C652E7761726E28612822696D67426164222C652E6669656C64292C74292C6E756C6C7D7D72657475726E207A745B6B7428';
wwv_flow_imp.g_varchar2_table(504) := '652E75726C295D7C7C6E756C6C7D66756E6374696F6E20497428652C74297B76617220723D652E77696474687C7C34302C6E3D652E6865696768747C7C722A742E682F742E773B72657475726E21652E77696474682626652E686569676874262628723D';
wwv_flow_imp.g_varchar2_table(505) := '6E2A742E772F742E68292C652E5F6D6178572626723E652E5F6D6178572626286E3D6E2A652E5F6D6178572F722C723D652E5F6D617857292C7B773A722C683A6E7D7D66756E6374696F6E2052742865297B666F722876617220743D61746F622865292C';
wwv_flow_imp.g_varchar2_table(506) := '723D6E65772055696E7438417272617928742E6C656E677468292C6E3D303B6E3C742E6C656E6774683B6E2B2B29725B6E5D3D742E63686172436F64654174286E293B72657475726E20722E6275666665727D66756E6374696F6E20557428652C742C72';
wwv_flow_imp.g_varchar2_table(507) := '297B72657475726E7B6275663A527428652E7265706C616365282F5E646174613A5B5E2C5D2A2C2F2C222229292C646174613A652C773A742C683A722C6578743A22706E67227D7D66756E6374696F6E20427428652C74297B69662822756E646566696E';
wwv_flow_imp.g_varchar2_table(508) := '6564223D3D747970656F6620646F63756D656E747C7C21646F63756D656E742E637265617465456C656D656E74297468726F77206E6577204572726F722861282263616E7661732229293B76617220723D646F63756D656E742E637265617465456C656D';
wwv_flow_imp.g_varchar2_table(509) := '656E74282263616E76617322293B72657475726E20722E77696474683D652C722E6865696768743D742C727D766172205F743D6E756C6C3B66756E6374696F6E2047742865297B72657475726E5B653E3E3E3234263235352C653E3E3E3136263235352C';
wwv_flow_imp.g_varchar2_table(510) := '653E3E3E38263235352C32353526655D7D66756E6374696F6E20487428652C74297B76617220723D5B652E63686172436F646541742830292C652E63686172436F646541742831292C652E63686172436F646541742832292C652E63686172436F646541';
wwv_flow_imp.g_varchar2_table(511) := '742833295D2C6E3D6E65772055696E7438417272617928342B742E6C656E677468293B6E2E73657428722C30292C6E2E73657428742C34293B766172206F3D6E65772055696E743841727261792831322B742E6C656E677468293B72657475726E206F2E';
wwv_flow_imp.g_varchar2_table(512) := '73657428477428742E6C656E677468292C30292C6F2E736574286E2C34292C6F2E7365742847742866756E6374696F6E2865297B696628215F74297B5F743D5B5D3B666F722876617220743D303B743C3235363B742B2B297B666F722876617220723D74';
wwv_flow_imp.g_varchar2_table(513) := '2C6E3D303B6E3C383B6E2B2B29723D3126723F333938383239323338345E723E3E3E313A723E3E3E313B5F745B745D3D723E3E3E307D7D666F7228766172206F3D343239343936373239352C613D303B613C652E6C656E6774683B612B2B296F3D5F745B';
wwv_flow_imp.g_varchar2_table(514) := '32353526286F5E655B615D295D5E6F3E3E3E383B72657475726E28343239343936373239355E6F293E3E3E307D286E29292C382B742E6C656E677468292C6F7D66756E6374696F6E20577428652C742C722C6E297B766172206F2C612C6C3D4D6174682E';
wwv_flow_imp.g_varchar2_table(515) := '6365696C28652F38292B312C693D6E65772055696E74384172726179286C2A74293B666F7228613D303B613C743B612B2B29666F72286F3D303B6F3C653B6F2B2B2972286F2C6129262628695B612A6C2B312B286F3E3E33295D7C3D3132383E3E283726';
wwv_flow_imp.g_varchar2_table(516) := '6F29293B76617220732C633D4D6174682E6365696C28692E6C656E6774682F3635353335292C753D6E65772055696E7438417272617928322B692E6C656E6774682B352A632B34292C663D322C643D312C703D303B666F7228755B305D3D3132302C755B';
wwv_flow_imp.g_varchar2_table(517) := '315D3D312C733D303B733C633B732B2B297B766172206D3D36353533352A732C673D4D6174682E6D696E2836353533352C692E6C656E6774682D6D293B755B662B2B5D3D733D3D3D632D313F313A302C755B662B2B5D3D32353526672C755B662B2B5D3D';
wwv_flow_imp.g_varchar2_table(518) := '673E3E382C755B662B2B5D3D323535267E672C755B662B2B5D3D7E673E3E38263235352C752E73657428692E7375626172726179286D2C6D2B67292C66292C662B3D677D666F7228733D303B733C692E6C656E6774683B732B2B29703D28702B28643D28';
wwv_flow_imp.g_varchar2_table(519) := '642B695B735D2925363535323129292536353532313B752E7365742847742828703C3C31367C64293E3E3E30292C66293B76617220763D6E65772055696E74384172726179283133292C623D68286E7C7C222330303030303022293B762E736574284774';
wwv_flow_imp.g_varchar2_table(520) := '2865292C30292C762E7365742847742874292C34292C765B385D3D312C765B395D3D333B76617220773D5B6E65772055696E74384172726179285B3133372C38302C37382C37312C31332C31302C32362C31305D292C4874282249484452222C76292C48';
wwv_flow_imp.g_varchar2_table(521) := '742822504C5445222C6E65772055696E74384172726179285B3235352C3235352C3235352C625B305D2C625B315D2C625B325D5D29292C4874282249444154222C75292C4874282249454E44222C6E65772055696E74384172726179283029295D2C783D';
wwv_flow_imp.g_varchar2_table(522) := '772E7265647563652866756E6374696F6E28652C74297B72657475726E20652B742E6C656E6774687D2C30292C793D6E65772055696E743841727261792878292C453D303B72657475726E20772E666F72456163682866756E6374696F6E2865297B792E';
wwv_flow_imp.g_varchar2_table(523) := '73657428652C45292C452B3D652E6C656E6774687D292C7B6275663A792E6275666665722C646174613A22646174613A696D6167652F706E673B6261736536342C222B4C7428792E627566666572292C773A652C683A742C6578743A22706E67227D7D76';
wwv_flow_imp.g_varchar2_table(524) := '61722024743D22323132323232203232323132322032323232323120313231323233203132313332322031333132323220313232323133203132323331322031333232313220323231323133203232313331322032333132313220313132323332203132';
wwv_flow_imp.g_varchar2_table(525) := '32313332203132323233312031313332323220313233313232203132333232312032323332313120323231313332203232313233312032313332313220323233313132203331323133312033313132323220333231313232203332313232312033313232';
wwv_flow_imp.g_varchar2_table(526) := '31322033323231313220333232323131203231323132332032313233323120323332313231203131313332332031333131323320313331333231203131323331332031333231313320313332333131203231313331332032333131313320323331333131';
wwv_flow_imp.g_varchar2_table(527) := '20313132313333203131323333312031333231333120313133313233203131333332312031333331323120333133313231203231313333312032333131333120323133313133203231333331312032313331333120333131313233203331313332312033';
wwv_flow_imp.g_varchar2_table(528) := '33313132312033313231313320333132333131203333323131312033313431313120323231343131203433313131312031313132323420313131343232203132313132342031323134323120313431313232203134313232312031313232313420313132';
wwv_flow_imp.g_varchar2_table(529) := '34313220313232313134203132323431312031343231313220313432323131203234313231312032323131313420343133313131203234313131322031333431313120313131323432203132313134322031323132343120313134323132203132343131';
wwv_flow_imp.g_varchar2_table(530) := '32203132343231312034313132313220343231313132203432313231312032313231343120323134313231203431323132312031313131343320313131333431203133313134312031313431313320313134333131203431313131332034313133313120';
wwv_flow_imp.g_varchar2_table(531) := '3131333134312031313431333120333131313431203431313133312032313134313220323131323134203231313233322032333331313132222E73706C697428222022293B66756E6374696F6E2056742865297B653D537472696E672865292E7265706C';
wwv_flow_imp.g_varchar2_table(532) := '616365282F5B5E5C7832302D5C7837455D2F672C223F22293B666F722876617220742C723D5B5D2C6E3D2F285C647B342C7D297C285B5E5C645D2B7C5C647B312C337D292F673B743D6E2E657865632865293B29696628745B315D7C7C2F5E5C642B242F';
wwv_flow_imp.g_varchar2_table(533) := '2E746573742865292626652E6C656E67746825323D3D30297B766172206F3D745B305D2C613D6F2E6C656E6774682D6F2E6C656E67746825323B722E70757368287B7365743A2243222C743A6F2E73756273747228302C61297D292C613C6F2E6C656E67';
wwv_flow_imp.g_varchar2_table(534) := '74682626722E70757368287B7365743A2242222C743A6F2E7375627374722861297D297D656C736520722E70757368287B7365743A2242222C743A745B305D7D293B766172206C3D5B5D2C693D6E756C6C3B722E666F72456163682866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(535) := '2865297B6966286E756C6C3D3D3D693F6C2E70757368282243223D3D3D652E7365743F3130353A313034293A69213D3D652E73657426266C2E70757368282243223D3D3D652E7365743F39393A313030292C693D652E7365742C2243223D3D3D652E7365';
wwv_flow_imp.g_varchar2_table(536) := '7429666F722876617220743D303B743C652E742E6C656E6774683B742B3D32296C2E70757368282B652E742E73756273747228742C3229293B656C736520666F722876617220723D303B723C652E742E6C656E6774683B722B2B296C2E7075736828652E';
wwv_flow_imp.g_varchar2_table(537) := '742E63686172436F646541742872292D3332297D293B666F722876617220733D6C5B305D2C633D313B633C6C2E6C656E6774683B632B2B29732B3D632A6C5B635D3B6C2E707573682873253130332C313036293B76617220753D5B5D3B72657475726E20';
wwv_flow_imp.g_varchar2_table(538) := '6C2E666F72456163682866756E6374696F6E2865297B24745B655D2E73706C6974282222292E666F72456163682866756E6374696F6E28652C74297B666F722876617220723D303B723C2B653B722B2B29752E70757368287425323D3D30297D297D292C';
wwv_flow_imp.g_varchar2_table(539) := '757D66756E6374696F6E20717428652C742C72297B766172206E3D727C7C28652E736F757263653F2428652C74295B305D3A6E756C6C293B69662821722626652E736F757263652626216E2972657475726E206E756C6C3B766172206F3D4728652E7661';
wwv_flow_imp.g_varchar2_table(540) := '6C75652C742C6E293B696628216F2972657475726E206E756C6C3B766172206C3D537472696E6728652E6B696E647C7C22717222292E746F4C6F7765724361736528292C693D652E636F6C6F727C7C2223303030303030223B696628227172223D3D3D6C';
wwv_flow_imp.g_varchar2_table(541) := '297B76617220733D66756E6374696F6E28652C74297B76617220723D77696E646F772E7172636F64653B6966282172297468726F77206E6577204572726F722861282271724C69622229293B722E737472696E67546F427974657346756E63732626722E';
wwv_flow_imp.g_varchar2_table(542) := '737472696E67546F427974657346756E63735B225554462D38225D262628722E737472696E67546F42797465733D722E737472696E67546F427974657346756E63735B225554462D38225D293B766172206E3D7228302C537472696E6728747C7C224D22';
wwv_flow_imp.g_varchar2_table(543) := '292E746F5570706572436173652829293B72657475726E206E2E6164644461746128537472696E67286529292C6E2E6D616B6528292C7B6E3A6E2E6765744D6F64756C65436F756E7428292C6461726B3A66756E6374696F6E28652C74297B7265747572';
wwv_flow_imp.g_varchar2_table(544) := '6E206E2E69734461726B28742C65297D7D7D286F2C652E656363292C633D652E73697A657C7C33303B72657475726E7B6B696E643A227172222C746578743A6F2C636F6C733A732E6E2C726F77733A732E6E2C6461726B3A732E6461726B2C773A632C68';
wwv_flow_imp.g_varchar2_table(545) := '3A632C636F6C6F723A692C71756965743A327D7D69662822636F6465313238223D3D3D6C297B76617220753D5674286F292C663D652E77696474687C7C4D6174682E6D696E2839302C2E33332A752E6C656E677468293B72657475726E7B6B696E643A22';
wwv_flow_imp.g_varchar2_table(546) := '626172222C746578743A6F2C636F6C733A752E6C656E6774682C726F77733A312C6461726B3A66756E6374696F6E2865297B72657475726E20755B655D7D2C773A662C683A652E6865696768747C7C31322C636F6C6F723A692C71756965743A382C6C61';
wwv_flow_imp.g_varchar2_table(547) := '62656C3A2131213D3D652E73686F77546578742C7465787453697A653A652E7465787453697A657C7C387D7D7468726F77206E6577204572726F7228612822636F64654B696E64222C6C29297D66756E6374696F6E2059742865297B76617220743D652E';
wwv_flow_imp.g_varchar2_table(548) := '71756965742C723D227172223D3D3D652E6B696E643F383A332C6E3D28652E636F6C732B322A74292A722C6F3D5774286E2C227172223D3D3D652E6B696E643F6E3A4D6174682E6D617828382C4D6174682E726F756E6428652E682F652E772A652E636F';
wwv_flow_imp.g_varchar2_table(549) := '6C732A7229292C66756E6374696F6E286E2C6F297B76617220613D4D6174682E666C6F6F72286E2F72292D742C6C3D227172223D3D3D652E6B696E643F4D6174682E666C6F6F72286F2F72292D743A303B72657475726E20613E3D3026266C3E3D302626';
wwv_flow_imp.g_varchar2_table(550) := '613C652E636F6C7326266C3C652E726F77732626652E6461726B28612C6C297D2C652E636F6C6F72293B72657475726E206F2E776D6D3D652E772A28652E636F6C732B322A74292F652E636F6C732C6F2E686D6D3D227172223D3D3D652E6B696E643F6F';
wwv_flow_imp.g_varchar2_table(551) := '2E776D6D3A652E682C6F7D766172205A743D5B2223314634453739222C2223453037423339222C2223324538423537222C2223433033393242222C2223374433433938222C2223313641303835222C2223443441433044222C2223354436443745222C22';
wwv_flow_imp.g_varchar2_table(552) := '23413034303030222C2223323837344136225D3B66756E6374696F6E20587428652C742C72297B766172206E3D77696E646F772E43686172743B696628216E297468726F77206E6577204572726F722861282263686172744C69622229293B766172206F';
wwv_flow_imp.g_varchar2_table(553) := '3D2428652C74293B696628216F2E6C656E6774682972657475726E206E756C6C3B766172206C3D537472696E6728652E736F757263657C7C2222292E746F55707065724361736528292C693D742E545B6C5D7C7C7B7D2C733D4F626A6563742E6B657973';
wwv_flow_imp.g_varchar2_table(554) := '2869292C633D652E63617465676F72793F537472696E6728652E63617465676F7279292E746F55707065724361736528293A732E66696C7465722866756E6374696F6E2865297B72657475726E224E554D42455222213D3D695B655D262622444F435F4B';
wwv_flow_imp.g_varchar2_table(555) := '455922213D3D657D295B305D7C7C735B305D2C753D28652E7365726965732626652E7365726965732E6C656E6774683F652E7365726965733A732E66696C7465722866756E6374696F6E2865297B72657475726E224E554D424552223D3D3D695B655D26';
wwv_flow_imp.g_varchar2_table(556) := '2665213D3D63262622444F435F4B455922213D3D657D29292E6D61702866756E6374696F6E2865297B72657475726E20653D22737472696E67223D3D747970656F6620653F7B636F6C3A657D3A652C7B636F6C3A537472696E6728652E636F6C292E746F';
wwv_flow_imp.g_varchar2_table(557) := '55707065724361736528292C6C6162656C3A766F69642030213D3D652E6C6162656C3F652E6C6162656C3A7828652E636F6C292C636F6C6F723A652E636F6C6F727D7D292C663D652E63686172747C7C22626172222C643D22706965223D3D3D667C7C22';
wwv_flow_imp.g_varchar2_table(558) := '646F7567686E7574223D3D3D662C703D31312E33343B64262628753D752E736C69636528302C3129293B766172206D3D652E77696474687C7C3132302C673D652E6865696768747C7C37302C763D4274284D6174682E726F756E64286D2A70292C4D6174';
wwv_flow_imp.g_varchar2_table(559) := '682E726F756E6428672A7029292C623D66756E6374696F6E2865297B72657475726E2E333532382A652A707D2C773D652E73697A657C7C382C793D2248656C7665746963612C20417269616C2C2073616E732D7365726966222C453D7B66616D696C793A';
wwv_flow_imp.g_varchar2_table(560) := '792C73697A653A622877297D2C533D652E636F6C6F72732626652E636F6C6F72732E6C656E6774683F652E636F6C6F72733A5B722E7072696D6172795D2E636F6E636174285A742E736C696365283129292C543D66756E6374696F6E2874297B72657475';
wwv_flow_imp.g_varchar2_table(561) := '726E204328742C652E666D747C7C284D6174682E726F756E642874293D3D3D743F22696E74223A226E756D3A322229297D2C413D6F2E6D61702866756E6374696F6E2874297B76617220723D745B635D3B72657475726E206E756C6C3D3D723F22223A65';
wwv_flow_imp.g_varchar2_table(562) := '2E63617465676F7279466D743F4328722C652E63617465676F7279466D74293A537472696E672872297D292C7A3D752E6D61702866756E6374696F6E28722C6E297B76617220613D722E636F6C6F727C7C535B6E25532E6C656E6774685D2C6C3D7B6C61';
wwv_flow_imp.g_varchar2_table(563) := '62656C3A4728722E6C6162656C2C74292C646174613A6F2E6D61702866756E6374696F6E2865297B76617220743D655B722E636F6C5D3B72657475726E206E756C6C3D3D747C7C22223D3D3D743F6E756C6C3A4E756D6265722874297D297D3B72657475';
wwv_flow_imp.g_varchar2_table(564) := '726E20643F286C2E6261636B67726F756E64436F6C6F723D6F2E6D61702866756E6374696F6E28652C74297B72657475726E20535B7425532E6C656E6774685D7D292C6C2E626F72646572436F6C6F723D2223464646464646222C6C2E626F7264657257';
wwv_flow_imp.g_varchar2_table(565) := '696474683D62282E3829293A226C696E65223D3D3D667C7C2261726561223D3D3D663F286C2E626F72646572436F6C6F723D612C6C2E6261636B67726F756E64436F6C6F723D2261726561223D3D3D663F66756E6374696F6E28652C74297B7661722072';
wwv_flow_imp.g_varchar2_table(566) := '3D682865293B72657475726E227267626128222B725B305D2B222C222B725B315D2B222C222B725B325D2B222C222B742B2229227D28612C2E3235293A612C6C2E66696C6C3D2261726561223D3D3D662C6C2E626F7264657257696474683D6228312E34';
wwv_flow_imp.g_varchar2_table(567) := '292C6C2E706F696E745261646975733D6228312E35292C6C2E706F696E744261636B67726F756E64436F6C6F723D612C6C2E74656E73696F6E3D652E736D6F6F74683F2E33353A30293A286C2E6261636B67726F756E64436F6C6F723D612C6C2E626F72';
wwv_flow_imp.g_varchar2_table(568) := '64657257696474683D30292C6C7D292C4E3D7B666F6E743A452C636F6C6F723A2223343434343434227D2C463D7B7D3B6966282164297B76617220503D7B626567696E41745A65726F3A2131213D3D652E626567696E41745A65726F2C737461636B6564';
wwv_flow_imp.g_varchar2_table(569) := '3A2121652E737461636B65642C67726163653A652E76616C7565733F2268626172223D3D3D663F22323525223A22313225223A302C677269643A7B636F6C6F723A2223453345374543222C6C696E6557696474683A62282E34297D2C626F726465723A7B';
wwv_flow_imp.g_varchar2_table(570) := '646973706C61793A21317D2C7469636B733A7B666F6E743A452C636F6C6F723A2223343434343434222C63616C6C6261636B3A66756E6374696F6E2865297B72657475726E20542865297D7D7D2C6B3D7B737461636B65643A2121652E737461636B6564';
wwv_flow_imp.g_varchar2_table(571) := '2C677269643A7B646973706C61793A21317D2C7469636B733A4E7D3B463D2268626172223D3D3D663F7B783A502C793A6B7D3A7B783A6B2C793A507D7D766172204D3D766F69642030213D3D652E6C6567656E643F2121652E6C6567656E643A647C7C75';
wwv_flow_imp.g_varchar2_table(572) := '2E6C656E6774683E312C4C3D6E6577206E28762E676574436F6E746578742822326422292C7B747970653A643F663A2268626172223D3D3D663F22626172223A2261726561223D3D3D663F226C696E65223A662C646174613A7B6C6162656C733A412C64';
wwv_flow_imp.g_varchar2_table(573) := '617461736574733A7A7D2C706C6174666F726D3A6E2E4261736963506C6174666F726D2C6F7074696F6E733A7B726573706F6E736976653A21312C616E696D6174696F6E3A21312C646576696365506978656C526174696F3A312C696E64657841786973';
wwv_flow_imp.g_varchar2_table(574) := '3A2268626172223D3D3D663F2279223A2278222C6C61796F75743A7B70616464696E673A622834297D2C7363616C65733A462C706C7567696E733A7B6C6567656E643A7B646973706C61793A4D2C706F736974696F6E3A652E6C6567656E64506F736974';
wwv_flow_imp.g_varchar2_table(575) := '696F6E7C7C28643F227269676874223A22626F74746F6D22292C6C6162656C733A7B666F6E743A452C636F6C6F723A2223333333333333222C626F7857696474683A622837292C626F784865696768743A622837297D7D2C7469746C653A7B646973706C';
wwv_flow_imp.g_varchar2_table(576) := '61793A2121652E7469746C652C746578743A4728652E7469746C652C74292C636F6C6F723A2223323232323232222C666F6E743A7B66616D696C793A792C73697A653A6228772B32292C7765696768743A22626F6C64227D2C70616464696E673A7B626F';
wwv_flow_imp.g_varchar2_table(577) := '74746F6D3A622834297D7D2C746F6F6C7469703A7B656E61626C65643A21317D7D7D2C706C7567696E733A5B7B69643A226E72466F6E646F222C6265666F7265447261773A66756E6374696F6E2865297B76617220743D652E6374783B742E7361766528';
wwv_flow_imp.g_varchar2_table(578) := '292C742E66696C6C5374796C653D2223464646464646222C742E66696C6C5265637428302C302C652E77696474682C652E686569676874292C742E726573746F726528297D7D2C7B69643A226E7256616C6F726573222C61667465724461746173657473';
wwv_flow_imp.g_varchar2_table(579) := '447261773A66756E6374696F6E2874297B696628652E76616C756573297B76617220723D742E6374783B722E7361766528292C722E666F6E743D22626F6C6420222B6228772D2E35292B22707820222B792C742E646174612E64617461736574732E666F';
wwv_flow_imp.g_varchar2_table(580) := '72456163682866756E6374696F6E286E2C6F297B696628742E69734461746173657456697369626C65286F29297B76617220613D6E2E646174612E7265647563652866756E6374696F6E28652C74297B72657475726E20652B28747C7C30297D2C30293B';
wwv_flow_imp.g_varchar2_table(581) := '742E676574446174617365744D657461286F292E646174612E666F72456163682866756E6374696F6E28742C6F297B766172206C3D6E2E646174615B6F5D3B6966286E756C6C213D6C297B76617220693D22706374223D3D3D652E76616C7565733F4328';
wwv_flow_imp.g_varchar2_table(582) := '613F3130302A6C2F613A302C226E756D3A3122292B2225223A54286C293B69662864297B76617220733D742E746F6F6C746970506F736974696F6E28293B722E66696C6C5374796C653D2223464646464646222C722E74657874416C69676E3D2263656E';
wwv_flow_imp.g_varchar2_table(583) := '746572222C722E74657874426173656C696E653D226D6964646C65222C722E66696C6C5465787428692C732E782C732E79297D656C73652268626172223D3D3D663F28722E66696C6C5374796C653D2223333333333333222C722E74657874416C69676E';
wwv_flow_imp.g_varchar2_table(584) := '3D226C656674222C722E74657874426173656C696E653D226D6964646C65222C722E66696C6C5465787428692C742E782B6228312E35292C742E7929293A28722E66696C6C5374796C653D2223333333333333222C722E74657874416C69676E3D226365';
wwv_flow_imp.g_varchar2_table(585) := '6E746572222C722E74657874426173656C696E653D22626F74746F6D222C722E66696C6C5465787428692C742E782C742E792D6228312E352929297D7D297D7D292C722E726573746F726528297D7D7D5D7D292C6A3D762E746F4461746155524C282269';
wwv_flow_imp.g_varchar2_table(586) := '6D6167652F706E6722293B4C2E64657374726F7928293B766172204F3D5574286A2C762E77696474682C762E686569676874293B72657475726E204F2E776D6D3D6D2C4F2E686D6D3D672C4F7D66756E6374696F6E204A7428652C74297B76617220723D';
wwv_flow_imp.g_varchar2_table(587) := '652E77617465726D61726B3B69662821727C7C226F626A656374223D3D747970656F6620722626215728722E7768656E2C742C742E646F63292972657475726E206E756C6C3B22737472696E67223D3D747970656F662072262628723D7B746578743A72';
wwv_flow_imp.g_varchar2_table(588) := '7D293B766172206E3D4728722E746578742C742C742E646F63293B72657475726E206E3F7B746578743A6E2C636F6C6F723A722E636F6C6F727C7C2223433030303030222C6F7061636974793A766F69642030213D3D722E6F7061636974793F722E6F70';
wwv_flow_imp.g_varchar2_table(589) := '61636974793A2E31322C616E676C653A766F69642030213D3D722E616E676C653F722E616E676C653A34352C73697A653A722E73697A657D3A6E756C6C7D66756E6374696F6E204B7428652C742C722C6E297B696628652E73697A652972657475726E20';
wwv_flow_imp.g_varchar2_table(590) := '652E73697A653B766172206F3D652E616E676C65253138303D3D303F2E382A723A2E362A4D6174682E7371727428722A722B6E2A6E293B72657475726E204D6174682E6D61782832302C4D6174682E6D696E283136302C3130302A6F2F7429297D66756E';
wwv_flow_imp.g_varchar2_table(591) := '6374696F6E20517428652C742C722C6E297B766172206F2C613D77696E646F772E6A737064662C6C3D722E782B2E362C693D722E792B2E362C733D722E77696474682D312E322C633D722E6865696768742D312E322C753D68284C65292C663D68286A65';
wwv_flow_imp.g_varchar2_table(592) := '293B69662822636865636B626F78223D3D3D742E696E707574297B76617220643D4D6174682E6D696E28632C342E35293B692B3D28632D64292F322C733D642C633D647D652E73657444726177436F6C6F7228665B305D2C665B315D2C665B325D292C65';
wwv_flow_imp.g_varchar2_table(593) := '2E73657446696C6C436F6C6F7228755B305D2C755B315D2C755B325D292C652E7365744C696E655769647468282E32292C652E72656374286C2C692C732C632C22464422292C652E73657444726177436F6C6F7228302C302C30292C22636865636B626F';
wwv_flow_imp.g_varchar2_table(594) := '78223D3D3D742E696E7075743F28286F3D6E657720612E4163726F466F726D436865636B426F78292E617070656172616E636553746174653D742E636865636B65643F224F6E223A224F6666222C6F2E76616C75653D742E636865636B65643F224F6E22';
wwv_flow_imp.g_varchar2_table(595) := '3A224F666622293A226C697374223D3D3D742E696E7075743F28286F3D6E657720612E4163726F466F726D436F6D626F426F78292E7365744F7074696F6E7328742E6F7074696F6E73292C6F2E656469743D21312C742E76616C75652626286F2E76616C';
wwv_flow_imp.g_varchar2_table(596) := '75653D742E76616C756529293A28286F3D6E657720612E4163726F466F726D546578744669656C64292E6D756C74696C696E653D226D756C74696C696E65223D3D3D742E696E7075742C742E6D61784C656E6774682626286F2E6D61784C656E6774683D';
wwv_flow_imp.g_varchar2_table(597) := '742E6D61784C656E677468292C742E76616C75652626286F2E76616C75653D742E76616C756529292C6F2E6669656C644E616D653D742E6E616D652C6F2E526563743D5B6C2C692C732C635D2C22636865636B626F7822213D3D742E696E707574262628';
wwv_flow_imp.g_varchar2_table(598) := '6F2E666F6E7453697A653D6E2C652E5F5F6E72466F726D53697A657C7C28652E5F5F6E72466F726D53697A653D6E29292C742E726561644F6E6C792626286F2E726561644F6E6C793D2130292C652E6164644669656C64286F297D66756E6374696F6E20';
wwv_flow_imp.g_varchar2_table(599) := '657228652C742C722C6E297B766172206F3D652E706167657C7C7B7D2C6C3D41742865292C693D6C2E666F6E7453697A652C733D66756E6374696F6E28652C742C72297B766172206E3D652E7064667C7C7B7D2C6F3D722626766F69642030213D3D722E';
wwv_flow_imp.g_varchar2_table(600) := '70646650617373776F726426266E756C6C213D3D722E70646650617373776F726426262222213D3D722E70646650617373776F72643F537472696E6728722E70646650617373776F7264293A6E2E70617373776F72643F47286E2E70617373776F72642C';
wwv_flow_imp.g_varchar2_table(601) := '74293A22222C613D6E2E6F776E657250617373776F72643F47286E2E6F776E657250617373776F72642C74293A22223B72657475726E206F7C7C613F7B7573657250617373776F72643A6F2C6F776E657250617373776F72643A617C7C6F2C7573657250';
wwv_flow_imp.g_varchar2_table(602) := '65726D697373696F6E733A2841727261792E69734172726179286E2E7065726D697373696F6E73293F6E2E7065726D697373696F6E733A5B227072696E74225D292E66696C7465722866756E6374696F6E2865297B72657475726E2050745B655D7D297D';
wwv_flow_imp.g_varchar2_table(603) := '3A6E756C6C7D28652C745B305D7C7C7B533A7B7D2C543A7B7D7D2C6E293B69662873262641727261792E6973417272617928652E617070656E64292626652E617070656E642E6C656E6774682972657475726E2050726F6D6973652E72656A656374286E';
wwv_flow_imp.g_varchar2_table(604) := '6577204572726F7228612822617070656E645077222929293B76617220633D7B6F7269656E746174696F6E3A6F2E6F7269656E746174696F6E7C7C22706F727472616974222C756E69743A226D6D222C666F726D61743A6F2E73697A657C7C226C657474';
wwv_flow_imp.g_varchar2_table(605) := '6572222C636F6D70726573733A2147652865297D3B73262628632E656E6372797074696F6E3D73293B76617220753D6E65772077696E646F772E6A737064662E6A735044462863292C663D752E696E7465726E616C2E7061676553697A652E6765745769';
wwv_flow_imp.g_varchar2_table(606) := '64746828292C643D752E696E7465726E616C2E7061676553697A652E67657448656967687428292C703D6F2E6D617267696E7C7C382C6D3D68286C2E7072696D617279292C673D68286C2E6865616454657874292C763D68286C2E7A65627261292C623D';
wwv_flow_imp.g_varchar2_table(607) := '68286C2E746F74616C73292C773D702C783D21302C793D702C453D702C533D652E706167654865616465722626226F626A656374223D3D747970656F6620652E706167654865616465723F652E706167654865616465723A6E756C6C2C543D533F766F69';
wwv_flow_imp.g_varchar2_table(608) := '642030213D3D532E746F703F4E756D62657228532E746F70293A4D6174682E6D696E28702C35293A302C413D533F4E756D62657228532E686569676874297C7C31323A302C7A3D533F542B412B28766F69642030213D3D532E6761703F4E756D62657228';
wwv_flow_imp.g_varchar2_table(609) := '532E676170293A33293A703B66756E6374696F6E204E28297B76617220653D7B6C6566743A792C72696768743A457D3B72657475726E2053262628652E746F703D7A292C657D66756E6374696F6E204628297B72657475726E20752E6C6173744175746F';
wwv_flow_imp.g_varchar2_table(610) := '5461626C653F752E6C6173744175746F5461626C652E66696E616C593A777D66756E6374696F6E20502865297B773D4628292B28657C7C32297D66756E6374696F6E206B28652C742C722C6E297B766172206F3D766F69642030213D3D652E783F652E78';
wwv_flow_imp.g_varchar2_table(611) := '3A227269676874223D3D3D652E616C69676E3F662D452D743A2263656E746572223D3D3D652E616C69676E3F792B28662D792D452D74292F323A793B766F696420303D3D3D652E793F2828773D4D6174682E6D617828772C46282929292B723E642D702D';
wwv_flow_imp.g_varchar2_table(612) := '3130262628752E6164645061676528292C773D7A292C6E286F2C77292C772B3D722B28766F69642030213D3D652E6761703F652E6761703A33292C752E6C6173744175746F5461626C653D7B66696E616C593A777D293A6E286F2C652E79297D76617220';
wwv_flow_imp.g_varchar2_table(613) := '4D3D5B5D3B742E666F72456163682866756E6374696F6E286E2C73297B76617220633D742E6C656E6774683E313F225F222B28732B31293A22223B787C7C752E6164645061676528292C783D21312C773D702C752E6C6173744175746F5461626C653D6E';
wwv_flow_imp.g_varchar2_table(614) := '756C6C3B76617220543D7B6374783A6E2C66726F6D3A752E696E7465726E616C2E6765744E756D6265724F66506167657328297D3B4D2E707573682854292C5326262131213D3D532E666972737450616765262628773D7A292C777428652C2270646622';
wwv_flow_imp.g_varchar2_table(615) := '2C6E292E666F72456163682866756E6374696F6E20742873297B76617220783D732E747970653B69662822686561646572223D3D3D78297B76617220413D667428732C6C292C4D3D732E66696C6C3F6828412E66696C6C293A6D2C4C3D732E636F6C6F72';
wwv_flow_imp.g_varchar2_table(616) := '3F6828412E636F6C6F72293A672C6A3D4D6174682E6D61782831302E352C332E352B2E333532382A412E73697A65292C4F3D6A2B4D6174682E6D617828362C312E352B2E333532382A412E73756253697A652A312E31292C443D4D6174682E6D6178284E';
wwv_flow_imp.g_varchar2_table(617) := '756D62657228732E686569676874297C7C302C732E7375627469746C653F4D6174682E6D61782832302C4F2B332E35293A4D6174682E6D61782831362C6A2B352E3529292C493D532626282131213D3D532E6669727374506167657C7C752E696E746572';
wwv_flow_imp.g_varchar2_table(618) := '6E616C2E67657443757272656E7450616765496E666F28292E706167654E756D6265723E542E66726F6D293F7A2D323A303B72657475726E206A2B3D492C4F2B3D492C752E73657446696C6C436F6C6F72284D5B305D2C4D5B315D2C4D5B325D292C752E';
wwv_flow_imp.g_varchar2_table(619) := '7265637428302C492C662C442C224622292C752E73657454657874436F6C6F72284C5B305D2C4C5B315D2C4C5B325D292C752E736574466F6E7428412E666F6E745B305D2C22626F6C6422292C752E736574466F6E7453697A6528412E73697A65292C75';
wwv_flow_imp.g_varchar2_table(620) := '2E74657874284728732E7469746C652C6E292C702C6A2C7B6D617857696474683A2E372A667D292C752E736574466F6E7428412E666F6E745B305D2C226E6F726D616C22292C752E736574466F6E7453697A6528412E726967687453697A65292C732E72';
wwv_flow_imp.g_varchar2_table(621) := '696768742626752E74657874284728732E72696768742C6E292C662D702C6A2C7B616C69676E3A227269676874227D292C732E7375627469746C65262628752E736574466F6E7453697A6528412E73756253697A65292C752E74657874284728732E7375';
wwv_flow_imp.g_varchar2_table(622) := '627469746C652C6E292C702C4F29292C752E736574466F6E74282268656C766574696361222C226E6F726D616C22292C752E73657454657874436F6C6F7228302C302C30292C773D492B442B342C766F696428752E6C6173744175746F5461626C653D6E';
wwv_flow_imp.g_varchar2_table(623) := '756C6C297D69662822746578746F223D3D3D78297B76617220523D766F69642030213D3D732E792C553D772C423D752E6C6173744175746F5461626C652C5F3D732E73697A657C7C31302C483D2E333532382A5F2A28732E6C696E654865696768747C7C';
wwv_flow_imp.g_varchar2_table(624) := '312E3335292C5A3D28766F69642030213D3D732E783F732E783A79292B28732E696E64656E747C7C30292C4B3D732E77696474687C7C662D452D5A2C6E653D732E616C69676E7C7C226C656674222C61653D6828732E636F6C6F727C7C22233030303030';
wwv_flow_imp.g_varchar2_table(625) := '3022292C6C653D66756E6374696F6E2865297B72657475726E28652E627C7C732E626F6C6429262628652E697C7C732E6974616C6963293F22626F6C646974616C6963223A652E627C7C732E626F6C643F22626F6C64223A652E697C7C732E6974616C69';
wwv_flow_imp.g_varchar2_table(626) := '633F226974616C6963223A226E6F726D616C227D2C63653D732E666F6E747C7C652E706167652626652E706167652E666F6E747C7C2268656C766574696361223B72657475726E20752E736574466F6E7453697A65285F292C752E73657454657874436F';
wwv_flow_imp.g_varchar2_table(627) := '6C6F722861655B305D2C61655B315D2C61655B325D292C773D523F732E793A4D6174682E6D617828772C752E6C6173744175746F5461626C653F752E6C6173744175746F5461626C652E66696E616C593A77292C656528732C6E292E666F724561636828';
wwv_flow_imp.g_varchar2_table(628) := '66756E6374696F6E2865297B76617220743D5B5D3B5128652C7B666F6E743A63652C636F6C6F723A732E636F6C6F722C6C696E6B3A6C2E6C696E6B7D292E666F72456163682866756E6374696F6E2865297B652E742E73706C6974282F28202B292F292E';
wwv_flow_imp.g_varchar2_table(629) := '666F72456163682866756E6374696F6E2872297B2222213D3D722626742E70757368287B743A722C66616D3A595B652E665D5B305D2C663A6C652865292C73703A2F5E202B242F2E746573742872292C753A652E752C733A652E732C633A652E633F6828';
wwv_flow_imp.g_varchar2_table(630) := '652E63293A61652C683A652E687D297D297D293B76617220723D5B5D2C6E3D5B5D2C6F3D303B666F7228742E666F72456163682866756E6374696F6E2865297B76617220743D66756E6374696F6E2865297B752E736574466F6E7428652E66616D2C652E';
wwv_flow_imp.g_varchar2_table(631) := '66293B666F722876617220743D302C723D652E66616D2B652E662B5F2C6E3D303B6E3C652E742E6C656E6774683B6E2B2B297B766172206F3D722B652E742E636861724174286E293B766F696420303D3D3D4E745B6F5D2626284E745B6F5D3D752E6765';
wwv_flow_imp.g_varchar2_table(632) := '7454657874576964746828652E742E636861724174286E2929292C742B3D4E745B6F5D7D72657475726E20747D2865293B69662821652E737026266F2B743E4B26266E2E6C656E677468297B666F72283B6E2E6C656E67746826266E5B6E2E6C656E6774';
wwv_flow_imp.g_varchar2_table(633) := '682D315D2E73703B296F2D3D6E2E706F7028292E773B722E70757368287B77733A6E2C773A6F7D292C6E3D5B5D2C6F3D307D652E73702626216E2E6C656E6774687C7C28652E773D742C6E2E707573682865292C6F2B3D74297D293B6E2E6C656E677468';
wwv_flow_imp.g_varchar2_table(634) := '26266E5B6E2E6C656E6774682D315D2E73703B296F2D3D6E2E706F7028292E773B722E70757368287B77733A6E2C773A6F2C6C6173743A21307D292C652E7472696D28293F28722E666F72456163682866756E6374696F6E2865297B21522626772B483E';
wwv_flow_imp.g_varchar2_table(635) := '642D702D3130262628752E6164645061676528292C773D7A293B76617220743D652E77732E66696C7465722866756E6374696F6E2865297B72657475726E20652E73707D292E6C656E6774682C723D226A757374696679223D3D3D6E65262621652E6C61';
wwv_flow_imp.g_varchar2_table(636) := '73742626743F284B2D652E77292F743A302C6E3D227269676874223D3D3D6E653F5A2B4B2D652E773A2263656E746572223D3D3D6E653F5A2B284B2D652E77292F323A5A2C6F3D772B2E37352A483B652E77732E666F72456163682866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(637) := '2865297B76617220743D652E772B28652E73703F723A30293B752E73657454657874436F6C6F7228652E635B305D2C652E635B315D2C652E635B325D292C752E73657444726177436F6C6F7228652E635B305D2C652E635B315D2C652E635B325D292C75';
wwv_flow_imp.g_varchar2_table(638) := '2E7365744C696E655769647468282E3031322A5F292C652E73707C7C28752E736574466F6E7428652E66616D2C652E66292C752E7465787428652E742C6E2C6F29292C652E752626752E6C696E65286E2C6F2B2E30362A5F2C6E2B742C6F2B2E30362A5F';
wwv_flow_imp.g_varchar2_table(639) := '292C652E732626752E6C696E65286E2C6F2D2E31312A5F2C6E2B742C6F2D2E31312A5F292C652E682626752E6C696E6B286E2C772C742C482C7B75726C3A652E687D292C6E2B3D747D292C772B3D487D292C772B3D766F69642030213D3D732E70617261';
wwv_flow_imp.g_varchar2_table(640) := '67726170684761703F732E7061726167726170684761703A2E352A48293A772B3D487D292C752E73657454657874436F6C6F7228302C302C30292C766F696428523F28773D552C752E6C6173744175746F5461626C653D42293A752E6C6173744175746F';
wwv_flow_imp.g_varchar2_table(641) := '5461626C653D7B66696E616C593A777D297D696628226C696E6561223D3D3D78297B7661722075653D6828732E636F6C6F727C7C222330303030303022293B696628752E73657444726177436F6C6F722875655B305D2C75655B315D2C75655B325D292C';
wwv_flow_imp.g_varchar2_table(642) := '752E7365744C696E65576964746828732E746869636B6E6573737C7C2E33292C766F69642030213D3D732E78312972657475726E20766F696420752E6C696E6528732E78312C732E79312C766F69642030213D3D732E78323F732E78323A732E78312C76';
wwv_flow_imp.g_varchar2_table(643) := '6F69642030213D3D732E79323F732E79323A732E7931293B773D4D6174682E6D617828772C752E6C6173744175746F5461626C653F752E6C6173744175746F5461626C652E66696E616C593A77292B28732E6761704265666F72657C7C30293B76617220';
wwv_flow_imp.g_varchar2_table(644) := '66653D732E77696474687C7C662D792D452C64653D2263656E746572223D3D3D732E616C69676E3F792B28662D792D452D6665292F323A227269676874223D3D3D732E616C69676E3F662D452D66653A793B72657475726E20752E6C696E652864652C77';
wwv_flow_imp.g_varchar2_table(645) := '2C64652B66652C77292C772B3D766F69642030213D3D732E6761703F732E6761703A322C766F696428752E6C6173744175746F5461626C653D7B66696E616C593A777D297D696628226573706163696F223D3D3D782972657475726E20773D4D6174682E';
wwv_flow_imp.g_varchar2_table(646) := '6D617828772C752E6C6173744175746F5461626C653F752E6C6173744175746F5461626C652E66696E616C593A77292B28732E6865696768747C7C36292C766F696428752E6C6173744175746F5461626C653D7B66696E616C593A777D293B6966282269';
wwv_flow_imp.g_varchar2_table(647) := '6D6167656E22213D3D7829696628226772616669636F22213D3D782969662822636F6469676F22213D3D78297B6966282273616C746F223D3D3D782972657475726E20752E6164645061676528292C773D7A2C766F696428752E6C6173744175746F5461';
wwv_flow_imp.g_varchar2_table(648) := '626C653D7B66696E616C593A7A7D293B69662822636F6C756D6E6173223D3D3D78297B7661722070653D792C68653D453B696628212824653D537428732C22706466222C6E2C662D792D4529292E6C656E6774682972657475726E3B766172206D653D66';
wwv_flow_imp.g_varchar2_table(649) := '756E6374696F6E2865297B793D70652B652E782C453D662D2870652B652E782B652E77297D2C62653D752C77653D302C54653D21302C41653D4D6174682E6D617828772C462829293B69662824652E666F72456163682866756E6374696F6E2865297B75';
wwv_flow_imp.g_varchar2_table(650) := '3D6E65772077696E646F772E6A737064662E6A73504446287B6F7269656E746174696F6E3A6F2E6F7269656E746174696F6E7C7C22706F727472616974222C756E69743A226D6D222C666F726D61743A6F2E73697A657C7C226C6574746572227D292C6D';
wwv_flow_imp.g_varchar2_table(651) := '652865292C773D702C752E6C6173744175746F5461626C653D6E756C6C2C652E736563732E666F72456163682874292C752E696E7465726E616C2E6765744E756D6265724F66506167657328293E3126262854653D2131292C77653D4D6174682E6D6178';
wwv_flow_imp.g_varchar2_table(652) := '2877652C4D6174682E6D617828772C462829292D70297D292C793D70652C453D68652C773D41652C28753D6265292E6C6173744175746F5461626C653D7B66696E616C593A41657D2C2154652972657475726E20766F69642024652E666F724561636828';
wwv_flow_imp.g_varchar2_table(653) := '66756E6374696F6E2865297B652E736563732E666F72456163682874297D293B772B77653E642D702D3130262628752E6164645061676528292C773D7A293B766172204D653D772C4C653D773B72657475726E2024652E666F72456163682866756E6374';
wwv_flow_imp.g_varchar2_table(654) := '696F6E2865297B6D652865292C773D4D652C752E6C6173744175746F5461626C653D7B66696E616C593A4D657D2C652E736563732E666F72456163682874292C4C653D4D6174682E6D6178284C652C772C462829297D292C793D70652C453D68652C773D';
wwv_flow_imp.g_varchar2_table(655) := '4C652B28766F69642030213D3D732E6761703F732E6761703A31292C766F696428752E6C6173744175746F5461626C653D7B66696E616C593A777D297D69662822677275706F223D3D3D78297B766172206A653D6E2C4F653D632C44653D792C49653D45';
wwv_flow_imp.g_varchar2_table(656) := '2C42653D766F69642030213D3D732E70616464696E673F4E756D62657228732E70616464696E67293A732E626F726465727C7C732E66696C6C3F333A302C5F653D66756E6374696F6E2865297B76617220722C6F3D4D6174682E6D617828772C46282929';
wwv_flow_imp.g_varchar2_table(657) := '3B793D44652C453D49652C773D6F2C732E7469746C65262628723D4728732E7469746C652C6E292C752E6175746F5461626C65287B7374617274593A4D6174682E6D617828772C462829292C7468656D653A22706C61696E222C6D617267696E3A4E2829';
wwv_flow_imp.g_varchar2_table(658) := '2C626F64793A5B5B725D5D2C7374796C65733A7B666F6E7453697A653A732E7469746C6553697A657C7C692B322C666F6E745374796C653A22626F6C64222C63656C6C50616464696E673A312E362C66696C6C436F6C6F723A6828732E7469746C654669';
wwv_flow_imp.g_varchar2_table(659) := '6C6C7C7C6C2E7072696D617279292C74657874436F6C6F723A6828732E7469746C65436F6C6F727C7C6C2E6865616454657874297D7D292C773D462829292C773D4D6174682E6D617828772C462829292B42652C752E6C6173744175746F5461626C653D';
wwv_flow_imp.g_varchar2_table(660) := '7B66696E616C593A777D2C793D44652B42652C453D49652B42652C652E666F72456163682874293B76617220613D4D6174682E6D617828772C462829292B42653B72657475726E20793D44652C453D49652C612D6F7D3B72657475726E20437428732C6E';
wwv_flow_imp.g_varchar2_table(661) := '292E666F72456163682866756E6374696F6E2865297B6E3D652E6374782C633D4F652B652E7375663B76617220743D457428732C22706466222C6E293B696628742E6C656E6774687C7C732E7469746C65297B76617220723D752C613D4D6174682E6D61';
wwv_flow_imp.g_varchar2_table(662) := '7828772C462829293B753D6E65772077696E646F772E6A737064662E6A73504446287B6F7269656E746174696F6E3A6F2E6F7269656E746174696F6E7C7C22706F727472616974222C756E69743A226D6D222C666F726D61743A6F2E73697A657C7C226C';
wwv_flow_imp.g_varchar2_table(663) := '6574746572227D292C773D702C752E6C6173744175746F5461626C653D6E756C6C3B766172206C3D5F652874292C693D313D3D3D752E696E7465726E616C2E6765744E756D6265724F66506167657328293B773D612C28753D72292E6C6173744175746F';
wwv_flow_imp.g_varchar2_table(664) := '5461626C653D7B66696E616C593A617D2C6926262131213D3D732E6B656570546F6765746865722626772B6C3E642D702D3130262628752E6164645061676528292C773D7A2C752E6C6173744175746F5461626C653D7B66696E616C593A777D293B7661';
wwv_flow_imp.g_varchar2_table(665) := '72206D3D772C673D752E696E7465726E616C2E67657443757272656E7450616765496E666F28292E706167654E756D6265722C763D662D44652D49653B696628692626732E66696C6C297B76617220623D6828732E66696C6C293B752E73657446696C6C';
wwv_flow_imp.g_varchar2_table(666) := '436F6C6F7228625B305D2C625B315D2C625B325D292C752E726563742844652C6D2C762C6C2C224622297D76617220783D5F652874293B696628732E626F726465722626752E696E7465726E616C2E67657443757272656E7450616765496E666F28292E';
wwv_flow_imp.g_varchar2_table(667) := '706167654E756D6265723D3D3D67297B76617220793D6828732E626F72646572436F6C6F727C7C5A65293B752E73657444726177436F6C6F7228795B305D2C795B315D2C795B325D292C752E7365744C696E65576964746828732E626F72646572576964';
wwv_flow_imp.g_varchar2_table(668) := '74687C7C2E33292C752E726563742844652C6D2C762C782C225322292C752E73657444726177436F6C6F7228302C302C30297D773D6D2B782C752E696E7465726E616C2E67657443757272656E7450616765496E666F28292E706167654E756D62657221';
wwv_flow_imp.g_varchar2_table(669) := '3D3D67262628773D4D6174682E6D617828772C46282929292C772B3D766F69642030213D3D732E6761703F4E756D62657228732E676170293A332C752E6C6173744175746F5461626C653D7B66696E616C593A777D7D7D292C6E3D6A652C633D4F652C79';
wwv_flow_imp.g_varchar2_table(670) := '3D44652C766F696428453D4965297D696628226669636861223D3D3D78297B7661722047653D2428732C6E295B305D7C7C7B7D2C48653D732E636F6C756D6E737C7C332C57653D5B5D2C24653D7B7D2C56653D21313B4B652828732E6669656C64737C7C';
wwv_flow_imp.g_varchar2_table(671) := '5B5D292E66696C7465722866756E6374696F6E2865297B72657475726E21652E7768656E7C7C5728652E7768656E2C6E2C4765297D292C4865292E666F72456163682866756E6374696F6E2865297B76617220743D5B5D3B652E666F7245616368286675';
wwv_flow_imp.g_varchar2_table(672) := '6E6374696F6E2865297B76617220723D652E663B696628652E656D70747929742E70757368287B636F6E74656E743A22222C636F6C5370616E3A322A652E7370616E2C7374796C65733A7B6C696E6557696474683A302C66696C6C436F6C6F723A21317D';
wwv_flow_imp.g_varchar2_table(673) := '7D293B656C73657B766172206F3D6E7428722C73292C613D747428722C6E2C4765292C693D6B6528722C6E2C4765292C633D5828722C6E2C4765293B696628226C65667422213D3D6F2E706F73297B76617220753D7B666F6E745374796C653A61262661';
wwv_flow_imp.g_varchar2_table(674) := '2E626F6C643F22626F6C64223A226E6F726D616C222C66696C6C436F6C6F723A212821617C7C21612E66696C6C2926266828612E66696C6C292C74657874436F6C6F723A6828612626612E636F6C6F727C7C732E76616C7565436F6C6F727C7C22233030';
wwv_flow_imp.g_varchar2_table(675) := '3030303022292C68616C69676E3A612626612E616C69676E7C7C226C656674227D3B63262628612626612E636F6C6F727C7C28752E74657874436F6C6F723D68286C2E6C696E6B29292C56653D2130293B76617220663D7B636F6E74656E743A692C636F';
wwv_flow_imp.g_varchar2_table(676) := '6C5370616E3A322A652E7370616E2C7374796C65733A752C5F6E72487265663A637D3B72657475726E22746F70223D3D3D6F2E706F73262628662E5F6E724C61623D7B746578743A6174284728722E6C6162656C2C6E2C4765292C6F292C6C623A6F2C61';
wwv_flow_imp.g_varchar2_table(677) := '6C69676E3A6F2E616C69676E7C7C752E68616C69676E7D292C766F696420742E707573682866297D696628617C7C652E7370616E3E317C7C63297B76617220643D7B7D3B63262628642E74657874436F6C6F723D68286C2E6C696E6B292C56653D213029';
wwv_flow_imp.g_varchar2_table(678) := '2C612626612E616C69676E262628642E68616C69676E3D612E616C69676E292C612626612E626F6C64262628642E666F6E745374796C653D22626F6C6422292C612626612E636F6C6F72262628642E74657874436F6C6F723D6828612E636F6C6F722929';
wwv_flow_imp.g_varchar2_table(679) := '2C612626612E66696C6C262628642E66696C6C436F6C6F723D6828612E66696C6C29292C693D7B636F6E74656E743A692C7374796C65733A642C5F6E72487265663A637D2C652E7370616E3E31262628692E636F6C5370616E3D322A652E7370616E2D31';
wwv_flow_imp.g_varchar2_table(680) := '297D76617220703D4728722E6C6162656C2C6E2C4765293B742E70757368286F2E7374796C65643F7B636F6E74656E743A617428702C6F292C7374796C65733A6374286F297D3A702C69297D7D293B666F722876617220723D322A65742865293B723C32';
wwv_flow_imp.g_varchar2_table(681) := '2A48653B722B2B29742E70757368282222293B57652E707573682874297D293B7661722071653D302C59653D6C742873293B696628516528732E6669656C6473297C7C5965297B666F72287661722072743D302C6F743D303B6F743C48653B6F742B2B29';
wwv_flow_imp.g_varchar2_table(682) := '72742B3D586528732C6F74293B71653D4D6174682E6D61782831302C28662D792D452D7274292F4865297D666F72287661722069743D303B69743C322A48653B69742B3D322924655B69745D3D7B666F6E745374796C653A22626F6C64222C63656C6C57';
wwv_flow_imp.g_varchar2_table(683) := '696474683A586528732C69742F32297D2C716526262824655B69742B315D3D7B63656C6C57696474683A71657D292C732E6C6162656C46696C6C26262824655B69745D2E66696C6C436F6C6F723D6828732E6C6162656C46696C6C29292C732E6C616265';
wwv_flow_imp.g_varchar2_table(684) := '6C436F6C6F7226262824655B69745D2E74657874436F6C6F723D6828732E6C6162656C436F6C6F7229292C732E76616C7565436F6C6F7226262824655B69742B315D3D24655B69742B315D7C7C7B7D2C24655B69742B315D2E74657874436F6C6F723D68';
wwv_flow_imp.g_varchar2_table(685) := '28732E76616C7565436F6C6F7229293B7661722070743D7B666F6E7453697A653A732E73697A657C7C382E352C63656C6C50616464696E673A2E397D3B732E6772696426262870742E63656C6C50616464696E673D312E362C70742E76616C69676E3D22';
wwv_flow_imp.g_varchar2_table(686) := '6D6964646C65222C70742E6C696E6557696474683D2E31352C70742E6C696E65436F6C6F723D6828732E626F72646572436F6C6F727C7C5A6529293B7661722068743D7B7374617274593A772C626F64793A57652C7468656D653A22706C61696E222C6D';
wwv_flow_imp.g_varchar2_table(687) := '617267696E3A4E28292C7374796C65733A70742C636F6C756D6E5374796C65733A24657D3B6966285965297B766172206D743D70742E666F6E7453697A652C67743D70742E63656C6C50616464696E673B68742E646964506172736543656C6C3D66756E';
wwv_flow_imp.g_varchar2_table(688) := '6374696F6E2865297B76617220743D22626F6479223D3D3D652E73656374696F6E2626652E63656C6C2E7261772626652E63656C6C2E7261772E5F6E724C61623B74262628652E63656C6C2E7374796C65732E63656C6C50616464696E673D7B746F703A';
wwv_flow_imp.g_varchar2_table(689) := '67742B737428742E6C622C6D74292C72696768743A67742C626F74746F6D3A67742C6C6566743A67747D297D2C68742E6469644472617743656C6C3D66756E6374696F6E2865297B76617220743D22626F6479223D3D3D652E73656374696F6E2626652E';
wwv_flow_imp.g_varchar2_table(690) := '63656C6C2E7261772626652E63656C6C2E7261772E5F6E724C61623B742626757428752C652E63656C6C2C742C6D742C6774297D7D6966285665297B7661722076743D68742E6469644472617743656C6C3B68742E6469644472617743656C6C3D66756E';
wwv_flow_imp.g_varchar2_table(691) := '6374696F6E2865297B22626F6479223D3D3D652E73656374696F6E2626652E63656C6C2E7261772626652E63656C6C2E7261772E5F6E724872656626264A28752C652E63656C6C2C652E63656C6C2E7261772E5F6E7248726566292C7674262676742865';
wwv_flow_imp.g_varchar2_table(692) := '297D7D72657475726E20752E6175746F5461626C65286874292C766F696420502832297D696628227461726A65746173223D3D3D78297B7661722062743D647428732C6E2C6C293B6966282162742E6974656D732E6C656E6774682972657475726E3B76';
wwv_flow_imp.g_varchar2_table(693) := '61722077743D28662D792D452D62742E636172644761702A2862742E6E2D3129292F62742E6E2C78743D2E333532382A62742E6C6162656C53697A652C79743D2E333532382A62742E73697A652C54743D682862742E66696C6C292C41743D62742E6163';
wwv_flow_imp.g_varchar2_table(694) := '63656E743F682862742E616363656E74293A6E756C6C2C7A743D41743F343A332C46743D77742D7A742D323B773D4D6174682E6D617828772C462829293B666F72287661722050743D303B50743C62742E6974656D732E6C656E6774683B50742B3D6274';
wwv_flow_imp.g_varchar2_table(695) := '2E6E297B766172206B743D62742E6974656D732E736C6963652850742C50742B62742E6E293B752E736574466F6E74282268656C766574696361222C22626F6C6422292C752E736574466F6E7453697A652862742E73697A65293B766172204D743D6B74';
wwv_flow_imp.g_varchar2_table(696) := '2E6D61702866756E6374696F6E2865297B72657475726E20752E73706C697454657874546F53697A6528537472696E6728652E76616C7565292C4674297D292C4C743D4D6174682E6D61782E6170706C79286E756C6C2C4D742E6D61702866756E637469';
wwv_flow_imp.g_varchar2_table(697) := '6F6E2865297B72657475726E204D6174682E6D617828312C652E6C656E677468297D29292C6A743D312E322A78742B312E352B312E322A79742A4C742C4F743D4D6174682E6D617828732E6865696768747C7C302C332B6A742B33293B772B4F743E642D';
wwv_flow_imp.g_varchar2_table(698) := '702D3130262628752E6164645061676528292C773D7A292C6B742E666F72456163682866756E6374696F6E28652C74297B76617220723D792B742A2877742B62742E63617264476170292C6E3D682862742E6C6162656C436F6C6F72292C6F3D6828652E';
wwv_flow_imp.g_varchar2_table(699) := '636F6C6F727C7C62742E76616C7565436F6C6F72293B752E73657446696C6C436F6C6F722854745B305D2C54745B315D2C54745B325D292C752E7265637428722C772C77742C4F742C224622292C4174262628752E73657446696C6C436F6C6F72284174';
wwv_flow_imp.g_varchar2_table(700) := '5B305D2C41745B315D2C41745B325D292C752E7265637428722C772C312E322C4F742C22462229293B76617220613D772B284F742D6A74292F322B78743B752E736574466F6E74282268656C766574696361222C226E6F726D616C22292C752E73657446';
wwv_flow_imp.g_varchar2_table(701) := '6F6E7453697A652862742E6C6162656C53697A65292C752E73657454657874436F6C6F72286E5B305D2C6E5B315D2C6E5B325D292C752E7465787428752E73706C697454657874546F53697A6528537472696E6728652E6C6162656C292C4674295B305D';
wwv_flow_imp.g_varchar2_table(702) := '7C7C22222C722B7A742C61292C752E736574466F6E74282268656C766574696361222C22626F6C6422292C752E736574466F6E7453697A652862742E73697A65292C752E73657454657874436F6C6F72286F5B305D2C6F5B315D2C6F5B325D292C4D745B';
wwv_flow_imp.g_varchar2_table(703) := '745D2E666F72456163682866756E6374696F6E28652C74297B752E7465787428652C722B7A742C612B312E352B312E30352A79742B742A79742A312E32297D297D292C772B3D4F742B2850742B62742E6E3C62742E6974656D732E6C656E6774683F6274';
wwv_flow_imp.g_varchar2_table(704) := '2E636172644761703A30297D72657475726E20752E736574466F6E74282268656C766574696361222C226E6F726D616C22292C752E73657454657874436F6C6F7228302C302C30292C772B3D766F69642030213D3D732E6761703F732E6761703A332C76';
wwv_flow_imp.g_varchar2_table(705) := '6F696428752E6C6173744175746F5461626C653D7B66696E616C593A777D297D69662822666F726D756C6172696F223D3D3D78297B752E5F5F6E72466F726D7C7C28752E5F5F6E72466F726D3D52652829293B7661722052743D556528732C6E2C63292C';
wwv_flow_imp.g_varchar2_table(706) := '55743D732E636F6C756D6E737C7C322C42743D5B5D2C5F743D7B7D2C47743D7B7D2C48743D732E73697A657C7C382E353B6966284B652852742C5574292E666F72456163682866756E6374696F6E2865297B76617220743D5B5D3B652E666F7245616368';
wwv_flow_imp.g_varchar2_table(707) := '2866756E6374696F6E2865297B76617220723D652E663B696628652E656D70747929742E70757368287B636F6E74656E743A22222C636F6C5370616E3A322A652E7370616E7D293B656C73657B696628752E5F5F6E72466F726D28722E6E616D65292C22';
wwv_flow_imp.g_varchar2_table(708) := '6C65667422213D3D722E6C61622E706F73297B5F745B42742E6C656E6774682B223A222B322A652E636F6C5D3D723B766172206E3D7B636F6E74656E743A22222C636F6C5370616E3A322A652E7370616E2C7374796C65733A7B666F6E745374796C653A';
wwv_flow_imp.g_varchar2_table(709) := '226E6F726D616C227D7D3B72657475726E22746F70223D3D3D722E6C61622E706F732626286E2E5F6E724C61623D7B746578743A617428722E6C6162656C2C722E6C6162292C6C623A722E6C61622C616C69676E3A722E6C61622E616C69676E7C7C226C';
wwv_flow_imp.g_varchar2_table(710) := '656674227D292C766F696420742E70757368286E297D5F745B42742E6C656E6774682B223A222B28322A652E636F6C2B31295D3D722C742E7075736828722E6C61622E7374796C65643F7B636F6E74656E743A617428722E6C6162656C2C722E6C616229';
wwv_flow_imp.g_varchar2_table(711) := '2C7374796C65733A637428722E6C6162297D3A722E6C6162656C2C652E7370616E3E313F7B636F6E74656E743A22222C636F6C5370616E3A322A652E7370616E2D317D3A2222297D7D293B666F722876617220723D322A65742865293B723C322A55743B';
wwv_flow_imp.g_varchar2_table(712) := '722B2B29742E70757368282222293B42742E707573682874297D292C2142742E6C656E6774682972657475726E3B666F72287661722057743D516528732E6669656C6473297C7C6C742873293F4D6174682E6D61782831302C28662D792D452D28732E6C';
wwv_flow_imp.g_varchar2_table(713) := '6162656C57696474687C7C3332292A5574292F5574293A302C24743D303B24743C322A55743B24742B3D322947745B24745D3D7B666F6E745374796C653A22626F6C64222C63656C6C57696474683A732E6C6162656C57696474687C7C33327D2C577426';
wwv_flow_imp.g_varchar2_table(714) := '262847745B24742B315D3D7B63656C6C57696474683A57747D293B7661722056743D2E333532382A48742A312E333B72657475726E20752E6175746F5461626C65287B7374617274593A772C626F64793A42742C7468656D653A22706C61696E222C6D61';
wwv_flow_imp.g_varchar2_table(715) := '7267696E3A4E28292C726F7750616765427265616B3A2261766F6964222C7374796C65733A7B666F6E7453697A653A48742C63656C6C50616464696E673A312E322C76616C69676E3A226D6964646C65227D2C636F6C756D6E5374796C65733A47742C64';
wwv_flow_imp.g_varchar2_table(716) := '6964506172736543656C6C3A66756E6374696F6E2865297B76617220743D22626F6479223D3D3D652E73656374696F6E26265F745B652E726F772E696E6465782B223A222B652E636F6C756D6E2E696E6465785D3B69662874297B76617220723D652E63';
wwv_flow_imp.g_varchar2_table(717) := '656C6C2E7261772626652E63656C6C2E7261772E5F6E724C61622C6E3D723F737428722E6C622C4874293A303B72262628652E63656C6C2E7374796C65732E63656C6C50616464696E673D7B746F703A312E322B6E2C72696768743A312E322C626F7474';
wwv_flow_imp.g_varchar2_table(718) := '6F6D3A312E322C6C6566743A312E327D292C652E63656C6C2E7374796C65732E6D696E43656C6C4865696768743D742E6C696E65732A56742B332B6E7D7D2C6469644472617743656C6C3A66756E6374696F6E2865297B76617220743D22626F6479223D';
wwv_flow_imp.g_varchar2_table(719) := '3D3D652E73656374696F6E26265F745B652E726F772E696E6465782B223A222B652E636F6C756D6E2E696E6465785D3B69662874297B76617220723D652E63656C6C2E7261772626652E63656C6C2E7261772E5F6E724C61623B69662872297B76617220';
wwv_flow_imp.g_varchar2_table(720) := '6E3D737428722E6C622C4874292B312E323B757428752C652E63656C6C2C722C48742C312E32292C517428752C742C7B783A652E63656C6C2E782C793A652E63656C6C2E792B6E2D2E362C77696474683A652E63656C6C2E77696474682C686569676874';
wwv_flow_imp.g_varchar2_table(721) := '3A652E63656C6C2E6865696768742D6E2B2E367D2C4874297D656C736520517428752C742C652E63656C6C2C4874297D7D7D292C766F696420502832297D69662822616C6572746122213D3D78297B696628227461626C61223D3D3D78297B7661722059';
wwv_flow_imp.g_varchar2_table(722) := '743D2428732C6E293B6966282159742E6C656E67746826262131213D3D732E68696465456D707479262621732E656D707479546578742972657475726E3B766172205A743D4E6528732C5974293B6966285A742972657475726E20766F6964205A742E66';
wwv_flow_imp.g_varchar2_table(723) := '6F72456163682866756E6374696F6E28652C72297B72262628752E6164645061676528292C773D7A2C752E6C6173744175746F5461626C653D7B66696E616C593A7A7D292C742865297D293B766172204A743D746528732C6E2C5974292C4B743D5B5D2C';
wwv_flow_imp.g_varchar2_table(724) := '65723D7B7D3B696628732E7469746C6526264B742E70757368285B7B636F6E74656E743A4728732E7469746C652C6E292C636F6C5370616E3A4A742E6C656E6774682C7374796C65733A7B68616C69676E3A226C656674222C666F6E7453697A653A692B';
wwv_flow_imp.g_varchar2_table(725) := '317D7D5D292C732E67726F757073297B7661722074723D5B5D2C72723D5B5D2C6E723D7B68616C69676E3A2263656E746572222C76616C69676E3A226D6964646C65227D3B726528732C4A74292E666F72456163682866756E6374696F6E2865297B666F';
wwv_flow_imp.g_varchar2_table(726) := '722876617220743D652E66726F6D3B743C652E66726F6D2B652E636F6C733B742B2B29652E6761703F74722E70757368287B636F6E74656E743A4A745B745D2E6C6162656C2C726F775370616E3A322C7374796C65733A7B68616C69676E3A4A65284A74';
wwv_flow_imp.g_varchar2_table(727) := '5B745D2C73292C76616C69676E3A226D6964646C65227D7D293A72722E70757368287B636F6E74656E743A4A745B745D2E6C6162656C2C7374796C65733A7B68616C69676E3A4A65284A745B745D2C73297D7D293B652E6761707C7C74722E7075736828';
wwv_flow_imp.g_varchar2_table(728) := '7B636F6E74656E743A652E6C6162656C2C636F6C5370616E3A652E636F6C732C7374796C65733A6E727D297D292C4B742E707573682874722C7272297D656C7365204B742E70757368284A742E6D61702866756E6374696F6E2865297B72657475726E7B';
wwv_flow_imp.g_varchar2_table(729) := '636F6E74656E743A652E6C6162656C2C7374796C65733A7B68616C69676E3A4A6528652C73297D7D7D29293B4A742E666F72456163682866756E6374696F6E28652C74297B65725B745D3D7B68616C69676E3A652E616C69676E7D2C652E636F6C6F7226';
wwv_flow_imp.g_varchar2_table(730) := '262865725B745D2E74657874436F6C6F723D6828652E636F6C6F7229292C652E626F6C6426262865725B745D2E666F6E745374796C653D22626F6C6422292C652E776964746826262865725B745D2E63656C6C57696474683D652E7769647468297D293B';
wwv_flow_imp.g_varchar2_table(731) := '766172206F723D7A6528732C5974292C61723D53652873292C6C723D68286C2E67726F7570292C69723D5B5D2C73723D5B5D2C63723D5B5D2C75723D7B7D3B57653D59742E6C656E6774683F5B5D3A5B5B7B636F6E74656E743A4728732E656D70747954';
wwv_flow_imp.g_varchar2_table(732) := '6578742C6E292C636F6C5370616E3A4A742E6C656E6774682C7374796C65733A7B68616C69676E3A226C656674222C666F6E745374796C653A226974616C6963227D7D5D5D3B59742E6C656E6774682626286F722E666F72456163682866756E6374696F';
wwv_flow_imp.g_varchar2_table(733) := '6E2865297B6966282268656164223D3D3D652E6B2972657475726E2057652E70757368285B7B636F6E74656E743A506528732C652C6E292C636F6C5370616E3A4A742E6C656E6774682C7374796C65733A7B68616C69676E3A226C656674222C666F6E74';
wwv_flow_imp.g_varchar2_table(734) := '5374796C653A22626F6C64222C66696C6C436F6C6F723A652E6C766C3F68284665286C2C652E6C766C29293A6C727D7D5D292C69722E707573682865292C73722E70757368286E756C6C292C766F69642063722E70757368286E756C6C293B6966282273';
wwv_flow_imp.g_varchar2_table(735) := '756222213D3D652E6B297B76617220743D6E756C6C2C723D6E756C6C3B4A742E666F72456163682866756E6374696F6E28742C6F297B76617220613D5828742C6E2C652E72293B6126262828723D727C7C7B7D295B6F5D3D61297D292C57652E70757368';
wwv_flow_imp.g_varchar2_table(736) := '284A742E6D61702866756E6374696F6E28722C6F297B69662821722E63656C6C2972657475726E206F6528722C652E722C6E293B76617220613D736528722C652E722C6E2C6C293B72657475726E206126262828743D747C7C7B7D295B6F5D3D612C7572';
wwv_flow_imp.g_varchar2_table(737) := '5B6F5D3D4D6174682E6D61782875725B6F5D7C7C302C612E7729292C22227D29292C69722E707573682865292C73722E707573682874292C63722E707573682872297D656C7365204365287965284A742C61722C652E726F77732C506528732C652C6E29';
wwv_flow_imp.g_varchar2_table(738) := '292C4A742E6C656E677468292E666F72456163682866756E6374696F6E2874297B57652E707573682874292C69722E707573682865292C73722E70757368286E756C6C292C63722E70757368286E756C6C297D297D292C4F626A6563742E6B6579732875';
wwv_flow_imp.g_varchar2_table(739) := '72292E666F72456163682866756E6374696F6E2865297B65725B655D2E63656C6C57696474683D4D6174682E6D6178284A745B655D2E77696474687C7C302C75725B655D2B33297D29293B7661722066723D6E756C6C2C64723D676528732E746F74616C';
wwv_flow_imp.g_varchar2_table(740) := '73293B69662864722E6C656E677468262659742E6C656E677468297B7661722070723D732E5F616C6C526F77737C7C59743B66723D4365287965284A742C64722C70722C456528732C6E2C707229292C4A742E6C656E677468297D7661722068723D5974';
wwv_flow_imp.g_varchar2_table(741) := '2E6C656E6774683F66756E6374696F6E2865297B76617220743D652E63617272793B69662821742972657475726E206E756C6C3B76617220723D21303D3D3D743F7B7D3A41727261792E697341727261792874293F7B636F6C733A747D3A742C6E3D6765';
wwv_flow_imp.g_varchar2_table(742) := '28722E636F6C737C7C652E746F74616C73292E66696C7465722866756E6374696F6E2865297B72657475726E2273756D223D3D3D652E666E7D293B72657475726E206E2E6C656E6774683F7B636F6C733A6E2C6C6162656C3A722E6C6162656C7C7C6128';
wwv_flow_imp.g_varchar2_table(743) := '22636172727922292C6C6162656C46726F6D3A722E6C6162656C46726F6D7C7C612822636172727946726F6D22297D3A6E756C6C7D2873293A6E756C6C2C6D723D2E333532382A28732E73697A657C7C69292B322E342C67723D7B7D2C76723D5B5D2C62';
wwv_flow_imp.g_varchar2_table(744) := '723D5B5D2C77723D4E28293B687226262877722E746F703D28766F69642030213D3D77722E746F703F77722E746F703A34302F752E696E7465726E616C2E7363616C65466163746F72292B6D722C77722E626F74746F6D3D34302F752E696E7465726E61';
wwv_flow_imp.g_varchar2_table(745) := '6C2E7363616C65466163746F722B6D72293B7661722078723D7B666F6E7453697A653A732E73697A657C7C692C63656C6C50616464696E673A732E677269643F312E323A2E387D2C79723D696528732C4A74293B696628797226262878722E76616C6967';
wwv_flow_imp.g_varchar2_table(746) := '6E3D7972292C4A742E666F72456163682866756E6374696F6E28652C74297B652E76616C69676E26262865725B745D2E76616C69676E3D652E76616C69676E297D292C732E6772696426262878722E6C696E6557696474683D2E31352C78722E6C696E65';
wwv_flow_imp.g_varchar2_table(747) := '436F6C6F723D6828732E626F72646572436F6C6F727C7C5A6529292C752E6175746F5461626C65287B7374617274593A772C6D617267696E3A77722C686561643A4B742C626F64793A57652C666F6F743A66727C7C766F696420302C726F775061676542';
wwv_flow_imp.g_varchar2_table(748) := '7265616B3A68723F2261766F6964223A766F696420302C64696444726177506167653A68723F66756E6374696F6E2865297B62722E70757368287B706167653A652E706167654E756D6265722C793A652E637572736F722E792C6E3A76722E6C656E6774';
wwv_flow_imp.g_varchar2_table(749) := '687D297D3A766F696420302C73686F77486561643A21313D3D3D732E7265706561744865616465723F22666972737450616765223A22657665727950616765222C73686F77466F6F743A226C61737450616765222C7374796C65733A78722C6865616453';
wwv_flow_imp.g_varchar2_table(750) := '74796C65733A7B66696C6C436F6C6F723A6D2C74657874436F6C6F723A672C68616C69676E3A2263656E746572222C666F6E7453697A653A732E73697A657C7C697D2C666F6F745374796C65733A7B66696C6C436F6C6F723A622C74657874436F6C6F72';
wwv_flow_imp.g_varchar2_table(751) := '3A732E746F74616C73436F6C6F723F6828732E746F74616C73436F6C6F72293A302C666F6E745374796C653A22626F6C64222C68616C69676E3A227269676874227D2C616C7465726E617465526F775374796C65733A732E627265616B42793F7B7D3A7B';
wwv_flow_imp.g_varchar2_table(752) := '66696C6C436F6C6F723A767D2C636F6C756D6E5374796C65733A65722C646964506172736543656C6C3A66756E6374696F6E2865297B69662822626F6479223D3D3D652E73656374696F6E262659742E6C656E677468297B76617220743D69725B652E72';
wwv_flow_imp.g_varchar2_table(753) := '6F772E696E6465785D3B696628742626226865616422213D3D742E6B297B69662822737562223D3D3D742E6B2972657475726E20652E63656C6C2E7374796C65732E66696C6C436F6C6F723D622C766F696428652E63656C6C2E7374796C65732E666F6E';
wwv_flow_imp.g_varchar2_table(754) := '745374796C653D22626F6C6422293B766172206F3D742E722C613D4A745B652E636F6C756D6E2E696E6465785D3B732E627265616B4279262628652E63656C6C2E7374796C65732E66696C6C436F6C6F723D742E6925323D3D3126262131213D3D732E7A';
wwv_flow_imp.g_varchar2_table(755) := '656272613F763A5B3235352C3235352C3235355D292C63725B652E726F772E696E6465785D262663725B652E726F772E696E6465785D5B652E636F6C756D6E2E696E6465785D262621612E636F6C6F72262628652E63656C6C2E7374796C65732E746578';
wwv_flow_imp.g_varchar2_table(756) := '74436F6C6F723D68286C2E6C696E6B29293B76617220693D7128732E726F775374796C652C6E2C6F293B69262628692E66696C6C262628652E63656C6C2E7374796C65732E66696C6C436F6C6F723D6828692E66696C6C29292C692E636F6C6F72262628';
wwv_flow_imp.g_varchar2_table(757) := '652E63656C6C2E7374796C65732E74657874436F6C6F723D6828692E636F6C6F7229292C692E626F6C64262628652E63656C6C2E7374796C65732E666F6E745374796C653D22626F6C642229293B76617220633D6126267128612E63656C6C5374796C65';
wwv_flow_imp.g_varchar2_table(758) := '2C6E2C6F293B63262628632E66696C6C262628652E63656C6C2E7374796C65732E66696C6C436F6C6F723D6828632E66696C6C29292C632E636F6C6F72262628652E63656C6C2E7374796C65732E74657874436F6C6F723D6828632E636F6C6F7229292C';
wwv_flow_imp.g_varchar2_table(759) := '632E626F6C64262628652E63656C6C2E7374796C65732E666F6E745374796C653D22626F6C642229293B76617220753D73725B652E726F772E696E6465785D262673725B652E726F772E696E6465785D5B652E636F6C756D6E2E696E6465785D3B752626';
wwv_flow_imp.g_varchar2_table(760) := '28652E63656C6C2E7374796C65732E6D696E43656C6C4865696768743D4D6174682E6D617828652E63656C6C2E7374796C65732E6D696E43656C6C4865696768747C7C302C752E682B3229292C722626722E70646643656C6C2626722E70646643656C6C';
wwv_flow_imp.g_varchar2_table(761) := '28652C6F2C612C732C6E297D7D7D2C6469644472617743656C6C3A66756E6374696F6E2865297B69662822626F6479223D3D3D652E73656374696F6E297B687226262167725B652E726F772E696E6465785D26262867725B652E726F772E696E6465785D';
wwv_flow_imp.g_varchar2_table(762) := '3D312C69725B652E726F772E696E6465785D262622726F77223D3D3D69725B652E726F772E696E6465785D2E6B262676722E707573682869725B652E726F772E696E6465785D2E7229293B76617220743D73725B652E726F772E696E6465785D26267372';
wwv_flow_imp.g_varchar2_table(763) := '5B652E726F772E696E6465785D5B652E636F6C756D6E2E696E6465785D3B6966284A28752C652E63656C6C2C63725B652E726F772E696E6465785D262663725B652E726F772E696E6465785D5B652E636F6C756D6E2E696E6465785D2C214A745B652E63';
wwv_flow_imp.g_varchar2_table(764) := '6F6C756D6E2E696E6465785D2E63656C6C292C74297B76617220723D4A745B652E636F6C756D6E2E696E6465785D2E616C69676E2C6E3D226C656674223D3D3D723F652E63656C6C2E782B313A227269676874223D3D3D723F652E63656C6C2E782B652E';
wwv_flow_imp.g_varchar2_table(765) := '63656C6C2E77696474682D742E772D313A652E63656C6C2E782B28652E63656C6C2E77696474682D742E77292F322C6F3D4A745B652E636F6C756D6E2E696E6465785D2E76616C69676E7C7C79722C613D22746F70223D3D3D6F3F652E63656C6C2E792B';
wwv_flow_imp.g_varchar2_table(766) := '313A22626F74746F6D223D3D3D6F3F652E63656C6C2E792B652E63656C6C2E6865696768742D742E682D313A652E63656C6C2E792B28652E63656C6C2E6865696768742D742E68292F323B752E616464496D61676528742E696D2E646174612C226A7067';
wwv_flow_imp.g_varchar2_table(767) := '223D3D3D742E696D2E6578743F224A504547223A22504E47222C6E2C612C742E772C742E682C766F696420302C224641535422297D7D7D7D292C6872262662722E6C656E6774683E31297B666F72287661722045723D752E6C6173744175746F5461626C';
wwv_flow_imp.g_varchar2_table(768) := '652C43723D752E696E7465726E616C2E67657443757272656E7450616765496E666F28292E706167654E756D6265722C53723D45722E73657474696E67732E6D617267696E2E6C6566742C54723D45722E636F6C756D6E732E6D61702866756E6374696F';
wwv_flow_imp.g_varchar2_table(769) := '6E2865297B72657475726E20652E77696474687D292C41723D54722E7265647563652866756E6374696F6E28652C74297B72657475726E20652B747D2C30292C7A723D732E73697A657C7C692C4E723D732E746F74616C73436F6C6F723F6828732E746F';
wwv_flow_imp.g_varchar2_table(770) := '74616C73436F6C6F72293A5B302C302C305D2C46723D66756E6374696F6E28652C742C722C6F297B752E736574506167652865292C752E73657446696C6C436F6C6F7228625B305D2C625B315D2C625B325D292C752E726563742853722C742C41722C6D';
wwv_flow_imp.g_varchar2_table(771) := '722C224622292C752E736574466F6E74282268656C766574696361222C22626F6C6422292C752E736574466F6E7453697A65287A72292C752E73657454657874436F6C6F72284E725B305D2C4E725B315D2C4E725B325D293B76617220613D742B6D722F';
wwv_flow_imp.g_varchar2_table(772) := '322B2E333532382A7A722A2E33352C6C3D53723B752E74657874284728722C6E2C7B434F554E543A6F2E6C656E6774687D292C53722B312C61292C4A742E666F72456163682866756E6374696F6E28652C74297B652E636F6C262676652868722E636F6C';
wwv_flow_imp.g_varchar2_table(773) := '732C652E636F6C292626752E746578742843287865286F2C652E636F6C2C2273756D22292C652E666D747C7C226D6F6E657922292C6C2B54725B745D2D312C612C7B616C69676E3A227269676874227D292C6C2B3D54725B745D7D297D2C50723D303B50';
wwv_flow_imp.g_varchar2_table(774) := '723C62722E6C656E6774682D313B50722B2B297B766172206B723D76722E736C69636528302C62725B50725D2E6E293B46722862725B50725D2E706167652C62725B50725D2E792C68722E6C6162656C2C6B72292C46722862725B50722B315D2E706167';
wwv_flow_imp.g_varchar2_table(775) := '652C77722E746F702D6D722C68722E6C6162656C46726F6D2C6B72297D752E73657450616765284372292C752E736574466F6E74282268656C766574696361222C226E6F726D616C22292C752E73657454657874436F6C6F7228302C302C30297D502873';
wwv_flow_imp.g_varchar2_table(776) := '2E6761707C7C33297D7D656C7365202428732C6E292E66696C7465722866756E6374696F6E2865297B72657475726E205728732E7768656E2C6E2C65297D292E736C69636528302C732E656163683F3939393A31292E666F72456163682866756E637469';
wwv_flow_imp.g_varchar2_table(777) := '6F6E2865297B752E6175746F5461626C65287B7374617274593A772C7468656D653A22706C61696E222C6D617267696E3A4E28292C626F64793A5B5B4728732E746578742C6E2C65295D5D2C7374796C65733A7B666F6E7453697A653A732E73697A657C';
wwv_flow_imp.g_varchar2_table(778) := '7C382C666F6E745374796C653A22626F6C64222C63656C6C50616464696E673A312E342C66696C6C436F6C6F723A68285628732E636F6C6F722C6E2C65297C7C222345364543463222297D7D292C502831297D297D656C73657B766172204D723D717428';
wwv_flow_imp.g_varchar2_table(779) := '732C6E293B696628214D722972657475726E3B766172204C723D4D722E6C6162656C3F2E333532382A4D722E7465787453697A652A312E343A303B6B28732C4D722E772C4D722E682B4C722C66756E6374696F6E28652C74297B76617220723D4D722E77';
wwv_flow_imp.g_varchar2_table(780) := '2F4D722E636F6C732C6E3D4D722E682F4D722E726F77732C6F3D68284D722E636F6C6F72293B752E73657446696C6C436F6C6F72286F5B305D2C6F5B315D2C6F5B325D293B666F722876617220613D303B613C4D722E726F77733B612B2B29666F722876';
wwv_flow_imp.g_varchar2_table(781) := '6172206C3D303B6C3C4D722E636F6C733B6C2B2B296966284D722E6461726B286C2C6129297B666F722876617220693D6C3B6C2B313C4D722E636F6C7326264D722E6461726B286C2B312C61293B296C2B2B3B752E7265637428652B692A722C742B612A';
wwv_flow_imp.g_varchar2_table(782) := '6E2C286C2D692B31292A722C6E2B28613C4D722E726F77732D313F2E30323A30292C224622297D4D722E6C6162656C262628752E736574466F6E742822636F7572696572222C226E6F726D616C22292C752E736574466F6E7453697A65284D722E746578';
wwv_flow_imp.g_varchar2_table(783) := '7453697A65292C752E73657454657874436F6C6F72286F5B305D2C6F5B315D2C6F5B325D292C752E74657874284D722E746578742C652B4D722E772F322C742B4D722E682B2E333532382A4D722E7465787453697A652A312E312C7B616C69676E3A2263';
wwv_flow_imp.g_varchar2_table(784) := '656E746572227D292C752E73657454657874436F6C6F7228302C302C3029297D297D656C73657B766172206A723D587428732C6E2C6C293B696628216A722972657475726E3B6B28732C6A722E776D6D2C6A722E686D6D2C66756E6374696F6E28652C74';
wwv_flow_imp.g_varchar2_table(785) := '297B752E616464496D616765286A722E646174612C22504E47222C652C742C6A722E776D6D2C6A722E686D6D2C766F696420302C224641535422297D297D656C73657B766172204F723D447428732C6E293B696628214F722972657475726E3B76617220';
wwv_flow_imp.g_varchar2_table(786) := '44723D497428732C4F72292C49723D226A7067223D3D3D4F722E6578743F224A504547223A22504E47222C52723D5828732C6E2C732E736F757263653F2428732C6E295B305D3A6E756C6C293B6B28732C44722E772C44722E682C66756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(787) := '652C74297B752E616464496D616765284F722E646174612C49722C652C742C44722E772C44722E68292C52722626752E6C696E6B28652C742C44722E772C44722E682C7B75726C3A52727D297D297D7D292C542E746F3D752E696E7465726E616C2E6765';
wwv_flow_imp.g_varchar2_table(788) := '744E756D6265724F66506167657328297D292C4D2E666F72456163682866756E6374696F6E2874297B76617220723D4A7428652C742E637478293B69662872297B752E736574466F6E74282268656C766574696361222C22626F6C6422292C752E736574';
wwv_flow_imp.g_varchar2_table(789) := '466F6E7453697A6528313030293B766172206E3D4B7428722C752E67657454657874576964746828722E74657874292C662C64292C6F3D722E616E676C652A4D6174682E50492F3138302C613D6828722E636F6C6F72293B752E736574466F6E7453697A';
wwv_flow_imp.g_varchar2_table(790) := '65286E293B666F7228766172206C3D752E67657454657874576964746828722E74657874292C693D2E333532382A6E2A2E372C733D662F322D6C2F322A4D6174682E636F73286F292B692F322A4D6174682E73696E286F292C633D642F322B6C2F322A4D';
wwv_flow_imp.g_varchar2_table(791) := '6174682E73696E286F292B692F322A4D6174682E636F73286F292C703D742E66726F6D3B703C3D742E746F3B702B2B29752E736574506167652870292C752E736176654772617068696373537461746528292C752E736574475374617465286E65772075';
wwv_flow_imp.g_varchar2_table(792) := '2E475374617465287B6F7061636974793A722E6F7061636974797D29292C752E73657454657874436F6C6F7228615B305D2C615B315D2C615B325D292C752E7465787428722E746578742C732C632C7B616E676C653A722E616E676C657D292C752E7265';
wwv_flow_imp.g_varchar2_table(793) := '73746F72654772617068696373537461746528293B752E73657454657874436F6C6F7228302C302C30297D7D293B766172204C3D652E666F6F7465722C6A3D752E696E7465726E616C2E6765744E756D6265724F66506167657328292C4F3D745B305D7C';
wwv_flow_imp.g_varchar2_table(794) := '7C7B533A7B7D2C543A7B7D7D2C443D66756E6374696F6E28652C74297B76617220723D4D2E66696C7465722866756E6374696F6E2865297B72657475726E20743E3D652E66726F6D2626743C3D652E746F7D295B305D7C7C7B66726F6D3A312C746F3A6A';
wwv_flow_imp.g_varchar2_table(795) := '7D3B72657475726E20537472696E672865292E7265706C616365282F5C7B444F4350414745535C7D2F672C722E746F2D722E66726F6D2B31292E7265706C616365282F5C7B444F43504147455C7D2F672C742D722E66726F6D2B31297D3B69662853297B';
wwv_flow_imp.g_varchar2_table(796) := '76617220493D70742853292C523D2131213D3D532E6C696E653B4D2E666F72456163682866756E6374696F6E2865297B666F722876617220743D6D7428532C652E637478292C723D652E66726F6D3B723C3D652E746F3B722B2B296966282131213D3D53';
wwv_flow_imp.g_varchar2_table(797) := '2E6669727374506167657C7C72213D3D652E66726F6D297B696628752E736574506167652872292C532E66696C6C297B766172206E3D6828532E66696C6C293B752E73657446696C6C436F6C6F72286E5B305D2C6E5B315D2C6E5B325D292C752E726563';
wwv_flow_imp.g_varchar2_table(798) := '7428302C542C662C412C224622297D766172206F3D702C613D662D702C693D743F68742853293A22223B69662874262628752E616464496D61676528742E696D2E646174612C226A7067223D3D3D742E696D2E6578743F224A504547223A22504E47222C';
wwv_flow_imp.g_varchar2_table(799) := '227269676874223D3D3D693F662D702D742E773A2263656E746572223D3D3D693F28662D742E77292F323A702C542B28412D742E68292F322C742E772C742E68292C227269676874223D3D3D693F613D662D702D742E772D333A226C656674223D3D3D69';
wwv_flow_imp.g_varchar2_table(800) := '2626286F3D702B742E772B3329292C5B226C656674222C2263656E746572222C227269676874225D2E666F72456163682866756E6374696F6E2874297B766172206E3D495B745D3B6966286E2626282263656E74657222213D3D747C7C2263656E746572';
wwv_flow_imp.g_varchar2_table(801) := '22213D3D6929297B766172206C3D442847286E2E746578742C652E637478292E7265706C616365282F5C7B50414745535C7D2F672C6A292E7265706C616365282F5C7B504147455C7D2F672C72292C72292E73706C697428225C6E22292C733D2E333532';
wwv_flow_imp.g_varchar2_table(802) := '382A6E2E73697A652A312E322C633D542B28412D732A6C2E6C656E677468292F322B2E333532382A6E2E73697A652A2E392C643D68286E2E636F6C6F72293B752E736574466F6E74282268656C766574696361222C6E2E626F6C643F22626F6C64223A22';
wwv_flow_imp.g_varchar2_table(803) := '6E6F726D616C22292C752E736574466F6E7453697A65286E2E73697A65292C752E73657454657874436F6C6F7228645B305D2C645B315D2C645B325D292C6C2E666F72456163682866756E6374696F6E28652C72297B752E7465787428652C226C656674';
wwv_flow_imp.g_varchar2_table(804) := '223D3D3D743F6F3A2263656E746572223D3D3D743F662F323A612C632B722A732C7B616C69676E3A747D297D297D7D292C52297B76617220733D6828532E6C696E65436F6C6F727C7C6C2E7072696D617279293B752E73657444726177436F6C6F722873';
wwv_flow_imp.g_varchar2_table(805) := '5B305D2C735B315D2C735B325D292C752E7365744C696E65576964746828532E6C696E6557696474687C7C2E33292C752E6C696E6528702C542B412C662D702C542B41297D7D7D292C752E736574466F6E74282268656C766574696361222C226E6F726D';
wwv_flow_imp.g_varchar2_table(806) := '616C22292C752E73657454657874436F6C6F7228302C302C30292C752E73657444726177436F6C6F7228302C302C30297D6966284C297B666F722876617220553D313B553C3D6A3B552B2B297B752E736574506167652855292C752E736574466F6E7428';
wwv_flow_imp.g_varchar2_table(807) := '2268656C766574696361222C226E6F726D616C22292C752E736574466F6E7453697A65284C2E73697A657C7C37293B76617220423D68286C2E6D75746564293B752E73657454657874436F6C6F7228425B305D2C425B315D2C425B325D293B766172205F';
wwv_flow_imp.g_varchar2_table(808) := '3D66756E6374696F6E2865297B72657475726E2044284728652C4F292E7265706C61636528227B504147457D222C55292E7265706C61636528227B50414745537D222C6A292C55297D3B6966284C2E6C656674297B76617220483D752E73706C69745465';
wwv_flow_imp.g_varchar2_table(809) := '7874546F53697A65285F284C2E6C656674292C2E37382A66293B752E7465787428482C702C642D342D28482E6C656E6774682D31292A284C2E73697A657C7C37292A2E34297D4C2E72696768742626752E74657874285F284C2E7269676874292C662D70';
wwv_flow_imp.g_varchar2_table(810) := '2C642D352C7B616C69676E3A227269676874227D297D752E73657454657874436F6C6F7228302C302C30297D652E7469746C652626752E73657450726F70657274696573287B7469746C653A4728652E7469746C652C4F297D292C66756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(811) := '65297B76617220743D652E696E7465726E616C2E6163726F666F726D506C7567696E2C723D742626742E6163726F466F726D44696374696F6E617279526F6F743B696628722626722E4669656C64732626722E4669656C64732E6C656E67746826262172';
wwv_flow_imp.g_varchar2_table(812) := '2E5F5F6E72297B766172206E3D223C3C202F54797065202F466F6E74202F53756274797065202F5479706531202F42617365466F6E74202F48656C766574696361202F456E636F64696E67202F57696E416E7369456E636F64696E67203E3E222C6F3D65';
wwv_flow_imp.g_varchar2_table(813) := '2E696E7465726E616C2E676574466F6E74282268656C766574696361222C226E6F726D616C22292E69643B722E44413D222F48656C7620222B28652E5F5F6E72466F726D53697A657C7C39292B2220546620302067222C4F626A6563742E646566696E65';
wwv_flow_imp.g_varchar2_table(814) := '50726F706572747928722C224452222C7B656E756D657261626C653A21302C636F6E666967757261626C653A21312C76616C75653A223C3C202F466F6E74203C3C202F48656C7620222B6E2B286F26262248656C7622213D3D6F3F22202F222B6F2B2220';
wwv_flow_imp.g_varchar2_table(815) := '222B6E3A2222292B22202F5A614462203C3C202F54797065202F466F6E74202F53756274797065202F5479706531202F42617365466F6E74202F5A61706644696E6762617473203E3E203E3E203E3E227D292C4F626A6563742E646566696E6550726F70';
wwv_flow_imp.g_varchar2_table(816) := '6572747928722C224E656564417070656172616E636573222C7B656E756D657261626C653A21302C636F6E666967757261626C653A21312C76616C75653A2274727565227D292C722E5F5F6E723D21307D7D2875293B766172205A2C4B2C6E652C61652C';
wwv_flow_imp.g_varchar2_table(817) := '6C653D66756E6374696F6E28652C74297B76617220723D41727261792E6973417272617928652E617070656E64293F652E617070656E643A5B5D3B72657475726E20722E6C656E6774683F742E6D61702866756E6374696F6E2865297B76617220743D5B';
wwv_flow_imp.g_varchar2_table(818) := '5D3B72657475726E20722E666F72456163682866756E6374696F6E2872297B6966287226265728722E7768656E2C652E6374782C6E756C6C2929696628722E75726C297B766172206E3D46745B6B7428722E75726C295D3B6E2626742E70757368286E29';
wwv_flow_imp.g_varchar2_table(819) := '7D656C736520696628722E6669656C64297B766172206F3D722E736F757263653F2428722C652E637478293A5B652E6374782E646F637C7C7B7D5D2C613D537472696E6728722E6669656C64292E746F55707065724361736528293B6F2E666F72456163';
wwv_flow_imp.g_varchar2_table(820) := '682866756E6374696F6E2865297B76617220723D652626655B615D3B722626742E7075736828527428537472696E672872292E7265706C616365282F5E646174613A5B5E2C5D2A2C2F2C2222292E7265706C616365282F5C732B2F672C22222929297D29';
wwv_flow_imp.g_varchar2_table(821) := '7D7D292C7B61667465723A652E746F2C6974656D733A747D7D292E66696C7465722866756E6374696F6E2865297B72657475726E20652E6974656D732E6C656E6774687D293A5B5D7D28652C4D293B72657475726E206C652E6C656E6774683F77696E64';
wwv_flow_imp.g_varchar2_table(822) := '6F772E5044464C6962262677696E646F772E5044464C69622E504446446F63756D656E743F285A3D752E6F75747075742822617272617962756666657222292C4B3D6C652C6E653D77696E646F772E5044464C69622C61653D302C6E652E504446446F63';
wwv_flow_imp.g_varchar2_table(823) := '756D656E742E6C6F6164285A292E7468656E2866756E6374696F6E2865297B76617220743D50726F6D6973652E7265736F6C766528293B72657475726E204B2E666F72456163682866756E6374696F6E2872297B722E6974656D732E666F724561636828';
wwv_flow_imp.g_varchar2_table(824) := '66756E6374696F6E286E297B743D742E7468656E2866756E6374696F6E28297B72657475726E206E652E504446446F63756D656E742E6C6F6164286E2C7B69676E6F7265456E6372797074696F6E3A21307D297D292E7468656E2866756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(825) := '74297B72657475726E20652E636F7079506167657328742C742E67657450616765496E64696365732829297D292E7468656E2866756E6374696F6E2874297B742E666F72456163682866756E6374696F6E2874297B652E696E736572745061676528722E';
wwv_flow_imp.g_varchar2_table(826) := '61667465722B61652C74292C61652B2B7D297D292E63617463682866756E6374696F6E2865297B7468726F77206E6577204572726F7228612822706466417070656E64222C652626652E6D6573736167657C7C6529297D297D297D292C742E7468656E28';
wwv_flow_imp.g_varchar2_table(827) := '66756E6374696F6E28297B72657475726E20652E7361766528297D297D292E7468656E2866756E6374696F6E2865297B72657475726E20652E6275666665722E736C69636528652E627974654F66667365742C652E627974654F66667365742B652E6279';
wwv_flow_imp.g_varchar2_table(828) := '74654C656E677468297D29293A50726F6D6973652E72656A656374286E6577204572726F72286128226C69624C6F6164222C227064662D6C6962222929293A50726F6D6973652E7265736F6C766528752E6F757470757428226172726179627566666572';
wwv_flow_imp.g_varchar2_table(829) := '2229297D66756E6374696F6E2074722865297B72657475726E20537472696E6728652E6C6162656C7C7C652E6E616D65292E7265706C616365282F5C732B2F672C222022292E73756273747228302C3332297D66756E6374696F6E20727228652C742C72';
wwv_flow_imp.g_varchar2_table(830) := '297B766172206E3D7B7374796C653A227468696E222C636F6C6F723A7B617267623A6D286A65297D7D3B652E66696C6C3D7B747970653A227061747465726E222C7061747465726E3A22736F6C6964222C6667436F6C6F723A7B617267623A6D284C6529';
wwv_flow_imp.g_varchar2_table(831) := '7D7D2C652E626F726465723D7B746F703A6E2C6C6566743A6E2C626F74746F6D3A6E2C72696768743A6E7D2C652E70726F74656374696F6E3D7B6C6F636B65643A2121742E726561644F6E6C797D2C652E616C69676E6D656E743D7B766572746963616C';
wwv_flow_imp.g_varchar2_table(832) := '3A742E6C696E65733E313F22746F70223A226D6964646C65222C686F72697A6F6E74616C3A22636865636B626F78223D3D3D742E696E7075743F2263656E746572223A226C656674222C77726170546578743A226D756C74696C696E65223D3D3D742E69';
wwv_flow_imp.g_varchar2_table(833) := '6E7075747D2C22636865636B626F78223D3D3D742E696E7075743F28652E76616C75653D742E636865636B65643F4F653A44652C652E6461746156616C69646174696F6E3D7B747970653A226C697374222C616C6C6F77426C616E6B3A21312C666F726D';
wwv_flow_imp.g_varchar2_table(834) := '756C61653A5B2722E298902CE2989222275D2C73686F774572726F724D6573736167653A21302C6572726F725469746C653A74722874292C6572726F723A22456C696A6120E29890206F20E298922E227D293A28652E76616C75653D22223D3D3D742E76';
wwv_flow_imp.g_varchar2_table(835) := '616C75653F6E756C6C3A742E76616C75652C652E6E756D466D743D2240222C226C697374223D3D3D742E696E7075743F652E6461746156616C69646174696F6E3D7B747970653A226C697374222C616C6C6F77426C616E6B3A21302C666F726D756C6165';
wwv_flow_imp.g_varchar2_table(836) := '3A5B7228742E6F7074696F6E73295D2C73686F774572726F724D6573736167653A21302C6572726F725469746C653A74722874292C6572726F723A6128227069636B4C69737422297D3A742E6D61784C656E677468262628652E6461746156616C696461';
wwv_flow_imp.g_varchar2_table(837) := '74696F6E3D7B747970653A22746578744C656E677468222C6F70657261746F723A226C6573735468616E4F72457175616C222C616C6C6F77426C616E6B3A21302C666F726D756C61653A5B742E6D61784C656E6774685D2C73686F774572726F724D6573';
wwv_flow_imp.g_varchar2_table(838) := '736167653A21302C6572726F725469746C653A74722874292C6572726F723A6128226D61784C656E222C742E6D61784C656E677468297D29292C652E6E616D653D742E6E616D657D66756E6374696F6E206E7228652C742C722C6E297B766172206F3D6E';
wwv_flow_imp.g_varchar2_table(839) := '65772077696E646F772E457863656C4A532E576F726B626F6F6B2C6C3D41742865292C693D7B7D2C633D426528652C6E292C753D526528292C663D5B5D2C643D7B77733A6E756C6C2C6E3A302C7265663A7B7D7D3B6F2E63726561746F723D226E6F7661';
wwv_flow_imp.g_varchar2_table(840) := '5265706F7274223B76617220683D652E786C73782626652E786C73782E7368656574737C7C5B7B6E616D653A652E786C73782626652E786C73782E73686565744E616D657C7C612822736865657422297D5D2C763D777428652C22786C737822292C623D';
wwv_flow_imp.g_varchar2_table(841) := '652E706167657C7C7B7D2C773D7B747970653A227061747465726E222C7061747465726E3A22736F6C6964222C6667436F6C6F723A7B617267623A6D286C2E7072696D617279297D7D3B66756E6374696F6E20782865297B666F722876617220743D4528';
wwv_flow_imp.g_varchar2_table(842) := '65292E7265706C616365282F5B5C5B5C5D5D2F672C2222292E73756273747228302C3331297C7C61282273686565744E22292C723D742C6E3D323B695B722E746F4C6F7765724361736528295D3B29723D742E73756273747228302C33312D537472696E';
wwv_flow_imp.g_varchar2_table(843) := '67286E292E6C656E6774682D31292B225F222B6E2C6E2B2B3B72657475726E20695B722E746F4C6F7765724361736528295D3D21302C727D66756E6374696F6E20542865297B72657475726E7B747970653A227061747465726E222C7061747465726E3A';
wwv_flow_imp.g_varchar2_table(844) := '22736F6C6964222C6667436F6C6F723A7B617267623A6D2865297D7D7D66756E6374696F6E20412865297B76617220743D7B7374796C653A227468696E222C636F6C6F723A7B617267623A6D28657C7C5A65297D7D3B72657475726E7B746F703A742C6C';
wwv_flow_imp.g_varchar2_table(845) := '6566743A742C626F74746F6D3A742C72696768743A747D7D66756E6374696F6E207A2865297B76617220743D652E6A6F696E28222C22293B696628742E6C656E6774683C3D3235302626212F5B2C225D2F2E7465737428652E6A6F696E28222229292972';
wwv_flow_imp.g_varchar2_table(846) := '657475726E2722272B742B2722273B696628642E7265665B745D2972657475726E20642E7265665B745D3B642E77737C7C28642E77733D6F2E616464576F726B7368656574287828226E725F6C697374617322292C7B73746174653A2268696464656E22';
wwv_flow_imp.g_varchar2_table(847) := '7D29293B76617220723D2B2B642E6E3B652E666F72456163682866756E6374696F6E28652C74297B642E77732E67657443656C6C28742B312C72292E76616C75653D657D293B766172206E3D642E77732E676574436F6C756D6E2872292E6C6574746572';
wwv_flow_imp.g_varchar2_table(848) := '3B72657475726E20642E7265665B745D3D2227222B642E77732E6E616D652B22272124222B6E2B2224313A24222B6E2B2224222B652E6C656E6774682C642E7265665B745D7D72657475726E20742E666F72456163682866756E6374696F6E28722C6E29';
wwv_flow_imp.g_varchar2_table(849) := '7B76617220693D742E6C656E6774683E313F225F222B286E2B31293A22223B682E666F72456163682866756E6374696F6E286E297B76617220643D47286E2E6E616D652C72293B4A2626742E6C656E6774683E31262628643D47286E2E6D657267654E61';
wwv_flow_imp.g_varchar2_table(850) := '6D657C7C28682E6C656E6774683E313F227B444F432E444F435F4B45597D20222B6E2E6E616D653A227B444F432E444F435F4B45597D22292C7229293B76617220453D6F2E616464576F726B736865657428782864292C7B7061676553657475703A7B6F';
wwv_flow_imp.g_varchar2_table(851) := '7269656E746174696F6E3A622E6F7269656E746174696F6E7C7C22706F727472616974222C706170657253697A653A66655B537472696E6728622E73697A657C7C226C657474657222292E746F4C6F7765724361736528295D7C7C312C666974546F5061';
wwv_flow_imp.g_varchar2_table(852) := '67653A21302C666974546F57696474683A312C666974546F4865696768743A307D7D292C4E3D6E2E73656374696F6E733F6E2E73656374696F6E732E6D61702866756E6374696F6E2865297B72657475726E226E756D626572223D3D747970656F662065';
wwv_flow_imp.g_varchar2_table(853) := '3F765B655D3A762E66696C7465722866756E6374696F6E2874297B72657475726E20742E69643D3D3D657D295B305D7D292E66696C74657228426F6F6C65616E293A763B4E3D6274287565284E2E66696C7465722866756E6374696F6E2865297B726574';
wwv_flow_imp.g_varchar2_table(854) := '75726E20547428652C72297D29292E66696C7465722866756E6374696F6E2865297B72657475726E2821652E666F726D6174737C7C652E666F726D6174732E696E6465784F662822786C737822293E3D30292626547428652C72297D292C72293B766172';
wwv_flow_imp.g_varchar2_table(855) := '20503D342C4D3D312C4C3D7B7D2C6A3D302C4F3D6E756C6C2C443D6E756C6C2C493D21312C523D66756E6374696F6E2865297B72657475726E20652E7265647563652866756E6374696F6E28652C74297B72657475726E22636F6C756D6E6173223D3D3D';
wwv_flow_imp.g_varchar2_table(856) := '742E747970653F4D6174682E6D617828652C537428742C22786C7378222C722C313030292E7265647563652866756E6374696F6E28652C74297B72657475726E20652B5228742E73656373292B317D2C2D3129293A22677275706F223D3D3D742E747970';
wwv_flow_imp.g_varchar2_table(857) := '653F4D6174682E6D617828652C5228457428742C22786C7378222C722929293A4D6174682E6D617828652C227461626C61223D3D3D742E747970653F746528742C722C2428742C7229292E6C656E6774683A226669636861223D3D3D742E747970653F32';
wwv_flow_imp.g_varchar2_table(858) := '2A28742E636F6C756D6E737C7C33293A22666F726D756C6172696F223D3D3D742E747970653F322A28742E636F6C756D6E737C7C32293A227461726A65746173223D3D3D742E747970653F647428742C722C6C292E6E3A22746578746F223D3D3D742E74';
wwv_flow_imp.g_varchar2_table(859) := '7970657C7C22616C65727461223D3D3D742E747970653F343A32297D2C32297D3B66756E6374696F6E205528652C74297B76617220723D537472696E67286E756C6C3D3D743F22223A74292E6C656E6774683B4C5B652B3D425D3D4D6174682E6D696E28';
wwv_flow_imp.g_varchar2_table(860) := '36302C4D6174682E6D6178284C5B655D7C7C382C722B3229297D4E2E666F72456163682866756E6374696F6E2865297B22636F6C756D6E6173223D3D3D652E74797065262628503D4D6174682E6D617828502C537428652C22786C7378222C722C313030';
wwv_flow_imp.g_varchar2_table(861) := '292E7265647563652866756E6374696F6E28652C74297B72657475726E20652B5228742E73656373292B317D2C2D312929292C227461626C61223D3D3D652E747970652626286A2B2B2C503D4D6174682E6D617828502C746528652C722C2428652C7229';
wwv_flow_imp.g_varchar2_table(862) := '292E6C656E67746829292C226669636861223D3D3D652E74797065262628503D4D6174682E6D617828502C322A28652E636F6C756D6E737C7C332929292C22666F726D756C6172696F223D3D3D652E74797065262628503D4D6174682E6D617828502C32';
wwv_flow_imp.g_varchar2_table(863) := '2A28652E636F6C756D6E737C7C322929292C227461726A65746173223D3D3D652E74797065262628503D4D6174682E6D617828502C647428652C722C6C292E6E29292C22677275706F223D3D3D652E74797065262628503D4D6174682E6D617828502C52';
wwv_flow_imp.g_varchar2_table(864) := '28457428652C22786C7378222C72292929297D293B76617220423D302C483D21313B66756E6374696F6E205A28652C74297B72657475726E20452E67657443656C6C28652C742B42297D66756E6374696F6E204A28652C742C722C6E297B452E6D657267';
wwv_flow_imp.g_varchar2_table(865) := '6543656C6C7328652C742B422C722C6E2B42297D66756E6374696F6E204B28652C74297B76617220723D452E676574526F772865293B722E6865696768743D4D6174682E6D617828722E6865696768747C7C302C74297D66756E6374696F6E2061652865';
wwv_flow_imp.g_varchar2_table(866) := '2C742C722C6E2C61297B766172206C3D6F2E616464496D616765287B6261736536343A652E646174612C657874656E73696F6E3A226A7067223D3D3D652E6578743F226A706567223A22706E67227D293B452E616464496D616765286C2C7B746C3A7B63';
wwv_flow_imp.g_varchar2_table(867) := '6F6C3A422C726F773A4D2D317D2C6578743A7B77696474683A332E37382A742C6865696768743A332E37382A727D2C68797065726C696E6B733A613F7B68797065726C696E6B3A612C746F6F6C7469703A617D3A766F696420307D292C4D2B3D4D617468';
wwv_flow_imp.g_varchar2_table(868) := '2E6365696C28332E37382A722F3230292B286E3F303A31297D66756E6374696F6E20636528652C742C722C6E297B4A284D2C312C4D2C50293B766172206F3D5A284D2C31293B6F2E76616C75653D652C6F2E66696C6C3D742C6F2E666F6E743D722C6F2E';
wwv_flow_imp.g_varchar2_table(869) := '616C69676E6D656E743D7B766572746963616C3A226D6964646C65222C77726170546578743A21307D2C6E26264B284D2C483F4D6174682E6D6178286E2C31352A4D6174682E6365696C28537472696E6728657C7C2222292E6C656E6774682F4D617468';
wwv_flow_imp.g_varchar2_table(870) := '2E6D61782831362C392A502929293A6E292C4D2B2B7D6966284E2E666F72456163682866756E6374696F6E2074286E297B76617220613D6E2E747970653B69662822636F6C756D6E6173223D3D3D61297B76617220633D4D2C663D4D2C643D422C683D50';
wwv_flow_imp.g_varchar2_table(871) := '2C673D302C763D483B72657475726E20483D21302C5374286E2C22786C7378222C722C313030292E666F72456163682866756E6374696F6E2865297B76617220723D5228652E73656373293B423D642B672C503D722C4D3D632C652E736563732E666F72';
wwv_flow_imp.g_varchar2_table(872) := '456163682874292C663D4D6174682E6D617828662C4D292C672B3D722B317D292C423D642C503D682C483D762C766F6964284D3D66297D69662822677275706F223D3D3D61297B76617220623D722C783D693B72657475726E204374286E2C72292E666F';
wwv_flow_imp.g_varchar2_table(873) := '72456163682866756E6374696F6E2865297B723D652E6374782C693D782B652E7375663B766172206F3D4574286E2C22786C7378222C72292C613D4D3B6966286F2E6C656E6774687C7C6E2E7469746C65297B6E2E7469746C65262663652847286E2E74';
wwv_flow_imp.g_varchar2_table(874) := '69746C652C72292C54286E2E7469746C6546696C6C7C7C6C2E7072696D617279292C7B626F6C643A21302C636F6C6F723A7B617267623A6D286E2E7469746C65436F6C6F727C7C6C2E6865616454657874297D7D2C3230292C6F2E666F72456163682874';
wwv_flow_imp.g_varchar2_table(875) := '293B76617220733D4D6174682E6D617828612C4D2D31293B6966286E2E66696C6C29666F722876617220633D613B633C3D733B632B2B29666F722876617220753D313B753C3D503B752B2B297B76617220663D5A28632C75293B662E66696C6C26262270';
wwv_flow_imp.g_varchar2_table(876) := '61747465726E223D3D3D662E66696C6C2E747970657C7C28662E66696C6C3D54286E2E66696C6C29297D6966286E2E626F7264657229666F722876617220643D7B7374796C653A227468696E222C636F6C6F723A7B617267623A6D286E2E626F72646572';
wwv_flow_imp.g_varchar2_table(877) := '436F6C6F727C7C5A65297D7D2C703D613B703C3D733B702B2B29666F722876617220683D313B683C3D503B682B2B29696628703D3D3D617C7C703D3D3D737C7C313D3D3D687C7C683D3D3D50297B76617220673D5A28702C68292C763D6C6528672E626F';
wwv_flow_imp.g_varchar2_table(878) := '726465727C7C7B7D293B703D3D3D61262628762E746F703D64292C703D3D3D73262628762E626F74746F6D3D64292C313D3D3D68262628762E6C6566743D64292C683D3D3D50262628762E72696768743D64292C672E626F726465723D767D4D3D732B31';
wwv_flow_imp.g_varchar2_table(879) := '2B28303D3D3D6E2E6761703F303A31297D7D292C723D622C766F696428693D78297D69662822686561646572223D3D3D61297B7661722075653D6674286E2C6C292C66653D6E2E66696C6C3F542875652E66696C6C293A772C68653D7B617267623A6D28';
wwv_flow_imp.g_varchar2_table(880) := '75652E636F6C6F72297D2C43653D7B626F6C643A21302C73697A653A75652E73697A652C636F6C6F723A68657D2C41653D7B73697A653A6E2E7375627469746C653F75652E73756253697A653A75652E726967687453697A652C636F6C6F723A68657D3B';
wwv_flow_imp.g_varchar2_table(881) := '6E2E666F6E7426262843652E6E616D653D41652E6E616D653D75652E666F6E745B315D292C63652847286E2E7469746C652C72292C66652C43652C4D6174682E6D61782832362C4D6174682E726F756E6428312E382A75652E73697A652929292C286E2E';
wwv_flow_imp.g_varchar2_table(882) := '72696768747C7C6E2E7375627469746C652926266365285B47286E2E7375627469746C652C72292C47286E2E72696768742C72295D2E66696C74657228426F6F6C65616E292E6A6F696E28222020207C20202022292C66652C41652C4D6174682E6D6178';
wwv_flow_imp.g_varchar2_table(883) := '2831362C4D6174682E726F756E6428312E382A41652E73697A652929292C4D2B2B7D656C73652069662822746578746F223D3D3D61296565286E2C72292E666F72456163682866756E6374696F6E2874297B4A284D2C312C4D2C50293B76617220723D5A';
wwv_flow_imp.g_varchar2_table(884) := '284D2C31292C6F3D5128742C7B666F6E743A6E2E666F6E747C7C652E706167652626652E706167652E666F6E742C636F6C6F723A6E2E636F6C6F722C6C696E6B3A6C2E6C696E6B7D293B722E76616C75653D7B72696368546578743A6F2E6D6170286675';
wwv_flow_imp.g_varchar2_table(885) := '6E6374696F6E2865297B72657475726E7B746578743A652E742C666F6E743A7B626F6C643A212821652E622626216E2E626F6C64292C6974616C69633A212821652E692626216E2E6974616C6963292C756E6465726C696E653A652E757C7C766F696420';
wwv_flow_imp.g_varchar2_table(886) := '302C737472696B653A652E737C7C766F696420302C6E616D653A595B652E665D5B315D2C636F6C6F723A652E633F7B617267623A6D28652E63297D3A766F696420302C73697A653A6E2E73697A657C7C31307D7D7D297D3B76617220613D6F2E66696C74';
wwv_flow_imp.g_varchar2_table(887) := '65722866756E6374696F6E2865297B72657475726E20652E687D295B305D3B61262628722E76616C75653D7B746578743A722E76616C75652C68797065726C696E6B3A612E687D292C722E616C69676E6D656E743D7B77726170546578743A21302C7665';
wwv_flow_imp.g_varchar2_table(888) := '72746963616C3A22746F70222C686F72697A6F6E74616C3A226A757374696679223D3D3D6E2E616C69676E3F226A757374696679223A6E2E616C69676E7C7C226C656674227D2C4B284D2C4D6174682E6D61782831352C31352A4D6174682E6365696C28';
wwv_flow_imp.g_varchar2_table(889) := '742E6C656E6774682F28483F4D6174682E6D61782831362C392A50293A313430292929292C4D2B2B7D293B656C736520696628226573706163696F223D3D3D61294D2B2B3B656C73652069662822696D6167656E223D3D3D61297B766172204E653D4474';
wwv_flow_imp.g_varchar2_table(890) := '286E2C72293B6966284E65297B766172204D653D4974286E2C4E65293B6165284E652C4D652E772C4D652E682C21312C58286E2C722C6E2E736F757263653F24286E2C72295B305D3A6E756C6C29297D7D656C736520696628226772616669636F223D3D';
wwv_flow_imp.g_varchar2_table(891) := '3D61297B766172204C653D5874286E2C722C6C293B4C6526266165284C652C4C652E776D6D2C4C652E686D6D297D656C73652069662822636F6469676F223D3D3D61297B766172206A653D7174286E2C72293B6966286A65297B766172204F653D597428';
wwv_flow_imp.g_varchar2_table(892) := '6A65293B6966286165284F652C4F652E776D6D2C4F652E686D6D2C6A652E6C6162656C292C6A652E6C6162656C297B7661722044653D5A284D2C31293B44652E76616C75653D6A652E746578742C44652E666F6E743D7B6E616D653A22436F7572696572';
wwv_flow_imp.g_varchar2_table(893) := '204E6577222C73697A653A6A652E7465787453697A657D2C4D2B3D327D7D7D656C7365206966282273616C746F223D3D3D61294D2B2B3B656C736520696628226669636861223D3D3D61297B7661722049653D24286E2C72295B305D7C7C7B7D2C52653D';
wwv_flow_imp.g_varchar2_table(894) := '6E2E636F6C756D6E737C7C332C42653D313B4B6528286E2E6669656C64737C7C5B5D292E66696C7465722866756E6374696F6E2865297B72657475726E21652E7768656E7C7C5728652E7768656E2C722C4965297D292C5265292E666F72456163682866';
wwv_flow_imp.g_varchar2_table(895) := '756E6374696F6E28652C74297B743E3026264D2B2B3B766172206F3D652E736F6D652866756E6374696F6E2865297B72657475726E21652E656D707479262622746F70223D3D3D6E7428652E662C6E292E706F737D293B652E666F72456163682866756E';
wwv_flow_imp.g_varchar2_table(896) := '6374696F6E2865297B69662821652E656D707479297B76617220743D652E663B42653D312B322A652E636F6C3B76617220612C693D6E7428742C6E292C633D42652B322A652E7370616E2D312C753D6E756C6C2C663D4728742E6C6162656C2C722C4965';
wwv_flow_imp.g_varchar2_table(897) := '293B696628226C656674223D3D3D692E706F73297B696628753D5A284D2C4265292C613D5A284D2C42652B31292C752E76616C75653D617428662C69292C752E666F6E743D6E2E6C6162656C436F6C6F723F7B626F6C643A21302C636F6C6F723A7B6172';
wwv_flow_imp.g_varchar2_table(898) := '67623A6D286E2E6C6162656C436F6C6F72297D7D3A7B626F6C643A21307D2C6E2E6C6162656C46696C6C262628752E66696C6C3D54286E2E6C6162656C46696C6C29292C6E2E76616C7565436F6C6F72262628612E666F6E743D7B636F6C6F723A7B6172';
wwv_flow_imp.g_varchar2_table(899) := '67623A6D286E2E76616C7565436F6C6F72297D7D292C6E2E67726964262628752E626F726465723D612E626F726465723D41286E2E626F72646572436F6C6F72292C752E616C69676E6D656E743D7B766572746963616C3A226D6964646C65222C777261';
wwv_flow_imp.g_varchar2_table(900) := '70546578743A21307D292C28652E7370616E3E317C7C6F292626284A284D2C42652B312C6F3F4D2B313A4D2C63292C6E2E677269642929666F722876617220643D42652B323B643C3D633B642B2B295A284D2C64292E626F726465723D41286E2E626F72';
wwv_flow_imp.g_varchar2_table(901) := '646572436F6C6F72293B6F2626284A284D2C42652C4D2B312C4265292C752E616C69676E6D656E743D7B766572746963616C3A226D6964646C65222C77726170546578743A21307D292C692E7374796C656426266F7428752C692C2131297D656C73657B';
wwv_flow_imp.g_varchar2_table(902) := '76617220683D22746F70223D3D3D692E706F7326266F3F4D2B313A4D2C673D226E6F6E65223D3D3D692E706F7326266F3F4D2B313A683B69662822746F70223D3D3D692E706F73297B28753D5A284D2C426529292E76616C75653D617428662C69292C63';
wwv_flow_imp.g_varchar2_table(903) := '3E426526264A284D2C42652C4D2C63292C6E2E67726964262628752E626F726465723D41286E2E626F72646572436F6C6F7229293B76617220763D747428742C722C4965293B6F7428752C692C21302C762626762E616C69676E297D613D5A28682C4265';
wwv_flow_imp.g_varchar2_table(904) := '292C28633E42657C7C673E682926264A28682C42652C672C63292C6E2E76616C7565436F6C6F72262628612E666F6E743D7B636F6C6F723A7B617267623A6D286E2E76616C7565436F6C6F72297D7D292C6E2E67726964262628612E626F726465723D41';
wwv_flow_imp.g_varchar2_table(905) := '286E2E626F72646572436F6C6F7229297D76617220623D2F5E5C7B5B5E7D7C5D2B5C7D242F2E7465737428742E76616C75657C7C222229262621742E6D61703F5F28722C742E76616C75652E736C69636528312C2D31292C4965293A6E756C6C3B702862';
wwv_flow_imp.g_varchar2_table(906) := '292626215328742E666D74293F28612E76616C75653D622C226D6F6E6579223D3D3D742E666D743F612E6E756D466D743D22232C2323302E3030223A6B28742E666D7429262628612E6E756D466D743D4628742E666D7429292C612E616C69676E6D656E';
wwv_flow_imp.g_varchar2_table(907) := '743D7B686F72697A6F6E74616C3A226C656674227D293A2264617465223D3D3D742E666D742626792862293F28612E76616C75653D792862292C612E6E756D466D743D732E786C2C612E616C69676E6D656E743D7B686F72697A6F6E74616C3A226C6566';
wwv_flow_imp.g_varchar2_table(908) := '74227D293A612E76616C75653D6B6528742C722C4965293B76617220773D5828742C722C4965293B77262628612E76616C75653D7B746578743A537472696E67286B6528742C722C496529292C68797065726C696E6B3A777D2C612E666F6E743D7B756E';
wwv_flow_imp.g_varchar2_table(909) := '6465726C696E653A21302C636F6C6F723A7B617267623A6D286C2E6C696E6B297D7D292C6E2E67726964262628612E616C69676E6D656E743D7B686F72697A6F6E74616C3A226C656674222C766572746963616C3A226D6964646C65222C777261705465';
wwv_flow_imp.g_varchar2_table(910) := '78743A21307D293B76617220783D747428742C722C4965293B69662878297B696628782E626F6C647C7C782E636F6C6F72297B76617220453D7B7D3B4F626A6563742E6B65797328612E666F6E747C7C7B7D292E666F72456163682866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(911) := '2865297B455B655D3D612E666F6E745B655D7D292C782E626F6C64262628452E626F6C643D2130292C782E636F6C6F72262628452E636F6C6F723D7B617267623A6D28782E636F6C6F72297D292C612E666F6E743D457D696628782E616C69676E297B76';
wwv_flow_imp.g_varchar2_table(912) := '617220433D7B7D3B4F626A6563742E6B65797328612E616C69676E6D656E747C7C7B7D292E666F72456163682866756E6374696F6E2865297B435B655D3D612E616C69676E6D656E745B655D7D292C432E686F72697A6F6E74616C3D782E616C69676E2C';
wwv_flow_imp.g_varchar2_table(913) := '612E616C69676E6D656E743D437D782E66696C6C262628612E66696C6C3D5428782E66696C6C29297D226C656674223D3D3D692E706F733F28552842652C66292C313D3D3D652E7370616E2626552842652B312C6B6528742C722C49652929293A313D3D';
wwv_flow_imp.g_varchar2_table(914) := '3D652E7370616E2626552842652B312C537472696E67286B6528742C722C496529292E73756273747228302C343029297D7D292C6F26264D2B2B7D292C4D2B3D327D656C736520696628227461726A65746173223D3D3D6129666F7228766172205F653D';
wwv_flow_imp.g_varchar2_table(915) := '6474286E2C722C6C292C47653D303B47653C5F652E6974656D732E6C656E6774683B47652B3D5F652E6E297B7661722048653D313B5F652E6974656D732E736C6963652847652C47652B5F652E6E292E666F72456163682866756E6374696F6E28652C74';
wwv_flow_imp.g_varchar2_table(916) := '297B76617220723D5A284D2C742B31292C6E3D5A284D2B312C742B31292C6F3D5F652E616363656E743F7B6C6566743A7B7374796C653A22746869636B222C636F6C6F723A7B617267623A6D285F652E616363656E74297D7D7D3A7B7D3B722E76616C75';
wwv_flow_imp.g_varchar2_table(917) := '653D652E6C6162656C2C722E666F6E743D7B73697A653A5F652E6C6162656C53697A652B312C636F6C6F723A7B617267623A6D285F652E6C6162656C436F6C6F72297D7D2C6E2E76616C75653D652E76616C75652C6E2E666F6E743D7B626F6C643A2130';
wwv_flow_imp.g_varchar2_table(918) := '2C73697A653A5F652E73697A652C636F6C6F723A7B617267623A6D28652E636F6C6F727C7C5F652E76616C7565436F6C6F72297D7D2C5B722C6E5D2E666F72456163682866756E6374696F6E2865297B652E66696C6C3D54285F652E66696C6C292C652E';
wwv_flow_imp.g_varchar2_table(919) := '626F726465723D6F2C652E616C69676E6D656E743D7B766572746963616C3A226D6964646C65222C696E64656E743A312C77726170546578743A21307D7D292C5528742B312C652E6C6162656C292C5528742B312C537472696E6728652E76616C756529';
wwv_flow_imp.g_varchar2_table(920) := '2E73756273747228302C3430292B2220202020202022292C48653D4D6174682E6D61782848652C4D6174682E6365696C28537472696E6728652E76616C7565292E6C656E6774682F343029297D292C4B284D2C3136292C4B284D2B312C4D6174682E726F';
wwv_flow_imp.g_varchar2_table(921) := '756E6428312E372A5F652E73697A65292A4865292C4D2B3D337D656C73652069662822666F726D756C6172696F223D3D3D61297B7661722057653D6E2E636F6C756D6E737C7C322C24653D312C56653D5565286E2C722C69293B4B652856652C5765292E';
wwv_flow_imp.g_varchar2_table(922) := '666F72456163682866756E6374696F6E28652C74297B743E3026264D2B2B3B76617220723D652E736F6D652866756E6374696F6E2865297B72657475726E21652E656D707479262622746F70223D3D3D652E662E6C61622E706F737D293B652E666F7245';
wwv_flow_imp.g_varchar2_table(923) := '6163682866756E6374696F6E2865297B69662821652E656D707479297B76617220743D652E662C6E3D742E6C61623B24653D312B322A652E636F6C2C7528742E6E616D65293B766172206F3D24652B322A652E7370616E2D312C613D22636865636B626F';
wwv_flow_imp.g_varchar2_table(924) := '78223D3D3D742E696E7075743F22223A742E76616C75652E6C656E6774683E32303F742E76616C75653A6E6577204172726179283231292E6A6F696E28227822293B696628226C656674223D3D3D6E2E706F73297B766172206C3D5A284D2C2465292C69';
wwv_flow_imp.g_varchar2_table(925) := '3D5A284D2C24652B31293B72657475726E206C2E76616C75653D617428742E6C6162656C2C6E292C6C2E666F6E743D7B626F6C643A21307D2C6C2E616C69676E6D656E743D7B766572746963616C3A742E6C696E65733E313F22746F70223A226D696464';
wwv_flow_imp.g_varchar2_table(926) := '6C65227D2C28652E7370616E3E317C7C722926264A284D2C24652B312C723F4D2B313A4D2C6F292C7226264A284D2C24652C4D2B312C2465292C6E2E7374796C656426266F74286C2C6E2C2131292C727228692C742C7A292C742E6C696E65733E312626';
wwv_flow_imp.g_varchar2_table(927) := '4B28723F4D2B313A4D2C31352A742E6C696E6573292C552824652C742E6C6162656C292C766F696428313D3D3D652E7370616E2626552824652B312C6129297D76617220733D22746F70223D3D3D6E2E706F732626723F4D2B313A4D2C633D226E6F6E65';
wwv_flow_imp.g_varchar2_table(928) := '223D3D3D6E2E706F732626723F4D2B313A733B69662822746F70223D3D3D6E2E706F73297B76617220663D5A284D2C2465293B662E76616C75653D617428742E6C6162656C2C6E292C6F3E246526264A284D2C24652C4D2C6F292C6F7428662C6E2C2130';
wwv_flow_imp.g_varchar2_table(929) := '297D286F3E24657C7C633E732926264A28732C24652C632C6F292C7272285A28732C2465292C742C7A292C742E6C696E65733E3126264B28632C31352A742E6C696E6573292C313D3D3D652E7370616E2626552824652B312C61297D7D292C7226264D2B';
wwv_flow_imp.g_varchar2_table(930) := '2B7D292C56652E6C656E677468262628493D21302C4D2B3D32297D656C73652069662822616C65727461223D3D3D612924286E2C72292E66696C7465722866756E6374696F6E2865297B72657475726E2057286E2E7768656E2C722C65297D292E736C69';
wwv_flow_imp.g_varchar2_table(931) := '636528302C6E2E656163683F3939393A31292E666F72456163682866756E6374696F6E2865297B63652847286E2E746578742C722C65292C542856286E2E636F6C6F722C722C65297C7C222345364543463222292C7B626F6C643A21307D2C3330297D29';
wwv_flow_imp.g_varchar2_table(932) := '2C4D2B2B3B656C736520696628227461626C61223D3D3D61297B7661722071653D24286E2C72293B6966282171652E6C656E67746826262131213D3D6E2E68696465456D7074792626216E2E656D707479546578742972657475726E3B7661722059653D';
wwv_flow_imp.g_varchar2_table(933) := '7465286E2C722C7165293B6966286E2E7469746C65297B4A284D2C312C4D2C59652E6C656E677468293B7661722058653D5A284D2C31293B58652E76616C75653D47286E2E7469746C652C72292C58652E666F6E743D7B626F6C643A21302C636F6C6F72';
wwv_flow_imp.g_varchar2_table(934) := '3A7B617267623A6D286C2E6865616454657874297D7D2C58652E66696C6C3D772C4D2B2B7D7661722051653D4D3B6966286E2E67726F757073297B7661722065743D313B7265286E2C5965292E666F72456163682866756E6374696F6E2865297B652E63';
wwv_flow_imp.g_varchar2_table(935) := '6F6C733E31262621652E67617026264A284D2C65742C4D2C65742B652E636F6C732D31293B76617220743D5A284D2C6574293B696628652E676170297B666F722876617220723D303B723C652E636F6C733B722B2B297B4A284D2C65742B722C4D2B312C';
wwv_flow_imp.g_varchar2_table(936) := '65742B72293B766172206F3D5A284D2C65742B72293B6F2E76616C75653D59655B652E66726F6D2B725D2E6C6162656C2C6F2E66696C6C3D772C6F2E666F6E743D7B626F6C643A21302C636F6C6F723A7B617267623A6D286C2E6865616454657874297D';
wwv_flow_imp.g_varchar2_table(937) := '7D2C6F2E616C69676E6D656E743D7B686F72697A6F6E74616C3A4A652859655B652E66726F6D2B725D2C6E292C766572746963616C3A226D6964646C65222C77726170546578743A21307D2C552865742B722C59655B652E66726F6D2B725D2E6C616265';
wwv_flow_imp.g_varchar2_table(938) := '6C297D65742B3D652E636F6C737D656C736520742E76616C75653D652E6C6162656C7C7C6E756C6C2C742E66696C6C3D772C742E666F6E743D7B626F6C643A21302C636F6C6F723A7B617267623A6D286C2E6865616454657874297D7D2C742E616C6967';
wwv_flow_imp.g_varchar2_table(939) := '6E6D656E743D7B686F72697A6F6E74616C3A2263656E746572222C766572746963616C3A226D6964646C65227D2C65742B3D652E636F6C737D292C4D2B2B7D7661722072743D4D2C6C743D7B7D3B6966286E2E67726F75707326267265286E2C5965292E';
wwv_flow_imp.g_varchar2_table(940) := '666F72456163682866756E6374696F6E2865297B696628652E67617029666F722876617220743D652E66726F6D3B743C652E66726F6D2B652E636F6C733B742B2B296C745B745D3D317D292C59652E666F72456163682866756E6374696F6E28652C7429';
wwv_flow_imp.g_varchar2_table(941) := '7B696628216C745B745D297B76617220723D5A284D2C742B31293B722E76616C75653D652E6C6162656C2C722E66696C6C3D772C722E666F6E743D7B626F6C643A21302C636F6C6F723A7B617267623A6D286C2E6865616454657874297D7D2C722E616C';
wwv_flow_imp.g_varchar2_table(942) := '69676E6D656E743D7B686F72697A6F6E74616C3A4A6528652C6E292C766572746963616C3A226D6964646C65222C77726170546578743A21307D2C5528742B312C652E6C6162656C297D7D292C4D2B2B2C2171652E6C656E6774682972657475726E204A';
wwv_flow_imp.g_varchar2_table(943) := '284D2C312C4D2C59652E6C656E677468292C5A284D2C31292E76616C75653D47286E2E656D707479546578742C72292C5A284D2C31292E666F6E743D7B6974616C69633A21307D2C766F6964284D2B3D32293B7661722069743D4D2C73743D7A65286E2C';
wwv_flow_imp.g_varchar2_table(944) := '7165292C63743D5365286E292C75743D5B5D2C70743D4D6174682E6D617828312C5465286E292E6C656E677468292C68743D21312C6D743D66756E6374696F6E28652C742C722C6F2C612C692C63297B76617220753D79652859652C742C722C6F292C66';
wwv_flow_imp.g_varchar2_table(945) := '3D62652874292C643D66756E6374696F6E2865297B72657475726E20652E66696C6C3D54286C2E746F74616C73292C652E666F6E743D6E2E746F74616C73436F6C6F723F7B626F6C643A21302C636F6C6F723A7B617267623A6D286E2E746F74616C7343';
wwv_flow_imp.g_varchar2_table(946) := '6F6C6F72297D7D3A7B626F6C643A21307D2C657D3B28752E61743E317C7C303D3D3D752E61742926264A28652C312C652C752E61747C7C59652E6C656E677468293B76617220703D64285A28652C3129293B72657475726E20702E76616C75653D6F2C70';
wwv_flow_imp.g_varchar2_table(947) := '2E616C69676E6D656E743D7B686F72697A6F6E74616C3A226C656674227D2C303D3D3D752E61742626652B2B2C59652E666F72456163682866756E6374696F6E286E2C6F297B69662821286F3C752E617429297B766172206C3D64285A28652C6F2B3129';
wwv_flow_imp.g_varchar2_table(948) := '292C703D6E2E636F6C3F766528742C6E2E636F6C293A6E756C6C3B69662870297B76617220683D452E676574436F6C756D6E286F2B312B42292E6C65747465722C6D3D682B612B223A222B682B692C673D786528722C702E636F6C2C702E666E292C763D';
wwv_flow_imp.g_varchar2_table(949) := '226D696E22213D3D702E666E2626226D617822213D3D702E666E7C7C6E756C6C3D3D3D677C7C77652867293F6E756C6C3A792867292C623D6E756C6C3D3D673F6E756C6C3A767C7C2877652867293F4D6174682E726F756E64283130302A4E756D626572';
wwv_flow_imp.g_varchar2_table(950) := '286729292F3130303A537472696E67286729293B6C2E76616C75653D7B666F726D756C613A28633F22535542544F54414C28222B64655B702E666E5D2B222C223A70655B702E666E5D2B222822292B6D2B2229222C726573756C743A627D3B7661722077';
wwv_flow_imp.g_varchar2_table(951) := '3D22636F756E74223D3D3D702E666E3F22232C232330223A763F732E786C3A6B286E2E666D74293F46286E2E666D74293A22232C2323302E3030223B6C2E6E756D466D743D6626266D6528702E666E293F2722272B6D6528702E666E292B272022272B77';
wwv_flow_imp.g_varchar2_table(952) := '3A772C6C2E616C69676E6D656E743D7B686F72697A6F6E74616C3A227269676874227D2C6E756C6C3D3D3D627C7C767C7C55286F2B312C77652862293F4328622C6B286E2E666D7429262622636F756E7422213D3D702E666E3F6E2E666D743A226D6F6E';
wwv_flow_imp.g_varchar2_table(953) := '657922293A62297D7D7D292C652B317D3B73742E666F72456163682866756E6374696F6E2865297B6966282268656164223D3D3D652E6B297B6E2E627265616B50616765262621652E6C766C26262868742626452E676574526F77284D2D31292E616464';
wwv_flow_imp.g_varchar2_table(954) := '50616765427265616B28292C68743D2130292C4A284D2C312C4D2C59652E6C656E677468293B76617220743D5A284D2C31293B72657475726E20742E76616C75653D5065286E2C652C72292C742E666F6E743D7B626F6C643A21307D2C742E66696C6C3D';
wwv_flow_imp.g_varchar2_table(955) := '54284665286C2C652E6C766C29292C766F6964204D2B2B7D69662822737562223D3D3D652E6B2972657475726E204D3D6D74284D2C63742C652E726F77732C5065286E2C652C72292C75745B652E6C766C7C7C305D2C4D2D312C2130292C766F69642875';
wwv_flow_imp.g_varchar2_table(956) := '745B652E6C766C7C7C305D3D6E756C6C293B666F722876617220613D303B613C70743B612B2B296E756C6C213D3D75745B615D2626766F69642030213D3D75745B615D7C7C2875745B615D3D4D293B76617220693D652E722C633D652E692C753D696528';
wwv_flow_imp.g_varchar2_table(957) := '6E2C5965292C663D71286E2E726F775374796C652C722C69293B59652E666F72456163682866756E6374696F6E28652C74297B76617220613D5A284D2C742B31292C643D6E6528652C692C72293B696628652E63656C6C297B76617220683D736528652C';
wwv_flow_imp.g_varchar2_table(958) := '692C722C6C292C673D742B312B423B696628612E76616C75653D6E756C6C2C28652E76616C69676E7C7C7529262628612E616C69676E6D656E743D7B686F72697A6F6E74616C3A652E616C69676E2C766572746963616C3A652E76616C69676E7C7C757D';
wwv_flow_imp.g_varchar2_table(959) := '292C6325323D3D3126262131213D3D6E2E7A65627261262628612E66696C6C3D54286C2E7A6562726129292C68297B76617220763D6F2E616464496D616765287B6261736536343A682E696D2E646174612C657874656E73696F6E3A226A7067223D3D3D';
wwv_flow_imp.g_varchar2_table(960) := '682E696D2E6578743F226A706567223A22706E67227D292C623D5828652C722C69293B452E616464496D61676528762C7B746C3A7B636F6C3A672D312B2E30382C726F773A4D2D312B2E30387D2C6578743A7B77696474683A332E37382A682E772C6865';
wwv_flow_imp.g_varchar2_table(961) := '696768743A332E37382A682E687D2C68797065726C696E6B733A623F7B68797065726C696E6B3A622C746F6F6C7469703A627D3A766F696420307D292C4B284D2C322E3833352A682E682B34292C4C5B675D3D4D6174682E6D696E2836302C4D6174682E';
wwv_flow_imp.g_varchar2_table(962) := '6D6178284C5B675D7C7C382C4D6174682E6365696C28332E37382A682E772F37292B3229297D7D656C73657B76617220773B652E69734E756D2626702864293F28612E76616C75653D642C612E6E756D466D743D6B28773D652E666D74293F462877293A';
wwv_flow_imp.g_varchar2_table(963) := '22696E74223D3D3D773F22232C232330223A226D6F6E6579223D3D3D777C7C2F5E6E756D2F2E7465737428777C7C2222293F22232C2323302E222B6E657720417272617928312A2828777C7C2222292E73706C697428223A22295B315D7C7C32292B3129';
wwv_flow_imp.g_varchar2_table(964) := '2E6A6F696E28223022293A2247656E6572616C22293A226461746522213D3D652E666D742626224441544522213D3D286E2E5F74797065737C7C722E545B537472696E67286E2E736F75726365292E746F55707065724361736528295D7C7C7B7D295B65';
wwv_flow_imp.g_varchar2_table(965) := '2E636F6C5D7C7C21792864293F612E76616C75653D6E756C6C3D3D643F6E756C6C3A5328652E666D7429262621652E6D61703F4328642C652E666D74293A537472696E672864293A28612E76616C75653D792864292C612E6E756D466D743D732E786C29';
wwv_flow_imp.g_varchar2_table(966) := '2C612E616C69676E6D656E743D652E76616C69676E7C7C753F7B686F72697A6F6E74616C3A652E616C69676E2C766572746963616C3A652E76616C69676E7C7C757D3A7B686F72697A6F6E74616C3A652E616C69676E7D3B76617220783D7128652E6365';
wwv_flow_imp.g_varchar2_table(967) := '6C6C5374796C652C722C69297C7C663B782626782E66696C6C3F612E66696C6C3D5428782E66696C6C293A6325323D3D3126262131213D3D6E2E7A65627261262628612E66696C6C3D54286C2E7A6562726129293B76617220413D7B7D3B28652E626F6C';
wwv_flow_imp.g_varchar2_table(968) := '647C7C782626782E626F6C6429262628412E626F6C643D2130292C28782626782E636F6C6F727C7C652E636F6C6F7229262628412E636F6C6F723D7B617267623A6D28782626782E636F6C6F727C7C652E636F6C6F72297D292C28412E626F6C647C7C41';
wwv_flow_imp.g_varchar2_table(969) := '2E636F6C6F7229262628612E666F6E743D41293B766172207A3D5828652C722C69293B7A26266E756C6C213D6426262222213D3D64262628612E76616C75653D7B746578743A537472696E67286F6528652C692C7229292C68797065726C696E6B3A7A7D';
wwv_flow_imp.g_varchar2_table(970) := '2C612E666F6E743D7B626F6C643A412E626F6C642C756E6465726C696E653A21302C636F6C6F723A412E636F6C6F727C7C7B617267623A6D286C2E6C696E6B297D7D292C5528742B312C652E69734E756D3F4328642C652E666D74293A64297D7D292C4D';
wwv_flow_imp.g_varchar2_table(971) := '2B2B7D293B7661722067743D4D2D312C76743D6765286E2E746F74616C73293B69662876742E6C656E6774682626284D3D6D74284D2C76742C71652C4565286E2C722C7165292C69742C4D2D312C21216E2E627265616B427929292C6E2E677269642966';
wwv_flow_imp.g_varchar2_table(972) := '6F72287661722062743D41286E2E626F72646572436F6C6F72292C77743D51653B77743C4D3B77742B2B29666F72287661722078743D313B78743C3D59652E6C656E6774683B78742B2B295A2877742C7874292E626F726465723D62743B31213D3D6A7C';
wwv_flow_imp.g_varchar2_table(973) := '7C6E2E627265616B42797C7C487C7C28443D7B66726F6D3A7B726F773A72742C636F6C756D6E3A317D2C746F3A7B726F773A67742C636F6C756D6E3A59652E6C656E6774687D7D2C4E2E696E6465784F66286E293C3D312626284F3D727429292C4D2B2B';
wwv_flow_imp.g_varchar2_table(974) := '7D7D292C4F626A6563742E6B657973284C292E666F72456163682866756E6374696F6E2865297B452E676574436F6C756D6E282B65292E77696474683D4C5B655D7D292C44262628452E6175746F46696C7465723D44292C4F262628452E76696577733D';
wwv_flow_imp.g_varchar2_table(975) := '5B7B73746174653A2266726F7A656E222C7953706C69743A4F7D5D292C492626632E70726F746563742626662E7075736828452E70726F7465637428632E70617373776F72642C7B73656C6563744C6F636B656443656C6C733A21302C73656C65637455';
wwv_flow_imp.g_varchar2_table(976) := '6E6C6F636B656443656C6C733A21302C666F726D6174436F6C756D6E733A21302C666F726D6174526F77733A21307D29292C652E666F6F746572262628452E686561646572466F6F7465722E6F6464466F6F7465723D22264C2638222B4728652E666F6F';
wwv_flow_imp.g_varchar2_table(977) := '7465722E6C6566742C72292E7265706C616365282F262F672C22262622292E73756273747228302C323030292B2226522638222B612822786C506167652229292C652E706167654865616465722626226F626A656374223D3D747970656F6620652E7061';
wwv_flow_imp.g_varchar2_table(978) := '6765486561646572297B7661722068653D707428652E70616765486561646572292C43653D22223B5B5B226C656674222C22264C225D2C5B2263656E746572222C222643225D2C5B227269676874222C222652225D5D2E666F72456163682866756E6374';
wwv_flow_imp.g_varchar2_table(979) := '696F6E2865297B76617220743D68655B655B305D5D3B69662874297B766172206E3D4728742E746578742C72292E7265706C616365282F262F672C22262622292E7265706C616365282F5C7B28444F43293F50414745535C7D2F672C22264E22292E7265';
wwv_flow_imp.g_varchar2_table(980) := '706C616365282F5C7B28444F43293F504147455C7D2F672C22265022292E73756273747228302C3830293B43652B3D655B315D2B2226222B4D6174682E726F756E6428742E73697A65292B28742E636F6C6F722626222330303030303022213D3D742E63';
wwv_flow_imp.g_varchar2_table(981) := '6F6C6F723F22264B222B6728742E636F6C6F72293A2222292B28742E626F6C643F222642222B6E2B222642223A6E297D7D292C4365262628452E686561646572466F6F7465722E6F64644865616465723D4365292C21313D3D3D652E7061676548656164';
wwv_flow_imp.g_varchar2_table(982) := '65722E666972737450616765262628452E686561646572466F6F7465722E646966666572656E7446697273743D21302C452E686561646572466F6F7465722E6F6464466F6F746572262628452E686561646572466F6F7465722E6669727374466F6F7465';
wwv_flow_imp.g_varchar2_table(983) := '723D452E686561646572466F6F7465722E6F6464466F6F74657229297D7D297D292C4765286529262666756E6374696F6E2865297B76617220743D652E646566696E65644E616D65732C723D7426264F626A6563742E6765744F776E50726F7065727479';
wwv_flow_imp.g_varchar2_table(984) := '44657363726970746F72284F626A6563742E67657450726F746F747970654F662874292C226D6F64656C22293B722626722E676574262621742E5F5F6E722626284F626A6563742E646566696E6550726F706572747928742C226D6F64656C222C7B636F';
wwv_flow_imp.g_varchar2_table(985) := '6E666967757261626C653A21302C6765743A66756E6374696F6E28297B72657475726E20722E6765742E63616C6C2874686973292E6D61702866756E6374696F6E2865297B72657475726E7B6E616D653A652E6E616D652C72616E6765733A652E72616E';
wwv_flow_imp.g_varchar2_table(986) := '6765732E6D61702866756E6374696F6E2865297B76617220743D2F5E285B5E27215D2B2921282E2B29242F2E657865632865293B72657475726E20743F2227222B745B315D2B222721222B745B325D3A657D297D7D297D2C7365743A66756E6374696F6E';
wwv_flow_imp.g_varchar2_table(987) := '2865297B722E7365742E63616C6C28746869732C65297D7D292C742E5F5F6E723D2130297D286F292C662E6C656E6774683F50726F6D6973652E616C6C2866292E7468656E2866756E6374696F6E28297B72657475726E206F2E786C73782E7772697465';
wwv_flow_imp.g_varchar2_table(988) := '42756666657228297D293A6F2E786C73782E777269746542756666657228297D766172206F723D7B6C65747465723A5B31323234302C31353834305D2C6C6567616C3A5B31323234302C32303136305D2C61343A5B31313930362C31363833385D2C6133';
wwv_flow_imp.g_varchar2_table(989) := '3A5B31363833382C32333831315D2C61353A5B383339312C31313930365D2C62353A5B393937392C31343137355D2C7461626C6F69643A5B31353834302C32343438305D2C6578656375746976653A5B31303434302C31353132305D7D3B766172206172';
wwv_flow_imp.g_varchar2_table(990) := '3D7B227B504147457D223A2243555252454E54222C227B50414745537D223A22544F54414C5F5041474553222C227B444F43504147457D223A2243555252454E54222C227B444F4350414745537D223A22544F54414C5F50414745535F494E5F53454354';
wwv_flow_imp.g_varchar2_table(991) := '494F4E227D3B66756E6374696F6E206C7228652C742C72297B766172206E3D77696E646F772E646F63782C6F3D5B5D3B72657475726E204728652C74292E73706C6974282F285C7B283F3A444F43293F50414745533F5C7D292F292E666F724561636828';
wwv_flow_imp.g_varchar2_table(992) := '66756E6374696F6E2865297B61725B655D3F6F2E70757368286E6577206E2E5465787452756E287B6368696C6472656E3A5B6E2E506167654E756D6265725B61725B655D5D5D2C73697A653A722E73697A652C636F6C6F723A722E636F6C6F722C626F6C';
wwv_flow_imp.g_varchar2_table(993) := '643A722E626F6C647C7C766F696420307D29293A6526266F2E70757368286E6577206E2E5465787452756E287B746578743A652C73697A653A722E73697A652C636F6C6F723A722E636F6C6F722C626F6C643A722E626F6C647C7C766F696420307D2929';
wwv_flow_imp.g_varchar2_table(994) := '7D292C6F7D66756E6374696F6E20697228652C742C72297B766172206E3D77696E646F772E646F63782C6F3D5B5D2C613D4D6174682E726F756E6428322A28652E73697A657C7C3729292C6C3D6728722E6D75746564293B66756E6374696F6E20692865';
wwv_flow_imp.g_varchar2_table(995) := '297B72657475726E206C7228652C742C7B73697A653A612C636F6C6F723A6C7D297D72657475726E20652E6C65667426266F2E70757368286E6577206E2E506172616772617068287B6368696C6472656E3A6928652E6C656674297D29292C652E726967';
wwv_flow_imp.g_varchar2_table(996) := '687426266F2E70757368286E6577206E2E506172616772617068287B616C69676E6D656E743A6E2E416C69676E6D656E74547970652E52494748542C6368696C6472656E3A6928652E7269676874297D29292C6F2E6C656E6774683F6F3A5B6E6577206E';
wwv_flow_imp.g_varchar2_table(997) := '2E506172616772617068287B6368696C6472656E3A5B5D7D295D7D7661722073723D22E29FA64E52463A223B66756E6374696F6E2063722865297B72657475726E20537472696E672865292E7265706C616365282F262F672C2226616D703B22292E7265';
wwv_flow_imp.g_varchar2_table(998) := '706C616365282F3C2F672C22266C743B22292E7265706C616365282F3E2F672C222667743B22292E7265706C616365282F222F672C222671756F743B22297D66756E6374696F6E20757228652C74297B696628653D652E7265706C616365282F3C773A64';
wwv_flow_imp.g_varchar2_table(999) := '6F63756D656E7450726F74656374696F6E5B5E3E5D2A5C2F3E2F672C2222292C21742E70726F746563742972657475726E20653B76617220723D273C773A646F63756D656E7450726F74656374696F6E20773A656469743D22666F726D732220773A656E';
wwv_flow_imp.g_varchar2_table(1000) := '666F7263656D656E743D223122273B696628742E70617373776F7264297B766172206E3D66756E6374696F6E2865297B76617220743D6E65772055696E743841727261792865292C723D22756E646566696E656422213D747970656F662077696E646F77';
wwv_flow_imp.g_varchar2_table(1001) := '26262877696E646F772E63727970746F7C7C77696E646F772E6D7343727970746F293B696628722626722E67657452616E646F6D56616C75657329722E67657452616E646F6D56616C7565732874293B656C736520666F7228766172206E3D303B6E3C65';
wwv_flow_imp.g_varchar2_table(1002) := '3B6E2B2B29745B6E5D3D4D6174682E666C6F6F72283235362A4D6174682E72616E646F6D2829293B72657475726E20747D283136292C6F3D3165353B722B3D2720773A637279707450726F7669646572547970653D227273614145532220773A63727970';
wwv_flow_imp.g_varchar2_table(1003) := '74416C676F726974686D436C6173733D22686173682220773A6372797074416C676F726974686D547970653D2274797065416E792220773A6372797074416C676F726974686D5369643D2231342220773A63727970745370696E436F756E743D22272B6F';
wwv_flow_imp.g_varchar2_table(1004) := '2B272220773A686173683D22272B4C7428596528742E70617373776F72642C6E2C6F29292B272220773A73616C743D22272B4C74286E292B2722277D722B3D222F3E223B76617220613D5B223C773A6576656E416E644F646448656164657273222C223C';
wwv_flow_imp.g_varchar2_table(1005) := '773A636F6D706174222C223C2F773A73657474696E67733E225D2E6D61702866756E6374696F6E2874297B72657475726E20652E696E6465784F662874297D292E66696C7465722866756E6374696F6E2865297B72657475726E20653E3D307D295B305D';
wwv_flow_imp.g_varchar2_table(1006) := '3B72657475726E20652E73756273747228302C61292B722B652E7375627374722861297D66756E6374696F6E20667228652C742C72297B72657475726E20722E70726F746563742626722E70617373776F72642626596528722E70617373776F72642C6E';
wwv_flow_imp.g_varchar2_table(1007) := '65772055696E74384172726179283136292C30292C77696E646F772E4A535A69702E6C6F61644173796E632865292E7468656E2866756E6374696F6E2865297B72657475726E2050726F6D6973652E616C6C285B652E66696C652822776F72642F646F63';
wwv_flow_imp.g_varchar2_table(1008) := '756D656E742E786D6C22292E6173796E632822737472696E6722292C652E66696C652822776F72642F73657474696E67732E786D6C22292E6173796E632822737472696E6722295D292E7468656E2866756E6374696F6E286E297B766172206F3D302C6C';
wwv_flow_imp.g_varchar2_table(1009) := '3D6E65772052656745787028273C773A723E283C773A7250723E283F3A283F213C2F773A7250723E295B5C5C735C5C535D292A3C2F773A7250723E293F3C773A7420786D6C3A73706163653D227072657365727665223EE29FA64E52463A285C5C642B29';
wwv_flow_imp.g_varchar2_table(1010) := 'E29FA73C2F773A743E3C2F773A723E272C226722292C693D6E5B305D2E7265706C616365286C2C66756E6374696F6E28652C722C6E297B72657475726E206F2B2B2C66756E6374696F6E28652C742C72297B766172206E3D273C773A616C69617320773A';
wwv_flow_imp.g_varchar2_table(1011) := '76616C3D22272B637228652E6C6162656C7C7C652E6E616D65292B27222F3E3C773A74616720773A76616C3D22272B637228652E6E616D65292B27222F3E3C773A696420773A76616C3D22272B742B27222F3E272B28652E726561644F6E6C793F273C77';
wwv_flow_imp.g_varchar2_table(1012) := '3A6C6F636B20773A76616C3D22736474436F6E74656E744C6F636B6564222F3E273A2222293B69662822636865636B626F78223D3D3D652E696E707574297B766172206F3D722E7265706C616365282F3C773A72466F6E74735B5E3E5D2A5C2F3E2F2C22';
wwv_flow_imp.g_varchar2_table(1013) := '22292E7265706C61636528223C773A7250723E222C273C773A7250723E3C773A72466F6E747320773A61736369693D224D5320476F746869632220773A65617374417369613D224D5320476F746869632220773A68416E73693D224D5320476F74686963';
wwv_flow_imp.g_varchar2_table(1014) := '2220773A63733D224D5320476F74686963222F3E27293B72657475726E223C773A7364743E3C773A73647450723E222B6F2B6E2B273C7731343A636865636B626F783E3C7731343A636865636B6564207731343A76616C3D22272B28652E636865636B65';
wwv_flow_imp.g_varchar2_table(1015) := '643F313A30292B27222F3E3C7731343A636865636B65645374617465207731343A76616C3D223236313222207731343A666F6E743D224D5320476F74686963222F3E3C7731343A756E636865636B65645374617465207731343A76616C3D223236313022';
wwv_flow_imp.g_varchar2_table(1016) := '207731343A666F6E743D224D5320476F74686963222F3E3C2F7731343A636865636B626F783E3C2F773A73647450723E3C773A736474436F6E74656E743E3C773A723E272B6F2B223C773A743E222B28652E636865636B65643F4F653A4465292B223C2F';
wwv_flow_imp.g_varchar2_table(1017) := '773A743E3C2F773A723E3C2F773A736474436F6E74656E743E3C2F773A7364743E227D76617220613D21652E76616C75652C6C3D652E76616C75657C7C652E706C616365686F6C6465727C7C28226C697374223D3D3D652E696E7075743F22456C696A61';
wwv_flow_imp.g_varchar2_table(1018) := '20756E20656C656D656E746F2E223A6E65772041727261792839292E6A6F696E2822E280822229293B72657475726E223C773A7364743E3C773A73647450723E222B722B6E2B28613F223C773A73686F77696E67506C634864722F3E223A2222292B2822';
wwv_flow_imp.g_varchar2_table(1019) := '6C697374223D3D3D652E696E7075743F223C773A64726F70446F776E4C6973743E222B652E6F7074696F6E732E6D61702866756E6374696F6E2865297B72657475726E273C773A6C6973744974656D20773A646973706C6179546578743D22272B637228';
wwv_flow_imp.g_varchar2_table(1020) := '65292B272220773A76616C75653D22272B63722865292B27222F3E277D292E6A6F696E282222292B223C2F773A64726F70446F776E4C6973743E223A223C773A74657874222B28226D756C74696C696E65223D3D3D652E696E7075743F2720773A6D756C';
wwv_flow_imp.g_varchar2_table(1021) := '74694C696E653D223122273A2222292B222F3E22292B223C2F773A73647450723E3C773A736474436F6E74656E743E3C773A723E222B722B537472696E67286C292E73706C6974282F5C723F5C6E2F292E6D61702866756E6374696F6E2865297B726574';
wwv_flow_imp.g_varchar2_table(1022) := '75726E273C773A7420786D6C3A73706163653D227072657365727665223E272B63722865292B223C2F773A743E227D292E6A6F696E28223C773A62722F3E22292B223C2F773A723E3C2F773A736474436F6E74656E743E3C2F773A7364743E227D28745B';
wwv_flow_imp.g_varchar2_table(1023) := '2B6E5D2C3165332B4E756D626572286E292C727C7C223C773A7250723E3C2F773A7250723E22297D293B6966286F213D3D742E6C656E677468297468726F77206E6577204572726F7228612822776F72644669656C6473222C6F2C742E6C656E67746829';
wwv_flow_imp.g_varchar2_table(1024) := '293B72657475726E20652E66696C652822776F72642F646F63756D656E742E786D6C222C69292C652E66696C652822776F72642F73657474696E67732E786D6C222C7572286E5B315D2C7229292C652E67656E65726174654173796E63287B747970653A';
wwv_flow_imp.g_varchar2_table(1025) := '226172726179627566666572222C636F6D7072657373696F6E3A224445464C415445222C636F6D7072657373696F6E4F7074696F6E733A7B6C6576656C3A367D7D297D297D297D66756E6374696F6E20647228652C742C72297B766172206E2C6F3D7769';
wwv_flow_imp.g_varchar2_table(1026) := '6E646F772E646F63782C613D41742865292C6C3D652E706167657C7C7B7D2C693D5B5D2C733D526528292C633D286E3D6C2E73697A652C41727261792E69734172726179286E292626323D3D3D6E2E6C656E67746826266E5B305D3E3026266E5B315D3E';
wwv_flow_imp.g_varchar2_table(1027) := '303F5B4D6174682E726F756E642835362E363932392A4D6174682E6D696E286E5B305D2C6E5B315D29292C4D6174682E726F756E642835362E363932392A4D6174682E6D6178286E5B305D2C6E5B315D29295D3A6F725B537472696E67286E7C7C226C65';
wwv_flow_imp.g_varchar2_table(1028) := '7474657222292E746F4C6F7765724361736528295D7C7C6F722E6C6574746572292C753D226C616E647363617065223D3D3D6C2E6F7269656E746174696F6E2C663D4D6174682E726F756E642835362E372A286C2E6D617267696E7C7C31322E3729292C';
wwv_flow_imp.g_varchar2_table(1029) := '643D28753F635B315D3A635B305D292D322A662C703D7B7374796C653A6F2E426F726465725374796C652E4E4F4E452C73697A653A302C636F6C6F723A22464646464646227D2C683D7B746F703A702C626F74746F6D3A702C6C6566743A702C72696768';
wwv_flow_imp.g_varchar2_table(1030) := '743A702C696E73696465486F72697A6F6E74616C3A702C696E73696465566572746963616C3A707D2C6D3D7B7374796C653A6F2E426F726465725374796C652E53494E474C452C73697A653A322C636F6C6F723A22424643394434227D2C763D7B746F70';
wwv_flow_imp.g_varchar2_table(1031) := '3A6D2C626F74746F6D3A6D2C6C6566743A6D2C72696768743A6D2C696E73696465486F72697A6F6E74616C3A6D2C696E73696465566572746963616C3A6D7D3B66756E6374696F6E20622865297B69662821652972657475726E20763B76617220743D7B';
wwv_flow_imp.g_varchar2_table(1032) := '7374796C653A6F2E426F726465725374796C652E53494E474C452C73697A653A322C636F6C6F723A672865297D3B72657475726E7B746F703A742C626F74746F6D3A742C6C6566743A742C72696768743A742C696E73696465486F72697A6F6E74616C3A';
wwv_flow_imp.g_varchar2_table(1033) := '742C696E73696465566572746963616C3A747D7D76617220773D4D6174682E726F756E6428322A28612E666F6E7453697A657C7C3729293B66756E6374696F6E207828652C74297B72657475726E20743D747C7C7B7D2C6E6577206F2E5465787452756E';
wwv_flow_imp.g_varchar2_table(1034) := '287B746578743A537472696E67286E756C6C3D3D653F22223A65292C626F6C643A2121742E626F6C642C6974616C6963733A2121742E6974616C69632C756E6465726C696E653A742E756E6465726C696E653F7B7D3A766F696420302C73697A653A742E';
wwv_flow_imp.g_varchar2_table(1035) := '73697A657C7C772C636F6C6F723A742E636F6C6F723F6728742E636F6C6F72293A766F696420302C666F6E743A742E666F6E747C7C2243616C69627269227D297D66756E6374696F6E207928652C74297B76617220723D7828652C743D747C7C7B7D293B';
wwv_flow_imp.g_varchar2_table(1036) := '696628742E6C696E6B26262222213D3D537472696E67286E756C6C3D3D653F22223A6529297B766172206E3D6C652874293B6E2E756E6465726C696E653D21302C6E2E636F6C6F723D742E6C696E6B436F6C6F727C7C742E636F6C6F727C7C612E6C696E';
wwv_flow_imp.g_varchar2_table(1037) := '6B2C723D6E6577206F2E45787465726E616C48797065726C696E6B287B6C696E6B3A742E6C696E6B2C6368696C6472656E3A5B7828652C6E295D7D297D72657475726E206E6577206F2E506172616772617068287B6368696C6472656E3A5B725D2C7370';
wwv_flow_imp.g_varchar2_table(1038) := '6163696E673A7B6265666F72653A302C61667465723A307D2C616C69676E6D656E743A227269676874223D3D3D742E616C69676E3F6F2E416C69676E6D656E74547970652E52494748543A2263656E746572223D3D3D742E616C69676E3F6F2E416C6967';
wwv_flow_imp.g_varchar2_table(1039) := '6E6D656E74547970652E43454E5445523A6F2E416C69676E6D656E74547970652E4C4546547D297D66756E6374696F6E204528652C74297B76617220723D766F69642030213D3D28743D747C7C7B7D292E7061643F742E7061643A33303B72657475726E';
wwv_flow_imp.g_varchar2_table(1040) := '206E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B7928652C74295D2C636F6C756D6E5370616E3A742E7370616E2C6D617267696E733A7B746F703A722C626F74746F6D3A722C6C6566743A36302C72696768743A36307D2C76657274';
wwv_flow_imp.g_varchar2_table(1041) := '6963616C416C69676E3A742E6D6964646C657C7C226D6964646C65223D3D3D742E76616C69676E3F6F2E566572746963616C416C69676E2E43454E5445523A22626F74746F6D223D3D3D742E76616C69676E3F6F2E566572746963616C416C69676E2E42';
wwv_flow_imp.g_varchar2_table(1042) := '4F54544F4D3A22746F70223D3D3D742E76616C69676E3F6F2E566572746963616C416C69676E2E544F503A766F696420302C73686164696E673A742E66696C6C3F7B747970653A6F2E53686164696E67547970652E434C4541522C636F6C6F723A226175';
wwv_flow_imp.g_varchar2_table(1043) := '746F222C66696C6C3A6728742E66696C6C297D3A766F696420307D297D66756E6374696F6E204328297B72657475726E206E6577206F2E506172616772617068287B6368696C6472656E3A5B5D2C73706163696E673A7B6265666F72653A36302C616674';
wwv_flow_imp.g_varchar2_table(1044) := '65723A36307D7D297D66756E6374696F6E205328652C742C72297B72657475726E206E6577206F2E506172616772617068287B6368696C6472656E3A5B7828652C7B626F6C643A742E626F6C642C73697A653A742E73697A653F4D6174682E726F756E64';
wwv_flow_imp.g_varchar2_table(1045) := '28322A742E73697A65293A31342C636F6C6F723A742E636F6C6F727D295D2C73706163696E673A7B6265666F72653A302C61667465723A32307D2C616C69676E6D656E743A227269676874223D3D3D723F6F2E416C69676E6D656E74547970652E524947';
wwv_flow_imp.g_varchar2_table(1046) := '48543A2263656E746572223D3D3D723F6F2E416C69676E6D656E74547970652E43454E5445523A6F2E416C69676E6D656E74547970652E4C4546542C73686164696E673A742E66696C6C3F7B747970653A6F2E53686164696E67547970652E434C454152';
wwv_flow_imp.g_varchar2_table(1047) := '2C636F6C6F723A226175746F222C66696C6C3A6728742E66696C6C297D3A766F696420307D297D66756E6374696F6E205428652C742C722C6E2C612C6C297B76617220693D6E6577206F2E496D61676552756E287B747970653A226A7067223D3D3D652E';
wwv_flow_imp.g_varchar2_table(1048) := '6578743F226A7067223A22706E67222C646174613A652E6275662C7472616E73666F726D6174696F6E3A7B77696474683A4D6174682E726F756E6428332E37382A74292C6865696768743A4D6174682E726F756E6428332E37382A72297D7D293B726574';
wwv_flow_imp.g_varchar2_table(1049) := '75726E206E6577206F2E506172616772617068287B616C69676E6D656E743A227269676874223D3D3D6E2E616C69676E3F6F2E416C69676E6D656E74547970652E52494748543A2263656E746572223D3D3D6E2E616C69676E3F6F2E416C69676E6D656E';
wwv_flow_imp.g_varchar2_table(1050) := '74547970652E43454E5445523A6F2E416C69676E6D656E74547970652E4C4546542C73706163696E673A7B61667465723A766F69642030213D3D613F613A4D6174682E726F756E642835362E372A28766F69642030213D3D6E2E6761703F6E2E6761703A';
wwv_flow_imp.g_varchar2_table(1051) := '3329297D2C6368696C6472656E3A5B6C3F6E6577206F2E45787465726E616C48797065726C696E6B287B6C696E6B3A6C2C6368696C6472656E3A5B695D7D293A695D7D297D76617220413D28753F635B315D3A635B305D292F35362E372C7A3D28753F63';
wwv_flow_imp.g_varchar2_table(1052) := '5B305D3A635B315D292F35362E373B66756E6374696F6E204E2865297B76617220743D502865293B72657475726E20743F6E6577206F2E486561646572287B6368696C6472656E3A5B745D7D293A6E756C6C7D66756E6374696F6E204628652C74297B76';
wwv_flow_imp.g_varchar2_table(1053) := '617220723D70742865292C6E3D6D7428652C74292C6C3D5B5D2C693D5B5D2C733D7B7374796C653A6F2E426F726465725374796C652E4E4F4E452C73697A653A302C636F6C6F723A22464646464646227D2C633D2131213D3D652E6C696E653F7B737479';
wwv_flow_imp.g_varchar2_table(1054) := '6C653A6F2E426F726465725374796C652E53494E474C452C73697A653A4D6174682E6D617828322C4D6174682E726F756E642832302A28652E6C696E6557696474687C7C2E332929292C636F6C6F723A6728652E6C696E65436F6C6F727C7C612E707269';
wwv_flow_imp.g_varchar2_table(1055) := '6D617279297D3A732C753D652E66696C6C3F7B747970653A6F2E53686164696E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A6728652E66696C6C297D3A766F696420302C663D66756E6374696F6E28652C74297B72657475';
wwv_flow_imp.g_varchar2_table(1056) := '726E206C2E707573682874292C6E6577206F2E5461626C6543656C6C287B6368696C6472656E3A652C77696474683A7B73697A653A742C747970653A6F2E5769647468547970652E4458417D2C766572746963616C416C69676E3A6F2E56657274696361';
wwv_flow_imp.g_varchar2_table(1057) := '6C416C69676E2E43454E5445522C6D617267696E733A7B746F703A302C626F74746F6D3A302C6C6566743A302C72696768743A307D2C73686164696E673A757D297D2C703D66756E6374696F6E28652C6E2C61297B766172206C3D725B655D2C693D286C';
wwv_flow_imp.g_varchar2_table(1058) := '3F6C2E746578742E73706C697428225C6E22293A5B22225D292E6D61702866756E6374696F6E2865297B72657475726E206E6577206F2E506172616772617068287B616C69676E6D656E743A6E2C73706163696E673A7B6265666F72653A302C61667465';
wwv_flow_imp.g_varchar2_table(1059) := '723A307D2C6368696C6472656E3A6C3F6C7228652C742C7B73697A653A4D6174682E726F756E6428322A6C2E73697A65292C636F6C6F723A67286C2E636F6C6F72292C626F6C643A6C2E626F6C647D293A5B5D7D297D293B72657475726E206628692C61';
wwv_flow_imp.g_varchar2_table(1060) := '297D2C683D6E3F68742865293A22222C6D3D6E26262263656E74657222213D3D683F4D6174682E726F756E642835362E372A6E2E77292B3137303A302C763D642D6D2C623D227269676874223D3D3D682C773D66756E6374696F6E2865297B7265747572';
wwv_flow_imp.g_varchar2_table(1061) := '6E2066285B6E6577206F2E506172616772617068287B73706163696E673A7B6265666F72653A302C61667465723A307D2C616C69676E6D656E743A623F6F2E416C69676E6D656E74547970652E52494748543A2263656E746572223D3D3D683F6F2E416C';
wwv_flow_imp.g_varchar2_table(1062) := '69676E6D656E74547970652E43454E5445523A6F2E416C69676E6D656E74547970652E4C4546542C6368696C6472656E3A5B6E6577206F2E496D61676552756E287B747970653A226A7067223D3D3D6E2E696D2E6578743F226A7067223A22706E67222C';
wwv_flow_imp.g_varchar2_table(1063) := '646174613A6E2E696D2E6275662C7472616E73666F726D6174696F6E3A7B77696474683A4D6174682E726F756E6428332E37382A6E2E77292C6865696768743A4D6174682E726F756E6428332E37382A6E2E68297D7D295D7D295D2C65297D3B6E262622';
wwv_flow_imp.g_varchar2_table(1064) := '6C656674223D3D3D682626692E707573682877286D29293B76617220783D4D6174682E666C6F6F72282E342A76292C793D4D6174682E666C6F6F72282E332A76292C453D762D782D793B72657475726E2263656E746572223D3D3D68262628453D762D28';
wwv_flow_imp.g_varchar2_table(1065) := '793D4D6174682E6D617828792C4D6174682E726F756E642835362E372A6E2E77292B31373029292D28783D4D6174682E666C6F6F722828762D79292F322929292C692E70757368287028226C656674222C6F2E416C69676E6D656E74547970652E4C4546';
wwv_flow_imp.g_varchar2_table(1066) := '542C78292C2263656E746572223D3D3D683F772879293A70282263656E746572222C6F2E416C69676E6D656E74547970652E43454E5445522C79292C7028227269676874222C6F2E416C69676E6D656E74547970652E52494748542C4529292C6E262662';
wwv_flow_imp.g_varchar2_table(1067) := '2626692E707573682877286D29292C6E6577206F2E5461626C65287B726F77733A5B6E6577206F2E5461626C65526F77287B6865696768743A7B76616C75653A4D6174682E726F756E642835362E372A284E756D62657228652E686569676874297C7C31';
wwv_flow_imp.g_varchar2_table(1068) := '3229292C72756C653A6F2E48656967687452756C652E41544C454153547D2C6368696C6472656E3A697D295D2C77696474683A7B73697A653A642C747970653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A6C2C6C61796F';
wwv_flow_imp.g_varchar2_table(1069) := '75743A6F2E5461626C654C61796F7574547970652E46495845442C626F72646572733A7B746F703A732C6C6566743A732C72696768743A732C696E73696465486F72697A6F6E74616C3A732C696E73696465566572746963616C3A732C626F74746F6D3A';
wwv_flow_imp.g_varchar2_table(1070) := '637D7D297D66756E6374696F6E20502874297B76617220722C6E3D4A7428652C74293B696628216E2972657475726E206E756C6C3B7472797B723D66756E6374696F6E28652C742C72297B766172206E3D372E35362C6F3D4274284D6174682E726F756E';
wwv_flow_imp.g_varchar2_table(1071) := '6428742A6E292C4D6174682E726F756E6428722A6E29292C613D6F2E676574436F6E746578742822326422292C6C3D2248656C7665746963612C20417269616C2C2073616E732D7365726966223B612E666F6E743D22626F6C64203236362E3731363870';
wwv_flow_imp.g_varchar2_table(1072) := '7820222B6C3B76617220693D4B7428652C612E6D6561737572655465787428652E74657874292E77696474682F6E2C742C72293B612E666F6E743D22626F6C6420222B2E333532382A692A6E2B22707820222B6C2C612E7472616E736C617465286F2E77';
wwv_flow_imp.g_varchar2_table(1073) := '696474682F322C6F2E6865696768742F32292C612E726F74617465282D652E616E676C652A4D6174682E50492F313830292C612E676C6F62616C416C7068613D652E6F7061636974792C612E66696C6C5374796C653D652E636F6C6F722C612E74657874';
wwv_flow_imp.g_varchar2_table(1074) := '416C69676E3D2263656E746572222C612E74657874426173656C696E653D226D6964646C65222C612E66696C6C5465787428652E746578742C302C30293B76617220733D5574286F2E746F4461746155524C2822696D6167652F706E6722292C6F2E7769';
wwv_flow_imp.g_varchar2_table(1075) := '6474682C6F2E686569676874293B72657475726E20732E776D6D3D742C732E686D6D3D722C737D286E2C412C7A297D63617463682865297B72657475726E206E756C6C7D72657475726E206E6577206F2E506172616772617068287B6368696C6472656E';
wwv_flow_imp.g_varchar2_table(1076) := '3A5B6E6577206F2E496D61676552756E287B747970653A22706E67222C646174613A722E6275662C7472616E73666F726D6174696F6E3A7B77696474683A4D6174682E726F756E6428332E37382A41292C6865696768743A4D6174682E726F756E642833';
wwv_flow_imp.g_varchar2_table(1077) := '2E37382A7A297D2C666C6F6174696E673A7B686F72697A6F6E74616C506F736974696F6E3A7B72656C61746976653A6F2E486F72697A6F6E74616C506F736974696F6E52656C617469766546726F6D2E504147452C616C69676E3A6F2E486F72697A6F6E';
wwv_flow_imp.g_varchar2_table(1078) := '74616C506F736974696F6E416C69676E2E43454E5445527D2C766572746963616C506F736974696F6E3A7B72656C61746976653A6F2E566572746963616C506F736974696F6E52656C617469766546726F6D2E504147452C616C69676E3A6F2E56657274';
wwv_flow_imp.g_varchar2_table(1079) := '6963616C506F736974696F6E416C69676E2E43454E5445527D2C626568696E64446F63756D656E743A21302C616C6C6F774F7665726C61703A21302C777261703A7B747970653A6F2E546578745772617070696E67547970652E4E4F4E457D7D7D295D7D';
wwv_flow_imp.g_varchar2_table(1080) := '297D766172206B3D742E6D61702866756E6374696F6E28722C6E297B766172206C3D5B5D2C703D742E6C656E6774683E313F225F222B286E2B31293A22223B777428652C22646F6378222C72292E666F72456163682866756E6374696F6E2074286E297B';
wwv_flow_imp.g_varchar2_table(1081) := '76617220633D6E2E747970653B69662822636F6C756D6E6173223D3D3D63297B76617220753D5374286E2C22646F6378222C722C642F35362E37293B69662821752E6C656E6774682972657475726E3B76617220663D6C2C6D3D642C763D4D6174682E72';
wwv_flow_imp.g_varchar2_table(1082) := '6F756E642835362E372A28766F69642030213D3D6E2E636F6C4761703F4E756D626572286E2E636F6C476170293A3429292C413D5B5D2C7A3D5B5D3B72657475726E20752E666F72456163682866756E6374696F6E28652C72297B766172206E3D723D3D';
wwv_flow_imp.g_varchar2_table(1083) := '3D752E6C656E6774682D312C613D4D6174682E726F756E642835362E372A652E77293B6C3D5B5D2C643D612C652E736563732E666F72456163682874292C6C2E6C656E67746826266C5B6C2E6C656E6774682D315D696E7374616E63656F66206F2E5061';
wwv_flow_imp.g_varchar2_table(1084) := '726167726170687C7C6C2E70757368287928222229292C412E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A6C2C77696474683A7B73697A653A612B286E3F303A76292C747970653A6F2E5769647468547970652E445841';
wwv_flow_imp.g_varchar2_table(1085) := '7D2C6D617267696E733A7B746F703A302C626F74746F6D3A302C6C6566743A302C72696768743A6E3F303A767D2C766572746963616C416C69676E3A6F2E566572746963616C416C69676E2E544F507D29292C7A2E7075736828612B286E3F303A762929';
wwv_flow_imp.g_varchar2_table(1086) := '7D292C643D6D2C766F6964286C3D66292E70757368286E6577206F2E5461626C65287B726F77733A5B6E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A417D295D2C77696474683A7B73697A653A642C7479';
wwv_flow_imp.g_varchar2_table(1087) := '70653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A7A2C626F72646572733A682C6C61796F75743A6F2E5461626C654C61796F7574547970652E46495845447D292C432829297D69662822677275706F223D3D3D63297B76';
wwv_flow_imp.g_varchar2_table(1088) := '6172204E3D722C463D702C503D6C2C6B3D642C4D3D4D6174682E726F756E642835362E372A28766F69642030213D3D6E2E70616464696E673F4E756D626572286E2E70616464696E67293A6E2E626F726465727C7C6E2E66696C6C3F333A3029292C4C3D';
wwv_flow_imp.g_varchar2_table(1089) := '6E2E626F726465723F62286E2E626F72646572436F6C6F727C7C5A65293A683B72657475726E204374286E2C72292E666F72456163682866756E6374696F6E2865297B723D652E6374782C703D462B652E7375663B76617220693D4574286E2C22646F63';
wwv_flow_imp.g_varchar2_table(1090) := '78222C72293B696628692E6C656E6774687C7C6E2E7469746C65297B6C3D5B5D2C643D4D6174682E6D6178283630302C6B2D322A4D292C692E666F72456163682874292C6C2E6C656E67746826266C5B6C2E6C656E6774682D315D696E7374616E63656F';
wwv_flow_imp.g_varchar2_table(1091) := '66206F2E5061726167726170687C7C6C2E70757368287928222229293B76617220733D5B5D3B6E2E7469746C652626732E70757368286E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A5B452847286E2E74';
wwv_flow_imp.g_varchar2_table(1092) := '69746C652C72292C7B626F6C643A21302C73697A653A4D6174682E726F756E6428322A286E2E7469746C6553697A657C7C28612E666F6E7453697A657C7C37292B3229292C636F6C6F723A6E2E7469746C65436F6C6F727C7C612E68656164546578742C';
wwv_flow_imp.g_varchar2_table(1093) := '66696C6C3A6E2E7469746C6546696C6C7C7C612E7072696D6172792C7061643A36307D295D7D29292C732E70757368286E6577206F2E5461626C65526F77287B63616E7453706C69743A2131213D3D6E2E6B656570546F6765746865722C6368696C6472';
wwv_flow_imp.g_varchar2_table(1094) := '656E3A5B6E6577206F2E5461626C6543656C6C287B6368696C6472656E3A6C2C6D617267696E733A7B746F703A4D2C626F74746F6D3A4D2C6C6566743A4D2C72696768743A4D7D2C73686164696E673A6E2E66696C6C3F7B747970653A6F2E5368616469';
wwv_flow_imp.g_varchar2_table(1095) := '6E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A67286E2E66696C6C297D3A766F696420307D295D7D29292C643D6B2C286C3D50292E70757368286E6577206F2E5461626C65287B726F77733A732C77696474683A7B73697A';
wwv_flow_imp.g_varchar2_table(1096) := '653A642C747970653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A5B645D2C626F72646572733A4C2C6C61796F75743A6F2E5461626C654C61796F7574547970652E46495845447D292C432829297D7D292C6C3D502C643D';
wwv_flow_imp.g_varchar2_table(1097) := '6B2C723D4E2C766F696428703D46297D69662822686561646572223D3D3D63297B766172206A3D6674286E2C61292C4F3D6E2E666F6E743F6A2E666F6E745B315D3A766F696420302C443D5B6E6577206F2E5461626C65526F77287B6368696C6472656E';
wwv_flow_imp.g_varchar2_table(1098) := '3A5B452847286E2E7469746C652C72292C7B626F6C643A21302C73697A653A4D6174682E726F756E6428322A6A2E73697A65292C636F6C6F723A6A2E636F6C6F722C66696C6C3A6A2E66696C6C2C666F6E743A4F7D292C452847286E2E72696768742C72';
wwv_flow_imp.g_varchar2_table(1099) := '292C7B73697A653A4D6174682E726F756E6428322A6A2E726967687453697A65292C636F6C6F723A6A2E636F6C6F722C66696C6C3A6A2E66696C6C2C616C69676E3A227269676874222C666F6E743A4F2C6D6964646C653A21216E2E726967687453697A';
wwv_flow_imp.g_varchar2_table(1100) := '657D295D7D295D3B6E2E7375627469746C652626442E70757368286E6577206F2E5461626C65526F77287B6368696C6472656E3A5B452847286E2E7375627469746C652C72292C7B73697A653A4D6174682E726F756E6428322A6A2E73756253697A6529';
wwv_flow_imp.g_varchar2_table(1101) := '2C636F6C6F723A6A2E636F6C6F722C66696C6C3A6A2E66696C6C2C7370616E3A322C666F6E743A4F7D295D7D29292C6C2E70757368286E6577206F2E5461626C65287B726F77733A442C77696474683A7B73697A653A642C747970653A6F2E5769647468';
wwv_flow_imp.g_varchar2_table(1102) := '547970652E4458417D2C636F6C756D6E5769647468733A5B4D6174682E726F756E64282E372A64292C4D6174682E726F756E64282E332A64295D2C626F72646572733A687D292C432829297D656C73652069662822746578746F223D3D3D63297B766172';
wwv_flow_imp.g_varchar2_table(1103) := '20493D7B72696768743A6F2E416C69676E6D656E74547970652E52494748542C63656E7465723A6F2E416C69676E6D656E74547970652E43454E5445522C6A7573746966793A6F2E416C69676E6D656E74547970652E4A55535449464945447D3B656528';
wwv_flow_imp.g_varchar2_table(1104) := '6E2C72292E666F72456163682866756E6374696F6E2874297B6C2E70757368286E6577206F2E506172616772617068287B616C69676E6D656E743A495B6E2E616C69676E5D7C7C6F2E416C69676E6D656E74547970652E4C4546542C696E64656E743A6E';
wwv_flow_imp.g_varchar2_table(1105) := '2E696E64656E743F7B6C6566743A4D6174682E726F756E642835362E372A6E2E696E64656E74297D3A766F696420302C73706163696E673A7B61667465723A766F69642030213D3D6E2E7061726167726170684761703F4D6174682E726F756E64283536';
wwv_flow_imp.g_varchar2_table(1106) := '2E372A6E2E706172616772617068476170293A3132302C6C696E653A4D6174682E726F756E64283234302A286E2E6C696E654865696768747C7C312E313529297D2C6368696C6472656E3A5128742C7B666F6E743A6E2E666F6E747C7C652E7061676526';
wwv_flow_imp.g_varchar2_table(1107) := '26652E706167652E666F6E742C636F6C6F723A6E2E636F6C6F722C6C696E6B3A612E6C696E6B7D292E7265647563652866756E6374696F6E28652C74297B76617220723D6E6577206F2E5465787452756E287B746578743A742E742C626F6C643A212821';
wwv_flow_imp.g_varchar2_table(1108) := '742E622626216E2E626F6C64292C6974616C6963733A212821742E692626216E2E6974616C6963292C73697A653A322A286E2E73697A657C7C3130292C756E6465726C696E653A742E753F7B7D3A766F696420302C737472696B653A2121742E732C636F';
wwv_flow_imp.g_varchar2_table(1109) := '6C6F723A742E633F6728742E63293A766F696420302C666F6E743A595B742E665D5B315D7D293B72657475726E20742E683F652E6C6173742626652E6C6173742E683D3D3D742E683F28652E6C6173742E72756E732E707573682872292C65293A28652E';
wwv_flow_imp.g_varchar2_table(1110) := '6C6173743D7B683A742E682C72756E733A5B725D7D2C652E7075736828652E6C617374292C65293A28652E707573682872292C652E6C6173743D6E756C6C2C65297D2C5B5D292E6D61702866756E6374696F6E2865297B72657475726E20652E72756E73';
wwv_flow_imp.g_varchar2_table(1111) := '3F6E6577206F2E45787465726E616C48797065726C696E6B287B6C696E6B3A652E682C6368696C6472656E3A652E72756E737D293A657D297D29297D297D656C736520696628226573706163696F223D3D3D63296C2E70757368286E6577206F2E506172';
wwv_flow_imp.g_varchar2_table(1112) := '616772617068287B6368696C6472656E3A5B5D2C73706163696E673A7B61667465723A4D6174682E726F756E642835362E372A286E2E6865696768747C7C3629297D7D29293B656C736520696628226C696E6561223D3D3D63297B696628766F69642030';
wwv_flow_imp.g_varchar2_table(1113) := '3D3D3D6E2E7831297B76617220523D4D6174682E726F756E642835362E372A286E2E77696474687C7C3029292C553D523F4D6174682E6D617828302C4D6174682E726F756E642828642D52292F3229293A303B6C2E70757368286E6577206F2E50617261';
wwv_flow_imp.g_varchar2_table(1114) := '6772617068287B6368696C6472656E3A5B5D2C73706163696E673A7B61667465723A4D6174682E726F756E642835362E372A28766F69642030213D3D6E2E6761703F6E2E6761703A3229297D2C696E64656E743A2263656E746572223D3D3D6E2E616C69';
wwv_flow_imp.g_varchar2_table(1115) := '676E3F7B6C6566743A552C72696768743A557D3A227269676874223D3D3D6E2E616C69676E3F7B6C6566743A322A557D3A7B72696768743A322A557D2C626F726465723A7B626F74746F6D3A7B7374796C653A6F2E426F726465725374796C652E53494E';
wwv_flow_imp.g_varchar2_table(1116) := '474C452C73697A653A4D6174682E6D617828322C4D6174682E726F756E642832302A286E2E746869636B6E6573737C7C2E332929292C636F6C6F723A67286E2E636F6C6F727C7C222330303030303022292C73706163653A317D7D7D29297D7D656C7365';
wwv_flow_imp.g_varchar2_table(1117) := '2069662822696D6167656E223D3D3D63297B76617220423D4474286E2C72293B69662842297B766172205F3D4974286E2C42293B6C2E70757368285428422C5F2E772C5F2E682C6E2C766F696420302C58286E2C722C6E2E736F757263653F24286E2C72';
wwv_flow_imp.g_varchar2_table(1118) := '295B305D3A6E756C6C2929297D7D656C736520696628226772616669636F223D3D3D63297B76617220483D5874286E2C722C61293B4826266C2E70757368285428482C482E776D6D2C482E686D6D2C6E29297D656C73652069662822636F6469676F223D';
wwv_flow_imp.g_varchar2_table(1119) := '3D3D63297B766172205A3D7174286E2C72293B6966285A297B766172204A3D5974285A293B6C2E707573682854284A2C4A2E776D6D2C4A2E686D6D2C6E2C5A2E6C6162656C3F303A766F6964203029292C5A2E6C6162656C26266C2E70757368286E6577';
wwv_flow_imp.g_varchar2_table(1120) := '206F2E506172616772617068287B616C69676E6D656E743A227269676874223D3D3D6E2E616C69676E3F6F2E416C69676E6D656E74547970652E52494748543A2263656E746572223D3D3D6E2E616C69676E3F6F2E416C69676E6D656E74547970652E43';
wwv_flow_imp.g_varchar2_table(1121) := '454E5445523A6F2E416C69676E6D656E74547970652E4C4546542C696E64656E743A227269676874223D3D3D6E2E616C69676E7C7C2263656E746572223D3D3D6E2E616C69676E3F766F696420303A7B6C6566743A4D6174682E6D617828302C4D617468';
wwv_flow_imp.g_varchar2_table(1122) := '2E726F756E6428284A2E776D6D2D5A2E746578742E6C656E6774682A5A2E7465787453697A652A2E333532382A2E36292F322A35362E3729297D2C73706163696E673A7B61667465723A4D6174682E726F756E642835362E372A28766F69642030213D3D';
wwv_flow_imp.g_varchar2_table(1123) := '6E2E6761703F6E2E6761703A3329297D2C6368696C6472656E3A5B6E6577206F2E5465787452756E287B746578743A5A2E746578742C666F6E743A22436F7572696572204E6577222C73697A653A322A5A2E7465787453697A652C636F6C6F723A67285A';
wwv_flow_imp.g_varchar2_table(1124) := '2E636F6C6F72297D295D7D29297D7D656C7365206966282273616C746F223D3D3D63296C2E70757368286E6577206F2E506172616772617068287B6368696C6472656E3A5B6E6577206F2E50616765427265616B5D7D29293B656C736520696628226669';
wwv_flow_imp.g_varchar2_table(1125) := '636861223D3D3D63297B766172204B3D24286E2C72295B305D7C7C7B7D2C6E653D6E2E636F6C756D6E737C7C332C61653D5B5D2C6C653D5B5D3B6966284B6528286E2E6669656C64737C7C5B5D292E66696C7465722866756E6374696F6E2865297B7265';
wwv_flow_imp.g_varchar2_table(1126) := '7475726E21652E7768656E7C7C5728652E7768656E2C722C4B297D292C6E65292E666F72456163682866756E6374696F6E2865297B652E666F72456163682866756E6374696F6E2865297B76617220743D652E662C6C3D21216E2E677269642C693D6C3F';
wwv_flow_imp.g_varchar2_table(1127) := '36303A766F696420303B696628652E656D707479297B76617220733D7B7374796C653A6F2E426F726465725374796C652E4E4F4E452C73697A653A302C636F6C6F723A22464646464646227D3B6C652E70757368286E6577206F2E5461626C6543656C6C';
wwv_flow_imp.g_varchar2_table(1128) := '287B6368696C6472656E3A5B6E6577206F2E506172616772617068287B6368696C6472656E3A5B5D7D295D2C636F6C756D6E5370616E3A322A652E7370616E2C626F72646572733A6C3F7B746F703A732C626F74746F6D3A732C6C6566743A732C726967';
wwv_flow_imp.g_varchar2_table(1129) := '68743A737D3A766F696420307D29297D656C73657B76617220632C753D6E7428742C6E292C663D4728742E6C6162656C2C722C4B293B696628226C65667422213D3D752E706F73297B76617220643D747428742C722C4B292C703D5B5D2C683D6C3F3630';
wwv_flow_imp.g_varchar2_table(1130) := '3A33303B72657475726E22746F70223D3D3D752E706F732626702E70757368285328617428662C75292C752C752E616C69676E7C7C642626642E616C69676E7C7C226C6566742229292C702E707573682879286B6528742C722C4B292C7B73697A653A31';
wwv_flow_imp.g_varchar2_table(1131) := '372C636F6C6F723A642626642E636F6C6F727C7C6E2E76616C7565436F6C6F722C626F6C643A643F642E626F6C643A766F696420302C616C69676E3A643F642E616C69676E3A766F696420302C6C696E6B3A5828742C722C4B292C6C696E6B436F6C6F72';
wwv_flow_imp.g_varchar2_table(1132) := '3A642626642E636F6C6F727C7C612E6C696E6B7D29292C766F6964206C652E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A702C636F6C756D6E5370616E3A322A652E7370616E2C6D617267696E733A7B746F703A682C62';
wwv_flow_imp.g_varchar2_table(1133) := '6F74746F6D3A682C6C6566743A36302C72696768743A36307D2C766572746963616C416C69676E3A6C3F6F2E566572746963616C416C69676E2E43454E5445523A766F696420302C73686164696E673A642626642E66696C6C3F7B747970653A6F2E5368';
wwv_flow_imp.g_varchar2_table(1134) := '6164696E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A6728642E66696C6C297D3A766F696420307D29297D6C652E70757368284528617428662C75292C752E7374796C65643F7B626F6C643A752E626F6C642C73697A653A';
wwv_flow_imp.g_varchar2_table(1135) := '752E73697A653F4D6174682E726F756E6428322A752E73697A65293A31372C66696C6C3A752E66696C6C2C636F6C6F723A752E636F6C6F722C616C69676E3A752E616C69676E2C7061643A692C6D6964646C653A6C7D3A7B626F6C643A21302C73697A65';
wwv_flow_imp.g_varchar2_table(1136) := '3A31372C66696C6C3A6E2E6C6162656C46696C6C2C636F6C6F723A6E2E6C6162656C436F6C6F722C7061643A692C6D6964646C653A6C7D292C28633D747428742C722C4B292C45286B6528742C722C4B292C7B73697A653A31372C636F6C6F723A632626';
wwv_flow_imp.g_varchar2_table(1137) := '632E636F6C6F727C7C6E2E76616C7565436F6C6F722C7061643A692C6D6964646C653A6C2C626F6C643A633F632E626F6C643A766F696420302C616C69676E3A633F632E616C69676E3A766F696420302C66696C6C3A633F632E66696C6C3A766F696420';
wwv_flow_imp.g_varchar2_table(1138) := '302C6C696E6B3A5828742C722C4B292C6C696E6B436F6C6F723A632626632E636F6C6F727C7C612E6C696E6B2C7370616E3A652E7370616E3E313F322A652E7370616E2D313A766F696420307D2929297D7D293B666F722876617220743D322A65742865';
wwv_flow_imp.g_varchar2_table(1139) := '293B743C322A6E653B742B2B296C652E70757368284528222229293B61652E70757368286E6577206F2E5461626C65526F77287B6368696C6472656E3A6C657D29292C6C653D5B5D7D292C61652E6C656E677468297B7661722063653D5B5D3B6966286E';
wwv_flow_imp.g_varchar2_table(1140) := '2E677269647C7C41727261792E69734172726179286E2E6C6162656C57696474687329297B666F72287661722075653D5B5D2C66653D302C64653D303B64653C6E653B64652B2B2975652E70757368284D6174682E726F756E642835362E372A5865286E';
wwv_flow_imp.g_varchar2_table(1141) := '2C64652929292C66652B3D75655B64655D3B7661722070653D4D6174682E6D6178283630302C4D6174682E726F756E642828642D6665292F6E6529293B666F722864653D303B64653C6E653B64652B2B2963652E707573682875655B64655D2C7065297D';
wwv_flow_imp.g_varchar2_table(1142) := '656C736520666F72287661722068653D303B68653C322A6E653B68652B2B2963652E70757368284D6174682E726F756E6428642F28322A6E652929293B6C2E70757368286E6577206F2E5461626C65287B726F77733A61652C77696474683A7B73697A65';
wwv_flow_imp.g_varchar2_table(1143) := '3A642C747970653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A63652C626F72646572733A6E2E677269643F62286E2E626F72646572436F6C6F727C7C5A65293A682C6C61796F75743A6E2E677269643F6F2E5461626C65';
wwv_flow_imp.g_varchar2_table(1144) := '4C61796F7574547970652E46495845443A766F696420307D292C432829297D7D656C736520696628227461726A65746173223D3D3D63297B766172206D653D6474286E2C722C61293B696628216D652E6974656D732E6C656E6774682972657475726E3B';
wwv_flow_imp.g_varchar2_table(1145) := '666F72287661722076653D4D6174682E726F756E642835362E372A6D652E63617264476170292C62653D4D6174682E666C6F6F722828642D76652A286D652E6E2D3129292F6D652E6E292C77653D5B5D2C78653D5B5D2C43653D303B43653C6D652E6E3B';
wwv_flow_imp.g_varchar2_table(1146) := '43652B2B294365262678652E70757368287665292C78652E70757368286265293B666F72287661722054653D7B7374796C653A6F2E426F726465725374796C652E4E4F4E452C73697A653A302C636F6C6F723A22464646464646227D2C41653D303B4165';
wwv_flow_imp.g_varchar2_table(1147) := '3C6D652E6974656D732E6C656E6774683B41652B3D6D652E6E297B666F7228766172204D653D5B5D2C4F653D303B4F653C6D652E6E3B4F652B2B297B7661722044653D6D652E6974656D735B41652B4F655D3B4F6526264D652E70757368286E6577206F';
wwv_flow_imp.g_varchar2_table(1148) := '2E5461626C6543656C6C287B6368696C6472656E3A5B79282222295D2C626F72646572733A7B746F703A54652C626F74746F6D3A54652C6C6566743A54652C72696768743A54657D7D29292C44653F4D652E70757368286E6577206F2E5461626C654365';
wwv_flow_imp.g_varchar2_table(1149) := '6C6C287B6368696C6472656E3A5B792844652E6C6162656C2C7B73697A653A322A6D652E6C6162656C53697A652C636F6C6F723A6D652E6C6162656C436F6C6F727D292C6E6577206F2E506172616772617068287B6368696C6472656E3A5B782844652E';
wwv_flow_imp.g_varchar2_table(1150) := '76616C75652C7B626F6C643A21302C73697A653A322A6D652E73697A652C636F6C6F723A44652E636F6C6F727C7C6D652E76616C7565436F6C6F727D295D2C73706163696E673A7B6265666F72653A34302C61667465723A307D7D295D2C6D617267696E';
wwv_flow_imp.g_varchar2_table(1151) := '733A7B746F703A3130302C626F74746F6D3A3130302C6C6566743A3136302C72696768743A3130307D2C766572746963616C416C69676E3A6F2E566572746963616C416C69676E2E43454E5445522C73686164696E673A7B747970653A6F2E5368616469';
wwv_flow_imp.g_varchar2_table(1152) := '6E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A67286D652E66696C6C297D2C626F72646572733A7B746F703A54652C626F74746F6D3A54652C72696768743A54652C6C6566743A6D652E616363656E743F7B7374796C653A';
wwv_flow_imp.g_varchar2_table(1153) := '6F2E426F726465725374796C652E53494E474C452C73697A653A32342C636F6C6F723A67286D652E616363656E74297D3A54657D7D29293A4D652E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B79282222295D2C626F';
wwv_flow_imp.g_varchar2_table(1154) := '72646572733A7B746F703A54652C626F74746F6D3A54652C6C6566743A54652C72696768743A54657D7D29297D77652E6C656E677468262677652E70757368286E6577206F2E5461626C65526F77287B6865696768743A7B76616C75653A76652C72756C';
wwv_flow_imp.g_varchar2_table(1155) := '653A6F2E48656967687452756C652E45584143547D2C6368696C6472656E3A78652E6D61702866756E6374696F6E28297B72657475726E206E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B79282222295D2C626F72646572733A7B74';
wwv_flow_imp.g_varchar2_table(1156) := '6F703A54652C626F74746F6D3A54652C6C6566743A54652C72696768743A54657D7D297D297D29292C77652E70757368286E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A4D657D29297D6C2E7075736828';
wwv_flow_imp.g_varchar2_table(1157) := '6E6577206F2E5461626C65287B726F77733A77652C77696474683A7B73697A653A642C747970653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A78652C626F72646572733A682C6C61796F75743A6F2E5461626C654C6179';
wwv_flow_imp.g_varchar2_table(1158) := '6F7574547970652E46495845447D292C432829297D656C73652069662822666F726D756C6172696F223D3D3D63297B7661722049653D6E2E636F6C756D6E737C7C322C52653D5B5D2C42653D5B5D2C5F653D312C47653D5565286E2C722C70292C48653D';
wwv_flow_imp.g_varchar2_table(1159) := '7B7374796C653A6F2E426F726465725374796C652E53494E474C452C73697A653A342C636F6C6F723A67286A65297D3B6966284B652847652C4965292E666F72456163682866756E6374696F6E2865297B652E666F72456163682866756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(1160) := '65297B76617220743D652E663B696628652E656D7074792942652E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B6E6577206F2E506172616772617068287B6368696C6472656E3A5B5D7D295D2C636F6C756D6E537061';
wwv_flow_imp.g_varchar2_table(1161) := '6E3A322A652E7370616E7D29293B656C73657B7328742E6E616D65293B76617220723D692E6C656E6774683B692E707573682874292C5F653D4D6174682E6D6178285F652C742E6C696E6573293B766172206E3D742E6C696E65733E313F6F2E56657274';
wwv_flow_imp.g_varchar2_table(1162) := '6963616C416C69676E2E544F503A6F2E566572746963616C416C69676E2E43454E5445522C613D742E6C61623B696628226C65667422213D3D612E706F73297B766172206C3D6E6577206F2E5461626C65287B77696474683A7B73697A653A3130302C74';
wwv_flow_imp.g_varchar2_table(1163) := '7970653A6F2E5769647468547970652E50455243454E544147457D2C626F72646572733A682C726F77733A5B6E6577206F2E5461626C65526F77287B6865696768743A742E6C696E65733E313F7B76616C75653A4D6174682E726F756E64283233302A74';
wwv_flow_imp.g_varchar2_table(1164) := '2E6C696E65732B3630292C72756C653A6F2E48656967687452756C652E41544C454153547D3A766F696420302C6368696C6472656E3A5B6E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B6E6577206F2E506172616772617068287B63';
wwv_flow_imp.g_varchar2_table(1165) := '68696C6472656E3A5B782873722B722B22E29FA7222C7B73697A653A31377D295D2C73706163696E673A7B6265666F72653A302C61667465723A307D7D295D2C766572746963616C416C69676E3A6E2C6D617267696E733A7B746F703A34302C626F7474';
wwv_flow_imp.g_varchar2_table(1166) := '6F6D3A34302C6C6566743A36302C72696768743A36307D2C626F72646572733A7B746F703A48652C626F74746F6D3A48652C6C6566743A48652C72696768743A48657D2C73686164696E673A7B747970653A6F2E53686164696E67547970652E434C4541';
wwv_flow_imp.g_varchar2_table(1167) := '522C636F6C6F723A226175746F222C66696C6C3A67284C65297D7D295D7D295D7D292C633D22746F70223D3D3D612E706F733F5B5328617428742E6C6162656C2C61292C612C612E616C69676E7C7C226C65667422295D3A5B5D3B72657475726E20632E';
wwv_flow_imp.g_varchar2_table(1168) := '70757368286C2C6E6577206F2E506172616772617068287B6368696C6472656E3A5B5D2C73706163696E673A7B6265666F72653A302C61667465723A302C6C696E653A3132302C6C696E6552756C653A6F2E4C696E6552756C65547970652E4558414354';
wwv_flow_imp.g_varchar2_table(1169) := '7D7D29292C766F69642042652E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A632C636F6C756D6E5370616E3A322A652E7370616E2C766572746963616C416C69676E3A6F2E566572746963616C416C69676E2E544F502C';
wwv_flow_imp.g_varchar2_table(1170) := '6D617267696E733A7B746F703A33302C626F74746F6D3A33302C6C6566743A36302C72696768743A36307D7D29297D42652E70757368286E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B612E7374796C65643F7928617428742E6C61';
wwv_flow_imp.g_varchar2_table(1171) := '62656C2C61292C7B626F6C643A612E626F6C642C73697A653A612E73697A653F4D6174682E726F756E6428322A612E73697A65293A31372C636F6C6F723A612E636F6C6F722C616C69676E3A612E616C69676E7D293A7928742E6C6162656C2C7B626F6C';
wwv_flow_imp.g_varchar2_table(1172) := '643A21302C73697A653A31377D295D2C766572746963616C416C69676E3A6E2C73686164696E673A612E7374796C65642626612E66696C6C3F7B747970653A6F2E53686164696E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C';
wwv_flow_imp.g_varchar2_table(1173) := '3A6728612E66696C6C297D3A766F696420302C6D617267696E733A7B746F703A33302C626F74746F6D3A33302C6C6566743A36302C72696768743A36307D7D292C6E6577206F2E5461626C6543656C6C287B6368696C6472656E3A5B6E6577206F2E5061';
wwv_flow_imp.g_varchar2_table(1174) := '72616772617068287B6368696C6472656E3A5B782873722B722B22E29FA7222C7B73697A653A31377D295D2C73706163696E673A7B6265666F72653A302C61667465723A307D7D295D2C636F6C756D6E5370616E3A652E7370616E3E313F322A652E7370';
wwv_flow_imp.g_varchar2_table(1175) := '616E2D313A766F696420302C766572746963616C416C69676E3A6E2C6D617267696E733A7B746F703A34302C626F74746F6D3A34302C6C6566743A36302C72696768743A36307D2C626F72646572733A7B746F703A48652C626F74746F6D3A48652C6C65';
wwv_flow_imp.g_varchar2_table(1176) := '66743A48652C72696768743A48657D2C73686164696E673A7B747970653A6F2E53686164696E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A67284C65297D7D29297D7D293B666F722876617220743D322A65742865293B74';
wwv_flow_imp.g_varchar2_table(1177) := '3C322A49653B742B2B2942652E70757368284528222229293B52652E70757368286E6577206F2E5461626C65526F77287B6368696C6472656E3A42652C63616E7453706C69743A21302C6865696768743A5F653E313F7B76616C75653A4D6174682E726F';
wwv_flow_imp.g_varchar2_table(1178) := '756E64283233302A5F652B313230292C72756C653A6F2E48656967687452756C652E41544C454153547D3A766F696420307D29292C42653D5B5D2C5F653D317D292C52652E6C656E677468297B7661722057653D5B5D2C24653D4D6174682E726F756E64';
wwv_flow_imp.g_varchar2_table(1179) := '2835362E372A286E2E6C6162656C57696474687C7C333229292C56653D4D6174682E6D6178283630302C4D6174682E726F756E642828642D24652A4965292F496529293B24652A49652B3630302A49653E6426262824653D56653D4D6174682E726F756E';
wwv_flow_imp.g_varchar2_table(1180) := '6428642F28322A49652929293B666F72287661722071653D303B71653C49653B71652B2B2957652E707573682824652C5665293B6C2E70757368286E6577206F2E5461626C65287B726F77733A52652C77696474683A7B73697A653A642C747970653A6F';
wwv_flow_imp.g_varchar2_table(1181) := '2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A57652C626F72646572733A682C6C61796F75743A6F2E5461626C654C61796F7574547970652E46495845447D292C432829297D7D656C73652069662822616C65727461223D3D3D';
wwv_flow_imp.g_varchar2_table(1182) := '632924286E2C72292E66696C7465722866756E6374696F6E2865297B72657475726E2057286E2E7768656E2C722C65297D292E736C69636528302C6E2E656163683F3939393A31292E666F72456163682866756E6374696F6E2865297B6C2E7075736828';
wwv_flow_imp.g_varchar2_table(1183) := '6E6577206F2E5461626C65287B726F77733A5B6E6577206F2E5461626C65526F77287B6368696C6472656E3A5B452847286E2E746578742C722C65292C7B626F6C643A21302C73697A653A31372C66696C6C3A56286E2E636F6C6F722C722C65297C7C22';
wwv_flow_imp.g_varchar2_table(1184) := '23453645434632227D295D7D295D2C77696474683A7B73697A653A642C747970653A6F2E5769647468547970652E4458417D2C636F6C756D6E5769647468733A5B645D2C626F72646572733A687D292C432829297D293B656C736520696628227461626C';
wwv_flow_imp.g_varchar2_table(1185) := '61223D3D3D63297B7661722059653D24286E2C72293B6966282159652E6C656E67746826262131213D3D6E2E68696465456D7074792626216E2E656D707479546578742972657475726E3B7661722051653D4E65286E2C5965293B696628516529726574';
wwv_flow_imp.g_varchar2_table(1186) := '75726E20766F69642051652E666F72456163682866756E6374696F6E28652C72297B7226266C2E70757368286E6577206F2E506172616772617068287B6368696C6472656E3A5B6E6577206F2E50616765427265616B5D7D29292C742865297D293B7661';
wwv_flow_imp.g_varchar2_table(1187) := '722072743D7465286E2C722C5965292C6F743D5B5D3B6E2E7469746C6526266F742E70757368286E6577206F2E5461626C65526F77287B7461626C654865616465723A21302C6368696C6472656E3A5B452847286E2E7469746C652C72292C7B626F6C64';
wwv_flow_imp.g_varchar2_table(1188) := '3A21302C636F6C6F723A612E68656164546578742C66696C6C3A612E7072696D6172792C7370616E3A72742E6C656E6774682C73697A653A772B327D295D7D29292C6E2E67726F75707326266F742E70757368286E6577206F2E5461626C65526F77287B';
wwv_flow_imp.g_varchar2_table(1189) := '7461626C654865616465723A21302C6368696C6472656E3A7265286E2C7274292E6D61702866756E6374696F6E2865297B72657475726E204528652E6C6162656C7C7C22222C7B626F6C643A21302C636F6C6F723A612E68656164546578742C66696C6C';
wwv_flow_imp.g_varchar2_table(1190) := '3A612E7072696D6172792C616C69676E3A2263656E746572222C7370616E3A652E636F6C737D297D297D29292C6F742E70757368286E6577206F2E5461626C65526F77287B7461626C654865616465723A21302C6368696C6472656E3A72742E6D617028';
wwv_flow_imp.g_varchar2_table(1191) := '66756E6374696F6E2865297B72657475726E204528652E6C6162656C2C7B626F6C643A21302C636F6C6F723A612E68656164546578742C66696C6C3A612E7072696D6172792C616C69676E3A4A6528652C6E297D297D297D29292C59652E6C656E677468';
wwv_flow_imp.g_varchar2_table(1192) := '7C7C6F742E70757368286E6577206F2E5461626C65526F77287B6368696C6472656E3A5B452847286E2E656D707479546578742C72292C7B6974616C69633A21302C7370616E3A72742E6C656E6774687D295D7D29293B766172206C743D5365286E292C';
wwv_flow_imp.g_varchar2_table(1193) := '69743D7B7D2C73743D6965286E2C7274292C63743D66756E6374696F6E2865297B76617220743D4528652E746578742C7B626F6C643A21302C616C69676E3A226C656674222C66696C6C3A612E746F74616C732C7370616E3A652E61747C7C72742E6C65';
wwv_flow_imp.g_varchar2_table(1194) := '6E6774682C636F6C6F723A6E2E746F74616C73436F6C6F727D292C723D652E63656C6C732E736C69636528652E6174292E6D61702866756E6374696F6E2865297B72657475726E204528652C7B626F6C643A21302C616C69676E3A227269676874222C66';
wwv_flow_imp.g_varchar2_table(1195) := '696C6C3A612E746F74616C732C636F6C6F723A6E2E746F74616C73436F6C6F727D297D293B72657475726E20303D3D3D652E61743F5B6E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A5B745D7D292C6E65';
wwv_flow_imp.g_varchar2_table(1196) := '77206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A727D295D3A5B6E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A5B745D2E636F6E6361742872297D295D7D3B6966';
wwv_flow_imp.g_varchar2_table(1197) := '287A65286E2C5965292E666F72456163682866756E6374696F6E2865297B696628226865616422213D3D652E6B296966282273756222213D3D652E6B297B76617220743D652E722C6C3D652E692C693D71286E2E726F775374796C652C722C74293B6F74';
wwv_flow_imp.g_varchar2_table(1198) := '2E70757368286E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A72742E6D61702866756E6374696F6E28652C73297B76617220632C752C663D7128652E63656C6C5374796C652C722C74297C7C697C7C7B7D';
wwv_flow_imp.g_varchar2_table(1199) := '3B696628652E63656C6C297B76617220643D736528652C742C722C61292C703D662E66696C6C7C7C286C25323D3D3126262131213D3D6E2E7A656272613F612E7A656272613A6E756C6C293B6426262869745B735D3D4D6174682E6D61782869745B735D';
wwv_flow_imp.g_varchar2_table(1200) := '7C7C302C642E7729293B76617220683D652E76616C69676E7C7C73743B72657475726E206E6577206F2E5461626C6543656C6C287B766572746963616C416C69676E3A22746F70223D3D3D683F6F2E566572746963616C416C69676E2E544F503A22626F';
wwv_flow_imp.g_varchar2_table(1201) := '74746F6D223D3D3D683F6F2E566572746963616C416C69676E2E424F54544F4D3A6F2E566572746963616C416C69676E2E43454E5445522C6D617267696E733A7B746F703A33302C626F74746F6D3A33302C6C6566743A36302C72696768743A36307D2C';
wwv_flow_imp.g_varchar2_table(1202) := '73686164696E673A703F7B747970653A6F2E53686164696E67547970652E434C4541522C636F6C6F723A226175746F222C66696C6C3A672870297D3A766F696420302C6368696C6472656E3A5B6E6577206F2E506172616772617068287B73706163696E';
wwv_flow_imp.g_varchar2_table(1203) := '673A7B6265666F72653A302C61667465723A307D2C616C69676E6D656E743A227269676874223D3D3D652E616C69676E3F6F2E416C69676E6D656E74547970652E52494748543A226C656674223D3D3D652E616C69676E3F6F2E416C69676E6D656E7454';
wwv_flow_imp.g_varchar2_table(1204) := '7970652E4C4546543A6F2E416C69676E6D656E74547970652E43454E5445522C6368696C6472656E3A643F5B28633D6E6577206F2E496D61676552756E287B747970653A226A7067223D3D3D642E696D2E6578743F226A7067223A22706E67222C646174';
wwv_flow_imp.g_varchar2_table(1205) := '613A642E696D2E6275662C7472616E73666F726D6174696F6E3A7B77696474683A4D6174682E726F756E6428332E37382A642E77292C6865696768743A4D6174682E726F756E6428332E37382A642E68297D7D292C753D5828652C722C74292C753F6E65';
wwv_flow_imp.g_varchar2_table(1206) := '77206F2E45787465726E616C48797065726C696E6B287B6C696E6B3A752C6368696C6472656E3A5B635D7D293A63295D3A5B5D7D295D7D297D72657475726E2045286F6528652C742C72292C7B76616C69676E3A652E76616C69676E7C7C73742C616C69';
wwv_flow_imp.g_varchar2_table(1207) := '676E3A652E616C69676E2C626F6C643A652E626F6C647C7C662E626F6C642C636F6C6F723A662E636F6C6F727C7C652E636F6C6F722C6C696E6B3A5828652C722C74292C6C696E6B436F6C6F723A662E636F6C6F727C7C652E636F6C6F727C7C612E6C69';
wwv_flow_imp.g_varchar2_table(1208) := '6E6B2C66696C6C3A662E66696C6C7C7C286C25323D3D3126262131213D3D6E2E7A656272613F612E7A656272613A6E756C6C297D297D297D29297D656C73652063742879652872742C6C742C652E726F77732C5065286E2C652C722929292E666F724561';
wwv_flow_imp.g_varchar2_table(1209) := '63682866756E6374696F6E2865297B6F742E707573682865297D293B656C7365206F742E70757368286E6577206F2E5461626C65526F77287B63616E7453706C69743A21302C6368696C6472656E3A5B45285065286E2C652C72292C7B626F6C643A2130';
wwv_flow_imp.g_varchar2_table(1210) := '2C66696C6C3A466528612C652E6C766C292C7370616E3A72742E6C656E6774687D295D7D29297D292C6765286E2E746F74616C73292E6C656E677468262659652E6C656E677468297B7661722075743D6E2E5F616C6C526F77737C7C59653B6374287965';
wwv_flow_imp.g_varchar2_table(1211) := '2872742C6765286E2E746F74616C73292C75742C4565286E2C722C75742929292E666F72456163682866756E6374696F6E2865297B6F742E707573682865297D297D7661722070743D72742E6D61702866756E6374696F6E28652C74297B72657475726E';
wwv_flow_imp.g_varchar2_table(1212) := '20652E77696474683F652E77696474682F32303A69745B745D3F4D6174682E6D617828312C2869745B745D2B34292F3230293A317D292C68743D70742E7265647563652866756E6374696F6E28652C74297B72657475726E20652B747D2C30292C6D743D';
wwv_flow_imp.g_varchar2_table(1213) := '70742E6D61702866756E6374696F6E2865297B72657475726E204D6174682E666C6F6F7228642A652F6874297D293B6C2E70757368286E6577206F2E5461626C65287B726F77733A6F742C77696474683A7B73697A653A642C747970653A6F2E57696474';
wwv_flow_imp.g_varchar2_table(1214) := '68547970652E4458417D2C636F6C756D6E5769647468733A6D742C626F72646572733A21313D3D3D6E2E677269643F683A62286E2E677269643F6E2E626F72646572436F6C6F727C7C5A653A6E756C6C297D292C432829297D7D293B766172206D3D652E';
wwv_flow_imp.g_varchar2_table(1215) := '666F6F7465722C763D4E2872292C413D652E706167654865616465722626226F626A656374223D3D747970656F6620652E706167654865616465723F652E706167654865616465723A6E756C6C2C7A3D7B706167653A7B73697A653A7B77696474683A63';
wwv_flow_imp.g_varchar2_table(1216) := '5B305D2C6865696768743A635B315D2C6F7269656E746174696F6E3A753F6F2E506167654F7269656E746174696F6E2E4C414E4453434150453A6F2E506167654F7269656E746174696F6E2E504F5254524149547D2C6D617267696E3A7B746F703A662C';
wwv_flow_imp.g_varchar2_table(1217) := '626F74746F6D3A662C6C6566743A662C72696768743A667D7D7D2C6B3D763F7B64656661756C743A767D3A766F696420302C4D3D6D3F7B64656661756C743A6E6577206F2E466F6F746572287B6368696C6472656E3A6972286D2C722C61297D297D3A76';
wwv_flow_imp.g_varchar2_table(1218) := '6F696420303B69662841297B766172204C3D502872293B6B3D7B64656661756C743A6E6577206F2E486561646572287B6368696C6472656E3A284C3F5B4C5D3A5B5D292E636F6E636174285B4628412C72292C6E6577206F2E506172616772617068287B';
wwv_flow_imp.g_varchar2_table(1219) := '73706163696E673A7B6265666F72653A302C61667465723A307D2C6368696C6472656E3A5B5D7D295D297D297D2C21313D3D3D412E6669727374506167652626287A2E7469746C65506167653D21302C6B2E66697273743D4E2872297C7C6E6577206F2E';
wwv_flow_imp.g_varchar2_table(1220) := '486561646572287B6368696C6472656E3A5B6E6577206F2E506172616772617068287B6368696C6472656E3A5B5D7D295D7D292C6D2626284D2E66697273743D6E6577206F2E466F6F746572287B6368696C6472656E3A6972286D2C722C61297D292929';
wwv_flow_imp.g_varchar2_table(1221) := '7D72657475726E20742E6C656E6774683E31262666756E6374696F6E2865297B76617220743D4A534F4E2E737472696E67696679285B652E666F6F7465727C7C6E756C6C2C652E706167654865616465727C7C6E756C6C5D293B72657475726E2F5C7B44';
wwv_flow_imp.g_varchar2_table(1222) := '4F4350414745533F5C7D2F2E746573742874297D2865292626287A2E706167652E706167654E756D626572733D7B73746172743A317D292C7B686561646572733A6B2C70726F706572746965733A7A2C666F6F746572733A4D2C6368696C6472656E3A6C';
wwv_flow_imp.g_varchar2_table(1223) := '2E6C656E6774683F6C3A5B79282222295D7D7D292C4D3D6E6577206F2E446F63756D656E74287B63726561746F723A226E6F76615265706F7274222C7469746C653A4728652E7469746C657C7C22222C745B305D7C7C7B533A7B7D2C543A7B7D7D292C73';
wwv_flow_imp.g_varchar2_table(1224) := '656374696F6E733A6B7D292C4C3D6F2E5061636B65722E746F426C6F623F6F2E5061636B65722E746F426C6F62284D292E7468656E2866756E6374696F6E2865297B72657475726E20652E61727261794275666665723F652E6172726179427566666572';
wwv_flow_imp.g_varchar2_table(1225) := '28293A657D293A6F2E5061636B65722E746F427566666572284D293B72657475726E20692E6C656E6774683F4C2E7468656E2866756E6374696F6E2874297B72657475726E20667228742C692C426528652C7229297D293A4C7D7661722070723D7B7D3B';
wwv_flow_imp.g_varchar2_table(1226) := '66756E6374696F6E2068722865297B76617220743D652E73706C697428227C22292C723D745B305D2E7472696D28292C6E3D745B315D3F745B315D2E7472696D28293A6E756C6C3B72657475726E7B6765743A66756E6374696F6E28652C74297B696628';
wwv_flow_imp.g_varchar2_table(1227) := '222E223D3D3D722972657475726E20653B666F7228766172206F3D722E73706C697428222E22292C613D742626742E73636F70654C6973743F742E73636F70654C6973742E736C69636528292E7265766572736528293A5B655D2C6C3D303B6C3C612E6C';
wwv_flow_imp.g_varchar2_table(1228) := '656E6774683B6C2B2B297B666F722876617220693D615B6C5D2C733D21302C633D303B633C6F2E6C656E6774683B632B2B297B69662841727261792E697341727261792869292626633E30262628693D695B305D292C6E756C6C3D3D697C7C226F626A65';
wwv_flow_imp.g_varchar2_table(1229) := '637422213D747970656F6620697C7C21286F5B635D696E206929297B733D21313B627265616B7D693D695B6F5B635D5D7D696628732972657475726E206E26262141727261792E697341727261792869293F4328692C6E293A697D7D7D7D66756E637469';
wwv_flow_imp.g_varchar2_table(1230) := '6F6E206D7228652C74297B76617220723D6E65772077696E646F772E50697A5A69702865292C6E3D6E657728302C77696E646F772E646F637874656D706C617465722928722C7B7061726167726170684C6F6F703A21302C6C696E65627265616B733A21';
wwv_flow_imp.g_varchar2_table(1231) := '302C7061727365723A68722C6E756C6C4765747465723A66756E6374696F6E28297B72657475726E22227D7D293B72657475726E206E2E72656E6465722866756E6374696F6E2865297B76617220742C723D7B7D3B666F72287420696E20652E70617261';
wwv_flow_imp.g_varchar2_table(1232) := '6D737C7C7B7D29725B745D3D652E706172616D735B745D3B666F72287420696E20652E646F637C7C7B7D29725B745D3D652E646F635B745D3B666F72287420696E20652E5329725B745D3D652E535B745D3B72657475726E20722E444F433D652E646F63';
wwv_flow_imp.g_varchar2_table(1233) := '7C7C7B7D2C722E504152414D3D652E706172616D737C7C7B7D2C722E4E4F573D6228292C722E544F4441593D7728292C727D287429292C50726F6D6973652E7265736F6C7665286E2E6765745A697028292E67656E6572617465287B747970653A226172';
wwv_flow_imp.g_varchar2_table(1234) := '726179627566666572222C636F6D7072657373696F6E3A224445464C415445227D29297D66756E6374696F6E2067722865297B76617220743D7B7D2C723D7B7D3B72657475726E204F626A6563742E6B65797328657C7C7B7D292E666F72456163682866';
wwv_flow_imp.g_varchar2_table(1235) := '756E6374696F6E286E297B766172206F3D655B6E5D2C613D6F2E636F6C737C7C5B5D3B725B6E5D3D7B7D2C612E666F72456163682866756E6374696F6E2865297B725B6E5D5B652E6E616D655D3D652E747970657D292C745B6E5D3D286F2E726F77737C';
wwv_flow_imp.g_varchar2_table(1236) := '7C5B5D292E6D61702866756E6374696F6E2865297B76617220743D7B7D3B72657475726E20612E666F72456163682866756E6374696F6E28722C6E297B745B722E6E616D655D3D655B6E5D7D292C747D297D292C7B533A742C543A727D7D66756E637469';
wwv_flow_imp.g_varchar2_table(1237) := '6F6E20767228652C74297B76617220723D652E532E444F43533B69662821722972657475726E5B7B533A652E532C543A652E542C646F633A7B7D2C706172616D733A747D5D3B766172206E3D7B7D3B72657475726E204F626A6563742E6B65797328652E';
wwv_flow_imp.g_varchar2_table(1238) := '53292E666F72456163682866756E6374696F6E2874297B69662822444F435322213D3D7426264F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C28652E545B745D2C22444F435F4B45592229297B76617220723D';
wwv_flow_imp.g_varchar2_table(1239) := '6E5B745D3D7B7D3B652E535B745D2E666F72456163682866756E6374696F6E2865297B76617220743D537472696E6728652E444F435F4B4559293B28725B745D3D725B745D7C7C5B5D292E707573682865297D297D7D292C722E6D61702866756E637469';
wwv_flow_imp.g_varchar2_table(1240) := '6F6E2872297B766172206F3D7B7D3B72657475726E204F626A6563742E6B65797328652E53292E666F72456163682866756E6374696F6E2874297B6F5B745D3D6E5B745D3F6E5B745D5B537472696E6728722E444F435F4B4559295D7C7C5B5D3A652E53';
wwv_flow_imp.g_varchar2_table(1241) := '5B745D7D292C6F2E444F43533D5B725D2C7B533A6F2C543A652E542C646F633A722C706172616D733A747D7D297D66756E6374696F6E2062722865297B76617220743D646F63756D656E742E676574456C656D656E744279496428226E722D6176616E63';
wwv_flow_imp.g_varchar2_table(1242) := '6522293B653F28747C7C2828743D646F63756D656E742E637265617465456C656D656E7428226469762229292E69643D226E722D6176616E6365222C742E7365744174747269627574652822726F6C65222C2273746174757322292C742E7374796C652E';
wwv_flow_imp.g_varchar2_table(1243) := '637373546578743D22706F736974696F6E3A66697865643B72696768743A323470783B626F74746F6D3A323470783B7A2D696E6465783A313030303B70616464696E673A3134707820313870783B626F726465722D7261646975733A3870783B6261636B';
wwv_flow_imp.g_varchar2_table(1244) := '67726F756E643A233166346537393B636F6C6F723A236666663B666F6E742D73697A653A313370783B626F782D736861646F773A30203870782032347078207267626128302C302C302C2E3235293B6D61782D77696474683A3336307078222C646F6375';
wwv_flow_imp.g_varchar2_table(1245) := '6D656E742E626F64792E617070656E644368696C64287429292C742E696E6E657248544D4C3D273C7370616E20636C6173733D2266612066612D7370696E6E65722066612D616E696D2D7370696E2220617269612D68696464656E3D2274727565223E3C';
wwv_flow_imp.g_varchar2_table(1246) := '2F7370616E3E266E6273703B20272B537472696E672865292E7265706C616365282F5B263C3E225D2F672C66756E6374696F6E2865297B72657475726E7B2226223A2226616D703B222C223C223A22266C743B222C223E223A222667743B222C2722273A';
wwv_flow_imp.g_varchar2_table(1247) := '222671756F743B227D5B655D7D29293A742626742E72656D6F766528297D66756E6374696F6E20777228652C74297B69662865262621652E636C6F736564297472797B6966282266756E6374696F6E223D3D747970656F662077696E646F772E636F744C';
wwv_flow_imp.g_varchar2_table(1248) := '6F616465724D73672977696E646F772E636F744C6F616465724D736728652C74293B656C73657B76617220723D652E646F63756D656E742E676574456C656D656E744279496428226D736722293B72262628722E74657874436F6E74656E743D74297D7D';
wwv_flow_imp.g_varchar2_table(1249) := '63617463682865297B7D7D66756E6374696F6E20787228652C742C72297B766172206E3D6520696E7374616E63656F6620426C6F623F653A6E657720426C6F62285B655D2C7B747970653A727C7C226170706C69636174696F6E2F6F637465742D737472';
wwv_flow_imp.g_varchar2_table(1250) := '65616D227D292C6F3D646F63756D656E742E637265617465456C656D656E7428226122293B6F2E687265663D55524C2E6372656174654F626A65637455524C286E292C6F2E646F776E6C6F61643D742C646F63756D656E742E626F64792E617070656E64';
wwv_flow_imp.g_varchar2_table(1251) := '4368696C64286F292C6F2E636C69636B28292C73657454696D656F75742866756E6374696F6E28297B55524C2E7265766F6B654F626A65637455524C286F2E68726566292C6F2E72656D6F766528297D2C346533297D66756E6374696F6E20797228652C';
wwv_flow_imp.g_varchar2_table(1252) := '74297B7472797B77696E646F772E617065782626617065782E6576656E742626617065782E6576656E742E7472696767657228646F63756D656E742C226E6F76617265706F72742D222B652C74297D63617463682865297B7D7D66756E6374696F6E2045';
wwv_flow_imp.g_varchar2_table(1253) := '722865297B77696E646F772E617065782626617065782E6D6573736167653F617065782E6D6573736167652E616C6572742865293A77696E646F772E616C6572742865297D66756E6374696F6E2043722865297B77696E646F772E617065782626617065';
wwv_flow_imp.g_varchar2_table(1254) := '782E6D6573736167652626617065782E6D6573736167652E73686F7750616765537563636573732865297D7661722053723D7B7064663A226170706C69636174696F6E2F706466222C786C73783A226170706C69636174696F6E2F766E642E6F70656E78';
wwv_flow_imp.g_varchar2_table(1255) := '6D6C666F726D6174732D6F6666696365646F63756D656E742E73707265616473686565746D6C2E7368656574222C646F63783A226170706C69636174696F6E2F766E642E6F70656E786D6C666F726D6174732D6F6666696365646F63756D656E742E776F';
wwv_flow_imp.g_varchar2_table(1256) := '726470726F63657373696E676D6C2E646F63756D656E74227D2C54723D7B7064663A22706466222C786C73783A22786C7378222C646F63783A22646F6378222C22646F63782D74656D706C617465223A22646F6378227D3B66756E6374696F6E20417228';
wwv_flow_imp.g_varchar2_table(1257) := '652C742C72297B766172206E3D4728652E66696C654E616D657C7C61282266696C654E616D6522292C74292C6F3D54725B725D3B72657475726E2045286E3D6E2E7265706C616365282F5C2E287064667C786C73787C646F637829242F692C222229292B';
wwv_flow_imp.g_varchar2_table(1258) := '222E222B6F7D66756E6374696F6E207A7228652C742C722C6E297B72657475726E22706466223D3D3D653F657228742C722C6E2E686F6F6B732C6E293A22786C7378223D3D3D653F6E7228742C722C722E6C656E6774682C6E293A22646F6378223D3D3D';
wwv_flow_imp.g_varchar2_table(1259) := '653F647228742C722C6E293A22646F63782D74656D706C617465223D3D3D653F286F3D6E2E74656D706C61746555726C2C6F3F286F3D6B74286F292C70725B6F5D3F50726F6D6973652E7265736F6C76652870725B6F5D293A6665746368286F2C7B6372';
wwv_flow_imp.g_varchar2_table(1260) := '6564656E7469616C733A2273616D652D6F726967696E227D292E7468656E2866756E6374696F6E2865297B69662821652E6F6B297468726F77206E6577204572726F722861282274706C446C222C652E73746174757329293B72657475726E20652E6172';
wwv_flow_imp.g_varchar2_table(1261) := '72617942756666657228297D292E7468656E2866756E6374696F6E2865297B72657475726E2070725B6F5D3D652C657D29293A50726F6D6973652E72656A656374286E6577204572726F722861282274706C55726C22292929292E7468656E2866756E63';
wwv_flow_imp.g_varchar2_table(1262) := '74696F6E2865297B72657475726E206D7228652C725B305D297D293A50726F6D6973652E72656A656374286E6577204572726F7228612822666D74426164222C652929293B766172206F7D66756E6374696F6E204E7228652C74297B76617220722C6E2C';
wwv_flow_imp.g_varchar2_table(1263) := '6F2C6C3D4D7228652E6C61796F7574292C693D7B7D3B666F72287220696E2063286C2C65292C6529695B725D3D655B725D3B72657475726E20692E6C61796F75743D6C2C50726F6D6973652E616C6C285B6A74286C292C286E3D6C2C6F3D652E666F726D';
wwv_flow_imp.g_varchar2_table(1264) := '61747C7C22706466222C2141727261792E69734172726179286E2E617070656E64297C7C2270646622213D3D6F262622616C6C22213D3D6F3F50726F6D6973652E7265736F6C766528293A50726F6D6973652E616C6C286E2E617070656E642E66696C74';
wwv_flow_imp.g_varchar2_table(1265) := '65722866756E6374696F6E2865297B72657475726E20652626652E75726C7D292E6D61702866756E6374696F6E2865297B76617220743D6B7428652E75726C293B72657475726E2046745B745D3F6E756C6C3A666574636828742C7B63726564656E7469';
wwv_flow_imp.g_varchar2_table(1266) := '616C733A2273616D652D6F726967696E227D292E7468656E2866756E6374696F6E2865297B69662821652E6F6B297468726F77206E6577204572726F72286128227064664C6F6164222C742C652E73746174757329293B72657475726E20652E61727261';
wwv_flow_imp.g_varchar2_table(1267) := '7942756666657228297D292E7468656E2866756E6374696F6E2865297B46745B745D3D657D297D2929295D292E7468656E2866756E6374696F6E28297B72657475726E2066756E6374696F6E28652C74297B76617220723D4D7228652E6C61796F757429';
wwv_flow_imp.g_varchar2_table(1268) := '2C6E3D22616C6C223D3D3D652E666F726D61743F5B22706466222C22786C7378222C22646F6378225D3A5B652E666F726D61747C7C22706466225D3B6328722C65293B766172206F3D67722874292C6C3D7672286F2C652E706172616D737C7C7B7D292C';
wwv_flow_imp.g_varchar2_table(1269) := '693D652E6F75747075747C7C2266696C65223B696628216C2E6C656E6774682972657475726E2050726F6D6973652E72656A656374286E6577204572726F7228652E656D7074794D6573736167657C7C722E656D7074794D6573736167657C7C6128226E';
wwv_flow_imp.g_varchar2_table(1270) := '6F44617461222929293B696628722E62617463682626722E62617463682E6D6178446F637326266C2E6C656E6774683E722E62617463682E6D6178446F63732972657475726E2050726F6D6973652E72656A656374286E6577204572726F722861282262';
wwv_flow_imp.g_varchar2_table(1271) := '617463684D6178222C722E62617463682E6D6178446F63732929293B6966282266696C65223D3D3D692626313D3D3D6C2E6C656E6774682626313D3D3D6E2E6C656E6774687C7C226D65726765223D3D3D692626313D3D3D6E2E6C656E67746826262264';
wwv_flow_imp.g_varchar2_table(1272) := '6F63782D74656D706C61746522213D3D6E5B305D297B76617220733D6E5B305D3B72657475726E207A7228732C722C6C2C65292E7468656E2866756E6374696F6E2874297B766172206E3D417228722C6C5B305D2C73293B6966286C2E6C656E6774683E';
wwv_flow_imp.g_varchar2_table(1273) := '31297B76617220693D722E6261746368262628722E62617463682E6D657267654E616D657C7C722E62617463682E7A69704E616D65297C7C722E66696C654E616D657C7C61282266696C654E616D6522293B6E3D4172287B66696C654E616D653A537472';
wwv_flow_imp.g_varchar2_table(1274) := '696E672869292E7265706C616365282F5C2E7A6970242F692C2222297D2C7B533A6F2E532C543A6F2E542C646F633A7B7D2C706172616D733A652E706172616D737C7C7B7D7D2C73297D72657475726E7B6B696E643A732C646174613A742C6E616D653A';
wwv_flow_imp.g_varchar2_table(1275) := '6E2C636F756E743A6C2E6C656E6774687D7D297D76617220752C663D6E65772077696E646F772E4A535A69702C643D302C703D302C683D722E62617463682626722E62617463682E6368756E6B53697A657C7C352C6D3D7B7D3B666F72287520696E2065';
wwv_flow_imp.g_varchar2_table(1276) := '2E706172616D737C7C7B7D296D5B755D3D652E706172616D735B755D3B6D2E464F524D41544F3D6E2E6C656E6774683E313F22746F646F73223A7B7064663A22706466222C786C73783A22657863656C222C646F63783A22776F7264222C22646F63782D';
wwv_flow_imp.g_varchar2_table(1277) := '74656D706C617465223A22776F7264227D5B6E5B305D5D3B76617220673D7B533A6F2E532C543A6F2E542C646F633A7B7D2C706172616D733A6D7D2C763D7B7D3B66756E6374696F6E206228652C74297B666F722876617220723D652C6E3D323B765B72';
wwv_flow_imp.g_varchar2_table(1278) := '2E746F4C6F7765724361736528295D3B29723D652E7265706C616365282F285C2E5B5E2E5D2B29242F2C225F222B6E2B22243122292C6E2B2B3B765B722E746F4C6F7765724361736528295D3D21302C662E66696C6528722C74292C642B2B7D76617220';
wwv_flow_imp.g_varchar2_table(1279) := '773D50726F6D6973652E7265736F6C766528292C783D722E62617463682626722E62617463682E73756D6D6172793B782626227A6970223D3D3D69262628773D6E2E66696C7465722866756E6374696F6E2865297B72657475726E22646F63782D74656D';
wwv_flow_imp.g_varchar2_table(1280) := '706C61746522213D3D657D292E7265647563652866756E6374696F6E28742C6E297B72657475726E20742E7468656E2866756E6374696F6E28297B76617220743D782E6C61796F75747C7C7B706167653A722E706167652C666F6F7465723A782E666F6F';
wwv_flow_imp.g_varchar2_table(1281) := '7465727C7C722E666F6F7465722C73656374696F6E733A782E73656374696F6E732C786C73783A782E786C73782C66696C654E616D653A782E66696C654E616D657D3B72657475726E20742E66696C654E616D657C7C28742E66696C654E616D653D782E';
wwv_flow_imp.g_varchar2_table(1282) := '66696C654E616D657C7C2230305F726573756D656E22292C7A72286E2C742C5B675D2C65292E7468656E2866756E6374696F6E2865297B6228417228742C672C6E292C65297D297D297D2C7729293B72657475726E20772E7468656E2866756E6374696F';
wwv_flow_imp.g_varchar2_table(1283) := '6E28297B72657475726E206E65772050726F6D6973652866756E6374696F6E28742C6F297B66756E6374696F6E206928297B666F722876617220733D4D6174682E6D696E28702B682C6C2E6C656E677468292C633D50726F6D6973652E7265736F6C7665';
wwv_flow_imp.g_varchar2_table(1284) := '28293B703C733B702B2B292866756E6374696F6E2874297B6E2E666F72456163682866756E6374696F6E286E297B633D632E7468656E2866756E6374696F6E28297B72657475726E207A72286E2C722C5B745D2C65292E7468656E2866756E6374696F6E';
wwv_flow_imp.g_varchar2_table(1285) := '2865297B6228417228722C742C6E292C65297D297D297D297D29286C5B705D293B632E7468656E2866756E6374696F6E28297B652E6F6E50726F67726573732626652E6F6E50726F677265737328702C6C2E6C656E677468292C703C6C2E6C656E677468';
wwv_flow_imp.g_varchar2_table(1286) := '3F73657454696D656F757428692C30293A28652E6F6E50726F67726573732626652E6F6E50726F6772657373282D312C64292C662E67656E65726174654173796E63287B747970653A652E7A6970547970657C7C22626C6F62222C636F6D707265737369';
wwv_flow_imp.g_varchar2_table(1287) := '6F6E3A224445464C415445222C636F6D7072657373696F6E4F7074696F6E733A7B6C6576656C3A367D7D292E7468656E2866756E6374696F6E2865297B766172206E3D4728722E62617463682626722E62617463682E7A69704E616D657C7C6128227A69';
wwv_flow_imp.g_varchar2_table(1288) := '704E616D6522292C67293B74287B6B696E643A227A6970222C646174613A652C6E616D653A45282F5C2E7A6970242F692E74657374286E293F6E3A6E2B222E7A697022292C636F756E743A6C2E6C656E6774682C66696C65733A647D297D2C6F29297D2C';
wwv_flow_imp.g_varchar2_table(1289) := '6F297D73657454696D656F757428692C30297D297D297D28692C74297D297D66756E6374696F6E2046722865297B76617220743D5B5D3B66756E6374696F6E20722865297B28657C7C5B5D292E666F72456163682866756E6374696F6E2865297B652626';
wwv_flow_imp.g_varchar2_table(1290) := '2822636F6469676F223D3D3D652E747970652626227172223D3D3D537472696E6728652E6B696E647C7C22717222292E746F4C6F7765724361736528292626742E696E6465784F6628227172636F646522293C302626742E7075736828227172636F6465';
wwv_flow_imp.g_varchar2_table(1291) := '22292C226772616669636F223D3D3D652E747970652626742E696E6465784F66282263686172746A7322293C302626742E70757368282263686172746A7322292C22666F726D756C6172696F223D3D3D652E747970652626742E696E6465784F6628226A';
wwv_flow_imp.g_varchar2_table(1292) := '737A697022293C302626742E7075736828226A737A697022292C22636F6C756D6E6173223D3D3D652E74797065262628652E636F6C737C7C5B5D292E666F72456163682872292C63655B652E747970655D2626722828652E6669656C64737C7C5B5D292E';
wwv_flow_imp.g_varchar2_table(1293) := '6D61702866756E6374696F6E2865297B72657475726E20652626652E626C6F636B7D29292C22677275706F223D3D3D652E7479706526267228652E73656374696F6E73292C227461626C61223D3D3D652E747970652626722828652E636F6C756D6E737C';
wwv_flow_imp.g_varchar2_table(1294) := '7C5B5D292E6D61702866756E6374696F6E2865297B72657475726E20652626652E63656C6C7D2929297D297D7228652E73656374696F6E73293B766172206E3D652E62617463682626652E62617463682E73756D6D6172793B72657475726E206E262628';
wwv_flow_imp.g_varchar2_table(1295) := '72286E2E73656374696F6E73292C6E2E6C61796F7574262672286E2E6C61796F75742E73656374696F6E7329292C41727261792E6973417272617928652E617070656E64292626652E617070656E642E6C656E6774682626742E7075736828227064666C';
wwv_flow_imp.g_varchar2_table(1296) := '696222292C747D7661722050723D7B7461626C653A227461626C61222C63617264733A227461726A65746173222C64657461696C733A226669636861222C7265636F72643A226669636861222C616C6572743A22616C65727461222C746578743A227465';
wwv_flow_imp.g_varchar2_table(1297) := '78746F222C696D6167653A22696D6167656E222C63686172743A226772616669636F222C636F64653A22636F6469676F222C626172636F64653A22636F6469676F222C666F726D3A22666F726D756C6172696F222C6C696E653A226C696E6561222C636F';
wwv_flow_imp.g_varchar2_table(1298) := '6C756D6E733A22636F6C756D6E6173222C67726F75703A22677275706F222C73706163653A226573706163696F222C7370616365723A226573706163696F222C70616765627265616B3A2273616C746F222C627265616B3A2273616C746F227D3B66756E';
wwv_flow_imp.g_varchar2_table(1299) := '6374696F6E206B7228652C74297B69662822737472696E67223D3D747970656F66206526262240223D3D3D652E6368617241742830292626742626766F69642030213D3D745B652E7375627374722831295D2972657475726E206B7228745B652E737562';
wwv_flow_imp.g_varchar2_table(1300) := '7374722831295D2C74293B69662841727261792E697341727261792865292972657475726E20652E7265647563652866756E6374696F6E28652C72297B766172206E3D22737472696E67223D3D747970656F66207226262240223D3D3D722E6368617241';
wwv_flow_imp.g_varchar2_table(1301) := '74283029262674262641727261792E6973417272617928745B722E7375627374722831295D292C6F3D6B7228722C74293B72657475726E206E3F652E636F6E636174286F293A652E636F6E636174285B6F5D297D2C5B5D293B696628652626226F626A65';
wwv_flow_imp.g_varchar2_table(1302) := '6374223D3D747970656F662065297B76617220723D7B7D3B72657475726E204F626A6563742E6B6579732865292E666F72456163682866756E6374696F6E286E297B725B6E5D3D2264656673223D3D3D6E3F655B6E5D3A6B7228655B6E5D2C74292C2274';
wwv_flow_imp.g_varchar2_table(1303) := '797065223D3D3D6E262622737472696E67223D3D747970656F6620725B6E5D26264F626A6563742E70726F746F747970652E6861734F776E50726F70657274792E63616C6C2850722C725B6E5D2E746F4C6F77657243617365282929262628725B6E5D3D';
wwv_flow_imp.g_varchar2_table(1304) := '50725B725B6E5D2E746F4C6F7765724361736528295D297D292C727D72657475726E20657D66756E6374696F6E204D722865297B76617220743B696628652626226F626A656374223D3D747970656F66206529743D653B656C73657B76617220723D5374';
wwv_flow_imp.g_varchar2_table(1305) := '72696E6728657C7C2222292E7472696D28293B696628227B223D3D3D722E63686172417428302929743D4A534F4E2E70617273652872293B656C7365206966282128743D722E73706C697428222E22292E7265647563652866756E6374696F6E28652C74';
wwv_flow_imp.g_varchar2_table(1306) := '297B72657475726E20653F655B745D3A766F696420307D2C77696E646F772929297468726F77206E6577204572726F72286128226C61796F75744E46222C7229297D72657475726E206B7228742C742E64656673297D66756E6374696F6E204C72286529';
wwv_flow_imp.g_varchar2_table(1307) := '7B69662865297B69662841727261792E697341727261792865297C7C22737472696E6722213D747970656F6620657C7C2F5B232E5C5B5D2F2E746573742865292972657475726E20653B76617220743D652E73706C697428222C22292E6D61702866756E';
wwv_flow_imp.g_varchar2_table(1308) := '6374696F6E2865297B72657475726E20652E7472696D28297D292E66696C74657228426F6F6C65616E293B72657475726E20742E6C656E6774683F743A766F696420307D7D766172206A723D3565332C4F723D3230302C44723D313130302C49723D7B7D';
wwv_flow_imp.g_varchar2_table(1309) := '3B66756E6374696F6E20527228652C742C722C6E297B766172206F3D652E637265617465456C656D656E742874293B72657475726E20722626286F2E636C6173734E616D653D72292C6E756C6C213D6E2626286F2E74657874436F6E74656E743D6E292C';
wwv_flow_imp.g_varchar2_table(1310) := '6F7D66756E6374696F6E2055722865297B72657475726E206E65772050726F6D6973652866756E6374696F6E2874297B76617220723D527228646F63756D656E742C22696672616D65222C226E72702D6672616D6522293B722E73657441747472696275';
wwv_flow_imp.g_varchar2_table(1311) := '7465282273616E64626F78222C22616C6C6F772D73616D652D6F726967696E22292C722E73657441747472696275746528227469746C65222C61282270765469746C652229292C722E6164644576656E744C697374656E657228226C6F6164222C66756E';
wwv_flow_imp.g_varchar2_table(1312) := '6374696F6E28297B7428722E636F6E74656E74446F63756D656E74297D2C7B6F6E63653A21307D292C722E737263646F633D273C21646F63747970652068746D6C3E3C68746D6C3E3C686561643E3C6D65746120636861727365743D227574662D38223E';
wwv_flow_imp.g_varchar2_table(1313) := '3C7374796C653E68746D6C2C626F64797B6D617267696E3A303B70616464696E673A307D626F64797B666F6E743A313370782F312E34202D6170706C652D73797374656D2C426C696E6B4D616353797374656D466F6E742C225365676F65205549222C52';
wwv_flow_imp.g_varchar2_table(1314) := '6F626F746F2C48656C7665746963612C417269616C2C73616E732D73657269663B636F6C6F723A233166323332383B6261636B67726F756E643A236535653765627D2E646F63782D777261707065727B6261636B67726F756E643A7472616E7370617265';
wwv_flow_imp.g_varchar2_table(1315) := '6E7421696D706F7274616E743B70616464696E673A3136707821696D706F7274616E747D2E646F63782D777261707065723E73656374696F6E2E646F63787B626F782D736861646F773A302031707820347078207267626128302C302C302C2E32352921';
wwv_flow_imp.g_varchar2_table(1316) := '696D706F7274616E743B6D617267696E2D626F74746F6D3A3136707821696D706F7274616E743B6D61782D77696474683A313030257D7461626C652E6E72702D677269647B626F726465722D636F6C6C617073653A636F6C6C617073653B6261636B6772';
wwv_flow_imp.g_varchar2_table(1317) := '6F756E643A236666663B666F6E742D73697A653A313270783B7461626C652D6C61796F75743A66697865647D7461626C652E6E72702D677269642074642C7461626C652E6E72702D677269642074687B626F726465723A31707820736F6C696420236437';
wwv_flow_imp.g_varchar2_table(1318) := '646265303B70616464696E673A327078203670783B77686974652D73706163653A7072652D777261703B766572746963616C2D616C69676E3A626F74746F6D3B6F766572666C6F773A68696464656E3B6F766572666C6F772D777261703A616E79776865';
wwv_flow_imp.g_varchar2_table(1319) := '72657D7461626C652E6E72702D677269642074687B6261636B67726F756E643A236565663066333B636F6C6F723A233537363036613B666F6E742D7765696768743A3630303B746578742D616C69676E3A63656E7465723B706F736974696F6E3A737469';
wwv_flow_imp.g_varchar2_table(1320) := '636B793B746F703A303B7A2D696E6465783A327D7461626C652E6E72702D677269642074682E6E72702D726F777B706F736974696F6E3A737469636B793B6C6566743A303B746F703A6175746F3B7A2D696E6465783A313B77696474683A333670787D74';
wwv_flow_imp.g_varchar2_table(1321) := '61626C652E6E72702D677269642074682E6E72702D636F726E65727B6C6566743A303B7A2D696E6465783A333B77696474683A333670787D2E6E72702D656D7074797B70616464696E673A333270783B746578742D616C69676E3A63656E7465723B636F';
wwv_flow_imp.g_varchar2_table(1322) := '6C6F723A233537363036617D3C2F7374796C653E3C2F686561643E3C626F64793E3C2F626F64793E3C2F68746D6C3E272C652E617070656E644368696C642872297D297D7661722042723D7B313A2230222C323A22302E3030222C333A22232C23233022';
wwv_flow_imp.g_varchar2_table(1323) := '2C343A22232C2323302E3030222C393A223025222C31303A22302E303025222C31313A22302E3030452B3030222C31343A2264642F6D6D2F79797979222C31353A22642D6D6D6D2D7979222C31363A22642D6D6D6D222C31373A226D6D6D2D7979222C31';
wwv_flow_imp.g_varchar2_table(1324) := '383A22683A6D6D222C31393A22683A6D6D3A7373222C32303A22683A6D6D222C32313A22683A6D6D3A7373222C32323A2264642F6D6D2F7979797920683A6D6D222C33373A22232C232330222C33383A22232C232330222C33393A22232C2323302E3030';
wwv_flow_imp.g_varchar2_table(1325) := '222C34303A22232C2323302E3030222C34353A226D6D3A7373222C34363A225B685D3A6D6D3A7373222C34393A2240227D3B66756E6374696F6E205F722865297B72657475726E286E657720444F4D506172736572292E706172736546726F6D53747269';
wwv_flow_imp.g_varchar2_table(1326) := '6E6728652C226170706C69636174696F6E2F786D6C22297D66756E6374696F6E20477228652C74297B76617220723D652E66696C652874293B72657475726E20723F722E6173796E632822737472696E6722293A50726F6D6973652E7265736F6C766528';
wwv_flow_imp.g_varchar2_table(1327) := '6E756C6C297D66756E6374696F6E20487228652C74297B666F722876617220723D5B5D2C6E3D653F652E6669727374456C656D656E744368696C643A6E756C6C3B6E3B296E2E6C6F63616C4E616D653D3D3D742626722E70757368286E292C6E3D6E2E6E';
wwv_flow_imp.g_varchar2_table(1328) := '657874456C656D656E745369626C696E673B72657475726E20727D66756E6374696F6E20577228652C74297B72657475726E20487228652C74295B305D7C7C6E756C6C7D66756E6374696F6E2024722865297B76617220742C722C6E3D303B666F722874';
wwv_flow_imp.g_varchar2_table(1329) := '3D303B743C652E6C656E6774682626212828723D652E63686172436F64654174287429293C36357C7C723E3930293B742B2B296E3D32362A6E2B28722D3634293B72657475726E206E2D317D66756E6374696F6E2056722865297B76617220743D22223B';
wwv_flow_imp.g_varchar2_table(1330) := '666F7228652B3D313B653E303B29743D537472696E672E66726F6D43686172436F64652836352B28652D3129253236292B742C653D4D6174682E666C6F6F722828652D31292F3236293B72657475726E20747D66756E6374696F6E2071722865297B7265';
wwv_flow_imp.g_varchar2_table(1331) := '7475726E28653C31303F2230223A2222292B657D66756E6374696F6E2059722865297B76617220743D652626652E676574417474726962757465282272676222293B72657475726E207426262F5E5B302D39412D465D7B387D242F692E74657374287429';
wwv_flow_imp.g_varchar2_table(1332) := '3F2223222B742E7375627374722832293A7426262F5E5B302D39412D465D7B367D242F692E746573742874293F2223222B743A6E756C6C7D66756E6374696F6E205A7228652C742C72297B766172206E3D5B5D2C6F3D303B72657475726E20487228742C';
wwv_flow_imp.g_varchar2_table(1333) := '226322292E666F72456163682866756E6374696F6E2874297B766172206C2C692C732C633D742E67657441747472696275746528227222292C753D633F24722863293A6F2C663D742E67657441747472696275746528227422297C7C226E222C643D5772';
wwv_flow_imp.g_varchar2_table(1334) := '28742C227622292C703D643F642E74657874436F6E74656E743A6E756C6C2C683D652E78665B7061727365496E7428742E67657441747472696275746528227322297C7C2230222C3130295D7C7C7B666D743A2247656E6572616C222C666F6E743A7B7D';
wwv_flow_imp.g_varchar2_table(1335) := '7D2C6D3D6E756C6C2C673D21313B6966286F3D752B312C2128753C307C7C753E3D4F7229297B2273223D3D3D663F6D3D6E756C6C3D3D3D703F6E756C6C3A652E7368617265645B7061727365496E7428702C3130295D3A22696E6C696E65537472223D3D';
wwv_flow_imp.g_varchar2_table(1336) := '3D663F6D3D28733D577228742C2269732229293F732E74657874436F6E74656E743A6E756C6C3A2262223D3D3D663F6D3D61282231223D3D3D703F22796573223A226E6F22293A22737472223D3D3D667C7C2265223D3D3D663F6D3D703A6E756C6C213D';
wwv_flow_imp.g_varchar2_table(1337) := '3D7026262222213D3D70262628693D4E756D6265722870292C6C3D66756E6374696F6E2865297B69662821657C7C2F5E67656E6572616C242F692E746573742865292972657475726E2267656E6572616C223B6966282240223D3D3D652972657475726E';
wwv_flow_imp.g_varchar2_table(1338) := '2274657874223B76617220743D652E7265706C616365282F225B5E225D2A222F672C2222292E7265706C616365282F5C5C2E2F672C2222292E7265706C616365282F5C5B5B5E5C5D5D2A5C5D2F672C66756E6374696F6E2865297B72657475726E2F5E5C';
wwv_flow_imp.g_varchar2_table(1339) := '5B28682B7C6D2B7C732B295C5D242F692E746573742865293F2268223A22227D293B72657475726E2F5B647968735D2F692E746573742874297C7C2F6D2F692E746573742874292626212F5B30235D2F2E746573742874293F2264617465223A226E756D';
wwv_flow_imp.g_varchar2_table(1340) := '626572227D28682E666D74292C69734E614E2869297C7C2274657874223D3D3D6C3F6D3D703A2264617465223D3D3D6C3F6D3D66756E6374696F6E28652C742C72297B766172206E3D6E65772044617465284D6174682E726F756E642838363465352A28';
wwv_flow_imp.g_varchar2_table(1341) := '652B28723F313436323A30292D32353536392929292C6F3D28747C7C2222292E7265706C616365282F225B5E225D2A222F672C2222292E746F4C6F7765724361736528292C6C3D2F687C732F2E74657374286F292C693D2F647C792F2E74657374286F29';
wwv_flow_imp.g_varchar2_table(1342) := '7C7C2F6D2F2E74657374286F292626216C2C733D5B5D2C633D6128226D6F6E74687322292E73706C697428222C22293B72657475726E2069734E614E286E2E67657454696D652829293F537472696E672865293A28216926266C7C7C732E70757368282F';
wwv_flow_imp.g_varchar2_table(1343) := '6D6D6D2F2E74657374286F293F7172286E2E676574555443446174652829292B222D222B635B6E2E6765745554434D6F6E746828295D2B222D222B6E2E67657455544346756C6C5965617228293A7172286E2E676574555443446174652829292B222F22';
wwv_flow_imp.g_varchar2_table(1344) := '2B7172286E2E6765745554434D6F6E746828292B31292B222F222B6E2E67657455544346756C6C596561722829292C6C2626732E70757368287172286E2E676574555443486F7572732829292B223A222B7172286E2E6765745554434D696E7574657328';
wwv_flow_imp.g_varchar2_table(1345) := '29292B282F732F2E74657374286F293F223A222B7172286E2E6765745554435365636F6E64732829293A222229292C732E6A6F696E2822202229297D28692C682E666D742C652E6461746531393034293A226E756D626572223D3D3D6C3F286D3D66756E';
wwv_flow_imp.g_varchar2_table(1346) := '6374696F6E28652C74297B76617220722C6E2C6F2C612C6C2C693D28747C7C2222292E73706C697428223B22292C733D653C302626692E6C656E6774683E3126262222213D3D695B315D2C633D733F695B315D3A695B305D2C753D2F22285B5E225D2A29';
wwv_flow_imp.g_varchar2_table(1347) := '222F2E657865632863292C663D22222C643D22223B72657475726E2075262628303D3D3D632E696E6465784F6628755B305D293F663D755B315D3A643D755B315D292C613D28633D632E7265706C616365282F225B5E225D2A222F672C2222292E726570';
wwv_flow_imp.g_varchar2_table(1348) := '6C616365282F5C5C2E2F672C2222292E7265706C616365282F5C5B5B5E5C5D5D2A5C5D2F672C2222292E7265706C616365282F5F2E2F672C222229292E696E6465784F6628222522293E3D302C6E3D28723D2F5C2E285B30233F5D2B292F2E6578656328';
wwv_flow_imp.g_varchar2_table(1349) := '6329293F725B315D2E6C656E6774683A302C6F3D2F5B23305D2C5B23305D2F2E746573742863292C2F655C2B2F692E746573742863293F652E746F4578706F6E656E7469616C286E293A282F5E5B5E30233F5D2A5C242F2E74657374286329262628663D';
wwv_flow_imp.g_varchar2_table(1350) := '667C7C222422292C61262628652A3D313030292C6C3D4D6174682E6162732865292E746F4C6F63616C65537472696E672822656E2D5553222C7B6D696E696D756D4672616374696F6E4469676974733A6E2C6D6178696D756D4672616374696F6E446967';
wwv_flow_imp.g_varchar2_table(1351) := '6974733A6E2C75736547726F7570696E673A6F7D292C653C30262628733F2F5C282F2E746573742863293F6C3D2228222B6C2B2229223A2F2D2F2E746573742863292626286C3D222D222B6C293A6C3D222D222B6C292C662B6C2B28613F2225223A2222';
wwv_flow_imp.g_varchar2_table(1352) := '292B64297D28692C682E666D74292C673D2130293A286D3D537472696E67287061727365466C6F617428692E746F507265636973696F6E2831352929292C673D213029293B76617220763D682E66696C6C7C7C682E666F6E742E627C7C682E666F6E742E';
wwv_flow_imp.g_varchar2_table(1353) := '697C7C682E666F6E742E636F6C6F727C7C682E683B286E756C6C213D6D26262222213D3D6D7C7C76292626286E5B755D3D7B763A6E756C6C3D3D6D3F22223A537472696E67286D292C6E756D3A672C78663A687D2C722E636F6C733D4D6174682E6D6178';
wwv_flow_imp.g_varchar2_table(1354) := '28722E636F6C732C752B3129297D7D292C6E7D66756E6374696F6E2058722865297B76617220743D22646F63782D74656D706C617465223D3D3D652E6B696E643F22646F6378223A652E6B696E643B72657475726E20652E6461746120696E7374616E63';
wwv_flow_imp.g_varchar2_table(1355) := '656F6620426C6F623F652E646174613A6E657720426C6F62285B652E646174615D2C7B747970653A53725B745D7C7C226170706C69636174696F6E2F6F637465742D73747265616D227D297D766172204A723D7B7064663A22504446222C786C73783A22';
wwv_flow_imp.g_varchar2_table(1356) := '457863656C222C646F63783A22576F7264222C22646F63782D74656D706C617465223A22576F7264227D2C4B723D7B7064663A66756E6374696F6E28652C74297B76617220723D527228646F63756D656E742C22696672616D65222C226E72702D667261';
wwv_flow_imp.g_varchar2_table(1357) := '6D6522293B722E73657441747472696275746528227469746C65222C652E6E616D65292C722E7372633D652E75726C286E657720426C6F62285B745D2C7B747970653A53722E7064667D29292C652E626F64792E617070656E644368696C642872297D2C';
wwv_flow_imp.g_varchar2_table(1358) := '646F63783A66756E6374696F6E28742C6E297B72657475726E2072285B226A737A6970225D292E7468656E2866756E6374696F6E28297B72657475726E20743D652E646F6378707265766965772E75726C2C49725B745D7C7C2849725B745D3D66657463';
wwv_flow_imp.g_varchar2_table(1359) := '68286B742874292C7B63726564656E7469616C733A2273616D652D6F726967696E227D292E7468656E2866756E6374696F6E2865297B69662821652E6F6B297468726F77206E6577204572726F72286128226C69624C6F6164222C7429293B7265747572';
wwv_flow_imp.g_varchar2_table(1360) := '6E20652E7465787428297D292E7468656E2866756E6374696F6E2865297B76617220743D7B6578706F7274733A7B7D7D3B72657475726E206E65772046756E6374696F6E28226D6F64756C65222C226578706F727473222C2272657175697265222C2264';
wwv_flow_imp.g_varchar2_table(1361) := '6566696E65222C65292E63616C6C2877696E646F772C742C742E6578706F7274732C66756E6374696F6E2865297B72657475726E226A737A6970223D3D3D653F77696E646F772E4A535A69703A766F696420307D2C766F69642030292C742E6578706F72';
wwv_flow_imp.g_varchar2_table(1362) := '74737D2C66756E6374696F6E2865297B7468726F77206E6577204572726F72286128226C69624C6F6164222C74292B28652626652E6D6573736167653F222028222B652E6D6573736167652B2229223A222229297D292C49725B745D2E63617463682866';
wwv_flow_imp.g_varchar2_table(1363) := '756E6374696F6E28297B64656C6574652049725B745D7D29292C49725B745D3B76617220747D292E7468656E2866756E6374696F6E2865297B72657475726E20557228742E626F6479292E7468656E2866756E6374696F6E2874297B76617220723D5272';
wwv_flow_imp.g_varchar2_table(1364) := '28742C2264697622292C6F3D527228742C2264697622293B72657475726E20742E626F64792E617070656E644368696C642872292C742E626F64792E617070656E644368696C64286F292C652E72656E6465724173796E63286E2C6F2C722C7B696E5772';
wwv_flow_imp.g_varchar2_table(1365) := '61707065723A21302C75736542617365363455524C3A21302C69676E6F72654C61737452656E646572656450616765427265616B3A21302C6578706572696D656E74616C3A21317D297D297D297D2C786C73783A66756E6374696F6E28652C74297B7661';
wwv_flow_imp.g_varchar2_table(1366) := '72206E2C6F3B66756E6374696F6E206C2874297B72657475726E2041727261792E70726F746F747970652E666F72456163682E63616C6C28652E7368656574732E6368696C6472656E2C66756E6374696F6E28652C72297B652E636C6173734C6973742E';
wwv_flow_imp.g_varchar2_table(1367) := '746F67676C65282269732D616374697665222C723D3D3D74292C652E7365744174747269627574652822617269612D73656C6563746564222C723D3D3D743F2274727565223A2266616C736522297D292C66756E6374696F6E28652C74297B7265747572';
wwv_flow_imp.g_varchar2_table(1368) := '6E20477228652E7A69702C742E70617468292E7468656E2866756E6374696F6E2874297B76617220722C6E2C6F2C612C6C3D7B726F77733A5B5D2C6D65726765733A7B7D2C636F76657265643A7B7D2C636F6C733A302C7769647468733A7B7D2C747275';
wwv_flow_imp.g_varchar2_table(1369) := '6E63617465643A21317D2C693D2D313B69662821742972657475726E206C3B487228577228723D5F722874292E646F63756D656E74456C656D656E742C22636F6C7322292C22636F6C22292E666F72456163682866756E6374696F6E2865297B76617220';
wwv_flow_imp.g_varchar2_table(1370) := '743D2B652E67657441747472696275746528226D696E22292C723D4D6174682E6D696E282B652E67657441747472696275746528226D617822292C4F72292C6F3D7061727365466C6F617428652E67657441747472696275746528227769647468222929';
wwv_flow_imp.g_varchar2_table(1371) := '3B666F72286E3D743B6E3C3D7226262169734E614E286F293B6E2B2B296C2E7769647468735B6E2D315D3D4D6174682E726F756E6428372A6F2B35297D293B76617220733D487228577228722C2273686565744461746122292C22726F7722293B666F72';
wwv_flow_imp.g_varchar2_table(1372) := '286E3D303B6E3C732E6C656E6774683B6E2B2B297B6966286F3D735B6E5D2C613D7061727365496E74286F2E67657441747472696275746528227222292C3130292C28613D69734E614E2861293F692B313A612D31293E3D6A72297B6C2E7472756E6361';
wwv_flow_imp.g_varchar2_table(1373) := '7465643D21303B627265616B7D693D612C6C2E726F77735B615D3D5A7228652C6F2C6C297D72657475726E20487228577228722C226D6572676543656C6C7322292C226D6572676543656C6C22292E666F72456163682866756E6374696F6E2865297B76';
wwv_flow_imp.g_varchar2_table(1374) := '617220742C722C6E2C6F2C612C692C732C632C753D28652E676574417474726962757465282272656622297C7C2222292E73706C697428223A22293B696628323D3D3D752E6C656E677468262628743D2F5E285B412D5A5D2B29285C642B29242F2E6578';
wwv_flow_imp.g_varchar2_table(1375) := '656328755B305D292C723D2F5E285B412D5A5D2B29285C642B29242F2E6578656328755B315D292C742626722626286E3D2B745B325D2D312C6F3D247228745B315D292C613D4D6174682E6D696E282B725B325D2D312C6A722D31292C693D4D6174682E';
wwv_flow_imp.g_varchar2_table(1376) := '6D696E28247228725B315D292C4F722D31292C21286E3E617C7C6F3E69292929297B666F72286C2E6D65726765735B6E2B222C222B6F5D3D7B72733A612D6E2B312C63733A692D6F2B317D2C633D6E3B633C3D613B632B2B29666F7228733D6F3B733C3D';
wwv_flow_imp.g_varchar2_table(1377) := '693B732B2B29633D3D3D6E2626733D3D3D6F7C7C286C2E636F76657265645B632B222C222B735D3D2130293B6C2E636F6C733D4D6174682E6D6178286C2E636F6C732C692B31297D7D292C6C7D297D286E2C6E2E7368656574735B745D292E7468656E28';
wwv_flow_imp.g_varchar2_table(1378) := '66756E6374696F6E2874297B2166756E6374696F6E28652C74297B76617220722C6E2C6F2C6C2C692C732C632C752C662C642C703D652E626F64792C683D742E726F77732E6C656E6774683B696628702E74657874436F6E74656E743D22222C68262674';
wwv_flow_imp.g_varchar2_table(1379) := '2E636F6C73297B666F7228723D527228652C227461626C65222C226E72702D6772696422292C663D527228652C22636F6C67726F757022292C28643D527228652C22636F6C2229292E7374796C652E77696474683D2233367078222C662E617070656E64';
wwv_flow_imp.g_varchar2_table(1380) := '4368696C642864292C6C3D303B6C3C742E636F6C733B6C2B2B2928643D527228652C22636F6C2229292E7374796C652E77696474683D28742E7769647468735B6C5D7C7C3639292B227078222C662E617070656E644368696C642864293B666F7228722E';
wwv_flow_imp.g_varchar2_table(1381) := '617070656E644368696C642866292C286E3D527228652C2274722229292E617070656E644368696C6428527228652C227468222C226E72702D636F726E65722229292C6C3D303B6C3C742E636F6C733B6C2B2B296E2E617070656E644368696C64285272';
wwv_flow_imp.g_varchar2_table(1382) := '28652C227468222C6E756C6C2C5672286C2929293B666F7228722E617070656E644368696C64286E292C6F3D303B6F3C683B6F2B2B297B666F7228286E3D527228652C2274722229292E617070656E644368696C6428527228652C227468222C226E7270';
wwv_flow_imp.g_varchar2_table(1383) := '2D726F77222C6F2B3129292C6C3D303B6C3C742E636F6C733B6C2B2B29742E636F76657265645B6F2B222C222B6C5D7C7C28733D527228652C227464222C6E756C6C2C28693D742E726F77735B6F5D3F742E726F77735B6F5D5B6C5D3A6E756C6C293F69';
wwv_flow_imp.g_varchar2_table(1384) := '2E763A2222292C69262628753D692E78662C732E7374796C652E74657874416C69676E3D752E6826262F5E286C6566747C63656E7465727C726967687429242F2E7465737428752E68293F752E683A692E6E756D3F227269676874223A22222C692E6E75';
wwv_flow_imp.g_varchar2_table(1385) := '6D262621752E77726170262628732E7374796C652E776869746553706163653D226E6F7772617022292C752E66696C6C262628732E7374796C652E6261636B67726F756E643D752E66696C6C292C752E666F6E742E62262628732E7374796C652E666F6E';
wwv_flow_imp.g_varchar2_table(1386) := '745765696768743D2237303022292C752E666F6E742E69262628732E7374796C652E666F6E745374796C653D226974616C696322292C752E666F6E742E75262628732E7374796C652E746578744465636F726174696F6E3D22756E6465726C696E652229';
wwv_flow_imp.g_varchar2_table(1387) := '2C752E666F6E742E636F6C6F72262628732E7374796C652E636F6C6F723D752E666F6E742E636F6C6F72292C752E666F6E742E73697A6526263131213D3D752E666F6E742E73697A65262628732E7374796C652E666F6E7453697A653D4D6174682E726F';
wwv_flow_imp.g_varchar2_table(1388) := '756E642831322A752E666F6E742E73697A652F3131292B2270782229292C28633D742E6D65726765735B6F2B222C222B6C5D29262628632E72733E31262628732E726F775370616E3D4D6174682E6D696E28632E72732C682D6F29292C632E63733E3126';
wwv_flow_imp.g_varchar2_table(1389) := '2628732E636F6C5370616E3D632E637329292C6E2E617070656E644368696C64287329293B722E617070656E644368696C64286E297D702E617070656E644368696C642872297D656C736520702E617070656E644368696C6428527228652C2264697622';
wwv_flow_imp.g_varchar2_table(1390) := '2C226E72702D656D707479222C6128227076456D707479222929297D286F2C74292C652E696E666F2E74657874436F6E74656E743D742E7472756E63617465643F61282270765472756E63222C6A72293A22227D297D72657475726E2072285B226A737A';
wwv_flow_imp.g_varchar2_table(1391) := '6970225D292E7468656E2866756E6374696F6E28297B72657475726E2066756E6374696F6E2865297B76617220743D7B7368656574733A5B5D2C7368617265643A5B5D2C78663A5B5D2C64617465313930343A21312C7A69703A6E756C6C7D3B72657475';
wwv_flow_imp.g_varchar2_table(1392) := '726E2077696E646F772E4A535A69702E6C6F61644173796E632865292E7468656E2866756E6374696F6E2865297B72657475726E20742E7A69703D652C50726F6D6973652E616C6C285B22786C2F776F726B626F6F6B2E786D6C222C22786C2F5F72656C';
wwv_flow_imp.g_varchar2_table(1393) := '732F776F726B626F6F6B2E786D6C2E72656C73222C22786C2F736861726564537472696E67732E786D6C222C22786C2F7374796C65732E786D6C225D2E6D61702866756E6374696F6E2874297B72657475726E20477228652C74297D29297D292E746865';
wwv_flow_imp.g_varchar2_table(1394) := '6E2866756E6374696F6E2865297B69662821655B305D297468726F77206E6577204572726F722822786C73783A20786C2F776F726B626F6F6B2E786D6C22293B76617220723D5F7228655B305D292E646F63756D656E74456C656D656E742C6E3D7B7D3B';
wwv_flow_imp.g_varchar2_table(1395) := '696628655B315D26264872285F7228655B315D292E646F63756D656E74456C656D656E742C2252656C6174696F6E7368697022292E666F72456163682866756E6374696F6E2865297B76617220743D652E67657441747472696275746528225461726765';
wwv_flow_imp.g_varchar2_table(1396) := '7422297C7C22223B6E5B652E6765744174747269627574652822496422295D3D222F223D3D3D742E6368617241742830293F742E736C6963652831293A22786C2F222B747D292C742E64617465313930343D2F5E28317C7472756529242F2E7465737428';
wwv_flow_imp.g_varchar2_table(1397) := '28577228722C22776F726B626F6F6B507222297C7C72292E6765744174747269627574652822646174653139303422297C7C2222292C487228577228722C2273686565747322292C22736865657422292E666F72456163682866756E6374696F6E286529';
wwv_flow_imp.g_varchar2_table(1398) := '7B76617220723D652E6765744174747269627574654E532822687474703A2F2F736368656D61732E6F70656E786D6C666F726D6174732E6F72672F6F6666696365446F63756D656E742F323030362F72656C6174696F6E7368697073222C22696422297C';
wwv_flow_imp.g_varchar2_table(1399) := '7C652E6765744174747269627574652822723A696422293B2276697369626C65223D3D3D28652E6765744174747269627574652822737461746522297C7C2276697369626C65222926266E5B725D26262F776F726B7368656574735C2F2F2E7465737428';
wwv_flow_imp.g_varchar2_table(1400) := '6E5B725D292626742E7368656574732E70757368287B6E616D653A652E67657441747472696275746528226E616D6522292C706174683A6E5B725D7D297D292C655B325D26264872285F7228655B325D292E646F63756D656E74456C656D656E742C2273';
wwv_flow_imp.g_varchar2_table(1401) := '6922292E666F72456163682866756E6374696F6E2865297B76617220723D22222C6E3D577228652C227422293B6E262628723D6E2E74657874436F6E74656E74292C487228652C227222292E666F72456163682866756E6374696F6E2865297B76617220';
wwv_flow_imp.g_varchar2_table(1402) := '743D577228652C227422293B74262628722B3D742E74657874436F6E74656E74297D292C742E7368617265642E707573682872297D292C655B335D297B766172206F3D5F7228655B335D292E646F63756D656E74456C656D656E742C613D7B7D2C6C3D5B';
wwv_flow_imp.g_varchar2_table(1403) := '5D2C693D5B5D3B4872285772286F2C226E756D466D747322292C226E756D466D7422292E666F72456163682866756E6374696F6E2865297B615B652E67657441747472696275746528226E756D466D74496422295D3D652E676574417474726962757465';
wwv_flow_imp.g_varchar2_table(1404) := '2822666F726D6174436F646522297D292C4872285772286F2C22666F6E747322292C22666F6E7422292E666F72456163682866756E6374696F6E2865297B76617220743D577228652C22737A22293B6C2E70757368287B623A2121577228652C22622229';
wwv_flow_imp.g_varchar2_table(1405) := '2C693A2121577228652C226922292C753A2121577228652C227522292C636F6C6F723A597228577228652C22636F6C6F722229292C73697A653A743F7061727365466C6F617428742E676574417474726962757465282276616C2229293A6E756C6C7D29';
wwv_flow_imp.g_varchar2_table(1406) := '7D292C4872285772286F2C2266696C6C7322292C2266696C6C22292E666F72456163682866756E6374696F6E2865297B76617220743D577228652C227061747465726E46696C6C22293B692E707573682874262622736F6C6964223D3D3D742E67657441';
wwv_flow_imp.g_varchar2_table(1407) := '747472696275746528227061747465726E5479706522293F597228577228742C226667436F6C6F722229293A6E756C6C297D292C4872285772286F2C2263656C6C58667322292C22786622292E666F72456163682866756E6374696F6E2865297B766172';
wwv_flow_imp.g_varchar2_table(1408) := '20723D652E67657441747472696275746528226E756D466D74496422297C7C2230222C6E3D577228652C22616C69676E6D656E7422293B742E78662E70757368287B666D743A615B725D7C7C42725B725D7C7C2247656E6572616C222C666F6E743A6C5B';
wwv_flow_imp.g_varchar2_table(1409) := '2B28652E6765744174747269627574652822666F6E74496422297C7C30295D7C7C7B7D2C66696C6C3A695B2B28652E676574417474726962757465282266696C6C496422297C7C30295D7C7C6E756C6C2C683A6E26266E2E676574417474726962757465';
wwv_flow_imp.g_varchar2_table(1410) := '2822686F72697A6F6E74616C22292C777261703A2128216E7C7C223122213D3D6E2E676574417474726962757465282277726170546578742229297D297D297D72657475726E20747D297D2874297D292E7468656E2866756E6374696F6E2874297B6966';
wwv_flow_imp.g_varchar2_table(1411) := '2821286E3D74292E7368656574732E6C656E677468297468726F77206E6577204572726F722822786C737822293B72657475726E20557228652E626F6479297D292E7468656E2866756E6374696F6E2874297B72657475726E206F3D742C6E2E73686565';
wwv_flow_imp.g_varchar2_table(1412) := '74732E6C656E6774683E3126266E2E7368656574732E666F72456163682866756E6374696F6E28742C72297B766172206E3D527228646F63756D656E742C22627574746F6E222C226E72702D746162222C742E6E616D65293B6E2E747970653D22627574';
wwv_flow_imp.g_varchar2_table(1413) := '746F6E222C6E2E7365744174747269627574652822726F6C65222C2274616222292C6E2E6164644576656E744C697374656E65722822636C69636B222C66756E6374696F6E28297B6C2872297D292C652E7368656574732E617070656E644368696C6428';
wwv_flow_imp.g_varchar2_table(1414) := '6E297D292C6C2830297D297D7D3B66756E6374696F6E20517228652C74297B76617220723D77696E646F772E617065782626617065782E6A51756572793B69662821727C7C21722E666E7C7C21722E666E2E6469616C6F672972657475726E20652E666F';
wwv_flow_imp.g_varchar2_table(1415) := '72456163682866756E6374696F6E2865297B22706466223D3D3D652E6B696E643F77696E646F772E6F70656E2855524C2E6372656174654F626A65637455524C285872286529292C225F626C616E6B22293A78722858722865292C652E6E616D65297D29';
wwv_flow_imp.g_varchar2_table(1416) := '2C6E756C6C3B2166756E6374696F6E28297B69662821646F63756D656E742E676574456C656D656E744279496428226E72702D6373732229297B76617220653D527228646F63756D656E742C227374796C6522293B652E69643D226E72702D637373222C';
wwv_flow_imp.g_varchar2_table(1417) := '652E74657874436F6E74656E743D272E6E72702D6469616C6F67202E75692D6469616C6F672D636F6E74656E742E6E72707B646973706C61793A666C65783B666C65782D646972656374696F6E3A636F6C756D6E3B70616464696E673A303B6F76657266';
wwv_flow_imp.g_varchar2_table(1418) := '6C6F773A68696464656E7D2E6E72702D6261727B646973706C61793A666C65783B616C69676E2D6974656D733A63656E7465723B6761703A3870783B666C65783A6E6F6E653B6D696E2D6865696768743A343470783B70616464696E673A367078203132';
wwv_flow_imp.g_varchar2_table(1419) := '70783B626F782D73697A696E673A626F726465722D626F783B626F726465722D626F74746F6D3A31707820736F6C696420766172282D2D75742D636F6D706F6E656E742D626F726465722D636F6C6F722C23643764626530293B6261636B67726F756E64';
wwv_flow_imp.g_varchar2_table(1420) := '3A766172282D2D75742D726567696F6E2D6261636B67726F756E642D636F6C6F722C23666666297D2E6E72702D746162737B646973706C61793A666C65783B6761703A3470783B666C65783A302031206175746F3B6D696E2D77696474683A303B6F7665';
wwv_flow_imp.g_varchar2_table(1421) := '72666C6F772D783A6175746F7D2E6E72702D746162732E6E72702D7368656574737B666C65783A312031206175746F7D2E6E72702D746162732E6E72702D666D74733A6E6F74283A656D707479297B70616464696E672D72696768743A3870783B6D6172';
wwv_flow_imp.g_varchar2_table(1422) := '67696E2D72696768743A3470783B626F726465722D72696768743A31707820736F6C696420766172282D2D75742D636F6D706F6E656E742D626F726465722D636F6C6F722C23643764626530297D2E6E72702D7461627B666C65783A6E6F6E653B6D6178';
wwv_flow_imp.g_varchar2_table(1423) := '2D77696474683A32323070783B70616464696E673A35707820313270783B626F726465723A31707820736F6C6964207472616E73706172656E743B626F726465722D7261646975733A3470783B6261636B67726F756E643A7472616E73706172656E743B';
wwv_flow_imp.g_varchar2_table(1424) := '636F6C6F723A766172282D2D75742D636F6D706F6E656E742D746578742D64656661756C742D636F6C6F722C23316632333238293B666F6E743A696E68657269743B666F6E742D73697A653A313270783B77686974652D73706163653A6E6F777261703B';
wwv_flow_imp.g_varchar2_table(1425) := '6F766572666C6F773A68696464656E3B746578742D6F766572666C6F773A656C6C69707369733B637572736F723A706F696E7465727D2E6E72702D7461623A686F7665727B6261636B67726F756E643A766172282D2D75742D636F6D706F6E656E742D68';
wwv_flow_imp.g_varchar2_table(1426) := '6967686C696768742D6261636B67726F756E642D636F6C6F722C7267626128302C302C302C2E303529297D2E6E72702D7461622E69732D6163746976657B626F726465722D636F6C6F723A766172282D2D75742D636F6D706F6E656E742D626F72646572';
wwv_flow_imp.g_varchar2_table(1427) := '2D636F6C6F722C23643764626530293B6261636B67726F756E643A766172282D2D75742D70616C657474652D7072696D6172792D73686164652C7267626128352C3131342C3230362C2E3129293B666F6E742D7765696768743A3630307D2E6E72702D69';
wwv_flow_imp.g_varchar2_table(1428) := '6E666F7B666C65783A6E6F6E653B636F6C6F723A766172282D2D75742D636F6D706F6E656E742D746578742D6D757465642D636F6C6F722C23353736303661293B666F6E742D73697A653A313270783B77686974652D73706163653A6E6F777261707D2E';
wwv_flow_imp.g_varchar2_table(1429) := '6E72702D646C7B666C65783A6E6F6E653B6D617267696E2D6C6566743A6175746F7D2E6E72702D626F64797B706F736974696F6E3A72656C61746976653B666C65783A312031206175746F3B6D696E2D6865696768743A303B6261636B67726F756E643A';
wwv_flow_imp.g_varchar2_table(1430) := '236535653765627D2E6E72702D6672616D657B646973706C61793A626C6F636B3B77696474683A313030253B6865696768743A313030253B626F726465723A303B6261636B67726F756E643A236666667D2E6E72702E69732D6D6F76696E67202E6E7270';
wwv_flow_imp.g_varchar2_table(1431) := '2D6672616D657B706F696E7465722D6576656E74733A6E6F6E657D2E6E72702D6D73677B70616464696E673A3438707820323470783B746578742D616C69676E3A63656E7465723B636F6C6F723A766172282D2D75742D636F6D706F6E656E742D746578';
wwv_flow_imp.g_varchar2_table(1432) := '742D6D757465642D636F6C6F722C23353736303661297D2E6E72702D626F64792E69732D6C6F6164696E673A3A61667465727B636F6E74656E743A22223B706F736974696F6E3A6162736F6C7574653B6C6566743A3530253B746F703A3530253B776964';
wwv_flow_imp.g_varchar2_table(1433) := '74683A333270783B6865696768743A333270783B6D617267696E3A2D3136707820302030202D313670783B626F726465723A33707820736F6C6964207267626128302C302C302C2E3135293B626F726465722D746F702D636F6C6F723A7267626128302C';
wwv_flow_imp.g_varchar2_table(1434) := '302C302C2E3535293B626F726465722D7261646975733A3530253B616E696D6174696F6E3A6E72702D7370696E202E3873206C696E65617220696E66696E6974657D406B65796672616D6573206E72702D7370696E7B746F7B7472616E73666F726D3A72';
wwv_flow_imp.g_varchar2_table(1435) := '6F7461746528333630646567297D7D272B746E2C646F63756D656E742E686561642E617070656E644368696C642865297D7D28293B766172206F3D5B5D2C6C3D302C693D7B7D2C733D527228646F63756D656E742C22646976222C226E727022292C633D';
wwv_flow_imp.g_varchar2_table(1436) := '527228646F63756D656E742C22646976222C226E72702D62617222292C753D527228646F63756D656E742C22646976222C226E72702D74616273206E72702D666D747322292C663D527228646F63756D656E742C22627574746F6E222C22742D42757474';
wwv_flow_imp.g_varchar2_table(1437) := '6F6E20742D427574746F6E2D2D736D616C6C20742D427574746F6E2D2D69636F6E4C656674206E72702D646C22293B696628692E7368656574733D527228646F63756D656E742C22646976222C226E72702D74616273206E72702D73686565747322292C';
wwv_flow_imp.g_varchar2_table(1438) := '692E696E666F3D527228646F63756D656E742C227370616E222C226E72702D696E666F22292C692E626F64793D527228646F63756D656E742C22646976222C226E72702D626F647922292C692E75726C3D66756E6374696F6E2865297B76617220743D55';
wwv_flow_imp.g_varchar2_table(1439) := '524C2E6372656174654F626A65637455524C2865293B72657475726E206F2E707573682874292C747D2C752E7365744174747269627574652822726F6C65222C227461626C69737422292C692E7368656574732E7365744174747269627574652822726F';
wwv_flow_imp.g_varchar2_table(1440) := '6C65222C227461626C69737422292C662E747970653D22627574746F6E222C662E617070656E644368696C6428527228646F63756D656E742C227370616E222C22742D49636F6E20742D49636F6E2D2D6C6566742066612066612D646F776E6C6F616422';
wwv_flow_imp.g_varchar2_table(1441) := '29292C662E617070656E644368696C6428527228646F63756D656E742C227370616E222C22742D427574746F6E2D6C6162656C222C6128227076446F776E6C6F6164222929292C662E6164644576656E744C697374656E65722822636C69636B222C6675';
wwv_flow_imp.g_varchar2_table(1442) := '6E6374696F6E28297B787228587228655B6C5D292C655B6C5D2E6E616D65297D292C632E617070656E644368696C642875292C632E617070656E644368696C6428692E736865657473292C632E617070656E644368696C6428692E696E666F292C742626';
wwv_flow_imp.g_varchar2_table(1443) := '616E28742E656D61696C292626742E616A61784964656E7469666965722626617065782E736572766572297B76617220643D527228646F63756D656E742C22627574746F6E222C22742D427574746F6E20742D427574746F6E2D2D736D616C6C20742D42';
wwv_flow_imp.g_varchar2_table(1444) := '7574746F6E2D2D69636F6E4C656674206E72702D6D61696C22293B642E747970653D22627574746F6E222C642E617070656E644368696C6428527228646F63756D656E742C227370616E222C22742D49636F6E20742D49636F6E2D2D6C65667420666120';
wwv_flow_imp.g_varchar2_table(1445) := '66612D656E76656C6F70652D6F2229292C642E617070656E644368696C6428527228646F63756D656E742C227370616E222C22742D427574746F6E2D6C6162656C222C6128226D61696C42746E222929292C642E6164644576656E744C697374656E6572';
wwv_flow_imp.g_varchar2_table(1446) := '2822636C69636B222C66756E6374696F6E28297B2166756E6374696F6E28652C742C72297B766172206F2C6C3D617065782E6A51756572792C693D616E28722E656D61696C292C733D655B745D2C633D7B7D2C753D6E756C6C2C663D21312C643D527228';
wwv_flow_imp.g_varchar2_table(1447) := '646F63756D656E742C22666F726D222C226E72702D6D61696C2D666F726D22292C703D527228646F63756D656E742C22646976222C226E72702D6D61696C2D65727222292C683D2B2B726E3B66756E6374696F6E206D28652C742C72297B766172206E3D';
wwv_flow_imp.g_varchar2_table(1448) := '527228646F63756D656E742C22646976222C226E72702D6D61696C2D726F7722292C6F3D527228646F63756D656E742C226C6162656C222C6E756C6C2C74293B72657475726E20722E69643D226E72702D6D61696C2D222B682B222D222B652C6F2E6874';
wwv_flow_imp.g_varchar2_table(1449) := '6D6C466F723D722E69642C6E2E617070656E644368696C64286F292C6E2E617070656E644368696C642872292C642E617070656E644368696C64286E292C727D642E73657441747472696275746528226E6F76616C6964617465222C2222292C702E7365';
wwv_flow_imp.g_varchar2_table(1450) := '744174747269627574652822726F6C65222C22616C65727422292C642E617070656E644368696C642870292C692E666F72456163682866756E6374696F6E2865297B76617220743D527228646F63756D656E742C22696E707574222C226E72702D6D6169';
wwv_flow_imp.g_varchar2_table(1451) := '6C2D696E22293B742E747970653D2274657874222C742E7365744174747269627574652822696E7075746D6F6465222C22656D61696C22292C742E73657441747472696275746528226175746F636F6D706C657465222C22656D61696C22292C742E7370';
wwv_flow_imp.g_varchar2_table(1452) := '656C6C636865636B3D21312C635B655D3D6D28652C6128226D61696C5F222B65292C74297D292C642E617070656E644368696C6428527228646F63756D656E742C22646976222C226E72702D6D61696C2D68696E74222C6128226D61696C48696E742229';
wwv_flow_imp.g_varchar2_table(1453) := '29292C632E7375626A6563743D6D28227375626A656374222C6128226D61696C5375626A65637422292C527228646F63756D656E742C22696E707574222C226E72702D6D61696C2D696E2229292C632E7375626A6563742E747970653D2274657874222C';
wwv_flow_imp.g_varchar2_table(1454) := '632E7375626A6563742E6D61784C656E6774683D3230302C632E7375626A6563742E76616C75653D537472696E6728732E6E616D65292E7265706C616365282F5C2E5B5E2E5D2B242F2C2222292C632E626F64793D6D2822626F6479222C6128226D6169';
wwv_flow_imp.g_varchar2_table(1455) := '6C426F647922292C527228646F63756D656E742C227465787461726561222C226E72702D6D61696C2D696E2229292C632E626F64792E726F77733D362C632E626F64792E6D61784C656E6774683D656E2E6D6178426F64793B76617220673D527228646F';
wwv_flow_imp.g_varchar2_table(1456) := '63756D656E742C22646976222C226E72702D6D61696C2D666F6F7422292C763D527228646F63756D656E742C22646976222C226E72702D6D61696C2D61747422292C623D527228646F63756D656E742C227370616E222C6E756C6C2C732E6E616D65293B';
wwv_flow_imp.g_varchar2_table(1457) := '696628762E617070656E644368696C6428527228646F63756D656E742C227370616E222C2266612066612D7061706572636C69702229292C762E617070656E644368696C642862292C672E617070656E644368696C642876292C652E6C656E6774683E31';
wwv_flow_imp.g_varchar2_table(1458) := '297B76617220773D527228646F63756D656E742C226C6162656C222C226E72702D6D61696C2D616C6C22293B28753D527228646F63756D656E742C22696E7075742229292E747970653D22636865636B626F78222C772E617070656E644368696C642875';
wwv_flow_imp.g_varchar2_table(1459) := '292C772E617070656E644368696C6428646F63756D656E742E637265617465546578744E6F6465286128226D61696C416C6C222929292C752E6164644576656E744C697374656E657228226368616E6765222C66756E6374696F6E28297B622E74657874';
wwv_flow_imp.g_varchar2_table(1460) := '436F6E74656E743D28752E636865636B65643F653A5B735D292E6D61702866756E6374696F6E2865297B72657475726E20652E6E616D657D292E6A6F696E28222C2022297D292C672E617070656E644368696C642877297D66756E6374696F6E20782865';
wwv_flow_imp.g_varchar2_table(1461) := '2C74297B702E74657874436F6E74656E743D22222C702E617070656E644368696C6428527228646F63756D656E742C227370616E222C2266612066612D6578636C616D6174696F6E2D636972636C652229292C702E617070656E644368696C6428527228';
wwv_flow_imp.g_varchar2_table(1462) := '646F63756D656E742C227370616E222C6E756C6C2C6529292C702E7363726F6C6C496E746F566965772626702E7363726F6C6C496E746F56696577287B626C6F636B3A226E656172657374227D292C742626742E666F63757328297D66756E6374696F6E';
wwv_flow_imp.g_varchar2_table(1463) := '20792865297B663D653B76617220743D6F2E706172656E7428292E66696E6428222E75692D6469616C6F672D627574746F6E70616E6520627574746F6E22293B742E70726F70282264697361626C6564222C65292C742E6C61737428292E746578742861';
wwv_flow_imp.g_varchar2_table(1464) := '28653F226D61696C53656E64696E67223A226D61696C53656E642229292C4F626A6563742E6B6579732863292E666F72456163682866756E6374696F6E2874297B635B745D2E64697361626C65643D657D292C75262628752E64697361626C65643D6529';
wwv_flow_imp.g_varchar2_table(1465) := '7D66756E6374696F6E204528297B6966282166297B702E74657874436F6E74656E743D22223B76617220743D7B7375626A6563743A632E7375626A6563742E76616C75652E7472696D28292C626F64793A632E626F64792E76616C75657D2C6C3D302C64';
wwv_flow_imp.g_varchar2_table(1466) := '3D6E756C6C3B696628692E666F72456163682866756E6374696F6E2865297B76617220723D6E6E28635B655D2E76616C7565293B6C2B3D722E6C656E6774682C722E666F72456163682866756E6374696F6E2874297B647C7C6F6E2874297C7C28643D7B';
wwv_flow_imp.g_varchar2_table(1467) := '613A742C656C3A635B655D7D297D292C745B655D3D722E6A6F696E28222C22297D292C742E746F29696628642978286128226D61696C426164222C642E61292C642E656C293B656C7365206966286C3E656E2E6D6178526370742978286128226D61696C';
wwv_flow_imp.g_varchar2_table(1468) := '4D6178222C656E2E6D61785263707429293B656C736520696628742E7375626A656374297B76617220683D752626752E636865636B65643F653A5B735D3B696628682E7265647563652866756E6374696F6E28652C74297B72657475726E20652B587228';
wwv_flow_imp.g_varchar2_table(1469) := '74292E73697A657D2C30293E313034383537362A656E2E6D61784D422978286128226D61696C53697A65222C656E2E6D61784D4229293B656C73657B79282130293B766172206D3D617065782E7574696C2626617065782E7574696C2E73686F77537069';
wwv_flow_imp.g_varchar2_table(1470) := '6E6E65723F617065782E7574696C2E73686F775370696E6E6572286F2E706172656E742829293A6E756C6C3B79722822656D61696C2D7374617274222C7B746F3A742E746F2C63633A742E63632C6263633A742E6263632C7375626A6563743A742E7375';
wwv_flow_imp.g_varchar2_table(1471) := '626A6563747D292C66756E6374696F6E28652C742C72297B72657475726E2050726F6D6973652E616C6C28652E6D61702866756E6374696F6E2865297B72657475726E20743D58722865292C6E65772050726F6D6973652866756E6374696F6E28652C72';
wwv_flow_imp.g_varchar2_table(1472) := '297B766172206E3D6E65772046696C655265616465723B6E2E6F6E6572726F723D66756E6374696F6E28297B72286E6577204572726F72286128227265616446696C65222929297D2C6E2E6F6E6C6F61643D66756E6374696F6E28297B76617220742C72';
wwv_flow_imp.g_varchar2_table(1473) := '3D537472696E67286E2E726573756C74292E7265706C616365282F5E646174613A5B5E2C5D2A2C2F2C2222292C6F3D5B5D3B666F7228743D303B743C722E6C656E6774683B742B3D336534296F2E7075736828722E73756273747228742C33653429293B';
wwv_flow_imp.g_varchar2_table(1474) := '65286F297D2C6E2E7265616441734461746155524C2874297D293B76617220747D29292E7468656E2866756E6374696F6E286F297B766172206C3D7B7830353A22454D41494C222C7830343A6E2C7830313A4A534F4E2E737472696E67696679287B746F';
wwv_flow_imp.g_varchar2_table(1475) := '3A742E746F2C63633A742E63637C7C22222C6263633A742E6263637C7C22222C7375626A6563743A742E7375626A6563742C626F64793A742E626F64792C66696C65733A652E6D61702866756E6374696F6E2865297B72657475726E7B6E616D653A652E';
wwv_flow_imp.g_varchar2_table(1476) := '6E616D652C6B696E643A22646F63782D74656D706C617465223D3D3D652E6B696E643F22646F6378223A652E6B696E647D7D297D297D3B72657475726E206F2E666F72456163682866756E6374696F6E28652C74297B6C5B226630222B28742B31295D3D';
wwv_flow_imp.g_varchar2_table(1477) := '657D292C6E65772050726F6D6973652866756E6374696F6E28652C74297B617065782E7365727665722E706C7567696E28722C6C2C7B64617461547970653A226A736F6E227D292E7468656E2866756E6374696F6E2872297B722626722E6F6B3F652872';
wwv_flow_imp.g_varchar2_table(1478) := '293A74286E6577204572726F7228722626722E6D73677C7C6128226D61696C4661696C222929297D2C66756E6374696F6E28652C722C6E297B74286E6577204572726F7228612822636F6D6D457272222C6E7C7C722929297D297D297D297D28682C742C';
wwv_flow_imp.g_varchar2_table(1479) := '722E616A61784964656E746966696572292E7468656E2866756E6374696F6E2865297B6D2626286D2E72656D6F766528292C6D3D6E756C6C292C663D21312C6F2E6469616C6F672822636C6F736522292C4372286128226D61696C53656E74222C742E74';
wwv_flow_imp.g_varchar2_table(1480) := '6F2E73706C697428222C22292E6A6F696E28222C20222929292C79722822656D61696C2D73656E74222C7B746F3A742E746F2C63633A742E63632C6263633A742E6263632C7375626A6563743A742E7375626A6563742C66696C65733A682E6D61702866';
wwv_flow_imp.g_varchar2_table(1481) := '756E6374696F6E2865297B72657475726E20652E6E616D657D292C69643A652E69647D297D2C66756E6374696F6E2865297B6D26266D2E72656D6F766528292C79282131292C78286128226D61696C457272222C652E6D65737361676529292C79722822';
wwv_flow_imp.g_varchar2_table(1482) := '656D61696C2D6572726F72222C7B6D6573736167653A652E6D6573736167657D297D297D7D656C73652078286128226D61696C5375626A52657122292C632E7375626A656374293B656C73652078286128226D61696C546F52657122292C632E746F297D';
wwv_flow_imp.g_varchar2_table(1483) := '7D642E617070656E644368696C642867292C642E6164644576656E744C697374656E657228227375626D6974222C66756E6374696F6E2865297B652E70726576656E7444656661756C7428292C4528297D292C6F3D6C2864292E6469616C6F67287B6D6F';
wwv_flow_imp.g_varchar2_table(1484) := '64616C3A21302C7469746C653A6128226D61696C5469746C6522292C6469616C6F67436C6173733A226E72702D6D61696C2D6469616C6F67222C77696474683A4D6174682E6D696E2877696E646F772E696E6E657257696474682D34302C353630292C68';
wwv_flow_imp.g_varchar2_table(1485) := '65696768743A226175746F222C6D61784865696768743A77696E646F772E696E6E65724865696768742D34302C726573697A61626C653A21312C627574746F6E733A5B7B746578743A6128226D61696C43616E63656C22292C636C69636B3A66756E6374';
wwv_flow_imp.g_varchar2_table(1486) := '696F6E28297B667C7C6F2E6469616C6F672822636C6F736522297D7D2C7B746578743A6128226D61696C53656E6422292C636C6173733A2275692D627574746F6E2D2D686F74222C636C69636B3A457D5D2C6265666F7265436C6F73653A66756E637469';
wwv_flow_imp.g_varchar2_table(1487) := '6F6E28297B72657475726E21667D2C636C6F73653A66756E6374696F6E28297B6F2E6469616C6F67282264657374726F7922292E72656D6F766528297D7D292C632E746F2E666F63757328297D28652C6C2C74297D292C632E617070656E644368696C64';
wwv_flow_imp.g_varchar2_table(1488) := '2864297D66756E6374696F6E20702874297B76617220723D655B745D2C6E3D22646F63782D74656D706C617465223D3D3D722E6B696E643F22646F6378223A722E6B696E643B72657475726E206C3D742C692E6E616D653D722E6E616D652C4172726179';
wwv_flow_imp.g_varchar2_table(1489) := '2E70726F746F747970652E666F72456163682E63616C6C28752E6368696C6472656E2C66756E6374696F6E28652C72297B652E636C6173734C6973742E746F67676C65282269732D616374697665222C723D3D3D74292C652E7365744174747269627574';
wwv_flow_imp.g_varchar2_table(1490) := '652822617269612D73656C6563746564222C723D3D3D743F2274727565223A2266616C736522297D292C692E626F64792E74657874436F6E74656E743D22222C692E7368656574732E74657874436F6E74656E743D22222C692E696E666F2E7465787443';
wwv_flow_imp.g_varchar2_table(1491) := '6F6E74656E743D22222C692E24642626692E24642E6469616C6F6728226F7074696F6E222C227469746C65222C722E6E616D65292C692E626F64792E636C6173734C6973742E616464282269732D6C6F6164696E6722292C50726F6D6973652E7265736F';
wwv_flow_imp.g_varchar2_table(1492) := '6C766528292E7468656E2866756E6374696F6E28297B72657475726E204B725B6E5D28692C5872287229297D292E63617463682866756E6374696F6E2865297B77696E646F772E636F6E736F6C652626636F6E736F6C652E6572726F7228226E6F766152';
wwv_flow_imp.g_varchar2_table(1493) := '65706F72742070726576696577222C65292C692E626F64792E74657874436F6E74656E743D22222C692E7368656574732E74657874436F6E74656E743D22222C692E626F64792E617070656E644368696C6428527228646F63756D656E742C2264697622';
wwv_flow_imp.g_varchar2_table(1494) := '2C226E72702D6D7367222C61282270764572726F72222929297D292E7468656E2866756E6374696F6E28297B692E626F64792E636C6173734C6973742E72656D6F7665282269732D6C6F6164696E6722297D297D66756E6374696F6E20682865297B732E';
wwv_flow_imp.g_varchar2_table(1495) := '636C6173734C6973742E746F67676C65282269732D6D6F76696E67222C65297D72657475726E20632E617070656E644368696C642866292C732E617070656E644368696C642863292C732E617070656E644368696C6428692E626F6479292C652E6C656E';
wwv_flow_imp.g_varchar2_table(1496) := '6774683E312626652E666F72456163682866756E6374696F6E28652C74297B76617220723D527228646F63756D656E742C22627574746F6E222C226E72702D746162222C4A725B652E6B696E645D7C7C652E6B696E64293B722E747970653D2262757474';
wwv_flow_imp.g_varchar2_table(1497) := '6F6E222C722E7365744174747269627574652822726F6C65222C2274616222292C722E7469746C653D652E6E616D652C722E6164644576656E744C697374656E65722822636C69636B222C66756E6374696F6E28297B74213D3D6C2626702874297D292C';
wwv_flow_imp.g_varchar2_table(1498) := '752E617070656E644368696C642872297D292C692E24643D722873292E6469616C6F67287B6D6F64616C3A21302C7469746C653A655B305D2E6E616D652C6469616C6F67436C6173733A226E72702D6469616C6F67222C77696474683A4D6174682E6D69';
wwv_flow_imp.g_varchar2_table(1499) := '6E2877696E646F772E696E6E657257696474682D34302C4472292C6865696768743A4D6174682E6D61782877696E646F772E696E6E65724865696768742D34302C333230292C726573697A6553746172743A66756E6374696F6E28297B68282130297D2C';
wwv_flow_imp.g_varchar2_table(1500) := '726573697A6553746F703A66756E6374696F6E28297B68282131297D2C6472616753746172743A66756E6374696F6E28297B68282130297D2C6472616753746F703A66756E6374696F6E28297B68282131297D2C636C6F73653A66756E6374696F6E2829';
wwv_flow_imp.g_varchar2_table(1501) := '7B6F2E666F72456163682866756E6374696F6E2865297B55524C2E7265766F6B654F626A65637455524C2865297D292C722873292E6469616C6F67282264657374726F7922292E72656D6F766528292C79722822707265766965772D636C6F7365222C7B';
wwv_flow_imp.g_varchar2_table(1502) := '7D297D7D292C702830292C697D76617220656E3D7B6D6F6465733A7B746F3A5B22746F225D2C746F5F63633A5B22746F222C226363225D2C746F5F63635F6263633A5B22746F222C226363222C22626363225D7D2C6D6178526370743A35302C6D61784D';
wwv_flow_imp.g_varchar2_table(1503) := '423A32302C6D6178426F64793A3465337D2C746E3D222E6E72702D6D61696C7B666C65783A6E6F6E653B6D617267696E2D6C6566743A6175746F7D2E6E72702D6D61696C2B2E6E72702D646C7B6D617267696E2D6C6566743A307D2E6E72702D6D61696C';
wwv_flow_imp.g_varchar2_table(1504) := '2D6469616C6F67202E75692D6469616C6F672D636F6E74656E742E6E72702D6D61696C2D666F726D7B70616464696E673A3230707820323470782038707821696D706F7274616E743B6F766572666C6F773A6175746F7D2E6E72702D6D61696C2D666F72';
wwv_flow_imp.g_varchar2_table(1505) := '6D7B646973706C61793A666C65783B666C65782D646972656374696F6E3A636F6C756D6E3B6761703A313470783B70616464696E673A323070782032347078203870783B626F782D73697A696E673A626F726465722D626F787D2E6E72702D6D61696C2D';
wwv_flow_imp.g_varchar2_table(1506) := '726F777B646973706C61793A666C65783B666C65782D646972656374696F6E3A636F6C756D6E3B6761703A3670787D2E6E72702D6D61696C2D726F77206C6162656C7B666F6E742D73697A653A313270783B666F6E742D7765696768743A3630303B636F';
wwv_flow_imp.g_varchar2_table(1507) := '6C6F723A766172282D2D75742D636F6D706F6E656E742D746578742D6D757465642D636F6C6F722C23353736303661297D2E6E72702D6D61696C2D696E7B77696474683A313030253B626F782D73697A696E673A626F726465722D626F783B6D696E2D68';
wwv_flow_imp.g_varchar2_table(1508) := '65696768743A333670783B70616464696E673A37707820313070783B626F726465723A31707820736F6C696420766172282D2D75742D6669656C642D626F726465722D636F6C6F722C23633863636431293B626F726465722D7261646975733A3670783B';
wwv_flow_imp.g_varchar2_table(1509) := '666F6E743A696E68657269743B666F6E742D73697A653A313370783B6261636B67726F756E643A766172282D2D75742D6669656C642D6261636B67726F756E642D636F6C6F722C23666666293B636F6C6F723A696E68657269743B6F75746C696E653A30';
wwv_flow_imp.g_varchar2_table(1510) := '3B7472616E736974696F6E3A626F726465722D636F6C6F72202E3135732C626F782D736861646F77202E3135737D2E6E72702D6D61696C2D696E3A666F6375737B626F726465722D636F6C6F723A766172282D2D75742D70616C657474652D7072696D61';
wwv_flow_imp.g_varchar2_table(1511) := '72792C23303537326365293B626F782D736861646F773A302030203020337078207267626128352C3131342C3230362C2E3135297D2E6E72702D6D61696C2D696E3A64697361626C65647B6F7061636974793A2E367D74657874617265612E6E72702D6D';
wwv_flow_imp.g_varchar2_table(1512) := '61696C2D696E7B726573697A653A766572746963616C3B6D696E2D6865696768743A31313070783B6C696E652D6865696768743A312E34357D2E6E72702D6D61696C2D68696E747B6D617267696E2D746F703A2D3870783B666F6E742D73697A653A3131';
wwv_flow_imp.g_varchar2_table(1513) := '70783B636F6C6F723A766172282D2D75742D636F6D706F6E656E742D746578742D6D757465642D636F6C6F722C23353736303661297D2E6E72702D6D61696C2D666F6F747B646973706C61793A666C65783B666C65782D646972656374696F6E3A636F6C';
wwv_flow_imp.g_varchar2_table(1514) := '756D6E3B6761703A3870783B70616464696E673A3132707820313470783B626F726465722D7261646975733A3670783B6261636B67726F756E643A766172282D2D75742D636F6D706F6E656E742D686967686C696768742D6261636B67726F756E642D63';
wwv_flow_imp.g_varchar2_table(1515) := '6F6C6F722C23663466366638297D2E6E72702D6D61696C2D6174747B646973706C61793A666C65783B6761703A3870783B616C69676E2D6974656D733A666C65782D73746172743B666F6E742D73697A653A313270783B636F6C6F723A766172282D2D75';
wwv_flow_imp.g_varchar2_table(1516) := '742D636F6D706F6E656E742D746578742D64656661756C742D636F6C6F722C23316632333238293B6F766572666C6F772D777261703A616E7977686572657D2E6E72702D6D61696C2D617474202E66617B6D617267696E2D746F703A3270783B636F6C6F';
wwv_flow_imp.g_varchar2_table(1517) := '723A766172282D2D75742D636F6D706F6E656E742D746578742D6D757465642D636F6C6F722C23353736303661297D2E6E72702D6D61696C2D616C6C7B646973706C61793A666C65783B616C69676E2D6974656D733A63656E7465723B6761703A387078';
wwv_flow_imp.g_varchar2_table(1518) := '3B666F6E742D73697A653A313270783B637572736F723A706F696E7465727D2E6E72702D6D61696C2D6572727B646973706C61793A666C65783B6761703A3870783B616C69676E2D6974656D733A666C65782D73746172743B70616464696E673A313070';
wwv_flow_imp.g_varchar2_table(1519) := '7820313270783B626F726465723A31707820736F6C696420236631623862343B626F726465722D7261646975733A3670783B6261636B67726F756E643A236664656365613B636F6C6F723A236131323631623B666F6E742D73697A653A313270783B6C69';
wwv_flow_imp.g_varchar2_table(1520) := '6E652D6865696768743A312E347D2E6E72702D6D61696C2D6572723A656D7074797B646973706C61793A6E6F6E657D2E6E72702D6D61696C2D6469616C6F67202E75692D6469616C6F672D627574746F6E70616E657B70616464696E673A313270782032';
wwv_flow_imp.g_varchar2_table(1521) := '34707820313670783B626F726465722D746F703A31707820736F6C696420766172282D2D75742D636F6D706F6E656E742D626F726465722D636F6C6F722C23653165346538293B6D617267696E2D746F703A313270787D222C726E3D303B66756E637469';
wwv_flow_imp.g_varchar2_table(1522) := '6F6E206E6E2865297B72657475726E20537472696E6728657C7C2222292E73706C6974282F5B2C3B5C735D2B2F292E66696C74657228426F6F6C65616E297D66756E6374696F6E206F6E2865297B72657475726E2F5E5B5E405C733C3E2C3B222728295B';
wwv_flow_imp.g_varchar2_table(1523) := '5C5D5C5C5D2B405B5E405C733C3E2C3B222728295B5C5D5C5C5D2B5C2E5B412D5A612D7A5D7B322C7D242F2E7465737428537472696E67286529297D66756E6374696F6E20616E2865297B72657475726E20656E2E6D6F6465735B655D7C7C6E756C6C7D';
wwv_flow_imp.g_varchar2_table(1524) := '66756E6374696F6E206C6E2865297B6E3D6C28652E6C616E67297C7C6928293B766172206F2C732C633D22616C6C223D3D3D652E666F726D61743F5B22706466222C22786C7378222C22646F6378225D3A5B652E666F726D61747C7C22706466225D2C75';
wwv_flow_imp.g_varchar2_table(1525) := '3D2270726576696577223D3D3D652E6F75747075742C663D21752626313D3D3D632E6C656E677468262622706466223D3D3D635B305D2626227A697022213D3D652E6F7574707574262622646F776E6C6F616422213D3D652E706466416374696F6E2C64';
wwv_flow_imp.g_varchar2_table(1526) := '3D6626262131213D3D652E6C6F616465723F66756E6374696F6E2865297B76617220743D77696E646F772E6F70656E2822222C225F626C616E6B22293B69662821742972657475726E206E756C6C3B6966282266756E6374696F6E223D3D747970656F66';
wwv_flow_imp.g_varchar2_table(1527) := '2077696E646F772E636F744C6F61646572297472797B77696E646F772E636F744C6F616465722874293B76617220723D742E646F63756D656E742E676574456C656D656E747342795461674E616D652822683122295B305D3B72262628722E7465787443';
wwv_flow_imp.g_varchar2_table(1528) := '6F6E74656E743D61282267656E65726174696E672229297D63617463682865297B7D656C736520742E646F63756D656E742E777269746528273C21646F63747970652068746D6C3E3C68746D6C3E3C686561643E3C6D65746120636861727365743D2275';
wwv_flow_imp.g_varchar2_table(1529) := '74662D38223E3C7469746C653E272B61282267656E65726174696E6722292B27E280A63C2F7469746C653E3C7374796C653E626F64797B6D617267696E3A303B6865696768743A31303076683B646973706C61793A666C65783B616C69676E2D6974656D';
wwv_flow_imp.g_varchar2_table(1530) := '733A63656E7465723B6A7573746966792D636F6E74656E743A63656E7465723B666F6E742D66616D696C793A73797374656D2D75692C73616E732D73657269663B6261636B67726F756E643A236634663666393B636F6C6F723A233166346537397D2E62';
wwv_flow_imp.g_varchar2_table(1531) := '7B746578742D616C69676E3A63656E7465727D2E737B77696474683A353670783B6865696768743A353670783B626F726465723A35707820736F6C696420236436653065613B626F726465722D746F702D636F6C6F723A233166346537393B626F726465';
wwv_flow_imp.g_varchar2_table(1532) := '722D7261646975733A3530253B616E696D6174696F6E3A72203173206C696E65617220696E66696E6974653B6D617267696E3A30206175746F20313870787D406B65796672616D657320727B746F7B7472616E73666F726D3A726F746174652833363064';
wwv_flow_imp.g_varchar2_table(1533) := '6567297D7D68317B666F6E742D73697A653A323070783B6D617267696E3A302030203670787D707B6D617267696E3A303B636F6C6F723A233562366237627D3C2F7374796C653E3C2F686561643E3C626F64793E3C64697620636C6173733D2262223E3C';
wwv_flow_imp.g_varchar2_table(1534) := '64697620636C6173733D2273223E3C2F6469763E3C68313E272B61282267656E65726174696E6722292B273C2F68313E3C702069643D226D7367223E3C2F703E3C2F6469763E3C2F626F64793E3C2F68746D6C3E27292C742E646F63756D656E742E636C';
wwv_flow_imp.g_varchar2_table(1535) := '6F736528293B72657475726E20777228742C65292C747D2821286F3D652E6D657373616765297C7C22657322213D3D6E26262F5E436F6E73756C74616E646F206461746F73285C2E5C2E5C2E7CE280A629242F2E7465737428537472696E67286F29293F';
wwv_flow_imp.g_varchar2_table(1536) := '6128227175657279696E6722293A6F293A6E756C6C2C703D77696E646F772E617065782626617065782E7574696C3F617065782E7574696C2E73686F775370696E6E657228293A6E756C6C2C683D227265736F6C766572223D3D3D652E6F726967696E26';
wwv_flow_imp.g_varchar2_table(1537) := '2621652E646174612C6D3D227175657279223D3D3D652E6F726967696E262621652E646174613B69662821682626216D297472797B733D4D7228652E6C61796F7574297D63617463682865297B72657475726E20702626702E72656D6F766528292C6426';
wwv_flow_imp.g_varchar2_table(1538) := '26642E636C6F736528292C4572286128226C61796F7574426164222C652E6D65737361676529292C50726F6D6973652E72656A6563742865297D76617220673D7B6C61796F75743A732C666F726D61743A652E666F726D61742C6F75747075743A652E6F';
wwv_flow_imp.g_varchar2_table(1539) := '75747075742C706172616D733A652E706172616D737C7C7B7D2C74656D706C61746555726C3A652E74656D706C61746555726C2C686F6F6B733A652E686F6F6B737C7C7B7D2C666F726D50617373776F72643A652E666F726D50617373776F72642C7064';
wwv_flow_imp.g_varchar2_table(1540) := '6650617373776F72643A652E70646650617373776F72642C6C616E673A652E6C616E677D3B797228227374617274222C7B666F726D61743A652E666F726D61742C6F75747075743A652E6F75747075742C7265706F72743A683F652E7265706F72743A76';
wwv_flow_imp.g_varchar2_table(1541) := '6F696420307D293B76617220763D722866756E6374696F6E28652C72297B766172206E3D5B5D3B72657475726E20652E666F72456163682866756E6374696F6E2865297B28745B655D7C7C5B5D292E666F72456163682866756E6374696F6E2865297B6E';
wwv_flow_imp.g_varchar2_table(1542) := '2E696E6465784F662865293C3026266E2E707573682865297D297D292C7226266E2E7075736828226A737A697022292C6E7D28632C226D6572676522213D3D652E6F7574707574292E636F6E63617428687C7C6D3F5B5D3A467228732929292C623D652E';
wwv_flow_imp.g_varchar2_table(1543) := '646174613F50726F6D6973652E7265736F6C7665287B646174613A652E646174617D293A6E65772050726F6D6973652866756E6374696F6E28742C72297B766172206F3D7B7830313A4A534F4E2E737472696E6769667928672E706172616D73292C7830';
wwv_flow_imp.g_varchar2_table(1544) := '323A227A6970223D3D3D652E6F75747075743F2259223A224E222C7830343A6E2C706167654974656D733A4C7228652E6974656D73297D3B69662868297B696628766F696420303D3D3D652E7265706F72747C7C6E756C6C3D3D3D652E7265706F72747C';
wwv_flow_imp.g_varchar2_table(1545) := '7C22223D3D3D652E7265706F72742972657475726E20766F69642072286E6577204572726F72286128227265706F7274526571222929293B6F2E7830333D537472696E6728652E7265706F7274297D617065782E7365727665722E706C7567696E28652E';
wwv_flow_imp.g_varchar2_table(1546) := '616A61784964656E7469666965722C6F2C7B64617461547970653A226A736F6E227D292E7468656E2866756E6374696F6E2865297B652626652E6F6B3F742865293A72286E6577204572726F7228652626652E6D73677C7C612822646174614572722229';
wwv_flow_imp.g_varchar2_table(1547) := '29297D2C66756E6374696F6E28652C742C6E297B72286E6577204572726F7228612822636F6D6D457272222C6E7C7C742929297D297D293B72657475726E2050726F6D6973652E616C6C285B622C765D292E7468656E2866756E6374696F6E2874297B76';
wwv_flow_imp.g_varchar2_table(1548) := '6172206E3D745B305D2C6F3D50726F6D6973652E7265736F6C766528293B69662868297B7472797B733D4D72286E2E6C61796F7574297D63617463682865297B7468726F77206E6577204572726F72286128226C61796F7574426164222C652E6D657373';
wwv_flow_imp.g_varchar2_table(1549) := '61676529297D672E6C61796F75743D732C6E2E706172616D73262628672E706172616D733D6E2E706172616D73292C6E2E74656D706C61746555726C262628672E74656D706C61746555726C3D6E2E74656D706C61746555726C292C6F3D722846722873';
wwv_flow_imp.g_varchar2_table(1550) := '29297D656C7365206966286D297B766172206C3D6E2E6C61796F75747C7C652E6C61796F75743B696628216C297468726F77206E6577204572726F72286128226C61796F75744D697373696E672229293B7472797B733D4D72286C297D63617463682865';
wwv_flow_imp.g_varchar2_table(1551) := '297B7468726F77206E6577204572726F72286128226C61796F7574426164222C652E6D65737361676529297D672E6C61796F75743D732C6E2E74656D706C61746555726C262628672E74656D706C61746555726C3D6E2E74656D706C61746555726C292C';
wwv_flow_imp.g_varchar2_table(1552) := '6F3D72284672287329297D72657475726E206F2E7468656E2866756E6374696F6E28297B72657475726E206E2E646174617D297D292E7468656E2866756E6374696F6E2874297B70262628702E72656D6F766528292C703D6E756C6C293B76617220723D';
wwv_flow_imp.g_varchar2_table(1553) := '652E7472616E73666F726D2626652E7472616E73666F726D2874297C7C743B72657475726E20777228642C6128226275696C64696E672229292C672E6F6E50726F67726573733D66756E6374696F6E28652C74297B2D313D3D3D653F6272286128227A69';
wwv_flow_imp.g_varchar2_table(1554) := '7070696E67222C7429293A2862722861282267656E4E222C652C7429292C7972282270726F6772657373222C7B646F6E653A652C746F74616C3A747D29297D2C753F66756E6374696F6E28652C74297B72657475726E2822616C6C223D3D3D652E666F72';
wwv_flow_imp.g_varchar2_table(1555) := '6D61743F5B22706466222C22786C7378222C22646F6378225D3A5B652E666F726D61747C7C22706466225D292E7265647563652866756E6374696F6E28722C6E297B72657475726E20722E7468656E2866756E6374696F6E2872297B766172206F2C613D';
wwv_flow_imp.g_varchar2_table(1556) := '7B7D3B666F72286F20696E206529615B6F5D3D655B6F5D3B72657475726E20612E666F726D61743D6E2C612E6F75747075743D22646F63782D74656D706C617465223D3D3D6E3F2266696C65223A226D65726765222C4E7228612C74292E7468656E2866';
wwv_flow_imp.g_varchar2_table(1557) := '756E6374696F6E2865297B72657475726E20722E707573682865292C727D297D297D2C50726F6D6973652E7265736F6C7665285B5D29292E7468656E2866756E6374696F6E2865297B72657475726E20313D3D3D652E6C656E6774683F655B305D3A7B6B';
wwv_flow_imp.g_varchar2_table(1558) := '696E643A226D756C7469222C6974656D733A652C6E616D653A655B305D2E6E616D652C636F756E743A655B305D2E636F756E747D7D297D28672C72293A4E7228672C72297D292E7468656E2866756E6374696F6E2874297B76617220723D652E73617665';
wwv_flow_imp.g_varchar2_table(1559) := '7C7C672E6C61796F75742626672E6C61796F75742E736176653B69662821727C7C21722E70726F636573732972657475726E20743B6966282177696E646F772E617065787C7C21617065782E736572766572297468726F77206E6577204572726F722861';
wwv_flow_imp.g_varchar2_table(1560) := '28226E656564417065782229293B627228612822736176696E672229293B766172206E3D226D756C7469223D3D3D742E6B696E643F742E6974656D733A5B745D3B72657475726E206E2E7265647563652866756E6374696F6E28742C6E297B7265747572';
wwv_flow_imp.g_varchar2_table(1561) := '6E20742E7468656E2866756E6374696F6E28297B72657475726E2066756E6374696F6E28652C742C72297B766172206E3D227A6970223D3D3D652E6B696E643F226170706C69636174696F6E2F7A6970223A53725B652E6B696E645D7C7C53722E646F63';
wwv_flow_imp.g_varchar2_table(1562) := '782C6F3D652E6461746120696E7374616E63656F6620426C6F623F652E646174613A6E657720426C6F62285B652E646174615D2C7B747970653A6E7D293B72657475726E206E65772050726F6D6973652866756E6374696F6E286C2C69297B7661722073';
wwv_flow_imp.g_varchar2_table(1563) := '3D6E65772046696C655265616465723B732E6F6E6572726F723D66756E6374696F6E28297B69286E6577204572726F72286128227265616446696C65222929297D2C732E6F6E6C6F61643D66756E6374696F6E28297B766172206F2C633D537472696E67';
wwv_flow_imp.g_varchar2_table(1564) := '28732E726573756C74292E7265706C616365282F5E646174613A5B5E2C5D2A2C2F2C2222292C753D5B5D3B666F72286F3D303B6F3C632E6C656E6774683B6F2B3D33653429752E7075736828632E737562737472286F2C33653429293B617065782E7365';
wwv_flow_imp.g_varchar2_table(1565) := '727665722E70726F6365737328742E70726F636573732C7B7830313A652E6E616D652C7830323A6E2C7830333A766F696420303D3D3D722E7265706F72743F22223A537472696E6728722E7265706F7274292C7830343A4A534F4E2E737472696E676966';
wwv_flow_imp.g_varchar2_table(1566) := '7928722E706172616D737C7C7B7D292C7830353A652E6B696E642C6630313A757D2C7B64617461547970653A226A736F6E227D292E7468656E2866756E6374696F6E2865297B65262621313D3D3D652E6F6B3F69286E6577204572726F7228652E6D7367';
wwv_flow_imp.g_varchar2_table(1567) := '7C7C6128226E6F745361766564222929293A6C28657C7C7B7D297D2C66756E6374696F6E28652C742C72297B69286E6577204572726F722861282273617665457272222C727C7C742929297D297D2C732E7265616441734461746155524C286F297D297D';
wwv_flow_imp.g_varchar2_table(1568) := '286E2C722C7B7265706F72743A652E7265706F72742C706172616D733A672E706172616D737D292E7468656E2866756E6374696F6E2865297B6E2E73617665643D652C797228227361766564222C7B6E616D653A6E2E6E616D652C6B696E643A6E2E6B69';
wwv_flow_imp.g_varchar2_table(1569) := '6E642C726573706F6E73653A657D297D297D297D2C50726F6D6973652E7265736F6C76652829292E7468656E2866756E6374696F6E28297B72657475726E20742E73617665643D6E5B305D2E73617665642C742E6F6E6C793D226F6E6C79223D3D3D722E';
wwv_flow_imp.g_varchar2_table(1570) := '6D6F64652C747D297D292E7468656E2866756E6374696F6E2874297B696628627228292C742E6F6E6C7929642626642E636C6F736528292C437228742E73617665642626742E73617665642E6D73677C7C6128227361766564222C742E6E616D6529293B';
wwv_flow_imp.g_varchar2_table(1571) := '656C736520696628752626227A697022213D3D742E6B696E6429642626642E636C6F736528292C517228226D756C7469223D3D3D742E6B696E643F742E6974656D733A5B745D2C7B656D61696C3A652E656D61696C2C616A61784964656E746966696572';
wwv_flow_imp.g_varchar2_table(1572) := '3A652E616A61784964656E7469666965727D293B656C73652069662822706466223D3D3D742E6B696E64262666297B76617220723D55524C2E6372656174654F626A65637455524C286E657720426C6F62285B742E646174615D2C7B747970653A53722E';
wwv_flow_imp.g_varchar2_table(1573) := '7064667D29293B64262621642E636C6F7365643F642E6C6F636174696F6E2E687265663D723A77696E646F772E6F70656E28722C225F626C616E6B22297D656C736520642626642E636C6F736528292C787228742E646174612C742E6E616D652C227A69';
wwv_flow_imp.g_varchar2_table(1574) := '70223D3D3D742E6B696E643F226170706C69636174696F6E2F7A6970223A53725B742E6B696E645D7C7C53722E646F6378292C227A6970223D3D3D742E6B696E6426264372286128227A6970446F6E65222C742E66696C65732C742E636F756E7429293B';
wwv_flow_imp.g_varchar2_table(1575) := '72657475726E2079722822656E64222C7B6E616D653A742E6E616D652C636F756E743A742E636F756E742C66696C65733A742E66696C65737D292C747D292E63617463682866756E6374696F6E2865297B7468726F7720702626702E72656D6F76652829';
wwv_flow_imp.g_varchar2_table(1576) := '2C627228292C64262621642E636C6F7365642626642E636C6F736528292C77696E646F772E636F6E736F6C652626636F6E736F6C652E6572726F722865292C797228226572726F72222C7B6D6573736167653A652E6D6573736167657D292C457228652E';
wwv_flow_imp.g_varchar2_table(1577) := '6D6573736167657C7C6128226661696C65642229292C657D297D76617220736E3D21312C636E3D6E756C6C3B72657475726E22756E646566696E656422213D747970656F6620646F63756D656E742626646F63756D656E742E6164644576656E744C6973';
wwv_flow_imp.g_varchar2_table(1578) := '74656E65722626646F63756D656E742E6164644576656E744C697374656E65722822636C69636B222C66756E6374696F6E2865297B636E3D652E7461726765742626652E7461726765742E636C6F736573742626652E7461726765742E636C6F73657374';
wwv_flow_imp.g_varchar2_table(1579) := '2822612C627574746F6E2C5B646174612D6F75747075745D2C5B646174612D666F726D61745D22297C7C652E7461726765747D2C2130292C7B76657273696F6E3A22312E32362E30222C6C6962733A652C72756E3A6C6E2C64613A66756E6374696F6E28';
wwv_flow_imp.g_varchar2_table(1580) := '65297B76617220743D746869732626746869732E616374696F6E3F746869733A7B7D2C723D742E616374696F6E7C7C7B7D2C6E3D742E74726967676572696E67456C656D656E747C7C636E2C6F3D742E62726F777365724576656E743B6966286F26266F';
wwv_flow_imp.g_varchar2_table(1581) := '2E70726576656E7444656661756C7426266F2E70726576656E7444656661756C7428292C21736E297B76617220613D652626226F626A656374223D3D747970656F6620653F653A7B7D2C6C3D2266756E6374696F6E223D3D747970656F6620653F653A61';
wwv_flow_imp.g_varchar2_table(1582) := '2E696E69742C693D7B7D2C733D6E26266E2E646174617365747C7C7B7D2C633D612E7265706F72742C753D612E6F75747075747C7C722E61747472696275746530337C7C2266696C65222C663D612E666F726D61747C7C722E6174747269627574653032';
wwv_flow_imp.g_varchar2_table(1583) := '7C7C22706466223B4F626A6563742E6B6579732873292E666F72456163682866756E6374696F6E2865297B226F757470757422213D3D653F22666F726D617422213D3D653F227265706F727422213D3D653F695B652E7265706C616365282F285B412D5A';
wwv_flow_imp.g_varchar2_table(1584) := '5D292F672C225F243122292E746F55707065724361736528295D3D735B655D3A633D735B655D3A663D735B655D3A753D735B655D7D293B76617220643D7B6C61796F75743A612E6C61796F75747C7C722E61747472696275746530312C666F726D61743A';
wwv_flow_imp.g_varchar2_table(1585) := '662C6F75747075743A752C6974656D733A612E6974656D737C7C722E61747472696275746530347C7C22222C706466416374696F6E3A612E706466416374696F6E7C7C722E61747472696275746530357C7C226F70656E222C74656D706C61746555726C';
wwv_flow_imp.g_varchar2_table(1586) := '3A612E74656D706C61746555726C7C7C722E61747472696275746530362C6D6573736167653A612E6D6573736167657C7C722E61747472696275746530372C706172616D733A692C616A61784964656E7469666965723A612E616A61784964656E746966';
wwv_flow_imp.g_varchar2_table(1587) := '6965727C7C722E616A61784964656E7469666965722C6F726967696E3A612E6F726967696E7C7C2261747472696275746573222C7265706F72743A632C736176653A612E736176652C6C616E673A612E6C616E672C656D61696C3A612E656D61696C7D3B';
wwv_flow_imp.g_varchar2_table(1588) := '6966282266756E6374696F6E223D3D747970656F66206C297B76617220703D6C2864293B69662821313D3D3D702972657475726E3B643D707C7C647D736E3D21302C6C6E2864292E7468656E2866756E6374696F6E28297B736E3D21317D2C66756E6374';
wwv_flow_imp.g_varchar2_table(1589) := '696F6E28297B736E3D21317D297D7D2C707265766965773A66756E6374696F6E28652C74297B72657475726E205172285B5D2E636F6E6361742865292C74297D2C6C616E673A66756E6374696F6E28297B72657475726E206E7D2C6275696C643A4E722C';
wwv_flow_imp.g_varchar2_table(1590) := '656E737572653A722C6C61796F75744C6962733A46722C5F696E7465726E616C733A7B494D473A7A742C696D6744696D733A4D742C74706C3A472C636F6E643A572C666D743A432C6E6F726D616C697A653A67722C636F6E74657874733A76722C636F64';
wwv_flow_imp.g_varchar2_table(1591) := '653132383A56742C706E67313A57742C6C61796F75744C6962733A46722C7368613531323A57652C776F72644C65676163794B65793A71652C776F7264486173683A59652C666F726D4E616D653A49652C7365744C6F63616C653A632C543A612C776F72';
wwv_flow_imp.g_varchar2_table(1592) := '64733A422C6D61696C4C6973743A6E6E2C6D61696C4F6B3A6F6E7D7D7D28293B';
null;
end;
/
begin
wwv_flow_imp_shared.create_plugin_file(
 p_id=>wwv_flow_imp.id(71250679706175556)
,p_plugin_id=>wwv_flow_imp.id(71250679706175467)
,p_file_name=>'novareport.js'
,p_mime_type=>'text/javascript'
,p_file_charset=>'utf-8'
,p_file_content=>wwv_flow_imp.varchar2_to_blob(wwv_flow_imp.g_varchar2_table)
);
end;
/
prompt --application/end_environment
begin
wwv_flow_imp.import_end(p_auto_install_sup_obj => nvl(wwv_flow_application_install.get_auto_install_sup_obj, false)
);
commit;
end;
/
set verify on feedback on define on
prompt  ...done
