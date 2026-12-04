class Attachment < ApplicationRecord
  has_one_attached :data
  belongs_to :electric, optional: true
  belongs_to :plumbing, optional: true
  belongs_to :building, optional: true
  belongs_to :inspection, optional: true
  belongs_to :documents, optional: true
  belongs_to :contractor, optional: true
  belongs_to :attachable, polymorphic: true, optional: true # Replacing data_file_attach_type/id

  # Validations
  validates :name, presence: true
  validates :data, attached: true, on: :create
  validates :attachable_type, presence: true
  validates :attachable_id, presence: true
end