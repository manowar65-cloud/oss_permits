class Plumbingfixture < ActiveRecord::Base
  # Note: This model is referenced by permitfixture via plumbing_fixture_id
  # No belongs_to needed since the foreign key is in the other table
end
