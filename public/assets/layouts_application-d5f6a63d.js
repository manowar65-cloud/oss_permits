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

  // Popup links
  var popupLinks = document.querySelectorAll('a[class*="popup"]');
  popupLinks.forEach(function(link) {
    link.addEventListener('click', function(e) {
      e.preventDefault();

      // If we're already in a popup window, open links in the same window
      if (window.opener) {
        window.location.href = this.href;
        return;
      }

      var windowName = 'popup_window';
      var windowFeatures = 'width=1200,height=800,scrollbars=yes,resizable=yes';
      if (link.classList.contains('permit_popup')) {
        windowName = 'permit_window';
      } else if (link.classList.contains('inspection_popup')) {
        windowName = 'inspection_window';
      } else if (link.classList.contains('contractor_popup')) {
        windowName = 'contractor_window';
      } else if (link.classList.contains('assessor_popup')) {
        windowName = 'assessor_window';
      } else if (link.classList.contains('document_popup')) {
        windowName = 'document_window';
      } else if (link.classList.contains('doctype_popup')) {
        windowName = 'doctype_window';
      } else if (link.classList.contains('ticket_popup')) {
        windowName = 'ticket_window';
      } else if (link.classList.contains('today_popup')) {
        windowName = 'today_window';
      } else if (link.classList.contains('report_popup')) {
        windowName = 'report_window';
      } else if (link.classList.contains('cofo_popup')) {
        windowName = 'cofo_window';
      } else if (link.classList.contains('certinspection_popup')) {
        windowName = 'certinspection_window';
      } else if (link.classList.contains('attach_popup')) {
        windowName = 'attach_window';
      } else if (link.classList.contains('view_popup')) {
        windowName = 'view_window';
      } else if (link.classList.contains('admin_popup')) {
        windowName = 'admin_window';
      }
      window.open(this.href, windowName, windowFeatures);
    });
  });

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
    var eventsUrl = '/inspections.json';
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
      height: 400,
      timeZone: 'local',
      events: eventsUrl,
      eventTimeFormat: { hour: 'numeric', minute: '2-digit', meridiem: 'short' },
      select: function(info) {
        window.open('/inspections/new?appt_start=' + info.startStr + '&appt_end=' + info.endStr, 'New Inspection', 'height=650,width=750,top=20,left=500,scrollbars=1');
        calendar.unselect();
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
        e.preventDefault();
        if (window.opener) {
          window.location.href = info.event.url;
        } else {
          window.open(info.event.url, 'inspection_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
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