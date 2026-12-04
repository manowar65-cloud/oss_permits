// PDF/CSV export script for search forms
document.addEventListener('DOMContentLoaded', function() {
  console.log('[PDF/CSV Script] Loaded');

  const viewSelect = document.querySelector('select[name="view"]');
  if (!viewSelect) {
    console.warn('[PDF/CSV Script] Select element not found');
    return;
  }

  const form = viewSelect.closest('form');
  if (!form) {
    console.warn('[PDF/CSV Script] Form not found');
    return;
  }

  const originalAction = form.action;
  console.log('[PDF/CSV Script] Original form action:', originalAction);

  viewSelect.addEventListener('change', function() {
    const value = this.value.trim();
    console.log('[PDF/CSV Script] Selected value:', value);

    let newAction = originalAction.replace(/(\.pdf|\.csv)?\/?$/, '');

    if (value === 'PDF') {
      form.action = newAction + '.pdf';
      form.target = '_blank';
      console.log('[PDF/CSV Script] Set to PDF → action:', form.action, 'target:', form.target);
    } else if (value === 'CSV') {
      form.action = newAction + '.csv';
      form.target = '_self';
      console.log('[PDF/CSV Script] Set to CSV → action:', form.action, 'target:', form.target);
    } else {
      form.action = originalAction;
      form.target = '_self';
      console.log('[PDF/CSV Script] Reset to normal → action:', form.action);
    }
  });

  // Safety reset on submit
  form.addEventListener('submit', function(e) {
    const value = viewSelect.value.trim();
    console.log('[PDF/CSV Script] Submit triggered - view value:', value);

    if (value !== 'PDF' && value !== 'CSV') {
      form.action = originalAction;
      form.target = '_self';
    }
  });
});
