class Inspector < ApplicationRecord
  self.table_name = 'inspectors'
  self.primary_key = 'ID'

  # Basic model setup for inspectors table
  validates :Inspector, presence: true
  validates :Type, presence: true
end