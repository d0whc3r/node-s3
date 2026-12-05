// Copy buttons on code blocks and keyboard-accessible provider tabs.
(() => {
  const status = document.createElement('p');
  status.className = 'visually-hidden';
  status.setAttribute('role', 'status');
  document.body.append(status);

  if (navigator.clipboard) {
    for (const block of document.querySelectorAll('.code')) {
      const code = block.querySelector('pre code');
      if (!code) continue;
      const button = document.createElement('button');
      button.type = 'button';
      button.className = 'copy';
      button.textContent = 'Copy';
      button.setAttribute('aria-label', 'Copy code to clipboard');
      button.addEventListener('click', async () => {
        try {
          await navigator.clipboard.writeText(code.textContent.trim());
          button.textContent = 'Copied';
          button.dataset.state = 'done';
          status.textContent = 'Code copied to clipboard.';
        } catch {
          button.textContent = 'Copy failed';
          status.textContent = 'The browser blocked clipboard access. Select the code and copy it by hand.';
        }
        setTimeout(() => {
          button.textContent = 'Copy';
          delete button.dataset.state;
        }, 2000);
      });
      block.append(button);
    }
  }

  for (const root of document.querySelectorAll('[data-tabs]')) {
    const list = root.querySelector('[role="tablist"]');
    const tabs = [...list.querySelectorAll('[role="tab"]')];
    const panels = tabs.map((tab) => document.getElementById(tab.getAttribute('aria-controls')));
    const select = (index, focus) => {
      tabs.forEach((tab, i) => {
        const on = i === index;
        tab.setAttribute('aria-selected', String(on));
        tab.tabIndex = on ? 0 : -1;
        panels[i].hidden = !on;
      });
      if (focus) tabs[index].focus();
    };
    tabs.forEach((tab, i) => {
      tab.addEventListener('click', () => select(i, false));
      tab.addEventListener('keydown', (event) => {
        const last = tabs.length - 1;
        const next = { ArrowRight: i === last ? 0 : i + 1, ArrowLeft: i === 0 ? last : i - 1, Home: 0, End: last }[event.key];
        if (next === undefined) return;
        event.preventDefault();
        select(next, true);
      });
    });
    panels.forEach((panel, i) => {
      panel.setAttribute('role', 'tabpanel');
      panel.setAttribute('aria-labelledby', tabs[i].id);
      panel.tabIndex = 0;
    });
    list.hidden = false;
    root.classList.add('is-tabbed');
    select(0, false);
  }
})();
