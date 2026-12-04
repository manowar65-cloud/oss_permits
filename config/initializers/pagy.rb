# config/initializers/pagy.rb
require 'pagy/extras/overflow'
require 'pagy/extras/array'

Pagy::DEFAULT[:items] = 6 # Default per page (matches TodayController)
Pagy::DEFAULT[:overflow] = :last_page # Handle invalid pages

# Custom pagination styling
Pagy::DEFAULT[:nav_classes] = 'modern-pagination'
Pagy::DEFAULT[:nav_aria_label] = 'Pagination'