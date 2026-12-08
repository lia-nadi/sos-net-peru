/* =========================================================================
   SOS Net Perú · Idioma de la interfaz (español / inglés)
   Traduce en el navegador todo texto visible —también el que Shiny, plotly,
   DT, MapLibre o el tour generan después— con un diccionario exacto y una
   lista de patrones para frases con cifras (www/i18n_dict.js).
   Guarda el texto original de cada nodo para volver al español al instante.
   Los textos largos escritos en ambos idiomas usan las clases .solo-es / .solo-en.
   ========================================================================= */
(function () {
  const DICC = window.I18N_DICT || {};
  const PATRONES = (window.I18N_PATRONES || []).map(([re, rep]) => [new RegExp('^' + re + '$'), rep]);
  const ATRIBUTOS = ['placeholder', 'title', 'aria-label'];
  const OMITIR = new Set(['SCRIPT', 'STYLE', 'TEXTAREA', 'CODE', 'PRE', 'NOSCRIPT', 'SELECT', 'OPTION']);  // los <select> ocultos guardan el valor original: el selector dibujado sí se traduce
  let lang = 'es', tituloEs = null;
  try { lang = localStorage.getItem('sosnet_lang') === 'en' ? 'en' : 'es'; } catch (e) {}

  function traducir(s) {
    const t = s.trim();
    if (!t || !/[A-Za-zÁÉÍÓÚáéíóúñÑ]/.test(t)) return null;
    if (Object.prototype.hasOwnProperty.call(DICC, t)) return DICC[t];
    for (const [re, rep] of PATRONES) if (re.test(t)) return t.replace(re, rep);
    return null;
  }
  function conEspacios(orig, t) {
    const ini = orig.match(/^\s*/)[0], fin = orig.match(/\s*$/)[0];
    return ini + t + fin;
  }
  function omitido(el) {
    for (let e = el; e && e !== document.body; e = e.parentElement) {
      if (OMITIR.has(e.tagName) || (e.classList && e.classList.contains('no-traducir'))) return true;
    }
    return false;
  }
  function nodoTexto(n) {
    if (!n.parentElement || omitido(n.parentElement)) return;
    const v = n.nodeValue;
    // Si la app cambió el texto (ya no es nuestra traducción), el nuevo valor es el original
    if (n.__en !== undefined && v !== n.__en) { n.__es = undefined; n.__en = undefined; }
    if (lang === 'en') {
      const orig = n.__es !== undefined ? n.__es : v;
      const t = traducir(orig);
      if (t !== null) { const nuevo = conEspacios(orig, t); n.__es = orig; n.__en = nuevo; if (v !== nuevo) n.nodeValue = nuevo; }
    } else if (n.__es !== undefined) {
      const orig = n.__es; n.__es = undefined; n.__en = undefined; n.nodeValue = orig;
    }
  }
  function atributos(el) {
    for (const a of ATRIBUTOS) {
      if (!el.hasAttribute || !el.hasAttribute(a)) continue;
      const clave = '__es_' + a, v = el.getAttribute(a);
      if (lang === 'en') {
        const orig = el[clave] !== undefined && el['__en_' + a] === v ? el[clave] : v;
        const t = traducir(orig);
        if (t !== null) { el[clave] = orig; el['__en_' + a] = t; if (v !== t) el.setAttribute(a, t); }
      } else if (el[clave] !== undefined) {
        el.setAttribute(a, el[clave]); el[clave] = undefined; el['__en_' + a] = undefined;
      }
    }
  }
  function recorrer(raiz) {
    if (!raiz) return;
    if (raiz.nodeType === 3) { nodoTexto(raiz); return; }
    if (raiz.nodeType !== 1 || OMITIR.has(raiz.tagName)) return;
    atributos(raiz);
    const w = document.createTreeWalker(raiz, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
    let n;
    while ((n = w.nextNode())) { if (n.nodeType === 3) nodoTexto(n); else atributos(n); }
  }

  // Cambios en la página: se agrupan y se procesan una vez por cuadro
  const pendientes = new Set();
  let programado = false;
  function procesar() {
    programado = false;
    observador.disconnect();
    pendientes.forEach(recorrer); pendientes.clear();
    observador.observe(document.body, CONF);
  }
  const CONF = { childList: true, subtree: true, characterData: true, attributes: true, attributeFilter: ATRIBUTOS };
  const observador = new MutationObserver(muts => {
    if (lang === 'es' && !muts.some(m => m.target && m.target.__es !== undefined)) return;
    for (const m of muts) {
      if (m.type === 'childList') m.addedNodes.forEach(n => pendientes.add(n));
      else pendientes.add(m.target);
    }
    if (!programado) { programado = true; requestAnimationFrame(procesar); }
  });

  function aplicar() {
    document.documentElement.classList.toggle('idioma-en', lang === 'en');
    document.documentElement.setAttribute('lang', lang);
    document.querySelectorAll('.lang-toggle button').forEach(b => b.classList.toggle('activo', b.dataset.lang === lang));
    observador.disconnect();
    recorrer(document.body);
    if (tituloEs === null) tituloEs = document.title;
    const tt = traducir(tituloEs);
    document.title = lang === 'en' && tt ? tt : tituloEs;
    observador.observe(document.body, CONF);
    if (window.Shiny && Shiny.setInputValue) Shiny.setInputValue('lang', lang);
  }

  window.I18N = {
    get lang() { return lang; },
    t: s => (lang === 'en' ? (traducir(s) || s) : s),
    set(l) {
      if (l === lang) return;
      lang = l;
      try { localStorage.setItem('sosnet_lang', l); } catch (e) {}
      aplicar();
    }
  };

  function iniciar() {
    aplicar();
    document.addEventListener('shiny:connected', () => Shiny.setInputValue('lang', lang));
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', iniciar);
  else iniciar();
})();
