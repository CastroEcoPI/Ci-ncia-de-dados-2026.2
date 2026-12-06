(() => {
  const tabs = Array.from(document.querySelectorAll('.abas [role="tab"]'));
  if (!tabs.length) return;
  const panels = tabs.map(tab => document.getElementById(tab.getAttribute('aria-controls')));
  function activate(index, focus = false) {
    tabs.forEach((tab, i) => {
      tab.setAttribute('aria-selected', String(i === index));
      tab.tabIndex = i === index ? 0 : -1;
      panels[i].hidden = i !== index;
    });
    if (focus) tabs[index].focus();
  }
  function followHash() {
    const target = document.getElementById(location.hash.slice(1));
    const index = panels.findIndex(panel => panel === target || panel.contains(target));
    activate(index < 0 ? 0 : index);
    if (target && index >= 0) target.scrollIntoView({block: 'start'});
  }
  tabs.forEach((tab, i) => {
    function select(focus) {
      activate(i, focus);
      history.pushState(null, '', '#' + panels[i].id);
    }
    tab.addEventListener('click', () => select(false));
    tab.addEventListener('keydown', e => {
      const keyIndex = {ArrowRight:(i+1)%tabs.length,ArrowLeft:(i+tabs.length-1)%tabs.length,Home:0,End:tabs.length-1}[e.key];
      if (keyIndex !== undefined) {e.preventDefault();tabs[keyIndex].click();tabs[keyIndex].focus();}
    });
  });
  window.addEventListener('hashchange', followHash);
  followHash();
})();
