// Disable "Enter" key in form (modernized with event delegation)
document.addEventListener('DOMContentLoaded', () => {
  document.querySelector('#document_edit')?.addEventListener('keypress', (event) => {
    if (event.key === 'Enter' && event.target.tagName !== 'TEXTAREA') {
      event.preventDefault();
      const inputs = Array.from(event.target.form.elements);
      const index = inputs.indexOf(event.target);
      const nextInput = inputs[(index + 1) % inputs.length];
      if (nextInput) nextInput.focus();
    }
  });

  // Handle template selection
  const select = document.querySelector('#document_DocType');
  if (select) {
    const edit = select.dataset.edit === 'true';

    // Function to load template content
    const loadTemplate = async (docType) => {
      const textarea = document.querySelector('#document_Body');
      if (textarea && docType) {
        try {
          const response = await fetch(`/documents/body?document[DocType]=${encodeURIComponent(docType)}&edit=${edit}`);
          if (response.ok) {
            const html = await response.text();
            // Extract the textarea content from the HTML response
            const parser = new DOMParser();
            const doc = parser.parseFromString(html, 'text/html');
            const newTextarea = doc.querySelector('#document_Body');
            if (newTextarea && newTextarea.value) {
              textarea.value = newTextarea.value;
            }
          }
        } catch (error) {
          console.error('Error loading template:', error);
        }
      } else if (textarea && !docType) {
        // Reset to empty when no template selected
        textarea.value = '';
      }
    };

    // Load initial template if one is selected
    if (select.value) {
      loadTemplate(select.value);
    }

    // Handle template selection changes
    select.addEventListener('change', (event) => {
      loadTemplate(event.target.value);
    });
  }
});