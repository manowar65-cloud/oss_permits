class Buildinggroup < ApplicationRecord
  belongs_to :building, optional: true
end
