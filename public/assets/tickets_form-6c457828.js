// Disable "Enter" key in form (modified for modern browsers)
document.addEventListener('DOMContentLoaded', function() {
  document.querySelectorAll('input, select, textarea').forEach(field => {
    field.addEventListener('keypress', function(event) {
      if (event.key === 'Enter') {
        event.preventDefault();
        const inputs = Array.from(this.form.elements);
        const index = inputs.indexOf(this);
        const nextInput = inputs[(index + 1) % inputs.length];
        if (nextInput) nextInput.focus();
      }
    });
  });
});