require 'spec_helper'

RSpec.describe InspectionsHelper, type: :helper do
  describe '#show_map' do
    it 'returns JavaScript for map initialization' do
      result = helper.show_map(40.7128, -74.0060, 12)
      expect(result).to include('goMap')
      expect(result).to include('40.7128')
      expect(result).to include('-74.006')
      expect(result).to include('12')
    end

    it 'handles different zoom levels' do
      result = helper.show_map(40.7128, -74.0060, 18)
      expect(result).to include('18')
    end
  end

  describe '#map_it' do
    it 'returns JavaScript for map creation' do
      result = helper.map_it(40.7128, -74.0060, 12)
      expect(result).to include('google.maps.Map')
      expect(result).to include('40.7128')
      expect(result).to include('-74.006')
      expect(result).to include('TrafficLayer')
    end
  end

  describe '#addmarker' do
    it 'returns JavaScript for marker creation' do
      result = helper.addmarker(40.7128, -74.0060, 'Test Location')
      expect(result).to include('google.maps.Marker')
      expect(result).to include('40.7128')
      expect(result).to include('-74.006')
      expect(result).to include('Test Location')
      expect(result).to include('InfoWindow')
    end
  end
end