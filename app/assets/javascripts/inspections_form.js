// Inspection form initialization
$(document).ready(function() {
  // Get work hours from form data attributes or use defaults
  // Note: Rails generates id="inspection_ApptStart" for f.text_field :ApptStart
  var startField = $('#inspection_ApptStart');
  var endField = $('#inspection_ApptEnd');
  
  var workStartHour = parseInt(startField.data('work-start') || 9);
  var workEndHour = parseInt(startField.data('work-end') || 17);
  var slotDuration = parseInt(startField.data('slot-duration') || 30);

  // Initialize datetimepickers for inspection appointments
  // Using hourMax/min for time restrictions instead of minDateTime/maxDateTime
  startField.datetimepicker({
    dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm tt',
    stepMinute: slotDuration,
    ampm: true,
    zIndex: 10000,
    hourMin: workStartHour,
    hourMax: workEndHour - 1,
    beforeShow: function(input, inst) {
      var headerHeight = $('.app-header').outerHeight() || 70;
      setTimeout(function() {
        $('.ui-datepicker').css({
          'top': headerHeight + 10 + 'px',
          'z-index': '10001'
        });
      }, 1);
    },
    onSelect: function(selectedDateTime) {
      // When start time is selected, automatically set end time to slot duration later
      var startDate = $(this).datetimepicker('getDate');
      if (startDate) {
        var endDate = new Date(startDate.getTime() + slotDuration * 60 * 1000);
        endField.datetimepicker('setDate', endDate);
      }
    }
  });

  // Ensure datepicker appears on top
  $('.ui-datepicker').css('z-index', '10001 !important');

  endField.datetimepicker({
    dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm tt',
    stepMinute: slotDuration,
    ampm: true,
    zIndex: 10000,
    hourMin: workStartHour,
    hourMax: workEndHour,
    beforeShow: function(input, inst) {
      var headerHeight = $('.app-header').outerHeight() || 70;
      setTimeout(function() {
        $('.ui-datepicker').css({
          'top': headerHeight + 10 + 'px',
          'z-index': '10001'
        });
      }, 1);
    }
  });

  // Ensure datepicker appears on top
  $('.ui-datepicker').css('z-index', '10001 !important');

  // Set initial end time if start time exists but end doesn't
  if (startField.val() && !endField.val()) {
    var startDate = startField.datetimepicker('getDate');
    if (startDate) {
      var endDate = new Date(startDate.getTime() + slotDuration * 60 * 1000);
      endField.datetimepicker('setDate', endDate);
    }
  }
});

// Note: Calendar initialization is handled by layouts_application.js
// via initializeCalendarAndMaps() function to avoid duplicate initialization
