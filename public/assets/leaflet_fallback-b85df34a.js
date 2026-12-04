// Leaflet fallback loading - loads from CDN if primary fails
window.leafletFallbackLoaded = false;

window.loadLeafletFallback = function() {
  if (window.leafletFallbackLoaded || typeof L !== 'undefined') return;

  window.leafletFallbackLoaded = true;
  console.log('Loading Leaflet fallback...');

  // Load CSS
  var css = document.createElement('link');
  css.rel = 'stylesheet';
  css.href = 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.7.1/leaflet.css';
  document.head.appendChild(css);

  // Load JS
  var script = document.createElement('script');
  script.src = 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.7.1/leaflet.js';
  script.onload = function() {
    console.log('Leaflet fallback loaded successfully');
    // Try to initialize any pending maps
    if (window.pendingMapInitializations) {
      window.pendingMapInitializations.forEach(function(init) {
        init();
      });
      window.pendingMapInitializations = [];
    }
  };
  script.onerror = function() {
    console.error('Leaflet fallback failed to load');
  };
  document.head.appendChild(script);
};

// Check if Leaflet loaded, if not try fallback
window.addEventListener('load', function() {
  setTimeout(function() {
    if (typeof L === 'undefined') {
      console.warn('Primary Leaflet CDN failed, trying fallback...');
      window.loadLeafletFallback();
    }
  }, 2000); // Wait 2 seconds for primary load
});
