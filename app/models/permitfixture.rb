class Permitfixture < ApplicationRecord
  belongs_to :plumbing, optional: true
  has_one    :plumbingfixture, primary_key: "plumbing_fixture_id", foreign_key: "id"
  validates :plumbing_fixture_id, :location, :quantity, presence: true
  validate :valid_plumbing_fixture_id
  
  private

  def valid_plumbing_fixture_id
    return if plumbing_fixture_id.blank? # Skip if not provided (though presence is validated)
    unless Plumbingfixture.exists?(id: plumbing_fixture_id)
      errors.add(:plumbing_fixture_id, "must correspond to a valid fixture")
    end
  end
end