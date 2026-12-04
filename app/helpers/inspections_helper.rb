module InspectionsHelper

def show_map(lat, long,zoom)
  "$('#map').goMap({
   latitude: #{lat},
   longitude: #{long},
   zoom: #{zoom} });"
end


def map_it (lat,long,zoom)

  "
var map;
var markersArray = [];

function initialize() {
    

    var latlng = new google.maps.LatLng(#{lat}, #{long});
    var myOptions = {
      zoom: #{zoom},
      center: latlng,
      mapTypeId: google.maps.MapTypeId.ROADMAP
    }
    var map = new google.maps.Map(document.getElementById('map_canvas'), myOptions);

var trafficLayer = new google.maps.TrafficLayer();
trafficLayer.setMap(map);
   
  "
end

def addmarker (lat,long,name)
"
   marker = new google.maps.Marker({
    position:  new google.maps.LatLng(#{lat}, #{long}) ,
    map: map,
    title: '#{name}'
    
  });
  markersArray.push(marker);
  var infowindow = new google.maps.InfoWindow({  
  content: '#{name}'  
});  
  infowindow.open(map,  marker); 
  "
end
end
