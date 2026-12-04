// Inspection form initialization
$(document).ready(function() {
  // Initialize datetimepickers for inspection appointments
  $('#inspection_appt_start').datetimepicker({
    dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm tt',
    stepMinute: 15,
    ampm: true,
    zIndex: 10000,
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
      // When start time is selected, automatically set end time to 30 minutes later
      var startDate = $(this).datetimepicker('getDate');
      if (startDate) {
        var endDate = new Date(startDate.getTime() + 30 * 60 * 1000); // Add 30 minutes
        $('#inspection_appt_end').datetimepicker('setDate', endDate);
      }
    }
  });

  // Ensure datepicker appears on top
  $('.ui-datepicker').css('z-index', '10001 !important');

  $('#inspection_appt_end').datetimepicker({
    dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm tt',
    stepMinute: 15,
    ampm: true,
    zIndex: 10000,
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

  // Set initial end time if start time exists
  var startField = $('#inspection_appt_start');
  var endField = $('#inspection_appt_end');
  if (startField.val() && !endField.val()) {
    var startDate = startField.datetimepicker('getDate');
    if (startDate) {
      var endDate = new Date(startDate.getTime() + 30 * 60 * 1000);
      endField.datetimepicker('setDate', endDate);
    }
  }
});

// FullCalendar initialization
document.addEventListener('DOMContentLoaded', function() {
    var calendarEl = document.getElementById('calendar');
    if (!calendarEl) return;
    
    var eventsUrl = calendarEl.getAttribute('data-events-url') || '/inspections.json';
    
    var calendar = new FullCalendar.Calendar(calendarEl, {
        initialView: 'timeGridWeek',
        headerToolbar: {
            left: 'prev,next today',
            center: 'title',
            right: 'dayGridMonth,timeGridWeek,timeGridDay'
        },
        editable: false,
        weekends: false,
        selectable: true,
        selectMirror: true,
        selectOverlap: false,
        slotMinTime: '09:00:00',  // Start displaying from 9:00 AM
        slotMaxTime: '17:00:00',  // End displaying at 5:00 PM
        height: 360,
        timeZone: 'local',
        events: eventsUrl,
        eventTimeFormat: { hour: 'numeric', minute: '2-digit', meridiem: 'short' },
        select: function(info) {
            console.log('Selected start:', info.startStr);
            console.log('Selected end:', info.endStr);
            var endDate = info.endStr ? new Date(info.end) : new Date(info.start.getTime() + 30 * 60 * 1000);

            // Update datetimepickers instead of directly setting field values
            $('#inspection_appt_start').datetimepicker('setDate', info.start);
            $('#inspection_appt_end').datetimepicker('setDate', endDate);

            console.log('Updated datetimepickers from calendar selection');
            calendar.unselect();
        },
        dateClick: function(info) {
            console.log('Clicked date:', info.dateStr);
            var startDate = new Date(info.date);
            var endDate = new Date(startDate.getTime() + 30 * 60 * 1000);

            // Update datetimepickers instead of directly setting field values
            $('#inspection_appt_start').datetimepicker('setDate', startDate);
            $('#inspection_appt_end').datetimepicker('setDate', endDate);
        },
        eventDrop: function(info) {
            alert(info.event.title + ' was moved ' + info.delta.days + ' days\n' +
                '(should probably update your database)');
        },
        loading: function(bool) {
            if (bool) $('#loading').show();
            else $('#loading').hide();
        },
        eventDidMount: function(info) {
            info.el.title = info.event.extendedProps.description || '';
        },
        eventClick: function(info) {
            window.location.href = info.event.url;
        }
    });
    calendar.render();
});
