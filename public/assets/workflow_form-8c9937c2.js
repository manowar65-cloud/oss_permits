// Contractor edit form logging
document.addEventListener('DOMContentLoaded', function() {
  var form = document.querySelector('.edit_contractor');
  if (form) {
    form.addEventListener('submit', function(e) {
      console.log('Form about to submit');
      var formData = new FormData(form);
      for (var pair of formData.entries()) {
        console.log(pair[0] + ': ' + pair[1] + ' (' + typeof pair[1] + ')');
      }
    });
  }
});

// Workflow form validation
document.addEventListener('DOMContentLoaded', function() {
  // Workflow transition form
  const transitionForm = document.querySelector('form');
  const transitionRadios = document.querySelectorAll('input[name="transition_to"]');

  if (transitionForm && transitionRadios.length > 0) {
    transitionForm.addEventListener('submit', function(e) {
      const selectedTransition = Array.from(transitionRadios).find(radio => radio.checked);
      if (!selectedTransition) {
        e.preventDefault();
        alert('Please select a transition to execute.');
        return;
      }

      const reason = document.getElementById('reason');
      if (reason && !reason.value.trim()) {
        e.preventDefault();
        alert('Please provide a reason for this transition.');
        return;
      }
    });
  }
});

// Change status form validation
document.addEventListener('DOMContentLoaded', function() {
  const statusForm = document.querySelector('form');
  const statusSelect = document.getElementById('status');

  if (statusForm && statusSelect) {
    statusForm.addEventListener('submit', function(e) {
      if (!statusSelect.value) {
        e.preventDefault();
        alert('Please select a new status.');
        statusSelect.focus();
      }
    });
  }
});
