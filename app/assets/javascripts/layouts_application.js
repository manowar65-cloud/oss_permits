//= require_tree .

// Mobile menu toggle
document.addEventListener('DOMContentLoaded', function() {
  var toggle = document.querySelector('.mobile-menu-toggle');
  var nav = document.querySelector('.main-nav');

  if (toggle && nav) {
    toggle.addEventListener('click', function() {
      nav.classList.toggle('mobile-open');
    });
  }

  // Auto-hide flash messages
  var flashes = document.querySelectorAll('.flash');
  flashes.forEach(function(flash) {
    setTimeout(function() {
      flash.style.opacity = '0';
      setTimeout(function() { flash.remove(); }, 300);
    }, 5000);
  });

  // Popup links are bound once in application.js. Do not bind them here
  // or View opens two windows when the popup blocker is off.

  // Inspection menu functions
  window.showInspectionAlert = function(action) {
    if (action === 'edit') {
      alert('Please go to the Inspections page and select an inspection from the list to edit it.');
    } else if (action === 'attach') {
      alert('Please go to the Inspections page and select an inspection from the list to attach files.');
    }
  };
});

// Calendar and map initialization for inspections (called separately due to ERB dependencies)
function initializeCalendarAndMaps() {
  // Calendar initialization
  var calendarEl = document.getElementById('calendar');
  if (calendarEl && typeof FullCalendar !== 'undefined') {
    var eventsUrl = calendarEl.getAttribute('data-events-url') || '/inspections.json';
    
    // Get work hours from data attributes or use defaults
    var workStartHour = parseInt(calendarEl.getAttribute('data-work-start') || 9);
    var workEndHour = parseInt(calendarEl.getAttribute('data-work-end') || 17);
    var slotDuration = parseInt(calendarEl.getAttribute('data-slot-duration') || 30);
    var workDays = calendarEl.getAttribute('data-work-days') || "1,2,3,4,5";
    var workDaysArray = workDays.split(',').map(function(x) { return parseInt(x); });
    
    // Determine if weekends should be shown based on work days
    var weekends = !workDaysArray.includes(6) && !workDaysArray.includes(7);
    
    var calendar = new FullCalendar.Calendar(calendarEl, {
      initialView: 'timeGridWeek',
      headerToolbar: {
        left: 'prev,next today',
        center: 'title',
        right: 'dayGridMonth,timeGridWeek,timeGridDay'
      },
      editable: false,
      weekends: weekends,
      selectable: true,
      slotMinTime: workStartHour + ':00:00',
      slotMaxTime: workEndHour + ':00:00',
      height: 400,
      timeZone: 'local',
      events: eventsUrl,
      eventTimeFormat: { hour: 'numeric', minute: '2-digit', meridiem: 'short' },
      select: function(info) {
        // Update datetimepickers instead of opening popup
        var startDate = new Date(info.start);
        var endDate = info.end ? new Date(info.end) : new Date(startDate.getTime() + slotDuration * 60 * 1000);
        
        // Check if within work hours
        var selectedStartHour = startDate.getHours();
        var selectedEndHour = endDate.getHours();
        
        if (selectedStartHour < workStartHour || selectedEndHour > workEndHour) {
          alert('Please select a time within your work hours (' + workStartHour + ':00 - ' + workEndHour + ':00)');
          calendar.unselect();
          return;
        }
        
        // Try to update datetimepickers if they exist on the page
        // Rails generates id="inspection_ApptStart" and "inspection_ApptEnd"
        var startField = $('#inspection_ApptStart');
        var endField = $('#inspection_ApptEnd');
        if (startField.length && endField.length) {
          startField.datetimepicker('setDate', startDate);
          endField.datetimepicker('setDate', endDate);
          // Scroll to form
          $('html, body').animate({ scrollTop: startField.closest('form').offset().top }, 500);
        } else {
          // No form on page - maybe show a message or open inspection page
          console.log('Selected time: ' + startDate.toLocaleString() + ' - ' + endDate.toLocaleString());
        }
        
        calendar.unselect();
      },
      dateClick: function(info) {
        var clickedDate = new Date(info.date);
        
        // Default to work start hour
        var startHour = Math.max(workStartHour, clickedDate.getHours());
        
        var startDate = new Date(clickedDate.setHours(startHour, 0, 0, 0));
        var endDate = new Date(startDate.getTime() + slotDuration * 60 * 1000);
        
        // Check if within work hours
        if (startDate.getHours() < workStartHour || endDate.getHours() > workEndHour) {
          alert('Please select a time within your work hours (' + workStartHour + ':00 - ' + workEndHour + ':00)');
          return;
        }
        
        // Try to update datetimepickers if they exist on the page
        var startField = $('#inspection_ApptStart');
        var endField = $('#inspection_ApptEnd');
        if (startField.length && endField.length) {
          startField.datetimepicker('setDate', startDate);
          endField.datetimepicker('setDate', endDate);
          // Scroll to form
          $('html, body').animate({ scrollTop: startField.closest('form').offset().top }, 500);
        } else {
          console.log('Clicked date: ' + startDate.toLocaleString());
        }
      },
      eventDrop: function(info) {
        alert(info.event.title + ' was moved ' + info.delta.days + ' days\n' +
          '(should probably update your database)');
      },
      loading: function(bool) {
        var loadingEl = document.getElementById('loading');
        if (loadingEl) {
          loadingEl.style.display = bool ? 'block' : 'none';
        }
      },
      eventDidMount: function(info) {
        info.el.title = info.event.extendedProps.description || '';
        info.el.classList.add('calendar_popup');
      },
      eventClick: function(info) {
        if (info.jsEvent) {
          info.jsEvent.preventDefault();
          info.jsEvent.stopPropagation();
        }
        var url = info.event.url;
        if (!url) {
          return false;
        }
        if (window.opener) {
          window.location.href = url;
        } else {
          window.open(url, 'inspection_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
        }
        return false;
      }
    });
    calendar.render();
  }

  // Initialize maps (skip inspection-map as it's handled separately)
  var mapContainers = document.querySelectorAll('[id^="map"]');
  for (var i = 0; i < mapContainers.length; i++) {
    var container = mapContainers[i];
    // Skip inspection-map as it's handled by specific initialization
    if (container.id === 'inspection-map') {
      continue;
    }
    if (!container.hasAttribute('data-initialized') && !container._leaflet_id && typeof L !== 'undefined') {
      var mapId = container.id;
      var map = L.map(mapId).setView([42.3601, -71.0589], 13);
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png').addTo(map);
      container.setAttribute('data-initialized', 'true');
    }
  }
}