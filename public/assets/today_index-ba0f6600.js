// Toggle section visibility
function toggleSection(id) {
  var element = document.getElementById(id);
  var buttons = document.querySelectorAll('input[type="button"]');
  var button;
  for (var i = 0; i < buttons.length; i++) {
    if (buttons[i].onclick.toString().includes(id)) {
      button = buttons[i];
      break;
    }
  }
  if (element.style.display === 'none') {
    element.style.display = 'block';
    button.value = '-';
  } else {
    element.style.display = 'none';
    button.value = '+';
  }
}