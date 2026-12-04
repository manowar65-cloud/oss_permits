// Show inspection alert
function showInspectionAlert(action) {
  if (action === 'edit') {
    alert('Please go to the Inspections page and select an inspection from the list to edit it.');
  } else if (action === 'attach') {
    alert('Please go to the Inspections page and select an inspection from the list to attach files.');
  }
}