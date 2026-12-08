/* Recorrido guiado (driver.js) · SOS Net Perú */
(function () {
  function irA(valor) {
    const a = document.querySelector(`a.nav-link[data-value="${valor}"]`);
    if (a) a.click();
  }
  const EN = () => window.I18N && window.I18N.lang === 'en';
  // Textos en inglés (mismo orden que los pasos en español)
  const PASOS_EN = [
    ['👋 Welcome to SOS Net', 'In 2 minutes you will see how to simulate an earthquake in Lima, read its effects on telecommunications and find which rules are missing.<br><br>Use the arrows or the buttons.'],
    ['1 · Example cases', 'The fastest way to start: each card loads a real earthquake or a scenario and simulates it with one click.'],
    ['2 · Set up the earthquake', 'Collapsible panels: <b>Earthquake</b> (where and how strong), <b>What if…?</b> (close legal gaps), <b>Assumptions</b> and <b>Map layers</b>. The <b>?</b> icon explains each control.'],
    ['3 · Simulate', 'Run the simulation: the map animates the seismic waves and a clock shows when the alert arrives.'],
    ['4 · Key indicators', 'Affected population, antennas down, failing calls, late alerts and active alerts. Each number comes with a short interpretation.'],
    ['5 · 3D map', 'Continuous shaking intensity on real terrain; each column is a real antenna (green operational, orange down). Hover for details; click to move the epicentre.'],
    ['6 · Timeline', 'Drag the slider or press ▶ to watch the 72 hours: batteries running out, alerts appearing and antennas being restored.'],
    ['7 · What the scenario means', 'The system explains the results in plain language and suggests which policy to try.'],
    ['8 · Alert centre', 'The bell gathers the alerts with their Peruvian rule, the legal gap, the proposal and the international example. Pop-up notices also appear as time moves on.'],
    ['9 · Response chains', 'Who responds to whom and how long each link takes: the earthquake alert (today vs. proposal), decisions between institutions and network restoration hour by hour.'],
    ['10 · AI agents', 'Four AI-simulated institutions decide by citing the law. Every citation is verified and every reasoning step is auditable.'],
    ['11 · Legal gaps', 'The 10 gaps detected, with evidence, an international example and a proposal. Ready to explore!']
  ];
  function pasos() {
    const p = pasosEs();
    if (EN()) p.forEach((paso, i) => { if (PASOS_EN[i]) { paso.popover.title = PASOS_EN[i][0]; paso.popover.description = PASOS_EN[i][1]; } });
    return p;
  }
  function pasosEs() {
    return [
      { popover: { title: '👋 Bienvenido a SOS Net', description:
        'En 2 minutos verás cómo simular un terremoto en Lima, leer sus efectos sobre las telecomunicaciones y descubrir qué normas faltan.<br><br>Usa las flechas o los botones.' } },
      { element: '#galeria_casos', onHighlightStarted: () => irA('inicio'),
        popover: { title: '1 · Casos de ejemplo', description: 'La forma más rápida de empezar: cada tarjeta carga un sismo real o un escenario y lo simula con un clic.', side: 'top' } },
      { element: '#barra_sim', onHighlightStarted: () => irA('sim'),
        popover: { title: '2 · Configura el sismo', description: 'Paneles desplegables: <b>Sismo</b> (dónde y qué tan fuerte), <b>¿Qué pasaría si…?</b> (cerrar vacíos legales), <b>Supuestos</b> y <b>Capas del mapa</b>. El ícono <b>?</b> explica cada control.', side: 'right' } },
      { element: '#simular', popover: { title: '3 · Simula', description: 'Ejecuta la simulación: el mapa anima las ondas sísmicas y un reloj muestra cuándo llega la alerta.', side: 'top' } },
      { element: '#fila_kpi', popover: { title: '4 · Indicadores clave', description: 'Población afectada, antenas caídas, llamadas que fallan, alerta tardía y alertas activas. Debajo de cada número hay una interpretación breve.', side: 'bottom' } },
      { element: '#card_mapa', popover: { title: '5 · Mapa 3D', description: 'Intensidad continua sobre el relieve real; cada columna es una antena real (verde operativa, naranja caída). Pasa el cursor para ver detalles; haz clic para mover el epicentro.', side: 'right' } },
      { element: '#linea_tiempo', popover: { title: '6 · Línea de tiempo', description: 'Mueve el deslizador o pulsa ▶ para ver las 72 horas: baterías que se agotan, alertas que aparecen y antenas que se restablecen.', side: 'top' } },
      { element: '#card_lectura', popover: { title: '7 · Lectura del escenario', description: 'El sistema interpreta los resultados en lenguaje claro y sugiere qué política probar.', side: 'left' } },
      { element: '#btn_alertas', popover: { title: '8 · Centro de alertas', description: 'La campana reúne las alertas con su norma peruana, el vacío legal, la propuesta y el ejemplo internacional. También aparecen avisos emergentes al avanzar el tiempo.', side: 'bottom' } },
      { element: 'a.nav-link[data-value="cadenas"]', popover: { title: '9 · Cadenas de respuesta', description: 'Quién responde a quién y cuánto tarda cada eslabón: la alerta sísmica (hoy vs. propuesta), las decisiones entre instituciones y el restablecimiento de la red hora por hora.', side: 'bottom' } },
      { element: 'a.nav-link[data-value="agentes"]', popover: { title: '10 · Agentes de IA', description: 'Cuatro instituciones simuladas por IA deciden citando la ley. Cada cita está verificada y cada razonamiento es auditable.', side: 'bottom' } },
      { element: 'a.nav-link[data-value="vacios"]', popover: { title: '11 · Vacíos legales', description: 'Los 10 vacíos detectados, con evidencia, ejemplo internacional y propuesta. ¡Listo para explorar!', side: 'bottom' } },
    ];
  }
  window.iniciarTour = function () {
    if (!window.driver || !window.driver.js) { alert(EN() ? 'The guide could not be loaded (offline).' : 'No se pudo cargar la guía (sin conexión).'); return; }
    const d = window.driver.js.driver({
      showProgress: true, animate: true, allowClose: true, overlayOpacity: 0.65,
      nextBtnText: EN() ? 'Next →' : 'Siguiente →', prevBtnText: EN() ? '← Back' : '← Anterior',
      doneBtnText: EN() ? 'Done!' : '¡Listo!', progressText: EN() ? '{{current}} of {{total}}' : '{{current}} de {{total}}',
      steps: pasos()
    });
    d.drive();
  };
  // Primera visita: ofrecer la guía
  document.addEventListener('DOMContentLoaded', () => {
    let visto = null;
    try { visto = localStorage.getItem('sosnet_tour'); } catch (e) {}
    if (!visto) {
      setTimeout(() => {
        try { localStorage.setItem('sosnet_tour', '1'); } catch (e) {}
        const b = document.createElement('div');
        b.className = 'aviso-tour';
        b.innerHTML = EN()
          ? '<b>First time here?</b> Take the 2-minute guided tour. <button class="btn btn-sm btn-hero" id="aviso-si">Start</button> <button class="btn btn-sm btn-link" id="aviso-no">Not now</button>'
          : '<b>¿Primera vez aquí?</b> Haz el recorrido guiado de 2 minutos. <button class="btn btn-sm btn-hero" id="aviso-si">Empezar</button> <button class="btn btn-sm btn-link" id="aviso-no">Ahora no</button>';
        document.body.appendChild(b);
        document.getElementById('aviso-si').onclick = () => { b.remove(); window.iniciarTour(); };
        document.getElementById('aviso-no').onclick = () => b.remove();
      }, 2500);
    }
  });
})();
